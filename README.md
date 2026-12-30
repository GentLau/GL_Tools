# GL_Tools

> 面向 Cadence Virtuoso IC6.1.8 的单文件 SKILL 工具箱与插件底座  
> 当前版本：**V1.1.1** | 规范基线：`SPEC-2026-12-29-r11`

模拟与版图工程师的 `.cdsinit` 往往越积越乱：几十个 `.il` 脚本靠手敲 `load()`，常用命令靠翻历史记录复制粘贴，想给自己的小脚本挂个菜单还得啃几百行 Cadence HI 表单代码。

**GL_Tools** 把这些杂事收进一个**单文件、零外部依赖的 CIW 下拉菜单**——放进一个 `release/GL_Tools.il`，两行代码启动，脚本管理、快捷命令和自定义图形插件全部就位。

![CIW GL_Tools 菜单栏](spec/design-concepts/assets/ciw-menu.png)

## 30 秒上手

1. 从 [GitHub Releases](https://github.com/GentLau/GL_Tools/releases) 下载或直接取仓库中的单文件发布物 `release/GL_Tools.il`。
2. 在 Virtuoso CIW 中执行（或写入 `~/.cdsinit` 随启动自动加载）：

```lisp
loadi("/path/to/GL_Tools.il")
GLT_init()
```

CIW 打印 `GL_Tools initialized` 后，菜单栏即出现 `GL_Tools` 下拉菜单。

- 零参 `GLT_init()` 默认在当前工作目录使用 `./GLT_config.dat`；
- 如需指定个人固定配置，直接传入路径即可，例如 `GLT_init("~/.GL_Tools/GLT_config.dat")`；
- 工具内所有路径（`./`、`../`、`~/`、绝对路径）**完全交由 Virtuoso CIW 原生解析**，不自造特殊路径规则。

## 三大核心能力

### 1. Skill 脚本管家（扫描、启停、热重载）
配置一个或多个脚本源目录，一键 `Scan & Add` 自动发现 `.il`/`.ils` 文件（自动排除工具自身并去重）。勾选启用后点击 `Apply` 或 `Reload All` 即可加载，列表实时反馈运行期三态（`unloaded` / `loaded` / `failed`），加载出错直接弹窗定位失败脚本与真实报错。

![Page 2 — Skill Management](spec/design-concepts/assets/page2-skill-management.png)

### 2. CMD 快捷命令预设（把常用脚本和表达式变成菜单按钮）
在 `CMD Management` 中，无论是单个脚本路径、批量多行脚本路径，还是几行 SKILL 表达式，都能一键封装为命名命令并挂载到 CIW 菜单栏：
- **命令模式**自动将表达式保存为 `<IL Save Path>/<name>.il`（所见即所得，直接按当前输入框路径落盘）；
- **防误触重跑提醒**（`Confirm on re-run`）：同一 Virtuoso 会话内重复点击时弹窗二次确认；文件修改后自动重置计数。

![Page 3 — CMD Management](spec/design-concepts/assets/page3-cmd-management.png)

### 3. 五分钟把普通 SKILL 函数升级成带界面的插件
写完一个纯 SKILL 业务函数后，**无需手写一行 HI 表单代码**，调用 `GLT_litePlugin` 声明参数表，即可自动生成带校验和 **Library / Cell / View 三级联动** 的非阻塞交互窗口并挂载进 CIW 菜单：

```lisp
procedure(GLT_demo_run(lib cell view threshold dryRun)
  printf("Run on %s/%s/%s (th=%.3f, dryRun=%L)
" lib cell view threshold dryRun)
)

GLT_litePlugin(
  "Quick Check"
  'GLT_demo_run
  '(("Library"   libName)
    ("Cell"      cellName)
    ("View"      viewName "schematic")
    ("Threshold" float    0.5   ((range (0.0 10.0))))
    ("Dry Run"   boolean  t))
  "MyTools"
)
```

需要更复杂的自定义界面时，框架同样提供完整的菜单树注册 API（`GLT_addMenuItem` / `GLT_removeMenuItem`）、临时缓存目录（`GLT_getCacheDir`）以及独立落盘的轻量键值注册表（`GLT_regGet` / `GLT_regSet`）。

### 4. 声明式内置插件（随单文件分发，默认全关）

`src/builtin_plugins/*.il` 会自动打包进单文件 `release/GL_Tools.il`，加载时**只登记元数据、不自动挂菜单**。用户在 **Basic Config → Built-in Plugins** 中按需勾选，窗口级 `OK`/`Apply` 才按差量调用插件的 `enableFn`/`disableFn` 并同步 CIW 菜单；`Cancel` 完整回滚、`Defaults` 全关。首批内置项为 **Debug Panel** 与 **Setup Manager**。新增或更新内置插件只需放入该目录并重编，核心代码零硬编码；`src/plugins/` 下的 Extract Connectivity、Lib Swap A->B 为独立外部示例插件，不打包进单文件、加载后自行注册。

![Page 1 — Basic Config](spec/design-concepts/assets/page1-basic-config.png)

## 工程克制与设计原则

GL_Tools 面向真实 IC 生产环境，刻意在底盘上保持克制与透明：

- **单文件分发与符号隔离**：核心三层代码装配为单个 `release/GL_Tools.il`，全工程严格前缀隔离（`GLT_*` 公开 API、`GLTf_*` 前端、`GLTi_*` 后端/工具、`GLTv_*` 状态），不污染 CIW 全局符号。
- **人眼可读的通用 KV 配置**：主配置（`GLT_config.dat`）与插件注册表（`GLT_registry.dat`）采用同一套标准 S-expression KV 引擎，物理文件分离；未知键原样保留，运行期临时状态（脚本加载态、CMD 执行计数与 mtime）绝不污染配置文件。
- **符合直觉的交互语义**：`Cancel` 真正回滚内存配置并取消待删的受管 `.il` 文件；路径非法在 `OK`/`Apply` 时明确拦截，绝不静默回退旧值；运行期插件增删或脚本重载后，CIW 菜单自动防抖合并刷新。
- **严格的错误隔离**：所有磁盘 I/O、脚本加载与表达式求值均做异常捕获并转为可读提示，绝不因单个脚本异常导致 Virtuoso 会话中断。

## 文档导航

按你的使用角色直接跳转：

| 你想做什么 | 推荐阅读 |
| --- | --- |
| 日常使用配置窗口、脚本管理与 CMD 预设 | [GL_Tools 用户手册](report/GL_Tools_用户手册.md) |
| 把纯 SKILL 函数快速包装成带参数表单的菜单插件（90% 场景） | [轻量化插件开发指南](report/轻量化插件开发指南.md) |
| 开发自定义 HI 界面、多级菜单树与持久化存储的完整插件 | [第三方插件开发指南](report/第三方插件开发指南.md) |
| 查看版本演进历史 | [CHANGELOG](report/CHANGELOG.md) |
| 了解架构分层、交互契约与公开 API 唯一规范 | [Spec 规范目录](spec/README.md) |

## 仓库结构速览

```text
GL_Tools/
├── release/GL_Tools.il       # 单文件发布装配体（下载即用）
├── src/
│   ├── frontend/             # 启动、三页配置窗、CIW 菜单、插件扩展与存储接口
│   ├── backend/              # 文件 I/O、通用 KV 持久化、脚本/CMD 执行、双通道日志
│   ├── utils/                # 字符串、路径、关联表纯工具原语
│   ├── builtin_plugins/      # 声明式内置插件（Debug Panel、Setup Manager，默认关闭，自动打包）
│   └── plugins/              # 独立外部示例插件（Extract Connectivity、Lib Swap，不打包）
├── spec/design-concepts/     # 4 份 Normative 设计规范与实机视觉基线截图
├── report/                   # 用户手册、插件开发指南与 CHANGELOG
├── test/                     # 21 个 SKILL 单元测试模块（IC618 全量回归）与问题卡归档
└── tools/                    # 单文件构建、静态 lint 与 Spec 校验脚本
```

## 运行环境

- **平台**：Cadence Virtuoso IC6.1.8+
- **依赖**：Virtuoso CIW 标准 SKILL / HI 环境（无第三方依赖）

## License

Private — 内部使用
