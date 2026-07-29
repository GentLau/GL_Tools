from __future__ import annotations

import argparse
from dataclasses import dataclass
from pathlib import Path
import re
import sys


BASE_DIR = Path(__file__).resolve().parent.parent.parent
DEFAULT_ROOTS = [BASE_DIR / "src", BASE_DIR / "tb"]


@dataclass
class Issue:
    kind: str
    line: int
    column: int
    message: str


@dataclass
class ProcedureIssue:
    proc_name: str
    start_line: int
    end_line: int
    issues: list[Issue]


def _strip_strings_and_comments(text: str) -> str:
    out: list[str] = []
    in_string = False
    escape = False
    i = 0
    length = len(text)

    while i < length:
        ch = text[i]

        if in_string:
            if ch == "\n":
                out.append("\n")
            else:
                out.append(" ")
            if escape:
                escape = False
            elif ch == "\\":
                escape = True
            elif ch == '"':
                in_string = False
            i += 1
            continue

        if ch == ";":
            while i < length and text[i] != "\n":
                out.append(" ")
                i += 1
            continue

        if ch == '"':
            in_string = True
            escape = False
            out.append(" ")
            i += 1
            continue

        out.append(ch)
        i += 1

    return "".join(out)


def _find_redundant_call_wrappers(text: str) -> list[Issue]:
    issues: list[Issue] = []
    stripped = _strip_strings_and_comments(text)
    pattern = re.compile(r"\(\(\s*([A-Za-z_][A-Za-z0-9_]*)\s*\(")

    for match in pattern.finditer(stripped):
        idx = match.start()

        # Skip quoted data like '((logConfig ...)) — this is a literal list,
        # not an executable call wrapper.
        j = idx - 1
        while j >= 0 and stripped[j].isspace():
            j -= 1
        if j >= 0 and stripped[j] in {"'", "`", ","}:
            continue

        func_name = match.group(1)
        line = stripped.count("\n", 0, idx) + 1
        last_newline = stripped.rfind("\n", 0, idx)
        column = idx + 1 if last_newline == -1 else idx - last_newline
        issues.append(
            Issue(
                "redundant_call_wrapper",
                line,
                column,
                f"疑似多包一层括号：(( {func_name}(...) ))，可能会把函数调用结果再次当函数调用",
            )
        )

    return issues


def analyze_text(text: str) -> list[Issue]:
    issues: list[Issue] = []
    stack: list[tuple[int, int]] = []
    in_string = False
    escape = False

    line = 1
    column = 0
    i = 0
    length = len(text)

    while i < length:
        ch = text[i]
        column += 1

        if ch == "\n":
            if in_string and not escape:
                pass
            line += 1
            column = 0
            escape = False
            i += 1
            continue

        if in_string:
            if escape:
                escape = False
            elif ch == "\\":
                escape = True
            elif ch == '"':
                in_string = False
            i += 1
            continue

        if ch == ";":
            while i < length and text[i] != "\n":
                i += 1
            continue

        if ch == '"':
            in_string = True
            escape = False
            i += 1
            continue

        if ch == "(":
            stack.append((line, column))
        elif ch == ")":
            if stack:
                stack.pop()
            else:
                issues.append(Issue("extra_close", line, column, "多余的右括号"))

        i += 1

    for open_line, open_col in stack:
        issues.append(Issue("unclosed_open", open_line, open_col, "左括号未闭合"))

    issues.extend(_find_redundant_call_wrappers(text))
    issues.sort(key=lambda issue: (issue.line, issue.column, issue.kind))
    return issues


_PROC_RE = re.compile(r"^\s*procedure\(\s*([A-Za-z_][A-Za-z0-9_]*)\b")


def _find_procedure_boundaries(text: str) -> list[tuple[int, str]]:
    """返回 [(行号, procedure_name), ...] 列表，行号从 1 开始。"""
    boundaries: list[tuple[int, str]] = []
    for line_num, raw_line in enumerate(text.split("\n"), start=1):
        m = _PROC_RE.match(raw_line)
        if m:
            boundaries.append((line_num, m.group(1)))
    return boundaries


def _parens_in_segment(text: str, line_offset: int = 0) -> list[Issue]:
    """对一段文本做独立的括号平衡检查（不累积跨 segment 的栈）。
    line_offset 用于将段内行号修正为文件绝对行号。
    """
    issues: list[Issue] = []
    stack: list[tuple[int, int]] = []
    in_string = False
    escape = False
    line = 1 + line_offset
    column = 0
    i = 0
    n = len(text)

    while i < n:
        ch = text[i]
        column += 1

        if ch == "\n":
            if in_string and not escape:
                pass
            line += 1
            column = 0
            escape = False
            i += 1
            continue

        if in_string:
            if escape:
                escape = False
            elif ch == "\\":
                escape = True
            elif ch == '"':
                in_string = False
            i += 1
            continue

        if ch == ";":
            while i < n and text[i] != "\n":
                i += 1
            continue

        if ch == '"':
            in_string = True
            escape = False
            i += 1
            continue

        if ch == "(":
            stack.append((line, column))
        elif ch == ")":
            if stack:
                stack.pop()
            else:
                issues.append(Issue("extra_close", line, column, "多余的右括号"))

        i += 1

    for open_line, open_col in stack:
        issues.append(Issue("unclosed_open", open_line, open_col, "左括号未闭合"))
    return issues


def analyze_by_procedure(text: str) -> list[ProcedureIssue]:
    boundaries = _find_procedure_boundaries(text)
    if not boundaries:
        return []

    lines = text.split("\n")
    result: list[ProcedureIssue] = []

    for i, (start, name) in enumerate(boundaries):
        end = boundaries[i + 1][0] - 1 if i + 1 < len(boundaries) else len(lines)
        segment = "\n".join(lines[start - 1 : end])
        segment_issues = _parens_in_segment(segment, line_offset=start - 1)
        if segment_issues:
            result.append(
                ProcedureIssue(name, start, end, segment_issues)
            )

    return result


def scan_file(path: Path) -> list[Issue]:
    text = path.read_text(encoding="utf-8", errors="replace")
    return analyze_text(text)


def iter_il_files(root: Path) -> list[Path]:
    if root.is_file():
        return [root] if root.suffix.lower() == ".il" else []
    return sorted(root.rglob("*.il"), key=lambda p: p.relative_to(root).as_posix())


def format_path(path: Path) -> str:
    try:
        return path.relative_to(BASE_DIR).as_posix()
    except ValueError:
        return path.as_posix()


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="递归检查 .il 文件中的括号不闭合问题")
    parser.add_argument(
        "path",
        nargs="*",
        help="要扫描的目录或单个 .il 文件；不传时默认扫描 GL_Tools/src 和 GL_Tools/tb",
    )
    parser.add_argument(
        "--by-procedure",
        action="store_true",
        help="以 procedure 为分割报告：哪行的 procedure 到哪行之间括号不闭合",
    )
    parser.add_argument(
        "--lines",
        type=str,
        default=None,
        metavar="START-END",
        help="只检查指定行范围（含两端），如 --lines 104-179",
    )
    return parser


def _run_lines(path: Path, start: int, end: int) -> list[Issue]:
    text = path.read_text(encoding="utf-8", errors="replace")
    all_lines = text.split("\n")
    if start < 1 or end > len(all_lines) or start > end:
        raise SystemExit(f"行范围非法: {start}-{end}（文件共 {len(all_lines)} 行）")
    segment = "\n".join(all_lines[start - 1 : end])
    return _parens_in_segment(segment, line_offset=start - 1)


def _run_default(files: list[Path]) -> int:
    total_issues = 0
    bad_files = 0
    for path in files:
        issues = scan_file(path)
        rel = format_path(path)
        if not issues:
            print(f"[OK] {rel}")
            continue
        bad_files += 1
        total_issues += len(issues)
        print(f"[FAIL] {rel}")
        for issue in issues:
            print(f"  line {issue.line}, col {issue.column}: {issue.message}")
    return (bad_files, total_issues)


def _run_by_procedure(files: list[Path]) -> tuple[int, int]:
    bad_files = 0
    total_issues = 0
    for path in files:
        text = path.read_text(encoding="utf-8", errors="replace")
        proc_issues = analyze_by_procedure(text)
        rel = format_path(path)
        if not proc_issues:
            print(f"[OK] {rel}")
            continue
        bad_files += 1
        n = sum(len(pi.issues) for pi in proc_issues)
        total_issues += n
        print(f"[FAIL] {rel}")
        for pi in proc_issues:
            print(
                f"  {pi.proc_name}  line {pi.start_line} → line {pi.end_line}"
                f"  ({len(pi.issues)} issue(s))"
            )
            for issue in pi.issues:
                print(f"    line {issue.line}, col {issue.column}: {issue.message}")
    return (bad_files, total_issues)


def main() -> int:
    parser = build_parser()
    args = parser.parse_args()
    roots = [Path(p).expanduser() for p in args.path] if args.path else DEFAULT_ROOTS

    for root in roots:
        if not root.exists():
            print(f"路径不存在: {root}", file=sys.stderr)
            return 2

    files = list(dict.fromkeys(path for root in roots for path in iter_il_files(root)))

    if args.lines:
        if not files:
            print("请指定要检查的 .il 文件", file=sys.stderr)
            return 2
        parts = args.lines.split("-")
        if len(parts) != 2:
            print("--lines 格式应为 START-END，如 104-179", file=sys.stderr)
            return 2
        start, end = int(parts[0]), int(parts[1])
        for path in files:
            rel = format_path(path)
            issues = _run_lines(path, start, end)
            if not issues:
                print(f"[OK] {rel} lines {start}-{end}")
            else:
                print(f"[FAIL] {rel} lines {start}-{end}")
                for iss in issues:
                    print(f"  line {iss.line}, col {iss.column}: {iss.message}")
                return 1
        return 0

    if not files:
        print("未找到 .il 文件")
        return 0

    if args.by_procedure:
        bad_files, total_issues = _run_by_procedure(files)
    else:
        bad_files, total_issues = _run_default(files)

    print()
    print("扫描范围:")
    for root in roots:
        print(f"  {format_path(root)}")
    print(f"扫描文件数: {len(files)}")
    print(f"有问题文件数: {bad_files}")
    print(f"问题总数: {total_issues}")
    return 1 if total_issues else 0


if __name__ == "__main__":
    raise SystemExit(main())
