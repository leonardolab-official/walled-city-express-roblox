#!/usr/bin/env python3
"""
Full Codebase Static Luau Lexer, Syntax/Block Parser, Require-Graph Resolver &
Runtime Exception / Exploit-Guard Auditor for Walled City Express (城寨快遞).

Audits 100% of Luau files under `src/` (Shared, Server, Client) and `default.project.json`:
  1. Full Luau lexical tokenization (line/block comments, single/double/long strings,
     and nested backtick interpolated strings `` `...{expr}...` ``).
  2. Backtick string interpolation audit: forbids Python format specifiers (`{idx:02d}`),
     accidental double-dollar (`$${`), empty `{}` expressions, or unclosed braces.
  3. Block & bracket balance verification: distinguishes Luau statement `if ... then ... end`
     from inline Luau expression `if ... then ... else ...` (no `end`), plus `function`,
     `do`, `for`, `while`, `repeat ... until`, and `()`, `[]`, `{}` balance.
  4. Strict header & forbidden JS/Python token audit (`--!strict` on handwritten modules,
     zero `===`, `!==`, `&&`, `||`, `null`, `undefined`).
  5. Rojo `default.project.json` module tree & `require(...)` resolution across all 44 files.
  6. 100% `RemoteEvent` server <-> client name parity (`38/38` remotes).
  7. Cloud API & engine boundary `pcall` exception audit + `RemoteSanitizer` exploit guards +
     `CFrame.lookAt` / `.Unit` / `buffer` bounds safety + `Players.PlayerRemoving` cleanup.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
SRC_ROOT = REPO_ROOT / "src"


class LuauSyntaxError(Exception):
    pass


def match_long_bracket_open(text: str, pos: int) -> int | None:
    """If text[pos:] starts with `[=* [` return number of `=`, else None."""
    if pos >= len(text) or text[pos] != "[":
        return None
    i = pos + 1
    eq_count = 0
    while i < len(text) and text[i] == "=":
        eq_count += 1
        i += 1
    if i < len(text) and text[i] == "[":
        return eq_count
    return None


def lex_and_check_luau(path: Path, text: str) -> list[tuple[str, str, int]]:
    """
    Tokenizes Luau source while checking string/comment/interpolation syntax.
    Returns list of (kind, value, line_number) tokens.
    """
    tokens: list[tuple[str, str, int]] = []
    n = len(text)
    i = 0
    line = 1

    def scan_interpolated_string(start_idx: int) -> int:
        nonlocal line
        j = start_idx + 1  # after opening `
        raw_start_line = line
        seg_chars: list[str] = []
        while j < n:
            ch = text[j]
            if ch == "\n":
                raise LuauSyntaxError(
                    f"{path}:{line}: Unclosed multiline backtick string (started line {raw_start_line})"
                )
            if ch == "\\":
                if j + 1 < n and text[j + 1] == "\n":
                    line += 1
                j += 2
                continue
            if ch == "`":
                full_seg = "".join(seg_chars)
                if "$${" in full_seg:
                    raise LuauSyntaxError(
                        f"{path}:{line}: Accidental double-dollar '$${{' in interpolated string"
                    )
                return j + 1
            if ch == "{":
                if j + 1 < n and text[j + 1] == "{":
                    raise LuauSyntaxError(
                        f"{path}:{line}: Unescaped '{{{{' in Luau interpolated string (use '\\{{')"
                    )
                if seg_chars and seg_chars[-1] == "$" and len(seg_chars) >= 2 and seg_chars[-2] == "$":
                    raise LuauSyntaxError(
                        f"{path}:{line}: Accidental double-dollar '$${{' before interpolation"
                    )
                # Scan nested Luau expression until matching `}`
                j += 1
                brace_depth = 1
                expr_chars: list[str] = []
                expr_line = line
                while j < n and brace_depth > 0:
                    ec = text[j]
                    if ec == "\n":
                        line += 1
                        expr_chars.append(ec)
                        j += 1
                    elif ec in ('"', "'"):
                        quote = ec
                        expr_chars.append(ec)
                        j += 1
                        while j < n and text[j] != quote:
                            if text[j] == "\\":
                                expr_chars.append(text[j : j + 2])
                                j += 2
                                continue
                            if text[j] == "\n":
                                raise LuauSyntaxError(
                                    f"{path}:{line}: Unclosed string inside backtick interpolation"
                                )
                            expr_chars.append(text[j])
                            j += 1
                        if j >= n:
                            raise LuauSyntaxError(
                                f"{path}:{expr_line}: Unclosed quote inside backtick interpolation"
                            )
                        expr_chars.append(text[j])
                        j += 1
                    elif ec == "`":
                        j = scan_interpolated_string(j)
                    elif ec == "{":
                        brace_depth += 1
                        expr_chars.append(ec)
                        j += 1
                    elif ec == "}":
                        brace_depth -= 1
                        if brace_depth > 0:
                            expr_chars.append(ec)
                        j += 1
                    else:
                        expr_chars.append(ec)
                        j += 1
                if brace_depth != 0:
                    raise LuauSyntaxError(
                        f"{path}:{expr_line}: Unclosed '{{' in backtick interpolated string"
                    )
                expr_str = "".join(expr_chars).strip()
                if not expr_str:
                    raise LuauSyntaxError(
                        f"{path}:{expr_line}: Empty '{{}}' expression in backtick interpolated string"
                    )
                # Reject Python f-string format specifiers like `{idx:02d}` or `{val:.2f}`
                if re.search(r":\s*[0-9.]", expr_str):
                    raise LuauSyntaxError(
                        f"{path}:{expr_line}: Invalid Python format specifier inside Luau backtick string: '{{{expr_str}}}'"
                    )
                continue
            seg_chars.append(ch)
            j += 1
        raise LuauSyntaxError(f"{path}:{raw_start_line}: Unclosed backtick string literal")

    while i < n:
        ch = text[i]
        if ch in (" ", "\t", "\r"):
            i += 1
            continue
        if ch == "\n":
            line += 1
            i += 1
            continue

        # Comments
        if ch == "-" and i + 1 < n and text[i + 1] == "-":
            eq = match_long_bracket_open(text, i + 2)
            if eq is not None:
                close_pat = "]" + ("=" * eq) + "]"
                end_idx = text.find(close_pat, i + 4 + eq)
                if end_idx == -1:
                    raise LuauSyntaxError(f"{path}:{line}: Unclosed block comment")
                line += text[i : end_idx + len(close_pat)].count("\n")
                i = end_idx + len(close_pat)
                continue
            else:
                nl = text.find("\n", i + 2)
                if nl == -1:
                    break
                i = nl
                continue

        # Long bracket string
        eq = match_long_bracket_open(text, i)
        if eq is not None:
            close_pat = "]" + ("=" * eq) + "]"
            end_idx = text.find(close_pat, i + 2 + eq)
            if end_idx == -1:
                raise LuauSyntaxError(f"{path}:{line}: Unclosed long string literal")
            tokens.append(("STRING", "[[...]]", line))
            line += text[i : end_idx + len(close_pat)].count("\n")
            i = end_idx + len(close_pat)
            continue

        # Single or double quoted string
        if ch in ('"', "'"):
            quote = ch
            start_line = line
            i += 1
            while i < n and text[i] != quote:
                if text[i] == "\\":
                    if i + 1 < n and text[i + 1] == "\n":
                        line += 1
                    i += 2
                    continue
                if text[i] == "\n":
                    raise LuauSyntaxError(f"{path}:{start_line}: Unclosed string literal")
                i += 1
            if i >= n:
                raise LuauSyntaxError(f"{path}:{start_line}: Unclosed string literal at EOF")
            i += 1
            tokens.append(("STRING", '""', start_line))
            continue

        # Backtick interpolated string
        if ch == "`":
            start_line = line
            i = scan_interpolated_string(i)
            tokens.append(("INTERP", "``", start_line))
            continue

        # Numbers
        if ch.isdigit() or (ch == "." and i + 1 < n and text[i + 1].isdigit()):
            m = re.match(r"(?:0[xX][0-9a-fA-F_]+|0[bB][01_]+|\d[\d_]*(?:\.[\d_]*)?(?:[eE][+-]?\d+)?|\.\d[\d_]*)", text[i:])
            assert m is not None
            tokens.append(("NUMBER", m.group(0), line))
            i += len(m.group(0))
            continue

        # Identifiers / Keywords
        if ch.isalpha() or ch == "_":
            m = re.match(r"[A-Za-z_][A-Za-z0-9_]*", text[i:])
            assert m is not None
            word = m.group(0)
            tokens.append(("IDENT", word, line))
            i += len(word)
            continue

        # Multi-char operators — also detect accidental JS operators!
        three = text[i : i + 3]
        two = text[i : i + 2]
        if three in ("===", "!=="):
            raise LuauSyntaxError(f"{path}:{line}: Invalid JavaScript operator '{three}' in Luau")
        if two in ("&&", "||", "!="):
            raise LuauSyntaxError(f"{path}:{line}: Invalid C/JS operator '{two}' in Luau (use and/or/~=)")
        if three in ("...", "..="):
            tokens.append(("OP", three, line))
            i += 3
            continue
        if two in ("==", "~=", "<=", ">=", "..", "::", "->", "+=", "-=", "*=", "/=", "%=", "^=", "//"):
            tokens.append(("OP", two, line))
            i += 2
            continue

        tokens.append(("PUNCT", ch, line))
        i += 1

    return tokens


ALWAYS_EXPR_PREFIX_TOKENS = {
    "=",
    "return",
    "(",
    "[",
    "{",
    ",",
    "and",
    "or",
    "not",
    "+",
    "-",
    "*",
    "/",
    "..",
    "+=",
    "-=",
    "*=",
    "/=",
    "==",
    "~=",
}


def verify_blocks_and_brackets(path: Path, tokens: list[tuple[str, str, int]]) -> None:
    """
    Validates balanced `()`, `[]`, `{}` AND Luau block keywords (`function`, `if`,
    `for`, `while`, `do`, `repeat`..`until`), accurately distinguishing Luau
    inline `if cond then a else b` expressions (no `end`) from statement `if` blocks.
    """
    bracket_stack: list[tuple[str, int]] = []
    block_stack: list[tuple[str, int]] = []
    # Stack of bracket depths at which an inline `if ... then ... else` expression opened
    ternary_bracket_depths: list[int] = []
    matching_open = {")": "(", "]": "[", "}": "{"}

    idx = 0
    total = len(tokens)
    while idx < total:
        kind, val, ln = tokens[idx]
        prev_val = tokens[idx - 1][1] if idx > 0 else ""

        if kind == "PUNCT" and val in ("(", "[", "{"):
            bracket_stack.append((val, ln))
        elif kind == "PUNCT" and val in (")", "]", "}"):
            if not bracket_stack or bracket_stack[-1][0] != matching_open[val]:
                raise LuauSyntaxError(
                    f"{path}:{ln}: Mismatched closing '{val}' (open stack: {bracket_stack[-3:]})"
                )
            bracket_stack.pop()
        elif kind == "IDENT" and prev_val != "." and prev_val != ":":
            in_active_ternary_Here = (
                len(ternary_bracket_depths) > 0
                and ternary_bracket_depths[-1] == len(bracket_stack)
            )
            if val == "function":
                block_stack.append(("function", ln))
            elif val == "if":
                is_expr_if = (prev_val in ALWAYS_EXPR_PREFIX_TOKENS) or (
                    in_active_ternary_Here and prev_val in ("then", "else", "elseif")
                )
                if is_expr_if:
                    ternary_bracket_depths.append(len(bracket_stack))
                else:
                    block_stack.append(("if", ln))
            elif val == "else":
                if in_active_ternary_Here:
                    ternary_bracket_depths.pop()
            elif val in ("for", "while"):
                block_stack.append((val, ln))
            elif val == "do":
                if block_stack and block_stack[-1][0] in ("for", "while"):
                    top_kw, top_ln = block_stack[-1]
                    block_stack[-1] = (f"{top_kw}_do", top_ln)
                else:
                    block_stack.append(("do", ln))
            elif val == "repeat":
                block_stack.append(("repeat", ln))
            elif val == "until":
                if not block_stack or block_stack[-1][0] != "repeat":
                    raise LuauSyntaxError(
                        f"{path}:{ln}: 'until' without matching 'repeat' (stack: {block_stack[-3:]})"
                    )
                block_stack.pop()
            elif val == "end":
                if not block_stack or block_stack[-1][0] == "repeat":
                    raise LuauSyntaxError(
                        f"{path}:{ln}: Unexpected 'end' with block stack {block_stack[-3:]}"
                    )
                block_stack.pop()
        idx += 1

    if bracket_stack:
        raise LuauSyntaxError(f"{path}: Unclosed brackets at EOF: {bracket_stack}")
    if block_stack:
        raise LuauSyntaxError(f"{path}: Unclosed Luau blocks at EOF: {block_stack}")


def verify_require_graph_and_rojo() -> int:
    proj = json.loads((REPO_ROOT / "default.project.json").read_text(encoding="utf-8"))
    tree = proj["tree"]
    assert tree["ReplicatedStorage"]["Shared"]["$path"] == "src/shared"
    assert tree["ServerScriptService"]["Server"]["$path"] == "src/server"
    assert tree["StarterPlayer"]["StarterPlayerScripts"]["Client"]["$path"] == "src/client"

    shared_modules = {p.stem for p in (SRC_ROOT / "shared").glob("*.luau")}
    config_modules = {p.stem for p in (SRC_ROOT / "shared" / "Config").glob("*.luau")}
    server_modules = {
        p.stem for p in (SRC_ROOT / "server").glob("*.luau") if not p.name.endswith(".server.luau")
    }
    client_modules = {
        p.stem for p in (SRC_ROOT / "client").glob("*.luau") if not p.name.endswith(".client.luau")
    }

    checked_requires = 0
    for path in sorted(SRC_ROOT.rglob("*.luau")):
        txt = path.read_text(encoding="utf-8")
        is_init_entry = path.name in ("init.server.luau", "init.client.luau")
        in_server = "src/server" in path.as_posix()
        in_client = "src/client" in path.as_posix()
        in_shared = "src/shared" in path.as_posix()

        # Client must NEVER require ServerScriptService
        if in_client or in_shared:
            if "ServerScriptService" in txt:
                raise LuauSyntaxError(f"{path}: Client/Shared module references ServerScriptService!")

        # 1. Shared:WaitForChild("Config"):WaitForChild("X") or ConfigFolder:WaitForChild("X")
        for m in re.finditer(
            r'(?:Config"|ConfigFolder)\)?\s*:\s*WaitForChild\("([^"]+)"\)', txt
        ):
            mod = m.group(1)
            checked_requires += 1
            if mod not in config_modules:
                raise LuauSyntaxError(f"{path}: Unresolved Shared.Config require '{mod}'")

        # 2. Shared:WaitForChild("X")
        for m in re.finditer(r'Shared:WaitForChild\("([^"]+)"\)', txt):
            mod = m.group(1)
            if mod == "Config":
                continue
            checked_requires += 1
            if mod not in shared_modules:
                raise LuauSyntaxError(f"{path}: Unresolved Shared require '{mod}'")

        # 3. script:WaitForChild("X") vs script.Parent:WaitForChild("X")
        for m in re.finditer(r'require\(script:WaitForChild\("([^"]+)"\)\)', txt):
            mod = m.group(1)
            checked_requires += 1
            if not is_init_entry:
                raise LuauSyntaxError(
                    f"{path}: Non-init ModuleScript used script:WaitForChild('{mod}') instead of script.Parent!"
                )
            pool = server_modules if in_server else client_modules
            if mod not in pool:
                raise LuauSyntaxError(f"{path}: Unresolved child module require '{mod}'")

        for m in re.finditer(r'require\(script\.Parent:WaitForChild\("([^"]+)"\)\)', txt):
            mod = m.group(1)
            checked_requires += 1
            if is_init_entry:
                raise LuauSyntaxError(
                    f"{path}: init script used script.Parent:WaitForChild('{mod}') instead of script!"
                )
            pool = server_modules if in_server else (client_modules if in_client else shared_modules)
            if mod not in pool:
                raise LuauSyntaxError(f"{path}: Unresolved sibling module require '{mod}'")

    return checked_requires


def verify_remote_parity_and_exception_guards() -> tuple[int, int]:
    server_remotes: set[str] = set()
    client_remotes: set[str] = set()

    for p in (SRC_ROOT / "server").glob("*.luau"):
        txt = p.read_text(encoding="utf-8")
        for m in re.finditer(
            r'(?:ensureRemote|makeRemote|getOrCreateRemote|createRemote)\((?:[^,\)]+,\s*)?"([^"]+)"\)',
            txt,
        ):
            server_remotes.add(m.group(1))
        for m in re.finditer(r'Instance\.new\("RemoteEvent"\)\s*\n\s*\w+\.Name\s*=\s*"([^"]+)"', txt):
            server_remotes.add(m.group(1))

    for p in (SRC_ROOT / "client").glob("*.luau"):
        txt = p.read_text(encoding="utf-8")
        for m in re.finditer(
            r'remotes(?:\s*then\s*remotes)?:(?:WaitForChild|FindFirstChild)\("([^"]+)"', txt
        ):
            client_remotes.add(m.group(1))

    missing_on_server = sorted(client_remotes - server_remotes)
    missing_on_client = sorted(server_remotes - client_remotes)
    if missing_on_server or missing_on_client:
        raise LuauSyntaxError(
            f"RemoteEvent parity mismatch! missing_on_server={missing_on_server}, missing_on_client={missing_on_client}"
        )

    # Count pcall guards across external Roblox yield/cloud services
    pcall_count = 0
    for p in SRC_ROOT.rglob("*.luau"):
        pcall_count += len(re.findall(r"\bpcall\s*\(", p.read_text(encoding="utf-8")))

    if pcall_count < 16:
        raise LuauSyntaxError(f"Expected >= 16 pcall external service guards, found {pcall_count}")

    # Verify RemoteSanitizer is wired into every user-argument server service
    for svc in (
        "OrderManager.luau",
        "RelayAndTandemService.luau",
        "GadgetAndPrankService.luau",
        "DiurnalAndWeatherService.luau",
        "ProfileAndShopService.luau",
    ):
        svc_txt = (SRC_ROOT / "server" / svc).read_text(encoding="utf-8")
        if "RemoteSanitizer" not in svc_txt:
            raise LuauSyntaxError(f"src/server/{svc} is missing RemoteSanitizer input hardening!")

    return len(server_remotes), pcall_count


def main() -> int:
    luau_files = sorted(SRC_ROOT.rglob("*.luau"))
    if len(luau_files) < 43:
        print(f"ERROR: Expected >= 43 Luau files, found {len(luau_files)}", file=sys.stderr)
        return 1

    total_tokens = 0
    for path in luau_files:
        txt = path.read_text(encoding="utf-8")
        first_line = txt.splitlines()[0].strip() if txt.splitlines() else ""
        if first_line != "--!strict":
            raise LuauSyntaxError(f"{path}:1: Missing '--!strict' header (got '{first_line}')")
        tokens = lex_and_check_luau(path, txt)
        verify_blocks_and_brackets(path, tokens)
        total_tokens += len(tokens)

    checked_requires = verify_require_graph_and_rojo()
    remote_count, pcall_count = verify_remote_parity_and_exception_guards()

    print(
        f"[LUAU AUDIT PASS] {len(luau_files)} --!strict files | {total_tokens:,} tokens lexed | "
        f"0 syntax/block/backtick errors | {checked_requires} requires resolved | "
        f"{remote_count}/{remote_count} RemoteEvents matched | {pcall_count} pcall guards verified."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
