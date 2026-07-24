# GL_Tools 扩展挂载 LayoutXL / SchematicXL 调研报告

> 日期：2026-07-24 | 版本：V0.91Beta | 状态：调研完成

---

## 1. 结论先行：可行，推荐方案 B

**GL_Tools 完全可以扩展挂载到 LayoutXL 和 SchematicXL 窗口的 banner 菜单栏。**

- Cadence 提供了 `deRegUserTriggers` API 专门用于此场景，且 `hiInsertBannerMenu` 对任意窗口（不仅是 CIW）均有效。
- 改动量约 **~150 行新增代码**（1 个新模块），现有关键代码（`GLTf_rebuildMenu`、`GLTf_menuBuildRenderableItems`）几乎无需修改。
- **推荐方案 B**：使用 `deRegUserTriggers` 的**菜单触发器（第3参数）**——这是 Cadence 官方推荐模式，框架自动完成菜单插入，最干净且最可靠。

---

## 2. 现状分析

### 2.1 当前挂载机制

GL_Tools 目前**仅在 CIW banner 插入菜单**，位置在 `f_menu.il` 的 `GLTf_rebuildMenu()`：

```skill
;; f_menu.il:129-131
ciwWindow = hiGetCIWindow()
bannerPos = hiGetNumMenus(ciwWindow)
hiInsertBannerMenu(ciwWindow GLTv_menu bannerPos)
```

`GLTv_menu` 是**单一全局变量**（`f_globals.il:36`），整个 Virtuoso 会话中只存在一个 HI 菜单对象。

### 2.2 初始化调用链

```
.cdsinit
  → loadi("GL_Tools.il")
  → GLT_init(configPath)
      → GLTf_initSystemItems()
      → GLTf_refreshCmdItems()
      → 加载插件脚本（可能调用 GLT_addMenuItem）
      → hiEnqueueCmd("GLTf_rebuildMenu()")   ← 异步延迟到 GUI 事件循环就绪
```

关键点：`hiEnqueueCmd("GLTf_rebuildMenu()")` 的延迟机制是为了解决 `.cdsinit` 执行时 GUI 事件循环未启动导致 `hiInsertBannerMenu` 静默失败的问题。这个机制在 LayoutXL/SchematicXL 场景下需要重新审视。

---

## 3. 关键 API 调研

### 3.1 `deRegUserTriggers` — 向编辑器窗口注册自定义菜单

这是 **Cadence 官方提供** 的核心 API，专用于向 Layout/Schematic 等编辑器窗口注入自定义菜单。

```skill
deRegUserTriggers(
    t_viewType            ; 视图类型字符串
    [s_appTrigger]        ; 应用启动时触发（第2参数）
    [s_menuTrigger]       ; ★ 菜单触发器（第3参数）— 推荐使用
    [s_postInstallTrigger] ; 窗口安装完成后触发（第4参数）
)
```

**三个回调位置的含义：**

| 位置 | 参数名 | 行为 |
|------|--------|------|
| 第2参数 | `s_appTrigger` | 应用初始化时调用 |
| **第3参数** | **`s_menuTrigger`** | **函数必须返回 pulldown menu 列表，框架自动插入。Cadence 官方推荐方案。** |
| 第4参数 | `s_postInstallTrigger` | 接收 `args->window`，手动调用 `hiInsertBannerMenu`。旧方案，有已知坑。 |

**必须为每种视图类型分别注册**（每种编辑器变体是独立类型）：

| 字符串 | 编辑器 |
|--------|--------|
| `"maskLayout"` | Layout L（经典） |
| `"maskLayoutXL"` | **Layout XL** |
| `"maskLayoutGXL"` | Layout GXL |
| `"maskLayoutEXL"` | Layout EXL |
| `"maskLayoutCE"` | Layout CE |
| `"schematic"` | Schematic（经典） |
| `"schematicXL"` | **Schematic XL** |
| `"schSynthesisXL"` | Schematic VXL |

**来源：** Cadence Community 多个帖子 + Cadence SKILL UI Reference（`ref/skuiref/`）

### 3.2 `hiInsertBannerMenu` — 对任意窗口有效

根据 Cadence UI SKILL Reference（`ref/skuiref/chap10.html`）：

> "Inserts a menu into the menu bar of **a window**."

`hiInsertBannerMenu(w_windowId, g_menu, x_menuPosition)` 的 `w_windowId` 参数接受**任意窗口**，不仅限于 CIW。这是文档明确确认的。

### 3.3 `hiRegCurWindowTrigger` — 检测窗口切换（备选）

```skill
hiRegCurWindowTrigger(S_functionName)  ; 当前窗口变化时触发
; 回调收到整型 windowNum，需用 window(windowNum) 转换
; 可通过 hiGetAppType(wid) 判断是否 "Layout" / "Schematics"
```

**局限性：** 只响应焦点切换，不直接响应窗口创建；且需要手动管理菜单插入/清理。不如 `deRegUserTriggers` 可靠。可作为辅助方案用于运行时检测已打开的窗口。

---

## 4. 实现方案对比

### 方案 A：Post-Install 触发器（第4参数）

```skill
procedure(GLTf_onEditorOpen(args)
  let((win)
    win = args->window     ; ★ 必须用 args->window，不能用 hiGetCurrentWindow()
    hiInsertBannerMenu(
      win
      GLTf_createMenu()    ; 为每个窗口新建 menu 对象
      length(hiGetBannerMenus(win))  ; 插到最右
    )
  )
)

deRegUserTriggers("maskLayoutXL" nil nil 'GLTf_onEditorOpen)
deRegUserTriggers("schematicXL"  nil nil 'GLTf_onEditorOpen)
```

| 优点 | 缺点 |
|------|------|
| 与现有 CIW 模式接近，代码复用度高 | Cadence 官方不推荐（Andrew Beckett 在论坛明确指出可能干扰正常的 banner 安装流程） |
| 可完全控制插入位置和时机 | 每个窗口打开时都要手动创建和插入菜单 |

### 方案 B：菜单触发器（第3参数）★ 推荐

```skill
procedure(GLTf_createEditorMenu(_args)
  ; ★ 必须接受一个参数（系统传入的 dpl），即使不使用
  let((allItems menuItems)
    allItems = GLTf_concatMenuPanels()        ; 复用现有三栏拼接逻辑
    menuItems = GLTf_menuBuildRenderableItems(allItems)  ; 复用渲染逻辑
    list(hiCreatePulldownMenu('GLT_Menu_Editor "GL_Tools" menuItems))
    ;     ↑ 返回 list of menus，框架自动插入
  )
)

deRegUserTriggers("maskLayoutXL"   nil 'GLTf_createEditorMenu)
deRegUserTriggers("maskLayoutGXL"  nil 'GLTf_createEditorMenu)
deRegUserTriggers("maskLayoutEXL"  nil 'GLTf_createEditorMenu)
deRegUserTriggers("schematic"      nil 'GLTf_createEditorMenu)
deRegUserTriggers("schematicXL"    nil 'GLTf_createEditorMenu)
deRegUserTriggers("schSynthesisXL" nil 'GLTf_createEditorMenu)
```

| 优点 | 缺点 |
|------|------|
| Cadence 官方推荐的干净模式 | `GLTv_menu` 全局变量语义变更——从"单一菜单对象"变为"CIW 菜单对象" |
| 框架自动管理菜单生命周期 | 每个窗口需要独立的 HI menu 对象（`hiCreatePulldownMenu` 创建的 SKILL 对象绑定到特定窗口） |
| 不需手动 `hiInsertBannerMenu` | 菜单触发器在窗口**每次**打开时调用，因此不能缓存 menu 对象 |
| 无 post-install 的已知坑 | |

### 方案 C：`hiRegCurWindowTrigger` + 手动插入

| 优点 | 缺点 |
|------|------|
| 可在窗口打开后动态检测 | 对窗口创建时机敏感，可能漏掉 |
| 不需要预先注册每种 viewType | 需要手动管理 lifecycle（closeProc 清理） |
| | 不如方案 B 可靠 |

---

## 5. 推荐实施方案（方案 B 详细设计）

### 5.1 架构调整

**新增文件：** `src/frontend/f_editor_menu.il`（~80 行）

职责：封装 `deRegUserTriggers` 注册、编辑器窗口菜单创建、窗口生命周期管理。

**修改文件：**

| 文件 | 改动 | 行数 |
|------|------|------|
| `f_globals.il` | 新增 `GLTv_editorMenus` 全局变量（跟踪已创建的编辑器菜单） | +2 |
| `f_menu.il` | 抽取 `GLTf_concatMenuPanels()` 为独立函数（供 CIW 和编辑器复用） | ~10 行重构 |
| `f_bootstrap.il` | `GLT_init()` 末尾调用 `GLTf_registerEditorTriggers()` | +2 |
| `f_ext_interface.il` | `GLT_addMenuItem`/`GLT_removeMenuItem` 后增加编辑器菜单刷新逻辑 | +15 |
| `tools/ftp/assemble.py` | Phase 3 增加 `f_editor_menu.il` | +1 |

### 5.2 新模块 `f_editor_menu.il` 设计

```skill
;; ===================================================================
;; f_editor_menu.il — LayoutXL / SchematicXL 编辑器菜单挂载模块
;;
;; 职责：在用户打开 layout/schematic 窗口时，自动将 GL_Tools 菜单注入其 banner
;; 依赖：f_menu.il（GLTf_concatMenuPanels, GLTf_menuBuildRenderableItems）
;;       u_list_assoc.il
;; ===================================================================

;; 支持的所有编辑器视图类型
GLTv_editorViewTypes = list(
  "maskLayout" "maskLayoutXL" "maskLayoutGXL" "maskLayoutEXL" "maskLayoutCE"
  "schematic" "schematicXL" "schSynthesisXL"
)

;; 菜单触发器回调：返回 pulldown menu 列表，DE 框架自动插入
;; ★ 必须接受一个 _args 参数（系统传入的 dpl）
;; ★ 每次窗口打开时都会调用，因此 menu 对象需重新创建（不能缓存）
procedure(GLTf_renderEditorMenu(_args)
  let((allItems menuItems)
    allItems = GLTf_concatMenuPanels()
    menuItems = GLTf_menuBuildRenderableItems(allItems)
    unless(menuItems
      menuItems = list(
        hiCreateMenuItem(?name 'GLT_editor_placeholder
          ?itemText "(GL_Tools: no items)" ?callback ""))
    )
    list(hiCreatePulldownMenu('GLT_Menu_Editor "GL_Tools" menuItems))
  )
)

;; 注册所有编辑器类型的菜单触发器
;; 幂等——通过 GLTv_editorTriggersRegistered 标记防止重复注册
procedure(GLTf_registerEditorTriggers()
  unless(boundp('GLTv_editorTriggersRegistered) && GLTv_editorTriggersRegistered
    foreach(viewType GLTv_editorViewTypes
      errset(
        deRegUserTriggers(viewType nil 'GLTf_renderEditorMenu)
      )
    )
    GLTv_editorTriggersRegistered = t
    GLTi_writeLog('INFO sprintf(nil "Editor triggers registered for %d view types"
      length(GLTv_editorViewTypes)))
  )
  t
)
```

### 5.3 `f_menu.il` 微重构

将当前 `GLTf_rebuildMenu` 中的三栏拼接逻辑抽取为独立函数，供 CIW 和编辑器窗口复用：

```skill
;; 新增：拼接三栏菜单面板（system + plugins + [分隔线] + cmd）
;; 供 GLTf_rebuildMenu (CIW) 和 GLTf_renderEditorMenu (编辑器) 复用
procedure(GLTf_concatMenuPanels()
  let((reg allItems)
    reg = GLTi_assocGet('menuItems GLTv_registry)
    allItems = append(GLTi_assocGet('system reg) GLTi_assocGet('plugins reg))
    when(GLTi_assocGet('plugins reg)
      allItems = append1(allItems
        GLTf_menuBuildNode("sep_plugins" "" 'separator nil t nil))
    )
    allItems = append(allItems GLTi_assocGet('cmd reg))
    allItems
  )
)
```

### 5.4 `f_bootstrap.il` 修改

```skill
;; GLT_init() 末尾新增：
GLTf_registerEditorTriggers()
```

### 5.5 `f_ext_interface.il` 修改

`GLT_addMenuItem` 和 `GLT_removeMenuItem` 内部，写回 `plugins` 栏后不再自动触发菜单重建（当前已不触发），而是说明：菜单重建由 `GLTf_rebuildMenu`（CIW）和下一次编辑器窗口打开时 `GLTf_renderEditorMenu` 自动处理。

对于**已打开的编辑器窗口**，插件动态注册/注销后不立即生效——这是可接受的权衡。如需即时生效，可增加 `GLTf_refreshEditorMenus()` 遍历已打开窗口强制重建，但需处理 `deRegUserTriggers` 已插入的菜单（可能无法通过 HI API 安全删除框架管理的菜单）。

### 5.6 `.cdsinit` 无需修改

现有的两行加载方式不变：
```skill
loadi("/path/to/GL_Tools.il")
GLT_init("/path/to/GLT_config.cfg")
```

`deRegUserTriggers` 在 `GLT_init()` 内调用，此时 Virtuoso 尚未打开 editor 窗口，注册在窗口创建前完成。

---

## 6. 风险与注意事项

### 6.1 `deRegUserTriggers` 调用时机

- **必须在目标窗口打开之前注册。** `.cdsinit` 执行时机完全可以满足（Virtuoso 先执行 `.cdsinit`，后由用户手动打开 layout/schematic）。
- **重复注册会报错。** 解决方案：用标志位 `GLTv_editorTriggersRegistered` 防止 `GLT_init()` 重复调用时重新注册。
- **`GLT_init` 的 reload 路径**（检测到已初始化后的轻量刷新）不应再次注册触发器。

### 6.2 菜单对象生命周期

- **不能跨窗口共享 HI menu 对象。** `hiCreatePulldownMenu` 返回的 `g_menu` 对象绑定到插入时的窗口。不同编辑器窗口需要独立的 menu 对象。
- 方案 B 的菜单触发器模式天然处理这点——每次窗口打开时框架调用回调，返回新的 menu 对象。

### 6.3 与 `hiEnqueueCmd` 的兼容性

- CIW 菜单插入使用 `hiEnqueueCmd("GLTf_rebuildMenu()")` 是因为 `.cdsinit` 执行时 GUI 未就绪。
- `deRegUserTriggers` 的回调在窗口创建时由 DE 框架调用，此时 GUI 已就绪，**不需要** `hiEnqueueCmd` 包装。
- 两套机制互不干扰：CIW 走 `hiEnqueueCmd` → `GLTf_rebuildMenu`，编辑器走 `deRegUserTriggers` → `GLTf_renderEditorMenu`。

### 6.4 已打开窗口的动态刷新

- 用户通过 config 窗口 Submit 后，CIW 菜单通过 `GLTf_rebuildMenu` 即时刷新。
- **已打开的编辑器窗口不会即时刷新**——需等下次打开新窗口时菜单才更新。这是 `deRegUserTriggers` 菜单触发器模式的固有限制。
- 如果这是不可接受的用户体验问题，可以补充方案：在 `GLTf_submitCB` 中遍历 `hiGetWindowList()`，找到 `hiGetAppType` 为 `"Layout"` / `"Schematics"` 的窗口，对其调用 `hiDeleteBannerMenus` + `hiInsertBannerMenu` 强制刷新。**但需实测验证** `deRegUserTriggers` 管理的菜单能否被 `hiDeleteBannerMenus` 安全删除。

### 6.5 视图类型覆盖范围

当前设计的 `GLTv_editorViewTypes` 覆盖了 **8 种**视图类型。需要根据实际使用环境确认是否需要全部注册，还是仅注册 `maskLayoutXL` + `schematicXL`。建议保守处理——全部注册，多余的注册在没安装对应工具的 Virtuoso 环境中只是调用了一个不会触发的回调。

### 6.6 不同 Virtuoso 版本兼容性

`deRegUserTriggers` 在 IC6.1.x 系列中是稳定 API，ICADV 也支持。IC5（如果还在使用）可能需要验证。`ref/skuiref/` 对应 IC6.1.8（2023/05），API 已高度稳定。

---

## 7. 替代方案

### `.menus` 声明式文件

Cadence 支持在 `./menus/layEdit.menus` 或 `~/menus/layEdit.menus` 放置声明式菜单文件，框架自动加载。但此方案：
- 不支持 GL_Tools 的动态 CMD 注册表和插件系统
- 无法与 CIW 菜单共享同一配置
- 适合静态菜单，不适合 GL_Tools 的设计理念

**结论：不采用。**

### `hiRegCurWindowTrigger` 纯运行时方案

可以检测窗口切换，遍历已打开窗口，给 editor 窗口插入菜单。但此方案不处理窗口首次创建（窗口创建时不会触发 `hiRegCurWindowTrigger`），且需要手动维护 closeProc 清理。**不如方案 B 可靠，仅作补充参考。**

---

## 8. 实施建议

### 阶段 1：POC 验证

1. 在 Virtuoso 会话 CIW 中手动执行以下代码，验证 Layout XL 菜单注入：
```skill
procedure(TestMenu(_args)
  let((m)
    m = hiCreateMenuItem(?name 'test1 ?itemText "Hello GL" ?callback "printf(\"Hi!\n\")")
    list(hiCreatePulldownMenu('TestMenu "GL_Test" list(m)))
  )
)
deRegUserTriggers("maskLayoutXL" nil 'TestMenu)
;; 然后打开一个 Layout XL 窗口，观察 banner 是否出现 "GL_Test" 菜单
```

2. 如 POC 通过，再进入编码阶段。

### 阶段 2：编码

按 5.1 节的改动清单实施。

### 阶段 3：测试

- `.cdsinit` 冷启动 → 打开 Layout XL → 菜单出现
- `.cdsinit` 冷启动 → 打开 Schematic XL → 菜单出现
- 重复 `GLT_init()` → 无报错（幂等）
- 打开多个 Layout 窗口 → 每个都有独立菜单
- config Submit 后 CIW 菜单即时更新
- 插件 `GLT_addMenuItem` 后打开新编辑器窗口 → 新菜单项出现

---

## 9. 参考来源

- Cadence UI SKILL Reference (`ref/skuiref/chap9.html`, `chap10.html`, `chap11.html`) — IC6.1.8
- Cadence Community: "How to create personalized menu in virtuoso layout editor" (community.cadence.com)
- Cadence Community: "Adding menu to Layout WINDOW" (community.cadence.com)
- Cadence Community: "deRegUserTriggers works only part of the time" (community.cadence.com)
- Cadence Community: "Drop Down menu" (community.cadence.com)
- CSDN: Menu creation API summary (blog.csdn.net/weixin_44443904)
- EETOP: IC618 layout custom menu (bbs.eetop.cn/thread-923102-1-235.html)
