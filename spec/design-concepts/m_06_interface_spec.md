# GL_Tools 接口函数定义

> 日期：2026-06-04
> 版本：v1
> 说明：定义全部 GLT_ 前缀的对外公开接口函数。这些函数供 CIW 手动调用或第三方工具集成使用。

---

## 一、初始化接口

#### `GLT_init()`

- **输入**：`configFilePath` — 配置文件绝对路径，`loaderFilePath` — loader 自身文件路径
- **输出**：`t` / `nil`
- **功能**：系统初始化主流程——1) 写入 `GLTv_bootstrap` 结构（configFilePath、loaderFilePath、defaults）；2) 从磁盘加载配置（`GLTi_loadConfig`），失败则用 `GLTf_bootstrapBuildDefaults` 构造的默认值回填到 `GLTv_config`；3) 加载所有已启用脚本（`GLTi_loadScripts`），同步 `GLTv_loadedPaths` 并重建 status；4) 注册内置菜单项（`GLTf_registerBuiltinMenuItems`）；5) 重建 CIW 菜单对象并插入 banner 栏；6) 打印初始化完成提示
- **被调用点**：loader.il 入口脚本
- **调用点**：`GLTi_loadConfig`、`GLTf_bootstrapBuildDefaults`、`GLTi_loadScripts`、`GLTf_registerLoadedPaths`、`GLTf_rebuildSkillScriptStatusFromLoadedPaths`、`GLTf_registerBuiltinMenuItems`、`GLTf_rebuildMenu`

---

## 二、菜单扩展接口

#### `GLT_addMenuItem()`

- **输入**：`id` — 唯一标识（必须以 `"GLT_Menu"` 开头），`label` — 显示文本，`callback` — 回调函数，`style` — 样式 plist（可选）
- **输出**：`t` / `nil`
- **功能**：向 `GLTv_menuItems` 注册新菜单项并自动重建 CIW 菜单——若 `id` 不以 `"GLT_Menu"` 开头则拒绝并打印提示；若 `id` 已存在则覆盖旧条目；追加后调用 `GLTf_rebuildMenu` 重建菜单
- **被调用点**：第三方工具通过 CIW 或脚本调用
- **调用点**：`GLTf_extRemoveById`、`GLTf_rebuildMenu`

#### `GLT_removeMenuItem()`

- **输入**：`id` — 待移除菜单项的唯一标识（必须以 `"GLT_Menu"` 开头）
- **输出**：`t` / `nil`
- **功能**：从 `GLTv_menuItems` 移除指定 id 的菜单项并自动重建菜单——若 `id` 不以 `"GLT_Menu"` 开头则拒绝（防止越权操作内置项）；移除后调用 `GLTf_rebuildMenu` 重建菜单
- **被调用点**：第三方工具通过 CIW 或脚本调用
- **调用点**：`GLTf_extRemoveById`、`GLTf_rebuildMenu`
