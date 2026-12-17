#!/usr/bin/env python3
"""
lint.py — SKILL 文件非法字符与静态规则检查工具

检测项：
  1. UTF-8 BOM (EF BB BF)
  2. CRLF 换行符 (\r\n)
  3. 非 ASCII 字符（中文、全角符号、弯引号等）
  4. 行尾空白
  5. Tab 缩进
  6. procedure 内 return() 未被 prog() 包裹（忽略注释与字符串）

用法：
  python tools/ftp/lint.py <路径>         — 检查单个文件或目录（递归扫描 .il/.ils）
  python tools/ftp/lint.py --fix <路径>   — 检查并自动修复 BOM、CRLF、行尾空白
"""

import os
import sys
import re
import argparse

# ── 检测函数 ────────────────────────────────────────────

def check_bom(data: bytes) -> list[str]:
    if data[:3] == b'\xef\xbb\xbf':
        return ["BOM: UTF-8 BOM (EF BB BF) detected at byte 0"]
    if data[:2] == b'\xff\xfe' or data[:2] == b'\xfe\xff':
        return ["BOM: UTF-16 BOM detected at byte 0"]
    return []


def check_crlf(data: bytes) -> list[str]:
    issues = []
    lines = data.split(b'\n')
    for i, line in enumerate(lines, 1):
        if line.endswith(b'\r'):
            issues.append(f"CRLF: line {i} ends with \\r (CRLF line ending)")
    return issues


def check_non_ascii(data: bytes) -> list[str]:
    issues = []
    try:
        text = data.decode('utf-8')
    except UnicodeDecodeError:
        return ["ENCODING: file is not valid UTF-8"]
    for i, line in enumerate(text.split('\n'), 1):
        for j, ch in enumerate(line):
            if ord(ch) > 127 and ch not in '‘’“”–—… ':
                # Flag all non-ASCII except common typographic chars (which are also bad for SKILL)
                pass
            if ord(ch) > 127:
                issues.append(
                    f"Non-ASCII: line {i} col {j + 1} — U+{ord(ch):04X} '{ch}'")
    return issues


def check_trailing_ws(data: bytes) -> list[str]:
    issues = []
    try:
        text = data.decode('utf-8')
    except UnicodeDecodeError:
        return []
    for i, line in enumerate(text.split('\n'), 1):
        if line != line.rstrip(' \t'):
            issues.append(f"Trailing WS: line {i} has trailing whitespace")
    return issues


def check_tabs(data: bytes) -> list[str]:
    issues = []
    try:
        text = data.decode('utf-8')
    except UnicodeDecodeError:
        return []
    for i, line in enumerate(text.split('\n'), 1):
        if line.startswith('\t'):
            issues.append(f"Tab: line {i} uses tab indentation")
    return issues


def _skill_tokens(text: str):
    """Tokenize enough SKILL to ignore comments/strings and track parens."""
    tokens = []
    i = 0
    line = 1
    n = len(text)
    while i < n:
        ch = text[i]
        if ch == '\n':
            line += 1
            i += 1
            continue
        if ch.isspace():
            i += 1
            continue
        if ch == ';':
            j = text.find('\n', i)
            if j < 0:
                break
            i = j
            continue
        if ch == '"':
            i += 1
            while i < n:
                c = text[i]
                if c == '\\':
                    if i + 1 < n and text[i + 1] == '\n':
                        line += 1
                    i += 2
                    continue
                if c == '"':
                    i += 1
                    break
                if c == '\n':
                    line += 1
                i += 1
            continue
        if ch in '()':
            tokens.append((ch, ch, line))
            i += 1
            continue
        start = i
        while i < n and not text[i].isspace() and text[i] not in '();"':
            i += 1
        tokens.append(('atom', text[start:i], line))
    return tokens


def check_return_without_prog(data: bytes) -> list[str]:
    """Flag return() inside a procedure but outside any enclosing prog()."""
    try:
        text = data.decode('utf-8')
    except UnicodeDecodeError:
        return []
    tokens = _skill_tokens(text)
    issues = []
    stack = []
    pending_proc = False
    pending_prog = False
    i = 0
    while i < len(tokens):
        kind, value, line = tokens[i]
        if kind == '(':
            stack.append({'proc': pending_proc, 'prog': pending_prog})
            pending_proc = False
            pending_prog = False
        elif kind == ')':
            if stack:
                stack.pop()
            pending_proc = False
            pending_prog = False
        else:
            nxt = tokens[i + 1] if i + 1 < len(tokens) else None
            if value == 'procedure' and nxt and nxt[0] == '(':
                pending_proc = True
            elif value == 'prog' and nxt and nxt[0] == '(':
                pending_prog = True
            elif value == 'return' and nxt and nxt[0] == '(':
                in_proc = any(frame['proc'] for frame in stack)
                in_prog = any(frame['prog'] for frame in stack)
                if in_proc and not in_prog:
                    issues.append(
                        f"Return without prog: line {line}: return() must be inside prog()"
                    )
        i += 1
    return issues


# ── 修复函数 ────────────────────────────────────────────

def fix_file(path: str) -> list[str]:
    with open(path, 'rb') as f:
        data = f.read()

    fixed = []
    original = data

    # 1. Strip BOM
    if data[:3] == b'\xef\xbb\xbf':
        data = data[3:]
        fixed.append("stripped BOM")
    elif data[:2] in (b'\xff\xfe', b'\xfe\xff'):
        data = data[2:]
        fixed.append("stripped UTF-16 BOM")

    # 2. CRLF → LF
    if b'\r\n' in data:
        data = data.replace(b'\r\n', b'\n')
        fixed.append("CRLF → LF")
    if b'\r' in data:
        data = data.replace(b'\r', b'\n')
        if "CRLF → LF" not in fixed:
            fixed.append("CR → LF")

    # 3. Trim trailing whitespace
    try:
        text = data.decode('utf-8')
        lines = text.split('\n')
        new_lines = [l.rstrip(' \t') for l in lines]
        new_text = '\n'.join(new_lines)
        data = new_text.encode('utf-8')
        if text != new_text:
            fixed.append("trimmed trailing whitespace")
    except UnicodeDecodeError:
        pass

    if fixed:
        with open(path, 'wb') as f:
            f.write(data)

    return fixed


# ── 扫描逻辑 ────────────────────────────────────────────

def scan_file(path: str, checks: list) -> dict:
    with open(path, 'rb') as f:
        data = f.read()

    results = {}
    for name, fn in checks:
        issues = fn(data)
        if issues:
            results[name] = issues
    return results


def collect_files(target: str) -> list[str]:
    if os.path.isfile(target):
        if target.endswith(('.il', '.ils')):
            return [target]
        return []
    files = []
    for root, _, filenames in os.walk(target):
        for f in filenames:
            if f.endswith(('.il', '.ils')):
                files.append(os.path.join(root, f))
    return sorted(files)


# ── 入口 ──────────────────────────────────────────────────

def main():
    parser = argparse.ArgumentParser(description="SKILL .il/.ils 文件非法字符检查工具")
    parser.add_argument('path', help='文件或目录路径')
    parser.add_argument('--fix', action='store_true', help='自动修复 BOM、CRLF、行尾空白')
    parser.add_argument('--all', action='store_true', help='显示全部文件（含无问题的）')
    args = parser.parse_args()

    target = os.path.abspath(args.path)
    if not os.path.exists(target):
        print(f"Error: path not found: {target}")
        sys.exit(1)

    # Allow cross-mount paths (e.g., \\wsl$\)
    cwd = os.getcwd()
    try:
        os.path.relpath(target, cwd)
    except ValueError:
        cwd = os.path.dirname(target)

    files = collect_files(target)
    if not files:
        print("No .il or .ils files found.")
        return

    checks = [
        ("BOM", check_bom),
        ("CRLF", check_crlf),
        ("Return without prog", check_return_without_prog),
    ]
    if args.all:
        checks += [
            ("Non-ASCII", check_non_ascii),
            ("Trailing WS", check_trailing_ws),
            ("Tab", check_tabs),
        ]

    total_issues = 0
    clean = 0

    for path in files:
        if args.fix:
            fixed = fix_file(path)
            if fixed:
                rel = os.path.basename(path) if path.startswith('\\\\') else os.path.relpath(path, cwd)
                print(f"[FIXED] {rel}: {', '.join(fixed)}")
            continue

        results = scan_file(path, checks)
        issue_count = sum(len(v) for v in results.values())
        total_issues += issue_count
        rel = os.path.basename(path) if path.startswith('\\\\') else os.path.relpath(path, cwd)

        if issue_count == 0:
            clean += 1
            if args.all:
                print(f"[OK]    {rel}")
        else:
            print(f"[ISSUES] {rel} ({issue_count})")
            for category, items in results.items():
                for item in items:
                    print(f"         {item}")

    if args.fix:
        print(f"\nScanned {len(files)} files, fixes applied.")
    else:
        print(f"\nScanned {len(files)} files: {clean} clean, {len(files) - clean} with issues ({total_issues} total).")
        if total_issues > 0:
            print("Run with --fix to auto-fix BOM, CRLF, and trailing whitespace.")
            sys.exit(1)


if __name__ == '__main__':
    main()
