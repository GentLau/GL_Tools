# P-007 · 实现插件数据注册表（GLT_reg* / GLT_registry.dat）与缓存目录接口（GLT_getCacheDir）

| 字段 | 值 |
|---|---|
| 级别 | P2 |
| 归属 | 主设计 |
| 当前责任人 | 主设计 |
| 状态 | 待实现 |
| 位置 | src/backend/、src/frontend/f_ext_interface.il、test/tb/ |
| 首报 | 2026-12-16 |
| 最近更新 | 2026-12-16 |

## 现象

新版规范 `SPEC-2026-12-16-r5` 为插件提供两类正交存储接口：(1) 轻量化持久化键值注册表（`GLT_regGet` / `GLT_regSet` / `GLT_regRemove` / `GLT_regKeys`，独立落盘 `<configDir>/GLT_registry.dat`）；(2) 插件共享临时缓存目录入口 `GLT_getCacheDir()`（将配置中的 `cacheDir` 绝对化并自动建目录对外暴露）。现需按“第一天干净设计、减法优先、不做补丁式实现”原则完成实现与测试。

## 复现步骤

1. 查阅 `spec/design-concepts/3-后端接口与持久化格式.md` §3.5（`GLT_registry.dat` 磁盘格式与可序列化值白名单）。
2. 查阅 `spec/design-concepts/4-公开API与插件扩展规范.md` §1 与 §5（`GLT_getCacheDir` 与 `GLT_reg*` 契约、`"GLT/"` 保留前缀规则）。

## 证据

- `SPEC-2026-12-16-r5` 已将 `GLT_getCacheDir()`、`GLT_reg*` 4 个公开 API 与 `<configDir>/GLT_registry.dat` 磁盘格式定案写入 Normative Spec，并已同步至 `report/` 插件开发指南。

## 根因与修复方向

1. **后端注册表存储**：实现 `<configDir>/GLT_registry.dat`（非 `.il` 后缀）的 S-expression 读写、递归建父目录、可序列化值白名单校验（允许 `string`/`integer`/`float`/`t`/`nil`/`symbol`/纯嵌套 `list`，拒绝 `dbObject`/句柄/函数/`table`/`defstruct`）及异常隔离。
2. **公开 API 层**：
   - `GLT_getCacheDir()`：按 `configFilePath` 所在目录将生效配置中的 `cacheDir` 绝对化（保证尾随 `/`），不存在时自动递归创建，失败返回 `nil`；
   - `GLT_regGet(key @optional default)`、`GLT_regSet(key value)`、`GLT_regRemove(key)`、`GLT_regKeys(@optional prefix)`：校验非空字符串键与 `"GLT/"` 外部写入拦截，写/删操作即时落盘且不耦合配置窗口 Submit/Cancel。
3. **测试与装配**：按新契约编写干净的 TB 单测，同步更新装配清单后交 `主测试` 回归。

## 验收清单

- [ ] `GLT_getCacheDir()`、`GLT_regGet` / `GLT_regSet` / `GLT_regRemove` / `GLT_regKeys` 符合 `SPEC-2026-12-16-r5`（`doc3 §3.5` 与 `doc4 §5`）
- [ ] `GLT_registry.dat` 独立落盘于主配置同级目录，不污染主配置，不被 `Scan & Add` 误扫
- [ ] 补齐对应 TB 用例并通过全量回归，由 `主测试` 复验后转 `销卡侧` 关闭

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
