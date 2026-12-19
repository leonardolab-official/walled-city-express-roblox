--!strict
--[[
  Roblox Studio Command-Bar Auto-Wiring Helper — 12-Sector Super-Meshes & 14 Trim Sheets
  Walled City Express (城寨快遞)

  HOW TO USE IN ROBLOX STUDIO AFTER IMPORTING `blender_exports/Sector_01..12.fbx`:
    1. Bulk-upload `bakes_1024/TRIM_01..14_{Color,Normal,Roughness}_1024.png` in Asset Manager -> Images,
       and paste any uploaded `rbxassetid://...` IDs into `TRIM_TEXTURE_IDS` below (optional if already mapped).
    2. Use File -> Import 3D to import `blender_exports/Sector_01.fbx` .. `Sector_12.fbx`
       with `Insert Using Scene Position = ON` and `Scale Unit = Stud`.
    3. Paste & run this script in Roblox Studio's Command Bar:
       - Moves imported `Sector_XX__TRIM_*` MeshParts into `Workspace.CitySectors.Sector_XX`
       - Hides/replaces old greybox `Lot_*` Parts inside each imported sector
       - Enforces `Anchored = true`, `CanCollide = false`, `CanQuery = false`, `CanTouch = false`
         (keeping `Workspace.CollisionShell` as the snag-free 26 stud/s physical hull!)
       - Attaches `SurfaceAppearance` nodes per `TRIM_01..14` material suffix.
]]

local Workspace = game:GetService("Workspace")

type TrimMaps = {
	ColorMap: string,
	NormalMap: string,
	RoughnessMap: string,
}

-- Optional: fill in uploaded Asset Manager rbxassetid:// URIs for instant PBR SurfaceAppearance binding
local TRIM_TEXTURE_IDS: { [string]: TrimMaps } = {
	TRIM_01_WeatheredPlasterSoot = { ColorMap = "", NormalMap = "", RoughnessMap = "" },
	TRIM_02_MosaicTileShopfront = { ColorMap = "", NormalMap = "", RoughnessMap = "" },
	TRIM_03_RustedIronCagesShutters = { ColorMap = "", NormalMap = "", RoughnessMap = "" },
	TRIM_04_WetAlleyConcreteDrain = { ColorMap = "", NormalMap = "", RoughnessMap = "" },
	TRIM_05_CorrugatedZincRooftop = { ColorMap = "", NormalMap = "", RoughnessMap = "" },
	TRIM_06_TimberPlankBamboo = { ColorMap = "", NormalMap = "", RoughnessMap = "" },
	TRIM_07_SplicedPipesConduits = { ColorMap = "", NormalMap = "", RoughnessMap = "" },
	TRIM_08_CompliantHandbillCollage = { ColorMap = "", NormalMap = "", RoughnessMap = "" },
	TRIM_09_QingMasonryGranite = { ColorMap = "", NormalMap = "", RoughnessMap = "" },
	TRIM_10_LacqueredTempleWoodGold = { ColorMap = "", NormalMap = "", RoughnessMap = "" },
	TRIM_11_CanvasAwningStripes = { ColorMap = "", NormalMap = "", RoughnessMap = "" },
	TRIM_12_KCBVehicleLiveries = { ColorMap = "", NormalMap = "", RoughnessMap = "" },
	TRIM_13_ParcelCardboardWicker = { ColorMap = "", NormalMap = "", RoughnessMap = "" },
	TRIM_14_VendingSabotageMetal = { ColorMap = "", NormalMap = "", RoughnessMap = "" },
}

local citySectors = Workspace:FindFirstChild("CitySectors")
if not citySectors then
	local folder = Instance.new("Folder")
	folder.Name = "CitySectors"
	folder.Parent = Workspace
	citySectors = folder
end

local wiredMeshes = 0
local touchedSectors: { [string]: Folder } = {}

for _, inst in Workspace:GetDescendants() do
	if inst:IsA("MeshPart") then
		local secName, trimName = string.match(inst.Name, "^(Sector_%d%d)__(TRIM_[%w_]+)$")
		if secName and trimName and citySectors then
			local secFolder = citySectors:FindFirstChild(secName)
			if not (secFolder and secFolder:IsA("Folder")) then
				local newSec = Instance.new("Folder")
				newSec.Name = secName
				newSec.Parent = citySectors
				secFolder = newSec
			end

			inst.Anchored = true
			inst.CanCollide = false
			inst.CanQuery = false
			inst.CanTouch = false
			inst.CastShadow = true
			inst.Parent = secFolder
			touchedSectors[secName] = secFolder :: Folder

			local maps = TRIM_TEXTURE_IDS[trimName]
			if maps and maps.ColorMap ~= "" then
				local existingSa = inst:FindFirstChildOfClass("SurfaceAppearance")
				local sa = existingSa or Instance.new("SurfaceAppearance")
				sa.Name = "CityOfDarknessTrim"
				sa.ColorMap = maps.ColorMap
				if maps.NormalMap ~= "" then
					sa.NormalMap = maps.NormalMap
				end
				if maps.RoughnessMap ~= "" then
					sa.RoughnessMap = maps.RoughnessMap
				end
				sa.Parent = inst
			end

			wiredMeshes += 1
		end
	end
end

-- Remove superseded Greybox `Lot_*` Parts only in sectors where Super-Mesh MeshParts were mounted
local removedGreyboxLots = 0
for _, secFolder in touchedSectors do
	for _, child in secFolder:GetChildren() do
		if child:IsA("Part") and string.sub(child.Name, 1, 4) == "Lot_" then
			child:Destroy()
			removedGreyboxLots += 1
		end
	end
end

print(
	string.format(
		"[WalledCityExpress] Wired %d Super-Mesh MeshParts across CitySectors (removed %d greybox Lot_* parts; CollisionShell preserved).",
		wiredMeshes,
		removedGreyboxLots
	)
)
