#!/usr/bin/env python3
"""GL_Tools Spec 基线治理检查（spec/README.md 所述的 Spec CI）。

仅依赖标准库，供 CI 与本地使用：

    python tools/check_spec.py
    python tools/check_spec.py --update
    python tools/check_spec.py --bump

检查项
------
1. Normative 内容哈希 — 对 NORMATIVE 列表中的文件按相对路径排序、LF 归一化后
   聚合 SHA-256，并与 spec/README.md 中声明的哈希比对。
2. 文档头 — 每份 Normative 文档必须声明 `> 版本：`（vN 或 Draft vN 开头）
   与 `> 日期：YYYY-MM-DD`。
3. 链接 — `spec/README.md` 与 Normative 文档内所有相对 Markdown 链接必须可解析。
4. JSON 块 — ```json 围栏块必须可解析。
5. 编号标题 — 单份文档内编号标题不得重复。

退出码非零表示有检查失败；`--quiet` 只输出失败。
"""

from __future__ import annotations

import argparse
from datetime import date
import hashlib
import json
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
SPEC = REPO / "spec"
README = SPEC / "README.md"

NORMATIVE = [
    "design-concepts/1-整体架构与分层契约.md",
    "design-concepts/2-前端UI与交互契约.md",
    "design-concepts/3-后端接口与持久化格式.md",
    "design-concepts/4-公开API与插件扩展规范.md",
]

HASH_RE = re.compile(r"(Normative 内容哈希\*\*：`)([0-9a-f]{64})(`)")
RELEASE_RE = re.compile(r"(Release ID\*\*：`SPEC-)(\d{4}-\d{2}-\d{2})(-r)(\d+)(`)")
DATE_RE = re.compile(r"(日期\*\*：)(\d{4}-\d{2}-\d{2})")


def norm_hash() -> tuple[str, list[str]]:
    """Aggregate SHA-256 over working-tree Normative files normalized to LF."""
    lines = []
    for rel in sorted(NORMATIVE):
        data = (SPEC / rel).read_bytes().replace(b"\r\n", b"\n")
        lines.append(f"{rel} {hashlib.sha256(data).hexdigest()}")
    return hashlib.sha256("\n".join(lines).encode("utf-8")).hexdigest(), lines


def baseline_files() -> list[Path]:
    return [README] + [SPEC / rel for rel in NORMATIVE]


def update_readme(*, bump: bool = False) -> tuple[str, str | None]:
    """Rewrite Normative hash (and optionally bump Release ID/date) in spec/README.md."""
    raw = README.read_bytes()
    eol = "\r\n" if b"\r\n" in raw else "\n"
    text = raw.decode("utf-8").replace("\r\n", "\n")

    actual, _ = norm_hash()
    new_text, hash_count = HASH_RE.subn(rf"\g<1>{actual}\g<3>", text)
    if hash_count != 1:
        raise RuntimeError("README: Normative 内容哈希 marker not found (expected 1 match)")

    new_release: str | None = None
    if bump:
        today = date.today().isoformat()
        m = RELEASE_RE.search(new_text)
        if not m:
            raise RuntimeError("README: Release ID marker not found")
        next_rev = int(m.group(4)) + 1
        new_release = f"SPEC-{today}-r{next_rev}"
        new_text = RELEASE_RE.sub(rf"\g<1>{today}\g<3>{next_rev}\g<5>", new_text, count=1)
        new_text = DATE_RE.sub(rf"\g<1>{today}", new_text, count=1)

    if new_text != text:
        README.write_bytes(new_text.replace("\n", eol).encode("utf-8"))
    return actual, new_release


def check_hash(failures: list[str]) -> None:
    documented = HASH_RE.search(README.read_text(encoding="utf-8"))
    if not documented:
        failures.append("README: Normative 内容哈希 not found")
        return
    actual, _ = norm_hash()
    if documented.group(2) != actual:
        failures.append(
            f"hash mismatch: README={documented.group(2)} actual={actual} "
            "(run `python tools/check_spec.py --update`)"
        )
    else:
        print(f"[ok] normative hash {actual[:16]}…")


def check_headers(failures: list[str]) -> None:
    checked = 0
    for rel in NORMATIVE:
        path = SPEC / rel
        if not path.is_file():
            failures.append(f"{rel}: missing normative file")
            continue
        text = path.read_text(encoding="utf-8")
        vm = re.search(r"^> 版本：(.+)$", text, re.M)
        if not vm or not re.match(r"^(?:Draft\s+)?v\d+\b", vm.group(1).strip()):
            failures.append(f"{rel}: missing or invalid '> 版本：' header")
            continue
        dm = re.search(r"^> 日期：\d{4}-\d{2}-\d{2}$", text, re.M)
        if not dm:
            failures.append(f"{rel}: missing or invalid '> 日期：YYYY-MM-DD' header")
            continue
        checked += 1
    if checked == len(NORMATIVE):
        print(f"[ok] {checked} normative doc headers valid")


def check_links(failures: list[str]) -> None:
    total = 0
    for md in baseline_files():
        text = md.read_text(encoding="utf-8")
        for m in re.finditer(r"\[[^\]]*\]\(([^)]+)\)", text):
            target = m.group(1).strip()
            if target.startswith(("http://", "https://", "#", "mailto:")):
                continue
            target = target.split("#")[0]
            if not target:
                continue
            total += 1
            if not (md.parent / target).resolve().exists():
                failures.append(f"{md.relative_to(SPEC)}: broken link -> {target}")
    print(f"[ok] {total} relative links checked")


def check_json_blocks(failures: list[str]) -> None:
    blocks = 0
    for md in baseline_files():
        text = md.read_text(encoding="utf-8")
        for m in re.finditer(r"```json\n(.*?)```", text, re.S):
            blocks += 1
            try:
                json.loads(m.group(1))
            except Exception as exc:  # noqa: BLE001
                failures.append(f"{md.relative_to(SPEC)}: invalid json block: {exc}")
    print(f"[ok] {blocks} json blocks parsed")


def check_headings(failures: list[str]) -> None:
    for md in baseline_files():
        text = md.read_text(encoding="utf-8")
        heads = re.findall(r"^#{2,4}\s+(\d+(?:\.\d+)*)[.、\s]", text, re.M)
        dupes = sorted({h for h in heads if heads.count(h) > 1})
        if dupes:
            failures.append(f"{md.relative_to(SPEC)}: duplicate numbered headings {dupes}")
    print("[ok] numbered headings unique per document")


def check_section_refs(failures: list[str]) -> None:
    files = baseline_files()
    headings: dict[Path, set[str]] = {}
    for path in files:
        text = path.read_text(encoding="utf-8")
        headings[path.resolve()] = set(re.findall(r"^#{2,4}\s+(\d+(?:\.\d+)*)\b", text, re.M))
    checked = 0
    link_re = re.compile(r"\[([^\]]*§[^\]]*)\]\(([^)]+)\)")
    for path in files:
        text = path.read_text(encoding="utf-8")
        for i, line in enumerate(text.splitlines(), 1):
            for m in link_re.finditer(line):
                label, target = m.group(1), m.group(2).split("#")[0]
                if target.startswith(("http://", "https://")):
                    continue
                tgt = (path.parent / target).resolve()
                if tgt not in headings:
                    continue
                for sec in re.findall(r"§(\d+(?:\.\d+)*)", label):
                    checked += 1
                    if sec not in headings[tgt]:
                        failures.append(
                            f"{path.relative_to(SPEC)}:{i}: broken section ref §{sec} in [{label}]({target})"
                        )
    print(f"[ok] {checked} cross-doc section refs checked")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--quiet", action="store_true")
    ap.add_argument(
        "--update",
        action="store_true",
        help="recompute and write Normative hash into spec/README.md",
    )
    ap.add_argument(
        "--bump",
        action="store_true",
        help="increment Release ID (rN -> rN+1), update date, and refresh hash",
    )
    args = ap.parse_args()

    if args.update or args.bump:
        actual, new_release = update_readme(bump=args.bump)
        if not args.quiet:
            if new_release:
                print(f"[update] Release ID -> {new_release}")
            print(f"[update] normative hash -> {actual[:16]}…")

    failures: list[str] = []
    check_hash(failures)
    check_headers(failures)
    check_links(failures)
    check_json_blocks(failures)
    check_headings(failures)
    check_section_refs(failures)

    if failures:
        print("\nFAILURES:")
        for f in failures:
            print("  -", f)
        return 1
    if not args.quiet:
        print("\nSpec checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
