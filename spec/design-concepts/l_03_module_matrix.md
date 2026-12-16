# GL_Tools 模块矩阵

> 日期：2026-06-02
> 版本：v7
> 基于：golden_01_UI_design.md / golden_02_backend_design.md / 补充_add_button_execution_paths.md
> 说明：本文件只定义系统的模块划分、职责边界、依赖方向、数据归属与统一数据结构。**本文件不定义具体函数名，不规定最终文件名。** 前端函数细则见 04_function_spec.md，后端函数细则见 05_function_spec.md，用户操作流程见 06_workflows.md。

---

## 一、文档定位与分层原则

### 1.1 本文档回答什么

本文档只回答以下问题：

- 系统应拆成哪些模块
- 每个模块负责什么，不负责什么
- 模块之间允许怎样依赖
- 关键数据属于哪个模块
- 哪些能力属于业务模块，哪些能力属于小接口层

### 1.2 本文档不回答什么

本文档**不**回答以下问题：

- 具体函数名是什么
- 具体函数签名是什么
- 最终代码文件名如何命名
- 某个控件的回调细节如何实现
- 某个用户操作的完整步骤如何展开

这些内容分别由以下文档承担：

- 04_function_spec.md：前端函数细则
- 05_function_spec.md：后端函数细则
- 06_workflows.md：从用户操作出发的完整流程

### 1.3 分层原则

```text
┌──────────────────────────────────────────────┐
│                前端业务模块                    │
│ Bootstrap / Window Lifecycle / Basic Config │
│ Skill Management / CMD Management / Menu    │
└──────────────────┬───────────────────────────┘
                   │ 调用
┌──────────────────▼───────────────────────────┐
│                后端业务模块                    │
│ File I/O / Script / CMD / Persistence / Log │
└──────────────────┬───────────────────────────┘
                   │ 复用
┌──────────────────▼───────────────────────────┐
│                 小接口层                       │
│ String / Path / Validation / List / Assoc   │
│ CMD Support / Persistence Codec             │
└──────────────────────────────────────────────┘
```

### 1.4 总体规则

- 前端负责 UI、交互、整窗流程、控件回填、报表刷新、弹窗与状态控制
- 后端负责文件系统、脚本加载、配置读写、CMD 业务规则与执行
- 小接口层只提供基础支撑能力，不承载页面交互，不承载整条业务流程
- 模块之间允许依赖，但职责边界必须清晰，不能把一个模块的主流程分散到多个平级模块中
- `GLTv_version` 为全局常量（f_globals.il），不归属任何业务模块，不落盘
- 前端控件行为按控件归属组织，不能通过跨控件共享操作函数来削弱模块边界

---

## 二、前端业务模块

## 2.1 Bootstrap

| 项 | 内容 |
|----|------|
| 定位 | 系统启动入口模块 |
| 职责 | 接收启动参数、准备默认值、启动时加载配置、启动时加载脚本、初始化菜单 |
| 持有变量 | `GLTv_bootstrap` |
| 读取变量 | `GLTv_config`、`GLTv_loadedPaths`、`GLTv_menuItems` |
| 调用后端 | Persistence、Script |
| 输出给谁 | Window Lifecycle、Skill Management、CMD Management、Menu |

**负责**：

- 启动参数进入系统后的首次落点
- 默认配置结构的准备
- 启动阶段的配置装载
- 启动阶段的脚本加载
- 启动阶段的菜单初始化

**不负责**：

- 窗口打开后的整窗交互
- 页面控件逻辑
- 用户点击 OK / Apply / Defaults 后的窗口内流程

---

## 2.2 Window Lifecycle

| 项 | 内容 |
|----|------|
| 定位 | 配置窗口生命周期与整窗流程模块 |
| 职责 | 窗口创建、复用、关闭、整窗回填、整窗采集、整窗校验、OK / Apply / Cancel / Defaults、防重入 |
| 持有变量 | `GLTv_windowForm`、`GLTv_doneInProgress` |
| 读取变量 | `GLTv_bootstrap`、`GLTv_config`、`GLTv_loadedPaths`、`GLTv_menuItems` |
| 调用后端 | Persistence、Script |
| 依赖前端模块 | Basic Config、Skill Management、CMD Management、Menu |

**负责**：

- 配置窗口单实例创建与复用
- 整个窗口的数据回填、采集与提交
- 配置类字段的统一校验入口
- OK / Apply 的保存链路
- Cancel / Defaults / X / Esc 的窗口行为
- 防重入标志的设置与清除

**不负责**：

- 单个页面的具体业务规则
- 单个控件的交互细节
- 后端规则计算

---

## 2.3 Basic Config

| 项 | 内容 |
|----|------|
| 定位 | Page1 配置页业务模块 |
| 职责 | 路径类配置、日志类配置、View 按钮、hint label、该页控件回填与反馈 |
| 持有数据 | `GLTv_config.cacheDir`、`GLTv_config.logConfig` |
| 读取变量 | `GLTv_bootstrap.configFilePath` |
| 调用后端 | File I/O |
| 被谁依赖 | Window Lifecycle |

**负责**：

- cacheDir / logFile / logToFile / logToCIW / maxLogLines 的页面行为
- 配置文件 / 日志文件查看入口
- 路径输入的提示与回退
- 本页控件的显示与刷新

**不负责**：

- 配置写盘
- 脚本扫描与加载
- CMD 相关流程
- 菜单构建

---

## 2.4 Skill Management

| 项 | 内容 |
|----|------|
| 定位 | Page2 技能管理模块 |
| 职责 | 源目录管理、脚本扫描、脚本增删、Apply / Reload All、loadedPaths 维护、status 派生 |
| 持有数据 | `GLTv_config.skillSourceDirs`、`GLTv_config.skillScripts`、`GLTv_loadedPaths` |
| 调用后端 | Script |
| 被谁依赖 | Window Lifecycle |

**负责**：

- source dir 的增删、启停与报表管理
- 脚本路径的增删与报表管理
- 触发扫描并接收新增脚本
- Apply / Reload All 的页面行为
- 根据 `loadedPaths` 派生 `skillScripts.status`

**不负责**：

- 配置文件读写
- CMD preset 处理
- 菜单注册表维护

---

## 2.5 CMD Management

| 项 | 内容 |
|----|------|
| 定位 | Page3 CMD 管理模块 |
| 职责 | 模式判定、三种 Add、Run、Remove、Refresh、Transfer、menuEnabled 切换、报表回填 |
| 持有数据 | `GLTv_config.cmdSavePath`、`GLTv_config.cmdPresets` |
| 调用后端 | File I/O、CMD |
| 被谁依赖 | Window Lifecycle、Menu |

**负责**：

- Command 内容模式分类
- 单行文件 / 多行文件 / 命令模式三条 Add 交互
- CMD 执行入口
- CMD 报表双击回填
- Remove / Refresh / Transfer / Insert to Menu / Remove from Menu / Toggle All
- CMD 页提示区与报表区刷新

**不负责**：

- 菜单对象重建
- 启动流程
- 配置写盘

---

## 2.6 Menu

| 项 | 内容 |
|----|------|
| 定位 | 菜单注册表与菜单运行时模块 |
| 职责 | 菜单注册表维护、内置项与动态 CMD 项生成、菜单重建、菜单项运行时行为 |
| 持有变量 | `GLTv_menuItems`、`GLTv_menu` |
| 读取变量 | `GLTv_config.cmdPresets` |
| 调用后端 | File I/O、CMD |
| 被谁依赖 | Bootstrap、Window Lifecycle、CMD Management |

**负责**：

- 维护统一菜单注册表
- 注册固定项 config 和固定分隔线 sep:cmd
- 根据 `cmdPresets.menuEnabled` 生成动态 CMD 菜单项
- 重建 CIW 菜单对象
- 处理菜单项 `cmd:<name>` 的运行时行为（修改时间检查、提醒确认、执行、计数更新）

**不负责**：

- CMD 页输入区交互
- 脚本扫描与加载
- 配置写盘

---

## 三、后端业务模块

## 3.1 File I/O

| 项 | 内容 |
|----|------|
| 定位 | 文件系统基础操作模块 |
| 职责 | 文件存在性检查、文件读取、文件写入、文件删除、修改时间获取 |
| 输入边界 | 完整路径、文本内容 |
| 输出边界 | success / info / 基础文件结果 |
| 被谁依赖 | Basic Config、CMD Management、Menu |

**负责**：

- 针对单个路径的文件级操作
- 不带业务语义的基础文件能力

**不负责**：

- CMD preset 业务规则
- 配置结构解析与编码
- 页面交互

---

## 3.2 Script

| 项 | 内容 |
|----|------|
| 定位 | 脚本扫描与脚本加载模块 |
| 职责 | 源目录扫描、脚本去重、脚本加载、加载失败信息汇总 |
| 输入边界 | sourceDirs、skillScripts、selfPath、forceReload |
| 输出边界 | success / info / 脚本列表结果 |
| 被谁依赖 | Bootstrap、Window Lifecycle、Skill Management |

**负责**：

- 启用目录的扫描
- 已有脚本列表的去重处理
- 脚本加载与失败统计

**不负责**：

- `loadedPaths` 的维护
- `status` 的最终派生展示
- 页面报表刷新

---

## 3.3 CMD

| 项 | 内容 |
|----|------|
| 定位 | CMD 业务规则与执行模块 |
| 职责 | 三种 Add 规则处理、CMD 文件生成、冲突判定、remaining 分类、文件列表执行、表达式执行 |
| 输入边界 | existingPresets、cmdInput、opts、cmdSavePath |
| 输出边界 | success / info / presets / result |
| 被谁依赖 | CMD Management、Menu |

**负责**：

- 单行文件模式 Add
- 多行文件模式 Add
- 命令模式 Add
- 自动命名、冲突判定、preset 构造
- 文件列表执行与表达式执行

**不负责**：

- 弹窗
- 提示区刷新
- 菜单注册表维护
- 窗口回填

---

## 3.4 Persistence

| 项 | 内容 |
|----|------|
| 定位 | 配置持久化模块 |
| 职责 | 配置加载、配置写盘、磁盘格式与内存格式转换 |
| 输入边界 | configFilePath、config |
| 输出边界 | success / info / config |
| 被谁依赖 | Bootstrap、Window Lifecycle |

**负责**：

- 磁盘配置读取
- 磁盘配置写回
- config 结构的装配与落盘编码
- `skillScripts` 三元/四元转换

**不负责**：

- 页面校验
- 菜单刷新
- 脚本加载

---

## 3.5 Log

| 项 | 内容 |
|----|------|
| 定位 | 日志输出模块 |
| 职责 | 日志格式化、输出到 CIW / 文件、日志裁剪 |
| 输入边界 | level、msg |
| 输出边界 | success / info |
| 被谁依赖 | 所有前端业务模块 |

**负责**：

- 日志文本格式化
- 日志输出策略执行
- 文件日志裁剪

**不负责**：

- 业务流程控制
- 页面提示显示

---

## 四、小接口层

> 小接口层 = 无状态、可复用、只提供基础支撑能力的能力层。它可以被后端业务模块复用，也可以在必要时被前端用于局部判断，但它本身不承载页面业务流程。

## 4.1 通用无状态小接口

### String / Text

职责：

- 字符串比较
- 去首尾空白
- 按行拆分
- 前后缀判断
- 名称字符合法性判断

### Path

职责：

- 路径合法性判断
- 目录路径补尾 `/`
- 文件路径行判定
- 路径拼接
- 文件名提取
- 后缀剥离

### Validation

职责：

- 配置类字段的基础校验与回退支持

### List / Assoc

职责：

- 列表追加、过滤、去重
- assoc 读写

## 4.2 后端业务支持型小接口

### CMD Support

职责：

- 自动命名
- 冲突检测
- preset 构造

说明：这类能力虽然服务于具体业务，但它们本身是后端内部可复用的无状态支撑单元，可作为后端业务支持型小接口保留。

### Persistence Codec

职责：

- `skillScripts` 磁盘三元结构与内存四元结构之间的转换

说明：这类能力不属于前端通用工具，但属于 Persistence 模块内部可复用的支撑单元。

---

## 五、哪些不是小接口

以下能力即使可以拆成函数，也**不是小接口**，而是业务模块职责：

| 能力 | 应归属的模块 |
|------|--------------|
| 窗口创建 / 打开 / 关闭 / 复用 | Window Lifecycle |
| OK / Apply / Cancel / Defaults 整窗流程 | Window Lifecycle |
| 每个控件自己的回调、写值、刷新、启停 | 对应页面业务模块 |
| 三种 CMD Add 主流程 | CMD Management + 后端 CMD |
| 多行 remaining 分类后的交互收尾 | CMD Management |
| `loadedPaths` 的维护 | Skill Management |
| `skillScripts.status` 的最终派生展示 | Skill Management |
| 菜单注册表维护与菜单重建 | Menu |
| 菜单项 `cmd:<name>` 的运行时行为 | Menu |

**特别说明**：

- 不存在独立的 UI Helpers 模块
- 不允许通过“通用控件刷新函数”“通用按钮启停函数”“通用字段写值函数”来跨控件共享 UI 操作
- 控件级行为必须仍然归属于对应页面业务模块

---

## 六、前端 → 后端依赖矩阵

| 前端模块 | File I/O | Script | CMD | Persistence | Log |
| --------- | :------: | :----: | :-: | :---------: | :-: |
| Bootstrap | — | v | — | v | — |
| Window Lifecycle | — | v | — | v | — |
| Basic Config | v | — | — | — | — |
| Skill Management | — | v | — | — | — |
| CMD Management | v | — | v | — | — |
| Menu | v | — | v | — | — |

说明：

- Log 是横切能力，不单独作为前端一级业务模块列入矩阵左侧
- 任一前端模块在需要记录日志时都可调用 Log 模块

---

## 七、模块间依赖关系

```text
┌────────────────────────────────────────────────────────────┐
│                       前端业务模块                          │
│                                                            │
│ Bootstrap ────────────────┐                                │
│                           ├──→ Window Lifecycle            │
│                           ├──→ Skill Management            │
│                           ├──→ CMD Management              │
│                           └──→ Menu                        │
│                                                            │
│ Window Lifecycle ────────→ Basic Config                    │
│ Window Lifecycle ────────→ Skill Management                │
│ Window Lifecycle ────────→ CMD Management                  │
│ Window Lifecycle ────────→ Menu                            │
│                                                            │
│ CMD Management ──────────→ Menu                            │
└─────────────────────────────┬──────────────────────────────┘
                              │ 调用后端业务模块
                              ▼
┌────────────────────────────────────────────────────────────┐
│                       后端业务模块                          │
│ File I/O / Script / CMD / Persistence / Log               │
└─────────────────────────────┬──────────────────────────────┘
                              │ 复用无状态支撑能力
                              ▼
┌────────────────────────────────────────────────────────────┐
│                          小接口层                           │
│ String / Path / Validation / List / Assoc                 │
│ CMD Support / Persistence Codec                           │
└────────────────────────────────────────────────────────────┘
```

规则：

- 前端业务模块不得把主流程下沉到小接口层
- 后端业务模块可以复用小接口层，但不能把自己的业务边界让渡给小接口层
- Menu 模块是前端一级业务模块，不是工具层
- Window Lifecycle 是前端一级业务模块，不属于 Bootstrap

---
