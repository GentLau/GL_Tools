#!/usr/bin/env python3
"""
build.py — GL_Tools 唯一装配源（一键构建 + 部署到 WSL）

功能：
  1. 按 ORDER 装配核心源文件 → release/GL_Tools.il
  2. 末尾追加自动初始化块（预埋 loaderFilePath；GLT_init 零参按工作目录定位 GLT_config.dat）
  3. 复制到指定位置（可多个目标）

用法：
  python tools/wsl/build.py                         # 仅装配
  python tools/wsl/build.py --deploy wsl             # 装配 + 部署到 WSL 桌面
  python tools/wsl/build.py --deploy wsl,share       # 装配 + 部署到多个目标
  python tools/wsl/build.py --target /custom/path    # 装配 + 部署到自定义路径
"""

import os
import sys
import shutil
import glob

BASE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(BASE, "src")
RELEASE_DIR = os.path.join(BASE, "release")
RELEASE_FILE = os.path.join(RELEASE_DIR, "GL_Tools.il")

# ── 部署目标配置 ──────────────────────────────────────

DEPLOY_TARGETS = {
    "wsl": r"\\wsl$\AlmaLinux-8\home\Gent\Desktop\GL_Tools.il",
    "share": r"\\wsl$\AlmaLinux-8\share\jtliu\GL_Tools.il",
}

# ── 装配顺序 ──────────────────────────────────────────

ORDER = [
    ("frontend/f_globals.il", None),
    ("utils/u_string.il", None),
    ("utils/u_path.il", None),
    ("utils/u_list_assoc.il", None),
    ("backend/b_file_io.il", None),
    ("backend/b_log.il", None),
    ("backend/b_script.il", None),
    ("backend/b_persistence.il", None),
    ("backend/b_cmd.il", None),
    ("frontend/f_widget_wrappers.il", None),
    ("frontend/f_ext_interface.il", None),
    ("frontend/f_builtin_plugins.il", None),
    ("frontend/f_basic_config.il", None),
    ("frontend/f_skill_management.il", None),
    ("frontend/f_cmd_management.il", None),
    ("frontend/f_menu.il", None),
    ("frontend/f_lite_plugin.il", None),
    ("frontend/f_plugin_storage.il", None),
    ("frontend/f_window_lifecycle.il", None),
    ("frontend/f_bootstrap.il", None),
]

# ── 自动初始化块 ──────────────────────────────────────

INIT_BLOCK = """\n
;; ===================================================================
;; 预埋 loaderFilePath 到 bootstrap，configFilePath 由 GLT_init 补入
;; ===================================================================
GLTv_bootstrap = list(
  list('loaderFilePath simplifyFilename(get_filename(piport)))
)
"""

# ── 装配逻辑 ──────────────────────────────────────────

def assemble():
    parts = []
    for rel_path, _ in ORDER:
        path = os.path.join(SRC, rel_path)
        with open(path, "r", encoding="utf-8") as f:
            content = f.read().rstrip("\n")
        parts.append(f"\n;; ========== {rel_path} ==========\n")
        parts.append(content)
        parts.append("\n")

    builtin_paths = sorted(glob.glob(os.path.join(SRC, "builtin_plugins", "*.il")))
    for path in builtin_paths:
        rel_path = os.path.relpath(path, SRC).replace(os.sep, "/")
        with open(path, "r", encoding="utf-8") as f:
            content = f.read().rstrip("\n")
        parts.append(f"\n;; ========== {rel_path} ==========\n")
        parts.append(content)
        parts.append("\n")

    result = "".join(parts).lstrip("\n")
    result = result.replace("\r\n", "\n").replace("\r", "\n")
    result += INIT_BLOCK

    os.makedirs(RELEASE_DIR, exist_ok=True)
    with open(RELEASE_FILE, "w", encoding="utf-8", newline="\n") as f:
        f.write(result)

    lines = result.count("\n") + 1
    files = len(ORDER) + len(builtin_paths)
    print(f"[assemble] {len(ORDER)} core + {len(builtin_paths)} builtin files -> {RELEASE_FILE} ({lines} lines)")
    return RELEASE_FILE


def deploy(source, targets):
    for name in targets:
        name = name.strip()
        if name in DEPLOY_TARGETS:
            dest = DEPLOY_TARGETS[name]
        else:
            dest = name
        if not os.path.exists(os.path.dirname(dest)):
            print(f"[deploy] SKIP {name}: directory not found ({os.path.dirname(dest)})")
            continue
        shutil.copy2(source, dest)
        print(f"[deploy] {name} -> {dest}")


# ── 入口 ──────────────────────────────────────────────

if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser(description="GL_Tools 一键构建 + 部署")
    parser.add_argument("--deploy", default="",
                        help="部署目标: wsl, share, 或逗号分隔, 如 wsl,share")
    parser.add_argument("--target", default="",
                        help="自定义部署路径")
    args = parser.parse_args()

    src = assemble()

    targets = []
    if args.deploy:
        targets += args.deploy.split(",")
    if args.target:
        targets.append(args.target)

    if targets:
        deploy(src, targets)
