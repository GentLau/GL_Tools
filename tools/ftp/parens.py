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
    return parser


def main() -> int:
    parser = build_parser()
    args = parser.parse_args()
    roots = [Path(p).expanduser() for p in args.path] if args.path else DEFAULT_ROOTS

    for root in roots:
        if not root.exists():
            print(f"路径不存在: {root}", file=sys.stderr)
            return 2

    files = list(dict.fromkeys(path for root in roots for path in iter_il_files(root)))
    if not files:
        print("未找到 .il 文件")
        return 0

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
