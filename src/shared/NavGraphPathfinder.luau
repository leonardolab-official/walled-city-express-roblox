--!strict
-- High-Speed Pre-Baked CSR Binary `buffer` 3D A* Pathfinder (< 0.2 ms/query at 6.6 Hz)
-- Reads src/shared/Config/NavGraphBuffer.luau ("WCNV" binary format)

local NavGraphData = require(script.Parent.Config.NavGraphBuffer)
local Types = require(script.Parent.Types)

local HEADER_BYTES = 12
local NODE_STRIDE = 12
local EDGE_STRIDE = 6
local EDGE_WALL_BOOST_ONLY = 4

local buf: buffer = NavGraphData.Buffer
local nodeCount: number = NavGraphData.NodeCount
local edgesBaseOffset: number = HEADER_BYTES + (nodeCount * NODE_STRIDE) + 4

local NavGraphPathfinder = {}

local function clampNodeId(nodeId: number): number
	if nodeId ~= nodeId then
		return 1
	end
	return math.clamp(math.floor(nodeId), 1, math.max(1, nodeCount))
end

local function getNodeOffset(nodeId: number): number
	local safeId = clampNodeId(nodeId)
	return HEADER_BYTES + ((safeId - 1) * NODE_STRIDE)
end

function NavGraphPathfinder.getNodePosition(nodeId: number): Vector3
	local off = getNodeOffset(nodeId)
	local qx = buffer.readi16(buf, off)
	local qy = buffer.readi16(buf, off + 2)
	local qz = buffer.readi16(buf, off + 4)
	return Vector3.new(qx * 0.25, qy * 0.25, qz * 0.25)
end

function NavGraphPathfinder.getNodeLayerAndKind(nodeId: number): (number, number)
	local off = getNodeOffset(nodeId)
	return buffer.readu8(buf, off + 6), buffer.readu8(buf, off + 7)
end

local function getNodeEdgeRange(nodeId: number): (number, number)
	local safeId = clampNodeId(nodeId)
	local off = getNodeOffset(safeId)
	local firstIdx = buffer.readu32(buf, off + 8)
	local nextOff = (safeId < nodeCount) and (getNodeOffset(safeId + 1) + 8) or (HEADER_BYTES + nodeCount * NODE_STRIDE)
	local endIdx = buffer.readu32(buf, nextOff)
	return firstIdx, endIdx
end

function NavGraphPathfinder.findNearestNode(worldPos: Vector3): number
	if worldPos.X ~= worldPos.X or worldPos.Y ~= worldPos.Y or worldPos.Z ~= worldPos.Z then
		return 1
	end
	local bestId = 1
	local bestDistSq = math.huge
	for i = 1, nodeCount do
		local p = NavGraphPathfinder.getNodePosition(i)
		local dx = p.X - worldPos.X
		local dy = (p.Y - worldPos.Y) * 1.5 -- Weight vertical floor separation slightly higher
		local dz = p.Z - worldPos.Z
		local dSq = dx * dx + dy * dy + dz * dz
		if dSq < bestDistSq then
			bestDistSq = dSq
			bestId = i
		end
	end
	return bestId
end

-- Binary min-heap helpers for A* open set
local function heapPush(heapNodes: { number }, heapF: { number }, node: number, fScore: number)
	table.insert(heapNodes, node)
	table.insert(heapF, fScore)
	local idx = #heapNodes
	while idx > 1 do
		local parent = math.floor(idx / 2)
		if heapF[parent] <= heapF[idx] then
			break
		end
		heapNodes[parent], heapNodes[idx] = heapNodes[idx], heapNodes[parent]
		heapF[parent], heapF[idx] = heapF[idx], heapF[parent]
		idx = parent
	end
end

local function heapPop(heapNodes: { number }, heapF: { number }): number?
	local n = #heapNodes
	if n == 0 then
		return nil
	end
	local top = heapNodes[1]
	heapNodes[1] = heapNodes[n]
	heapF[1] = heapF[n]
	table.remove(heapNodes)
	table.remove(heapF)
	n -= 1

	local idx = 1
	while true do
		local left = idx * 2
		local right = left + 1
		local smallest = idx
		if left <= n and heapF[left] < heapF[smallest] then
			smallest = left
		end
		if right <= n and heapF[right] < heapF[smallest] then
			smallest = right
		end
		if smallest == idx then
			break
		end
		heapNodes[idx], heapNodes[smallest] = heapNodes[smallest], heapNodes[idx]
		heapF[idx], heapF[smallest] = heapF[smallest], heapF[idx]
		idx = smallest
	end
	return top
end

function NavGraphPathfinder.findPath(
	startPos: Vector3,
	goalPos: Vector3,
	allowWallBoost: boolean?
): Types.PathResult
	local startNode = NavGraphPathfinder.findNearestNode(startPos)
	local goalNode = NavGraphPathfinder.findNearestNode(goalPos)
	local goalNodePos = NavGraphPathfinder.getNodePosition(goalNode)

	if startNode == goalNode then
		local dir = (goalPos - startPos)
		local flatDir = Vector3.new(dir.X, 0, dir.Z)
		local unitDir = if flatDir.Magnitude > 0.01 then flatDir.Unit else Vector3.zAxis
		return {
			reachable = true,
			totalCostStuds = dir.Magnitude,
			waypoints = { goalPos },
			nextDirection = unitDir,
			targetElevationDelta = goalPos.Y - startPos.Y,
		}
	end

	local gScore = table.create(nodeCount, math.huge)
	local cameFrom = table.create(nodeCount, 0)
	local closed = table.create(nodeCount, false)

	local heapNodes: { number } = {}
	local heapF: { number } = {}

	gScore[startNode] = 0
	local startNodePos = NavGraphPathfinder.getNodePosition(startNode)
	heapPush(heapNodes, heapF, startNode, (goalNodePos - startNodePos).Magnitude)

	local canBoost = allowWallBoost == true

	while #heapNodes > 0 do
		local current = heapPop(heapNodes, heapF)
		if current == nil then
			break
		end
		if current == goalNode then
			local rev: { Vector3 } = { goalPos }
			local trace = goalNode
			while trace ~= 0 and trace ~= startNode do
				table.insert(rev, NavGraphPathfinder.getNodePosition(trace))
				trace = cameFrom[trace]
			end
			local waypoints = table.create(#rev)
			for i = #rev, 1, -1 do
				table.insert(waypoints, rev[i])
			end
			local nextTarget = waypoints[1] or goalPos
			local delta = nextTarget - startPos
			local flat = Vector3.new(delta.X, 0, delta.Z)
			local nextDir = if flat.Magnitude > 0.1 then flat.Unit else Vector3.zAxis
			return {
				reachable = true,
				totalCostStuds = gScore[goalNode],
				waypoints = waypoints,
				nextDirection = nextDir,
				targetElevationDelta = goalPos.Y - startPos.Y,
			}
		end

		if not closed[current] then
			closed[current] = true
			local firstEdge, endEdge = getNodeEdgeRange(current)
			local curG = gScore[current]

			for eIdx = firstEdge, endEdge - 1 do
				local eOff = edgesBaseOffset + (eIdx * EDGE_STRIDE)
				local flags = buffer.readu8(buf, eOff + 4)
				if canBoost or bit32.band(flags, EDGE_WALL_BOOST_ONLY) == 0 then
					local neighbor = buffer.readu16(buf, eOff)
					if neighbor >= 1 and neighbor <= nodeCount and not closed[neighbor] then
						local edgeCost = buffer.readu16(buf, eOff + 2) * 0.25
						local tentativeG = curG + edgeCost
						if tentativeG < gScore[neighbor] then
							cameFrom[neighbor] = current
							gScore[neighbor] = tentativeG
							local nbrPos = NavGraphPathfinder.getNodePosition(neighbor)
							local h = (goalNodePos - nbrPos).Magnitude
							heapPush(heapNodes, heapF, neighbor, tentativeG + h)
						end
					end
				end
			end
		end
	end

	local fallbackDelta = goalPos - startPos
	local fallbackFlat = Vector3.new(fallbackDelta.X, 0, fallbackDelta.Z)
	return {
		reachable = false,
		totalCostStuds = math.huge,
		waypoints = {},
		nextDirection = if fallbackFlat.Magnitude > 0.01 then fallbackFlat.Unit else Vector3.zAxis,
		targetElevationDelta = goalPos.Y - startPos.Y,
	}
end

return table.freeze(NavGraphPathfinder)
