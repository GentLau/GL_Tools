# P-008 · 主项目按 SPEC-2026-12-16-r5 执行“第一天干净设计”重构与减法收口

| 字段 | 值 |
|---|---|
| 级别 | P1 |
| 归属 | 主设计 |
| 当前责任人 | 主设计 |
| 状态 | 待实现 |
| 位置 | src/frontend/、src/backend/、src/utils/、test/tb/、tools/ |
| 首报 | 2026-12-16 |
| 最近更新 | 2026-12-16 |

## 现象

项目确立了全工程（特别是主项目）最高开发铁律：**不留历史兼容、不做妥协（包括旧版配置格式、旧接口空壳参数与旧测试桩）、干净卫生实现（像第一天就是这样设计）、减法为主、严禁补丁式实现**。当前主项目源码存在位置元组编解码补丁、大量纯透传包装函数、重复目录/路径/hint 逻辑、4 处真实边界偏差以及双装配脚本漂移，需一次性治本重构收口。

## 复现步骤

1. 对照 `SPEC-2026-12-16-r5`（4 份 Normative Spec）核对 `src/` 全仓代码与 `tools/` 装配脚本。
2. 对照 `P-006` 调研报告中的重复代码与冗余包装清单。

## 证据

- `doc3 §3` 已将主配置条目升级为具名记录（磁盘与内存同构），旧位置元组与 `src/utils/u_persistence_codec.il` 不再需要。
- `doc4 §1/§2.1` 已移除 `GLT_addMenuItem` 与菜单节点中的空壳 `enabled` 字段。
- `P-006` 调研指出：`f_widget_wrappers.il` 存在 36+ 个纯字段路径单行透传包装（原仅因怕动旧 TB 桩而保留）；`b_file_io.il` 与 `b_persistence.il` 重复实现了递归建目录；存在多处父路径提取、hint 刷新与选中项映射重复、死函数与废弃回调注释；`tools/ftp/assemble.py` 与 `tools/wsl/build.py` 存在 ORDER 与尾部初始化块漂移。

## 根因与修复方向（总指挥实施指令）

请 `主设计`（装配脚本部分协同 `运维`）按以下 4 项直接做减法重构，**严禁打补丁，严禁为旧配置或旧测试桩留兼容分支**：

### 1. 主配置全面具名同构（直接消灭位置下标与编解码补丁）
- 将 `skillSourceDirs`、`skillScripts`、`cmdPresets` 在内存与磁盘上统一改为 `doc3 §3.1–§3.4` 具名记录（`((key val) ...)`），全仓消灭 `nth()` 魔法下标。
- **直接删除 `src/utils/u_persistence_codec.il`** 及其对应旧单测；写盘前仅在 `b_persistence.il` 过滤掉非落盘键（若有），不保留任何旧位置元组兼容代码。
- `b_persistence.il` 读盘缺失 `logConfig` 或其子键时自动按默认值补齐，防止日志能力失效。

### 2. 彻底剥离冗余代码与机械包装（大做减法）
- **砍掉空壳字段**：从 `GLT_addMenuItem` 签名、菜单节点结构及菜单构建逻辑中彻底删除未使用的 `enabled` 字段。
- **剥离 `f_widget_wrappers.il` 机械包装**：将 36+ 个仅做单行 `GLTv_windowForm->configTab->...->value` 读写的包装函数收口为极简的通用表单字段读写/使能 helper（仅保留确有复用价值的文件/对话框薄封装）；**不必迁就旧测试桩，同步精简/重写受影响的 TB 桩**。
- **合并重复工具与微型碎文件**：
  - 合并 `b_file_io.il` 与 `b_persistence.il` 重复的递归建目录逻辑与 3 处父路径提取逻辑（统一归口一处）；
  - 抽取 3 处重复路径 hint 刷新与 3 处列表选中项映射为公共前端 helper；
  - 删除 `b_cmd.il` 无引用死函数与各文件废弃回调注释块；
  - 评估单消费者的微型 `u_cmd_support.il`、`u_validation.il`，如合并进对应模块更干净则直接内聚删除碎文件（保持 `Frontend → Backend → Utils` 单向依赖不变）。
- **保留底线**：不得恢复字段级 `?callback` 失焦规范化（`P-006` 实机已证明在 HI 下会触发事件死循环），仍坚持 Submit 入口统一规范化。

### 3. 治本修复主项目 4 处真实边界偏差
- `f_window_lifecycle.il`：窗口重载 `cmdPresets` 改按 **`(name, path)` 组合键**合并 `executionCount` 与 `lastModifiedTime`，彻底替代原行下标合并。
- `b_script.il`：脚本加载失败透传真实 `errset` 错误信息，不再丢弃并硬编码 `"load failed"`。
- `b_cmd.il`：补齐命令模式 `pathConflict + overwrite` 返回分支（消除可能返回 `nil` 的漏洞）。
- 核对 `Move to Skill`、单行/多行 CMD 冲突与 `Run` 逻辑干净一致，无死分支。

### 4. 收口双装配入口（协同 `运维`）
- 将 `tools/ftp/assemble.py` 与 `tools/wsl/build.py` 收口为**单一装配源/统一文件顺序与尾部初始化块**，消除两处手动同步漂移；重新生成 `release/GL_Tools.il`。

## 验证要求（给 `主测试`）

1. **测试随新设计同步重构**：删除对已淘汰位置元组、`u_persistence_codec.il`、空壳 `enabled` 与已剥离机械包装函数的旧断言，改按 `SPEC-2026-12-16-r5` 行为契约与新具名结构编写干净用例。
2. **必测项**：
   - 具名配置文件往返读写（含缺失 `logConfig` 子键自动补齐、`skillScripts` 不落盘运行期状态）；
   - `cmdPresets` 增删/重排后窗口重载按 `(name, path)` 正确保留 `executionCount`/`mtime`（不串项）；
   - `b_script` 加载失败返回真实错误文本；`b_cmd` 命令模式 `pathConflict + overwrite` 返回结构化结果；
   - Virtuoso `-nographE` 全量 TB 回归 0 FAIL，外加单文件装配体 `release/GL_Tools.il` 加载与基本初始化冒烟通过。

## 验收清单

- [ ] 主配置切换为 `doc3 §3` 具名结构，`u_persistence_codec.il` 已删除，无旧格式兼容残留
- [ ] 空壳 `enabled`、死函数、重复建目录/hint 逻辑与冗余机械包装已剥离干净
- [ ] 4 处边界偏差修复到位，双装配脚本已收口并重编 `release/GL_Tools.il`
- [ ] `主测试` 按新设计完成 TB 同步更新与全量回归（0 FAIL）后转 `销卡侧` 关闭

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
