#!/usr/bin/env python3
"""
assemble.py — 将 GL_Tools 项目源文件按依赖顺序装配为单文件 release/GL_Tools.il

用法：python tools/ftp/assemble.py
输出：release/GL_Tools.il
注意：仅装配不含初始化块，完整构建用 tools/wsl/build.py
"""

import os, re

BASE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
RELEASE = os.path.join(BASE, "release", "GL_Tools.il")

# 装配顺序（按依赖层级）
ORDER = [
    # 阶段 0：全局变量（无依赖）
    ("frontend/f_globals.il",       None),
    # 阶段 1：小接口层（无依赖或仅依赖 u_string）
    ("utils/u_string.il",                        None),
    ("utils/u_path.il",                          None),
    ("utils/u_list_assoc.il",                    None),
    ("utils/u_validation.il",                    None),
    ("utils/u_cmd_support.il",                   None),
    ("utils/u_persistence_codec.il",             None),
    # 阶段 2：后端业务模块（依赖小接口层）
    ("backend/b_file_io.il",                     None),
    ("backend/b_log.il",                         None),
    ("backend/b_script.il",                      None),
    ("backend/b_persistence.il",                 None),
    ("backend/b_cmd.il",                         None),
    # 阶段 3：前端（依赖后端 + 小接口层）
    ("frontend/f_widget_wrappers.il", None),
    ("frontend/f_basic_config.il",    None),
    ("frontend/f_skill_management.il", None),
    ("frontend/f_cmd_management.il",  None),
    ("frontend/f_menu.il",            None),
    ("frontend/f_ext_interface.il",   None),
    ("frontend/f_window_lifecycle.il", None),
    ("frontend/f_bootstrap.il",       None),
]

def read_src(rel_path):
    path = os.path.join(BASE, "src", rel_path)
    with open(path, "r", encoding="utf-8") as f:
        return f.read()


def assemble():
    parts = []

    for rel_path, _ in ORDER:
        content = read_src(rel_path)
        # 去掉文件末尾空白行，但保留内容
        content = content.rstrip("\n")

        label = rel_path
        parts.append(f"\n;; ========== {label} ==========\n")
        parts.append(content)
        parts.append("\n")

    # 尾部预埋：loaderFilePath 指向装配体自身
    result = "".join(parts).lstrip("\n")
    result += "\n\n;; ========== bootstrap pre-embed ==========\n"
    result += "GLTv_bootstrap = list(list('loaderFilePath \"/share/jtliu/GLT_env/release/GL_Tools.il\"))\n"
    # 统一换行为 LF
    result = result.replace("\r\n", "\n").replace("\r", "\n")

    os.makedirs(os.path.dirname(RELEASE), exist_ok=True)
    with open(RELEASE, "w", encoding="utf-8", newline="\n") as f:
        f.write(result)

    # 统计
    lines = result.count("\n") + 1
    files = len([p for p, _ in ORDER])
    print(f"assembled {files} files -> {RELEASE} ({lines} lines)")


if __name__ == "__main__":
    assemble()
