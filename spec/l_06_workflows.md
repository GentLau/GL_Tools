# GL_Tools 工作流

> 日期：2026-06-02
> 版本：v5
> 基于：golden_01_UI_design.md / golden_02_backend_design.md / 03_module_matrix.md / 04_function_spec.md / 05_function_spec.md / 补充_add_button_execution_paths.md
> 说明：本文件只描述从用户操作出发的前后端处理过程，不写具体函数名，不展开函数内部实现细节。旧版内容全部废弃，以本稿为准。

---

## 一、系统初始化

```text
启动参数传入 configFilePath 和 loaderFilePath
│
├─ 1. 将 configFilePath 和 loaderFilePath 写入 bootstrap 结构
│
├─ 2. 将前端硬编码默认值写入 bootstrap.defaults
│
├─ 3. 从磁盘加载配置
│   ├─ 读取成功且配置存在 → 当前配置 ← 磁盘配置
│   └─ 配置不存在          → 当前配置 ← 默认配置
│
├─ 4. 加载当前配置中已启用的脚本
│   ├─ 将已成功加载的路径注册到 loadedPaths
│   └─ 再根据 loadedPaths 重建 skillScripts.status
│
├─ 5. 初始化菜单注册表
│   ├─ 注册固定项 config
│   ├─ 注册固定分隔线 sep:cmd
│   └─ 遍历 cmdPresets，将 menuEnabled=t 的条目注册为动态 CMD 菜单项
│
├─ 6. 根据菜单注册表重建 CIW 菜单对象
│
└─ 7. 初始化完成
```

---

## 二、打开配置窗口

```text
用户点击菜单项 config
│
├─ 1. 若窗口对象不存在，则创建窗口和三页全部控件；若已存在则直接复用
│
├─ 2. 从磁盘重新加载配置，并替换当前显示用配置
│   ├─ 配置存在   → 当前配置 ← 磁盘配置
│   └─ 配置不存在 → 当前配置 ← 默认配置
│
├─ 3. 根据 loadedPaths 重建 skillScripts.status
│
├─ 4. 将当前配置回填到三页全部输入控件、标签和报表
│
└─ 5. 显示窗口
```

---

## 三、OK / Apply

```text
OK / Apply 点击
│
├─ 1. 防重入检查
│   ├─ doneInProgress=t   → 忽略
│   └─ doneInProgress=nil → 置 t，继续
│
├─ 2. 采集三页输入控件值，并与当前内存中的报表数据合并为待保存配置
│
├─ 3. 校验配置
│   ├─ 配置类字段非法 → 回退为当前已保存值
│   └─ 填写类字段非法 → 终止并提示
│
├─ 4. 按当前脚本启用状态执行脚本加载
│   ├─ 将已成功加载的路径注册到 loadedPaths
│   └─ 再根据 loadedPaths 重建 skillScripts.status
│
├─ 5. 将当前配置写回磁盘
│   ├─ success=t → 继续步骤 6
│   └─ success=nil → 弹窗 "Retry / Discard"
│       ├─ Retry   → 回到步骤 5
│       └─ Discard → 重新加载磁盘配置
│                    ├─ 当前配置 ← 磁盘配置 / 默认配置
│                    ├─ 根据 loadedPaths 重建 skillScripts.status
│                    ├─ 重新计算菜单注册表中的动态 CMD 段
│                    ├─ 重建菜单
│                    └─ OK 关闭窗口 / Apply 不关闭
│
├─ 6. 写盘成功后
│   ├─ 重新计算菜单注册表中的动态 CMD 段
│   └─ 重建菜单
│
├─ 7. OK → 关闭窗口
│   Apply → 保持窗口打开
│
└─ 8. doneInProgress ← nil
```

---

## 四、Defaults / Cancel / X

```text
Defaults 点击
│
├─ 1. 从 bootstrap.defaults 读取默认值
├─ 2. 用默认值回填三页输入控件
├─ 3. 清空 skillSourceDirs / skillScripts / cmdPresets 报表数据
├─ 4. 清空报表显示
├─ 5. 禁用依赖选中行的按钮
└─ 6. 不写盘
```

```text
Cancel / X / Esc
│
├─ 1. 清空窗口对象
├─ 2. 清空防重入标志
└─ 3. 关闭窗口
```

---

## 五、Page2 — 技能扫描与加载

### 5.1 扫描源目录

```text
Scan 点击
│
├─ 1. 读取 skillSourceDirs
├─ 2. 读取现有 skillScripts
├─ 3. 读取 loader 自身路径
│
├─ 4. 扫描所有启用的源目录
│   ├─ 只收集 .il / .ils 文件
│   ├─ 排除 loader 自身
│   ├─ 与现有脚本按路径去重
│   └─ 返回新增脚本列表和扫描统计
│
├─ 5. 将新增脚本追加到 skillScripts
├─ 6. 刷新脚本报表
└─ 7. 更新统计标签
```

### 5.2 Apply / Reload All

```text
Skill Apply 点击
│
├─ 1. 按当前 enabled 状态加载脚本，跳过已 loaded 项
├─ 2. 将已成功加载的路径注册到 loadedPaths
├─ 3. 再根据 loadedPaths 重建 skillScripts.status
├─ 4. 若 failures 非空则弹窗提示
└─ 5. 刷新脚本报表
```

```text
Reload All 点击
│
├─ 1. 强制重新加载所有已启用脚本
├─ 2. 将已成功加载的路径注册到 loadedPaths
├─ 3. 再根据 loadedPaths 重建 skillScripts.status
├─ 4. 若 failures 非空则弹窗提示
└─ 5. 刷新脚本报表
```

---

## 六、Page3 — CMD Add（单行文件模式）

```text
Add 点击
│
├─ 1. 前端校验
│   ├─ Command 为空 → "Command is required" → 终止
│   └─ 模式判定 = 单行文件模式
│
├─ 2. 组装 cmdInput 与 opts
│
├─ 3. 第一次尝试添加
│
├─ 4. 若文件不存在
│   └─ 弹窗 "File does not exist. Continue adding?" [yes] [no]
│       ├─ no  → hint 回填后终止
│       └─ yes → 关闭文件存在校验后重试
│
├─ 5. 若名称冲突
│   └─ 弹窗 "Name already exists. Overwrite existing CMD?" [overwrite] [cancel]
│       ├─ cancel    → hint 回填后终止
│       └─ overwrite → 以覆盖模式重试
│
├─ 6. 若路径冲突
│   └─ 弹窗 "File path already exists. Rename this CMD?" [rename] [cancel]
│       ├─ cancel → hint 回填后终止
│       └─ rename → 以重命名模式重试
│
└─ 7. 成功
    ├─ cmdPresets ← presets
    ├─ 刷新报表
    └─ hint 回填到提示区
```

---

## 七、Page3 — CMD Add（多行文件模式）

```text
Add 点击
│
├─ 1. 前端校验
│   ├─ Command 为空 → "Command is required" → 终止
│   └─ 模式判定 = 多行文件模式
│
├─ 2. 若 Name 非空，弹窗提示该名称会被忽略
│   ├─ cancel → 终止
│   └─ yes    → 将 name 置空后继续
│
├─ 3. 第一轮尝试添加
│   ├─ 逐行处理输入文件
│   ├─ 能成功的条目立即落定到 presets
│   └─ 失败条目按 fileNotFound / nameConflict / pathConflict 分类进入 remaining
│
├─ 4. 第一轮结束
│   ├─ 若有成功项 → cmdPresets ← presets
│   ├─ 刷新报表
│   └─ hint 回填到提示区
│
├─ 5. remaining 全空 → 结束
│
├─ 6. 若存在 fileNotFound
│   └─ 弹窗1 "<m> succeeded, but some files do not exist. Continue adding?" [yes] [no]
│       │
│       ├─ no
│       │   ├─ 将 remaining 全部回填到 Command 输入区
│       │   └─ 弹窗2 显示成功数、冲突数与详情
│       │
│       └─ yes
│           ├─ 用 remaining 失败条目构造第二轮输入
│           ├─ 第二轮关闭文件存在校验后再次尝试
│           ├─ 若第二轮有成功项 → cmdPresets ← presets
│           ├─ 刷新报表
│           ├─ hint 回填到提示区
│           ├─ 将第二轮 remaining 回填到 Command 输入区
│           └─ 按第二轮结果给出详情反馈
│
└─ 7. 若没有 fileNotFound，但仍有 nameConflict/pathConflict
    ├─ 将 remaining 回填到 Command 输入区
    └─ 弹窗2 显示成功数、冲突数与详情
```

---

## 八、Page3 — CMD Add（命令模式）

```text
Add 点击
│
├─ 1. 前端校验
│   ├─ Command 为空 → "Command is required" → 终止
│   ├─ Name 为空    → "Name is required" → 终止
│   └─ 模式判定 = 命令模式
│
├─ 2. 组装 cmdInput 与 opts
│
├─ 3. 第一次尝试添加
│
├─ 4. 若名称冲突
│   └─ 弹窗 "Name already exists. Overwrite existing CMD?" [overwrite] [cancel]
│       ├─ cancel    → hint 回填后终止
│       └─ overwrite → 以覆盖模式重试
│
├─ 5. 若写文件失败
│   └─ 弹窗 "Write failed: <reason>. Retry?" [yes] [no]
│       ├─ no  → hint 回填后终止
│       └─ yes → 重试
│
└─ 6. 成功
    ├─ cmdPresets ← presets
    ├─ 刷新报表
    └─ hint 回填到提示区
```

---

## 九、CMD 执行

```text
Run 点击
│
├─ 单行文件 / 多行文件模式
│   ├─ 将 Command 内容按文件列表执行
│   ├─ 全部成功 → 执行成功
│   └─ 存在失败 → 弹窗显示 hint 与失败列表
│
└─ 命令模式
    ├─ 将 Command 内容作为 SKILL 表达式执行
    ├─ success=t   → 返回 evaluation result
    └─ success=nil → 弹窗错误
```

```text
菜单项 cmd:<name> 点击
│
├─ 1. 检查目标文件修改时间
│   ├─ 若有变化 → lastModifiedTime 更新、executionCount 清零
│   └─ 若无变化 → 保持原值
│
├─ 2. 若 reminderEnabled=t 且 executionCount>0，则弹窗确认
│
├─ 3. 取该 CMD 对应执行内容并执行
│   ├─ 成功 → executionCount + 1
│   └─ 失败 → 弹窗失败列表，不增加计数
```

---

## 十、CMD 报表与菜单启停

```text
命令报表双击
│
├─ 1. 回填 Name = preset.name
├─ 2. 回填 Reminder = preset.reminderEnabled
├─ 3. 若来源是命令文件，则读取文件内容回填到 Command
└─ 4. 若来源是外部文件，则直接回填路径到 Command
```

```text
Insert to Menu / Remove from Menu / Toggle All
│
├─ 1. 只修改 cmdPresets[].menuEnabled
├─ 2. 刷新命令报表
└─ 3. 不更新菜单注册表，不重建菜单
```

```text
Move to Skill
│
├─ 1. 从 cmdPresets 移除选中项
├─ 2. 追加到 skillScripts
│   └─ enabled=t，name/path 直接搬运，status="unloaded"
└─ 3. 刷新两侧报表
```

---

## 十一、Refresh / Remove / View

```text
Refresh 点击
│
├─ 1. 遍历全部 cmdPresets
├─ 2. 逐条检查文件修改时间
├─ 3. 若时间有变化 → executionCount 清零、lastModifiedTime 更新
└─ 4. 刷新命令报表
```

```text
Remove 点击
│
├─ 1. 若来源是命令文件 → 删除物理文件
├─ 2. 若来源是外部文件 → 仅移除引用
└─ 3. 刷新命令报表
```

```text
View 点击（配置文件 / 日志文件）
│
├─ 1. 检查目标文件是否存在
├─ 2. 不存在 → Warning
└─ 3. 存在   → 打开查看
```
