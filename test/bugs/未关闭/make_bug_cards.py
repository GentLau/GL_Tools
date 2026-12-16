# 决策记录：
# - 本脚本只负责从 JSON 生成 Markdown 卡片。
# - 不维护 README 索引、已关闭归档或内嵌历史数据。
# - 卡片允许手改；状态变化直接改卡片。

"""Generate GL_Tools bug-card Markdown files from a JSON document.

Input may be a single card object, an array of cards, or ``{"cards": [...]}``.
Required fields are ``id``, ``title``, and ``assignee``.  ``assignee`` is the
current responsible team member and must be one of ``TEAM_MEMBERS``.  If
``id`` is omitted, the script assigns the next P-### number automatically.
All other fields are optional::

    python test/bugs/未关闭/make_bug_cards.py cards.json
    python test/bugs/未关闭/make_bug_cards.py cards.json --out-dir test/bugs/已关闭
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys
from pathlib import Path
from typing import Any

DEFAULT_OUT_DIR = Path(__file__).resolve().parent
BUG_ROOTS = [
    Path(__file__).resolve().parents[1],  # test/bugs
]

# 团队成员（对应 report/GL_Tools开发团队Agent人员名单.md）
TEAM_MEMBERS = (
    "运维",
    "spec设计",
    "主设计",
    "主测试",
    "技术支持",
    "spec评审",
    "销卡侧",
)
TEAM_MEMBER_ALIASES = {
    "spec": "spec设计",
}
TEAM_MEMBER_LOOKUP = {
    name.casefold().replace(" ", ""): name for name in TEAM_MEMBERS
}
TEAM_MEMBER_LOOKUP.update(
    {
        alias.casefold().replace(" ", ""): canonical
        for alias, canonical in TEAM_MEMBER_ALIASES.items()
    }
)

CARD_BODY = """# {id} · {title}

| 字段 | 值 |
|---|---|
| 级别 | {level} |
| 归属 | {owner} |
| 当前责任人 | {assignee} |
| 状态 | {status} |
| 位置 | {where} |
| 首报 | {reported} |
| 最近更新 | {updated} |

## 现象

{symptom}

## 复现步骤

{repro}

## 证据

{evidence}

## 根因与修复方向

{next}

## 验收清单

{accept}
{extra}
"""

FOOTER = """
---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md]({readme})）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
"""


def _one_line(value: Any) -> str:
    return " ".join(str(value or "").split())


def _normalize_bug_id(value: Any) -> str:
    text = _one_line(value)
    match = re.fullmatch(r"P-?(\d+)", text, re.IGNORECASE)
    if not match:
        return text
    digits = match.group(1)
    return f"P-{int(digits):0{max(3, len(digits))}d}"


def _cell(value: Any) -> str:
    return _one_line(value).replace("|", "\\|") or "-"


def _section(value: Any) -> str:
    text = str(value or "").strip()
    return text or "待补充。"


def _assignee(value: Any, bug_id: str) -> str:
    text = _one_line(value)
    if not text:
        raise ValueError(
            f"card {bug_id!r}: assignee is required; "
            f"allowed team members: {'、'.join(TEAM_MEMBERS)}"
        )
    canonical = TEAM_MEMBER_LOOKUP.get(text.casefold().replace(" ", ""))
    if canonical is None:
        raise ValueError(
            f"card {bug_id!r}: assignee {text!r} is not a team member; "
            f"allowed team members: {'、'.join(TEAM_MEMBERS)}"
        )
    return canonical


def _filename(card: dict[str, Any]) -> str:
    bug_id = _normalize_bug_id(card.get("id"))
    safe_id = re.sub(r"[^A-Za-z0-9._-]+", "-", bug_id).strip("-")
    if not safe_id:
        raise ValueError("card id must contain at least one filename-safe character")
    slug_source = _one_line(card.get("slug") or card.get("title"))
    slug = re.sub(r"[^a-z0-9]+", "-", slug_source.lower()).strip("-")
    return f"{safe_id}-{slug}.md" if slug else f"{safe_id}.md"


def render_card(
    card: dict[str, Any],
    *,
    out_dir: Path | None = None,
) -> str:
    if not _one_line(card.get("id")):
        raise ValueError("card.id is required")
    if not _one_line(card.get("title")):
        raise ValueError(f"card {card.get('id')!r}: title is required")

    bug_id = _normalize_bug_id(card["id"])
    assignee = _assignee(card.get("assignee"), bug_id)
    extra = str(card.get("extra") or "").strip()
    title = re.sub(r"^[·:：\s]+", "", _one_line(card["title"]))
    body = CARD_BODY.format(
        id=bug_id,
        title=title,
        level=_cell(card.get("level")),
        owner=_cell(card.get("owner")),
        assignee=assignee,
        status=_cell(card.get("status")),
        where=_cell(card.get("where")),
        reported=_cell(card.get("reported")),
        updated=_cell(card.get("updated")),
        symptom=_section(card.get("symptom")),
        repro=_section(card.get("repro")),
        evidence=_section(card.get("evidence")),
        next=_section(card.get("next")),
        accept=_section(card.get("accept")),
        extra=f"\n{extra}\n" if extra else "",
    )
    target_dir = (out_dir or DEFAULT_OUT_DIR).resolve()
    bugs_root = Path(__file__).resolve().parents[1]
    readme = os.path.relpath(
        bugs_root / "README.md",
        target_dir,
    ).replace(os.sep, "/")
    return body.rstrip() + "\n" + FOOTER.format(readme=readme)


def _existing_ids() -> dict[str, Path]:
    """扫描 bugs 树，返回 {P-xxx: 路径}；同一 id 多文件时取第一个。"""
    found: dict[str, Path] = {}
    for root in BUG_ROOTS:
        if not root.is_dir():
            continue
        for path in root.rglob("P*.md"):
            match = re.match(r"P-?(\d+)", path.name, re.IGNORECASE)
            if match:
                found.setdefault(_normalize_bug_id(f"P-{match.group(1)}"), path)
    return found


def _load_cards(path: Path) -> list[dict[str, Any]]:
    data = json.loads(path.read_text(encoding="utf-8"))
    if isinstance(data, dict) and "cards" in data:
        data = data["cards"]
    if isinstance(data, dict):
        data = [data]
    if not isinstance(data, list):
        raise ValueError("input must be a card object, an array, or {'cards': [...]}")
    cards: list[dict[str, Any]] = []
    for index, item in enumerate(data, start=1):
        if not isinstance(item, dict):
            raise ValueError(f"card #{index} must be a JSON object")
        cards.append(item)
    if not cards:
        raise ValueError("input contains no cards")
    return cards


def _max_bug_number() -> int:
    """扫描 bugs 树中全部 P-<n> / P<n> 卡文件名，返回最大序号。"""
    max_n = 0
    for root in BUG_ROOTS:
        if not root.is_dir():
            continue
        for path in root.rglob("P*.md"):
            match = re.match(r"P-?(\d+)", path.name, re.IGNORECASE)
            if match:
                max_n = max(max_n, int(match.group(1)))
    return max_n


def _existing_titles() -> dict[str, str]:
    """扫描 bugs 树现有卡的第一行标题，返回 {title: id}（title 首见即占）。"""
    titles: dict[str, str] = {}
    for root in BUG_ROOTS:
        if not root.is_dir():
            continue
        for path in root.rglob("P*.md"):
            try:
                first = path.read_text(encoding="utf-8", errors="ignore").splitlines()[0]
            except OSError:
                continue
            match = re.match(r"# (P-?\d+) · (.+)", first, re.IGNORECASE)
            if match:
                titles.setdefault(
                    match.group(2).strip(),
                    _normalize_bug_id(match.group(1)),
                )
    return titles


def _assign_ids(cards: list[dict[str, Any]]) -> list[dict[str, Any]]:
    """缺 id 的卡按现有最大序号 +1 自动编号，保证不撞号。"""
    next_n = _max_bug_number() + 1
    assigned: list[dict[str, Any]] = []
    for card in cards:
        if not _one_line(card.get("id")):
            card = dict(card)
            card["id"] = f"P-{next_n:03d}"
            next_n += 1
        assigned.append(card)
    return assigned


def _drop_duplicates(cards: list[dict[str, Any]]) -> list[dict[str, Any]]:
    """缺 id 的卡若标题与现有卡相同，视为重复：提示已有卡号并跳过，不分配新号。"""
    titles = _existing_titles()
    kept: list[dict[str, Any]] = []
    for card in cards:
        if _one_line(card.get("id")):
            kept.append(card)
            continue
        title = _one_line(card.get("title"))
        if title in titles:
            print(f"[dup] 「{title}」已存在 {titles[title]}，跳过")
            continue
        kept.append(card)
    return kept


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="JSON card document")
    parser.add_argument(
        "--out-dir",
        type=Path,
        default=DEFAULT_OUT_DIR,
        help="target directory (default: this script's directory)",
    )
    parser.add_argument(
        "--force",
        action="store_true",
        help="允许覆盖已存在的同号卡片（默认拒绝，避免静默改写他人卡片）",
    )
    args = parser.parse_args(argv)

    try:
        cards = _drop_duplicates(_load_cards(args.input))
        cards = _assign_ids(cards)
        out_dir = args.out_dir.resolve()
        out_dir.mkdir(parents=True, exist_ok=True)
        existing = _existing_ids()
        for card in cards:
            bug_id = _normalize_bug_id(card["id"])
            other = existing.get(bug_id)
            if other is not None and other.resolve() != (out_dir / _filename(card)).resolve():
                raise ValueError(
                    f"card id {bug_id} 已被 {other} 占用：请换号（脚本不会自动改号）")
            target = out_dir / _filename(card)
            content = render_card(card, out_dir=out_dir)
            if target.exists() and not args.force:
                if target.read_text(encoding="utf-8") != content:
                    raise ValueError(
                        f"{target} 已存在且内容不同：确认要覆盖请加 --force")
                print(f"{target} (unchanged)")
                continue
            with target.open("w", encoding="utf-8", newline="\n") as handle:
                handle.write(content)
            print(target)
    except (OSError, ValueError, json.JSONDecodeError) as exc:
        print(f"make_bug_cards: {exc}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
