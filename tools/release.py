#!/usr/bin/env python3
"""
release.py — GL_Tools 一键发布脚本

用法:
    python tools/release.py V0.64Beta "变更摘要"
    python tools/release.py                 # 交互式输入

流程:
    1. 更新版本号（源码 + 测试）
    2. 装配 release/GL_Tools.il
    3. 提交 skill/GL_Tools/ 全目录到 GitHub
    4. 上传 release/GL_Tools.il 到 FTP (jtliu)
"""

import os
import re
import sys
import subprocess
from ftplib import FTP

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WS_ROOT = os.path.dirname(os.path.dirname(BASE))

GLOBALS_FILE = os.path.join(BASE, "src", "frontend", "f_globals.il")
TB_UTIL_FILE = os.path.join(BASE, "tb", "tb_util.il")
TB_FILE = os.path.join(BASE, "tb", "f_bootstrap_tb.il")
ASSEMBLE_SCRIPT = os.path.join(BASE, "tools", "ftp", "assemble.py")
RELEASE_FILE = os.path.join(BASE, "release", "GL_Tools.il")

# FTP 配置 (jtliu)
FTP_HOST = "192.168.1.20"
FTP_PORT = 21
FTP_USER = "upload"
FTP_PASS = "upload"
FTP_DIR = "upload"


def get_version():
    """从命令行参数或交互式输入获取版本号"""
    if len(sys.argv) >= 2:
        return sys.argv[1]
    v = input("版本号 (如 V0.64Beta): ").strip()
    if not v:
        print("[ERROR] 版本号不能为空")
        sys.exit(1)
    return v


def get_message():
    """从命令行参数或交互式输入获取变更摘要"""
    if len(sys.argv) >= 3:
        return sys.argv[2]
    m = input("变更摘要: ").strip()
    return m if m else "release"


def read_file(path):
    with open(path, "r", encoding="utf-8") as f:
        return f.read()


def write_file(path, content):
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(content)


def update_version(new_ver):
    """更新源码和测试中的版本号"""
    # 1. f_globals.il: GLTv_version = "OLD" -> GLTv_version = "NEW"
    content = read_file(GLOBALS_FILE)
    pattern = r'GLTv_version\s*=\s*"(V[^"]*)"'
    m = re.search(pattern, content)
    if not m:
        print(f"[ERROR] cannot find version string in {GLOBALS_FILE}")
        sys.exit(1)
    old = m.group(1)
    print(f"  old version: {old}")
    old_str = f'GLTv_version = "{old}"'
    new_str = f'GLTv_version = "{new_ver}"'
    content = content.replace(old_str, new_str)
    write_file(GLOBALS_FILE, content)
    print(f"  updated src/frontend/f_globals.il")

    # 2. tb_util.il: GLT_tb_version = "OLD" -> GLT_tb_version = "NEW"
    content = read_file(TB_UTIL_FILE)
    old_str2 = f'GLT_tb_version = "{old}"'
    new_str2 = f'GLT_tb_version = "{new_ver}"'
    content = content.replace(old_str2, new_str2)
    write_file(TB_UTIL_FILE, content)
    print(f"  updated tb/tb_util.il")

    # 3. f_bootstrap_tb.il: 更新版本号字符串
    content = read_file(TB_FILE)
    content = content.replace(f'"{old}"', f'"{new_ver}"')
    content = content.replace(old, new_ver)
    write_file(TB_FILE, content)
    print(f"  updated tb/f_bootstrap_tb.il")


def assemble():
    """装配 release/GL_Tools.il"""
    result = subprocess.run(
        ["python", ASSEMBLE_SCRIPT],
        cwd=BASE,
        capture_output=True,
        text=True,
    )
    print(result.stdout.rstrip())
    if result.returncode != 0:
        print(f"[ERROR] assemble failed:\n{result.stderr}")
        sys.exit(1)
    print("  assemble done")


def git_commit_push(version, message):
    """git add + commit + push"""
    commit_msg = f"@ {version}: {message}"

    # git add
    rel_path = os.path.relpath(BASE, WS_ROOT).replace("\\", "/")
    subprocess.run(["git", "add", rel_path + "/"], cwd=WS_ROOT, check=True)
    print(f"  git add {rel_path}/")

    # git commit
    subprocess.run(["git", "commit", "-m", commit_msg], cwd=WS_ROOT, check=True)
    print(f"  committed: {commit_msg}")

    # git push
    subprocess.run(["git", "push"], cwd=WS_ROOT, check=True)
    print("  pushed to GitHub")


def ftp_upload():
    """上传 release/GL_Tools.il 到 FTP"""
    if not os.path.exists(RELEASE_FILE):
        print(f"[WARN] release file not found: {RELEASE_FILE}")
        return

    filename = os.path.basename(RELEASE_FILE)
    try:
        ftp = FTP()
        ftp.connect(FTP_HOST, FTP_PORT, timeout=15)
        ftp.login(FTP_USER, FTP_PASS)

        # 确保目标目录存在
        parts = FTP_DIR.strip("/").split("/")
        for p in parts:
            if p not in ftp.nlst():
                try:
                    ftp.mkd(p)
                except Exception:
                    pass
            ftp.cwd(p)

        # 上传
        with open(RELEASE_FILE, "rb") as f:
            ftp.storbinary(f"STOR {filename}", f)

        ftp.quit()
        size_kb = os.path.getsize(RELEASE_FILE) / 1024
        print(f"  uploaded {filename} ({size_kb:.0f} KB) -> {FTP_HOST}:{FTP_DIR}/{filename}")
    except Exception as e:
        print(f"[WARN] FTP upload failed: {e}")


def main():
    version = get_version()
    message = get_message()

    # 预检
    changed = subprocess.run(
        ["git", "status", "--porcelain"],
        cwd=WS_ROOT,
        capture_output=True,
        text=True,
    )
    if changed.returncode != 0:
        print("[ERROR] not a git repository or git not available")
        sys.exit(1)
    count = len([l for l in changed.stdout.splitlines() if l.strip()])
    if count > 0:
        print(f"[INFO] {count} file(s) with uncommitted changes will be included")

    # 1. 更新版本号
    print(f"\n[1/4] updating version to {version} ...")
    update_version(version)

    # 2. 装配
    print(f"\n[2/4] assembling release/GL_Tools.il ...")
    assemble()

    # 3. 提交同步
    print(f"\n[3/4] committing and pushing ...")
    git_commit_push(version, message)

    # 4. FTP 上传
    print(f"\n[4/4] uploading to FTP ...")
    ftp_upload()

    print(f"\n===== Release {version} done =====")


if __name__ == "__main__":
    main()
