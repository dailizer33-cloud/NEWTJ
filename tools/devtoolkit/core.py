"""Read-only static analysis helpers for NEWTJ.

The analyzers are intentionally heuristic. They report candidates for human review
and never rewrite Lua source or execute Roblox code.
"""
from __future__ import annotations

import hashlib
import re
from dataclasses import asdict, dataclass
from pathlib import Path
from typing import Iterable


@dataclass
class Finding:
    severity: str
    code: str
    file: str
    line: int
    message: str
    detail: str = ""

    def to_dict(self) -> dict:
        return asdict(self)


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _strip_lua_comments_and_strings(source: str) -> str:
    """Return source with comments/strings blanked while preserving line breaks."""
    out = list(source)
    i, n = 0, len(source)

    def blank(a: int, b: int) -> None:
        for pos in range(a, b):
            if out[pos] != "\n":
                out[pos] = " "

    while i < n:
        if source.startswith("--", i):
            match = re.match(r"--\[(=*)\[", source[i:])
            if match:
                opener = match.group(0)
                closer = "]" + match.group(1) + "]"
                start = i
                end = source.find(closer, i + len(opener))
                i = n if end < 0 else end + len(closer)
                blank(start, i)
                continue
            end = source.find("\n", i)
            if end < 0:
                end = n
            blank(i, end)
            i = end
            continue

        if source[i] in ("'", '"'):
            quote, start = source[i], i
            i += 1
            while i < n:
                if source[i] == "\\":
                    i += 2
                elif source[i] == quote:
                    i += 1
                    break
                else:
                    i += 1
            blank(start, min(i, n))
            continue

        if source[i] == "[":
            match = re.match(r"\[(=*)\[", source[i:])
            if match:
                opener = match.group(0)
                closer = "]" + match.group(1) + "]"
                start = i
                end = source.find(closer, i + len(opener))
                i = n if end < 0 else end + len(closer)
                blank(start, i)
                continue
        i += 1
    return "".join(out)


def _line_of(source: str, offset: int) -> int:
    return source.count("\n", 0, offset) + 1


def function_inventory(source: str) -> list[dict]:
    """Inventory common Lua function declaration forms without claiming full parsing."""
    clean = _strip_lua_comments_and_strings(source)
    patterns = (
        re.compile(r"\b(?:local\s+)?function\s+([A-Za-z_]\w*(?:(?:\.|:)[A-Za-z_]\w*)*)"),
        re.compile(r"\b(?:local\s+)?([A-Za-z_]\w*)\s*=\s*function\s*\("),
    )
    found: list[dict] = []
    seen: set[tuple[int, str]] = set()
    for pattern in patterns:
        for match in pattern.finditer(clean):
            name = match.group(1)
            line = _line_of(source, match.start())
            key = (line, name)
            if key in seen:
                continue
            seen.add(key)
            found.append({"name": name, "line": line})
    return sorted(found, key=lambda item: (item["line"], item["name"]))


def scan_source(source: str, file_name: str = "main.lua") -> tuple[list[Finding], dict]:
    clean = _strip_lua_comments_and_strings(source)
    functions = function_inventory(source)
    findings: list[Finding] = []

    by_name: dict[str, list[int]] = {}
    for item in functions:
        by_name.setdefault(item["name"], []).append(item["line"])
    for name, locations in by_name.items():
        if len(locations) > 1:
            findings.append(Finding(
                "info", "DUPLICATE_FUNCTION_CANDIDATE", file_name, locations[1],
                f"พบการประกาศฟังก์ชันชื่อ {name} มากกว่าหนึ่งจุด",
                "อาจเป็นคนละ scope หรือคนละ callback; ให้ตรวจบริบทก่อนสรุปว่าเป็นข้อผิดพลาด "
                + ", ".join(map(str, locations)),
            ))

    metrics = {
        "bytes": len(source.encode("utf-8")),
        "lines": len(source.splitlines()),
        "functions": len(functions),
        "global_assignments": len(re.findall(r"\b_G\.[A-Za-z_]\w*\s*=", clean)),
        "remote_calls": len(re.findall(r":(?:FireServer|InvokeServer)\s*\(", clean)),
        "event_connections": len(re.findall(r":Connect\s*\(", clean)),
        "pcall_calls": len(re.findall(r"\bpcall\s*\(", clean)),
        "cframe_writes": len(re.findall(r"\.CFrame\s*=", clean)),
        "heartbeat_connections": len(re.findall(
            r"\b(?:Heartbeat|RenderStepped|PreRender|Stepped)\s*:\s*Connect\s*\(", clean
        )),
    }

    for key in ("atk_cd", "BiteCooldown", "RAPID_CPS", "ATTACK_COOLDOWN"):
        matches = list(re.finditer(rf"\b{re.escape(key)}\b\s*=\s*([^\n,}}]+)", clean))
        if key in ("atk_cd", "BiteCooldown") and matches:
            for match in matches:
                value = match.group(1).strip()
                if value not in ("0.25", "1 / 4", "0.25;"):
                    findings.append(Finding(
                        "warning", "COOLDOWN_VALUE_REVIEW", file_name,
                        _line_of(source, match.start()),
                        f"{key} มีค่า {value} ซึ่งต่างจาก baseline 0.25 วินาที",
                        "เป็นการตรวจค่าตาม baseline ที่กำหนด ไม่ได้แก้ไขค่าต้นฉบับ",
                    ))
    return findings, {"metrics": metrics, "functions": functions}


def _function_ranges(source: str) -> list[tuple[str, int, int]]:
    """Approximate declaration ranges by balancing Lua block keywords."""
    clean = _strip_lua_comments_and_strings(source)
    tokens = list(re.finditer(r"[A-Za-z_]\w*|[^\s]", clean))
    stack: list[tuple[str, int, str]] = []
    ranges: list[tuple[str, int, int]] = []
    i = 0
    while i < len(tokens):
        token = tokens[i].group(0)
        line = _line_of(source, tokens[i].start())
        if token == "function":
            name = "<anonymous>"
            if i >= 2 and tokens[i - 1].group(0) in (".", ":"):
                name = tokens[i - 2].group(0)
            elif i >= 2 and tokens[i - 1].group(0) == "=":
                name = tokens[i - 2].group(0)
            elif i + 1 < len(tokens) and re.match(r"[A-Za-z_]", tokens[i + 1].group(0)):
                parts = [tokens[i + 1].group(0)]
                j = i + 2
                while (
                    j + 1 < len(tokens)
                    and tokens[j].group(0) in (".", ":")
                    and re.match(r"[A-Za-z_]", tokens[j + 1].group(0))
                ):
                    parts.append(tokens[j].group(0) + tokens[j + 1].group(0))
                    j += 2
                name = "".join(parts)
            stack.append(("function", line, name))
        elif token in ("if", "for", "while", "repeat"):
            stack.append((token, line, ""))
        elif token == "do":
            if not (stack and stack[-1][0] in ("for", "while")):
                stack.append(("do", line, ""))
        elif token == "until":
            if stack and stack[-1][0] == "repeat":
                stack.pop()
        elif token == "end" and stack:
            kind, start, name = stack.pop()
            if kind == "function":
                ranges.append((name, start, line))
        i += 1
    return ranges


def dependency_map(source: str) -> dict:
    clean = _strip_lua_comments_and_strings(source)
    ranges = _function_ranges(source)
    declarations = function_inventory(source)
    names = {item["name"] for item in declarations if item["name"] != "<anonymous>"}
    edges: list[dict] = []
    for name, start, end in ranges:
        if name == "<anonymous>" or name not in names:
            continue
        body = "\n".join(clean.splitlines()[start - 1:end])
        for target in names:
            if target == name:
                continue
            direct_call = re.search(rf"(?<![\w.]){re.escape(target)}\s*\(", body)
            method_call = False
            if ":" in target:
                method = target.rsplit(":", 1)[1]
                method_call = bool(re.search(rf":{re.escape(method)}\s*\(", body))
            if direct_call or method_call:
                edges.append({"from": name, "to": target, "line": start})
    unique = {(e["from"], e["to"], e["line"]): e for e in edges}
    return {
        "functions": declarations,
        "edges": sorted(unique.values(), key=lambda e: (e["from"], e["to"], e["line"])),
        "note": "Call graph เป็น heuristic จากชื่อฟังก์ชัน; dynamic/global dispatch อาจไม่ถูกตรวจพบ",
    }


def inspect_warp(source: str, file_name: str = "main.lua") -> list[Finding]:
    clean = _strip_lua_comments_and_strings(source)
    lines = source.splitlines()
    findings: list[Finding] = []

    movement_terms = re.compile(
        r"TargetService|MovementController|Warp|WARP|MonsterWarp|DNWarp|"
        r"PositionLock|Platform|CFrame\s*=", re.I
    )
    for index, line in enumerate(lines, 1):
        if "platform.CFrame" in line and "ensure" not in line:
            context = "\n".join(lines[max(0, index - 5):min(len(lines), index + 2)])
            if re.search(r"local\s+platform\s*=\s*\w+\s*\(", context) and not re.search(
                r"if\s+not\s+platform|if\s+platform\s+then", context
            ):
                findings.append(Finding(
                    "warning", "POSSIBLE_NIL_PLATFORM_DEREFERENCE", file_name, index,
                    "พบการใช้ platform.CFrame หลังเรียก helper โดยไม่เห็น nil guard ในบริเวณใกล้เคียง",
                    "ตรวจ return path ของ helper และ caller ก่อนปรับแก้",
                ))

    has_queue = bool(re.search(
        r"\b(?:WarpQueue|MonsterWarpQueue|QueueWarp|EnqueueWarp|DequeueWarp)\b", clean, re.I
    ))
    has_transition_gate = bool(re.search(r"\.Transition\s*=", clean)) and bool(
        re.search(r":Acquire\s*\(", clean)
    )
    if not has_queue:
        findings.append(Finding(
            "info", "NO_EXPLICIT_WARP_QUEUE", file_name, 1,
            "ไม่พบ Queue abstraction ที่ระบุชัดสำหรับ Warp",
            "พบเพียงกลไก Owner/Transition ให้ตรวจว่าครอบคลุมการกดซ้ำและคำขอพร้อมกันหรือไม่",
        ))
    if has_transition_gate:
        findings.append(Finding(
            "info", "MOVEMENT_TRANSITION_GATE", file_name, 1,
            "พบ Movement Acquire/Transition เป็นกลไกกำกับการส่งต่อสิทธิ์",
            "ควรทดสอบการสลับ Player Warp, Monster Warp และ STOP ALL",
        ))

    stopall_start = source.find("_G.TAYJAY_STOP_ALL = function()")
    if stopall_start >= 0:
        stopall_tail = source[stopall_start:]
        stopall_end = stopall_tail.find('print("[TAYJAY] STOP ALL completed')
        stopall_body = stopall_tail if stopall_end < 0 else stopall_tail[:stopall_end]
        stopall_clean = _strip_lua_comments_and_strings(stopall_body)
        if not re.search(r"\\bTargetService\\s*:\\s*(?:Reset|Clear|Unlock)\\s*\\(", stopall_clean):
            findings.append(Finding(
                "warning", "STOP_ALL_TARGET_STATE_NOT_EXPLICITLY_CLEARED",
                file_name, _line_of(source, stopall_start),
                "STOP ALL ไม่พบการเรียก TargetService Reset/Clear/Unlock โดยตรง",
                "ตรวจว่า target player/source/locked และ legacy mirror ถูกล้างก่อนจบ STOP ALL หรือไม่",
            ))

    for index, line in enumerate(lines, 1):
        if re.search(r"\.CFrame\s*=", line) and movement_terms.search(line):
            findings.append(Finding(
                "info", "MOVEMENT_WRITE_SITE", file_name, index,
                "พบจุดเขียน CFrame ที่สัมพันธ์กับระบบเคลื่อนที่",
                line.strip()[:220],
            ))
    return findings


def inspect_workflows(root: Path) -> list[Finding]:
    findings: list[Finding] = []
    workflow_dir = root / ".github" / "workflows"
    if not workflow_dir.exists():
        return findings
    for path in sorted((*workflow_dir.glob("*.yml"), *workflow_dir.glob("*.yaml"))):
        try:
            text = path.read_text(encoding="utf-8")
        except OSError as exc:
            findings.append(Finding("warning", "WORKFLOW_READ_ERROR", str(path), 1, str(exc)))
            continue
        write_permission = bool(re.search(r"contents\s*:\s*write", text))
        pushes_main = bool(re.search(r"git\s+push[^\n]*(?:origin\s+)?(?:HEAD:)?main\b", text))
        if write_permission and pushes_main:
            findings.append(Finding(
                "high", "WORKFLOW_CAN_PUSH_MAIN", str(path), 1,
                "Workflow มี contents: write และคำสั่ง push ไป main",
                "ตรวจ trigger, path filter, branch filter และ approval ก่อนแก้ไฟล์ workflow นี้",
            ))
        elif write_permission:
            findings.append(Finding(
                "warning", "WORKFLOW_WRITE_PERMISSION", str(path), 1,
                "Workflow มีสิทธิ์ contents: write",
                "ตรวจว่า permission และ branch scope จำกัดเท่าที่จำเป็น",
            ))
        if re.search(r"on\s*:\s*\n(?:[ \t]+.*\n)*[ \t]+push\s*:", text) and not re.search(
            r"branches\s*:\s*\[[^\]]+\]", text
        ):
            findings.append(Finding(
                "info", "WORKFLOW_PUSH_WITHOUT_INLINE_BRANCH_FILTER", str(path), 1,
                "Workflow มี push trigger โดยไม่พบ inline branch filter ที่ตรวจได้",
                "ตรวจ YAML จริงเพิ่มเติม; regex นี้เป็นการเตือนเชิง heuristic",
            ))
    return findings


def integrity_report(root: Path, source: Path, build: Path | None = None) -> dict:
    source_path = source if source.is_absolute() else root / source
    result = {"source": str(source_path), "source_exists": source_path.is_file()}
    if source_path.is_file():
        result.update({
            "source_bytes": source_path.stat().st_size,
            "source_sha256": sha256_file(source_path),
        })
    if build:
        build_path = build if build.is_absolute() else root / build
        result["build"] = str(build_path)
        result["build_exists"] = build_path.is_file()
        if build_path.is_file():
            result.update({
                "build_bytes": build_path.stat().st_size,
                "build_sha256": sha256_file(build_path),
                "identical": sha256_file(source_path) == sha256_file(build_path)
                if source_path.is_file() else False,
            })
    result["workflow_findings"] = [f.to_dict() for f in inspect_workflows(root)]
    return result


def render_markdown(title: str, metrics: dict, findings: Iterable[Finding]) -> str:
    rows = [
        f"# {title}",
        "",
        "## Metrics",
        "",
        "| Metric | Value |",
        "|---|---:|",
    ]
    rows.extend(f"| {key} | {value} |" for key, value in metrics.items())
    rows.extend(["", "## Findings", ""])
    items = list(findings)
    if not items:
        rows.append("No findings.")
    else:
        for item in items:
            rows.append(
                f"- **{item.severity.upper()} '{item.code}'** — "
                f"{item.file}:{item.line} — {item.message}"
            )
            if item.detail:
                rows.append(f"  - {item.detail}")
    rows.extend([
        "",
        "> Read-only heuristic report. Findings require human review; "
        "this tool does not execute or modify Roblox/Luau code.",
        "",
    ])
    return "\n".join(rows)
