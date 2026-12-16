# P-007 · 实现插件轻量化数据注册表（GLT_reg* API 与 GLT_registry.dat）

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

新版规范 `SPEC-2026-12-16-r4` 已新增插件轻量化数据注册表设计（无身份代存扁平键值表），为第三方与内置插件提供独立的持久化键值存储能力，避免插件各自维护配置文件或污染主配置。现需按规范完成实现与单测覆盖。

## 复现步骤

1. 查阅 `spec/design-concepts/3-后端接口与持久化格式.md` §3.5（`GLT_registry.dat` 磁盘格式与可序列化值白名单）。
2. 查阅 `spec/design-concepts/4-公开API与插件扩展规范.md` §1 与 §5（`GLT_regGet`、`GLT_regSet`、`GLT_regRemove`、`GLT_regKeys` 行为契约与 `"GLT/"` 保留前缀规则）。

## 证据

- `SPEC-2026-12-16-r4` 已将 `GLT_reg*` 4 个公开 API 与 `<configDir>/GLT_registry.dat` S-expression 磁盘格式写入 Normative Spec。

## 根因与修复方向

1. **后端持久化层**：实现 `<configDir>/GLT_registry.dat` 的 S-expression 读写、递归建父目录、可序列化值白名单校验（允许 `string`/`integer`/`float`/`t`/`nil`/`symbol`/纯嵌套 `list`，拒绝 `dbObject`/句柄/函数/`table`/`defstruct`）及异常隔离。
2. **公开 API 层**：实现 `GLT_regGet(key @optional default)`、`GLT_regSet(key value)`、`GLT_regRemove(key)`、`GLT_regKeys(@optional prefix)`，校验非空字符串键与 `"GLT/"` 外部写入拦截，写/删操作即时落盘且不耦合配置窗口 Submit/Cancel。
3. **测试与装配**：补充对应 TB 单元测试（含往返读写、非法类型拦截、`"GLT/"` 保留前缀拦截、不存在文件空表回退与损坏文件容错），同步装配脚本清单后交 `主测试` 回归。

## 验收清单

- [ ] `GLT_regGet` / `GLT_regSet` / `GLT_regRemove` / `GLT_regKeys` 符合 `SPEC-2026-12-16-r4`（`doc3 §3.5` 与 `doc4 §5`）
- [ ] `GLT_registry.dat` 独立落盘于主配置同级目录，不污染主配置，不被 `Scan & Add` 误扫
- [ ] 补齐对应 TB 用例并通过全量回归，由 `主测试` 复验后转 `销卡侧` 关闭

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
