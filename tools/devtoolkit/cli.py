"""Command line interface for NEWTJ DEV TOOLKIT (read-only)."""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
import unittest
from pathlib import Path

from .core import (
    dependency_map,
    inspect_warp,
    integrity_report,
    render_markdown,
    scan_source,
)

ROOT = Path(__file__).resolve().parents[2]


def _load(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8")
    except OSError as exc:
        raise SystemExit(f"Cannot read {path}: {exc}") from exc


def _write_output(data: str, output: str | None) -> None:
    if output:
        Path(output).write_text(data, encoding="utf-8")
    else:
        print(data)


def cmd_scan(args: argparse.Namespace) -> int:
    source = _load(Path(args.file))
    findings, result = scan_source(source, args.file)
    if args.with_perf:
        perf = ROOT / "tools" / "perf_check.py"
        if perf.is_file():
            proc = subprocess.run(
                [sys.executable, str(perf), args.file, "--json"],
                text=True, capture_output=True, check=False,
            )
            result["existing_perf_check"] = {
                "returncode": proc.returncode,
                "stdout": proc.stdout,
                "stderr": proc.stderr,
            }
        else:
            result["existing_perf_check"] = {"available": False}
    result["findings"] = [item.to_dict() for item in findings]
    payload = json.dumps(result, ensure_ascii=False, indent=2)
    if args.format == "markdown":
        _write_output(render_markdown("NEWTJ Code Intelligence", result["metrics"], findings), args.output)
    else:
        _write_output(payload, args.output)
    return 0


def cmd_map(args: argparse.Namespace) -> int:
    graph = dependency_map(_load(Path(args.file)))
    if args.format == "dot":
        rows = ["digraph NEWTJ {", '  rankdir="LR";']
        for fn in graph["functions"]:
            rows.append(f'  "{fn["name"]}" [label="{fn["name"]}"];')
        for edge in graph["edges"]:
            rows.append(f'  "{edge["from"]}" -> "{edge["to"]}";')
        rows.append("}")
        output = "\n".join(rows)
    else:
        output = json.dumps(graph, ensure_ascii=False, indent=2)
    _write_output(output, args.output)
    return 0


def cmd_warp(args: argparse.Namespace) -> int:
    findings = inspect_warp(_load(Path(args.file)), args.file)
    output = json.dumps([f.to_dict() for f in findings], ensure_ascii=False, indent=2)
    _write_output(output, args.output)
    return 0


def cmd_integrity(args: argparse.Namespace) -> int:
    report = integrity_report(Path(args.root), Path(args.source), Path(args.build) if args.build else None)
    _write_output(json.dumps(report, ensure_ascii=False, indent=2), args.output)
    return 0


def cmd_all(args: argparse.Namespace) -> int:
    root = Path(args.root).resolve()
    source_path = Path(args.source)
    if not source_path.is_absolute():
        source_path = root / source_path
    source = _load(source_path)
    scan_findings, scan = scan_source(source, str(args.source))
    warp_findings = inspect_warp(source, str(args.source))
    graph = dependency_map(source)
    integrity = integrity_report(root, Path(args.source), Path(args.build) if args.build else None)
    findings = scan_findings + warp_findings
    perf_summary = None
    perf_path = root / "tools" / "perf_check.py"
    if perf_path.is_file():
        perf_run = subprocess.run(
            [sys.executable, str(perf_path), str(source_path), "--json"],
            text=True, capture_output=True, check=False,
        )
        try:
            perf_data = json.loads(perf_run.stdout) if perf_run.stdout.strip() else {}
            perf_summary = perf_data.get("summary")
            from .core import Finding
            for item in perf_data.get("findings", []):
                findings.append(Finding(
                    severity=item.get("severity", "info"),
                    code="PERF_" + item.get("code", "UNKNOWN"),
                    file=str(args.source),
                    line=int(item.get("line", 1)),
                    message=item.get("message", "Existing performance analyzer finding"),
                    detail=str(item.get("detail", "")),
                ))
        except (json.JSONDecodeError, TypeError, ValueError):
            perf_summary = {
                "error": "Existing perf_check.py output was not valid JSON",
                "returncode": perf_run.returncode,
                "stderr": perf_run.stderr[-2000:],
            }
    from .core import Finding
    for item in integrity["workflow_findings"]:
        findings.append(Finding(**item))
    report = {
        "repository_root": str(root),
        "source": str(args.source),
        "metrics": scan["metrics"],
        "function_count": len(graph["functions"]),
        "dependency_edges": len(graph["edges"]),
        "existing_perf_check": perf_summary,
        "integrity": integrity,
        "findings": [item.to_dict() for item in findings],
    }
    if args.format == "markdown":
        output = render_markdown("NEWTJ DEV TOOLKIT — Full Review", report["metrics"], findings)
        output += "\n## Dependency Map\n\n"
        output += f"- Function declarations: {report['function_count']}\n"
        output += f"- Approximate dependency edges: {report['dependency_edges']}\n"
        output += "\n## Existing Performance Check\n\n"
        output += json.dumps(perf_summary, ensure_ascii=False, indent=2) if perf_summary else "Not available"
        output += "\n\n## Integrity\n\n"
        output += f"- Source exists: {integrity['source_exists']}\n"
        if "source_sha256" in integrity:
            output += f"- Source SHA-256: {integrity['source_sha256']}\n"
        if "identical" in integrity:
            output += f"- Source and Build identical: {integrity['identical']}\n"
        output += f"- Workflow findings: {len(integrity['workflow_findings'])}\n"
    else:
        output = json.dumps(report, ensure_ascii=False, indent=2)
    _write_output(output, args.output)
    return 0


def cmd_self_test(_: argparse.Namespace) -> int:
    suite = unittest.defaultTestLoader.discover(
        str(ROOT / "tools" / "devtoolkit" / "tests"),
        pattern="test_*.py",
    )
    result = unittest.TextTestRunner(verbosity=2).run(suite)
    return 0 if result.wasSuccessful() else 1


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="newtj-devtoolkit",
        description="Read-only static analysis and repository integrity tools for NEWTJ.",
    )
    sub = parser.add_subparsers(dest="command", required=True)

    scan = sub.add_parser("scan", help="inventory functions, metrics and suspicious duplicate declarations")
    scan.add_argument("file", nargs="?", default="main.lua")
    scan.add_argument("--format", choices=("json", "markdown"), default="json")
    scan.add_argument("--with-perf", action="store_true", help="also run existing tools/perf_check.py")
    scan.add_argument("--output")
    scan.set_defaults(func=cmd_scan)

    fmap = sub.add_parser("map", help="create an approximate function dependency map")
    fmap.add_argument("file", nargs="?", default="main.lua")
    fmap.add_argument("--format", choices=("json", "dot"), default="json")
    fmap.add_argument("--output")
    fmap.set_defaults(func=cmd_map)

    warp = sub.add_parser("warp", help="inspect Warp/Movement/Target/Platform patterns")
    warp.add_argument("file", nargs="?", default="main.lua")
    warp.add_argument("--output")
    warp.set_defaults(func=cmd_warp)

    integrity = sub.add_parser("integrity", help="compare source/build hashes and inspect workflow permissions")
    integrity.add_argument("root", nargs="?", default=".")
    integrity.add_argument("--source", default="main.lua")
    integrity.add_argument("--build")
    integrity.add_argument("--output")
    integrity.set_defaults(func=cmd_integrity)

    all_cmd = sub.add_parser("all", help="run the full read-only review")
    all_cmd.add_argument("--root", default=".")
    all_cmd.add_argument("--source", default="main.lua")
    all_cmd.add_argument("--build")
    all_cmd.add_argument("--format", choices=("json", "markdown"), default="markdown")
    all_cmd.add_argument("--output")
    all_cmd.set_defaults(func=cmd_all)

    test = sub.add_parser("self-test", help="run built-in DEV TOOLKIT unit tests")
    test.set_defaults(func=cmd_self_test)
    return parser


def main() -> int:
    args = build_parser().parse_args()
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main())
