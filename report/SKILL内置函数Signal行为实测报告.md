# SKILL 内置函数 Signal 行为实测报告（最终版 v8）

> 日期：2026-06-17
> 环境：WSL2 AlmaLinux-8, Virtuoso IC6.1.8-64b.500.34 (-nograph + -replay)
> 脚本：[verify_builtin_signals_v8.il](../tb/nanotest/verify_builtin_signals_v8.il)
> 输入覆盖：11 个目录×3 种文件权限 + 不存在路径 + 错误类型 + `""` 空串 + `nil`

---

## 一、测试矩阵

### 输入分类

| 类别 | 含义 | 示例 |
|------|------|------|
| **存在** | 路径指向真实文件/目录 | `dir_rw/f_644.txt`, `dir_ro/` |
| **不存在** | 父目录存在但目标不存在 | `dir_rw/_NO_FILE_` |
| **不存在父** | 父目录也不存在 | `/_NO_ROOT_/x.il` |
| **类型错** | 对文件调目录函数 / 对目录调文件函数 | `isDir(f_644.txt)`, `isFile(dir_rw)` |
| **空串** | `""` | |
| **nil** | `nil` | |

### 判定规则

```lisp
errset(f() nil) → (val)   ; 成功 (if(r) 判定)
errset(f() nil) → nil     ; signal (errset.errset 含详情)
```

---

## 二、逐函数完整结果

### 2.1 `isFile(path)` — 文档：t/nil

| 输入 | 结果 | errset.errset |
|------|:--:|------|
| 755目录+644文件 | t | — |
| 755目录+444文件 | t | — |
| 755目录+000文件 | **t** | — |
| 555目录+644文件 | t | — |
| 555目录+444文件 | t | — |
| 555目录+000文件 | **t** | — |
| 000目录+任意文件 | nil | — |
| 不存在文件(存在父目录) | nil | — |
| 不存在父目录 | nil | — |
| 目录路径 | nil | —(目录不是文件) |
| `""` 空串 | nil | — |
| **`nil`** | **SIGNAL** | `"argument #1 should be either a string or a symbol"` |

**文档对照**：文档说 t/nil，未提 signal。实测 `nil` 输入时 signal——属于参数类型错误，合理。

---

### 2.2 `isDir(path)` — 文档：t/nil

| 输入 | 结果 |
|------|:--:|
| 755 目录 | t |
| 555 目录 | t |
| 000 目录 | **t** |
| 不存在目录 | nil |
| 不存在父目录 | nil |
| 文件路径 | nil |
| `""` 空串 | nil |
| **`nil`** | **SIGNAL** `"argument #1 should be either a string or a symbol"` |

**文档对照**：完全一致。`nil` 输入 signal 属于参数校验。

---

### 2.3 `getDirFiles(path)` — 文档："Signals an error if ... is inaccessible"

| 输入 | 结果 |
|------|:--:|
| 755 目录 | 文件列表 |
| 555 目录 | 文件列表 |
| **000 目录** | **SIGNAL** `"nonexistent or permission denied"` |
| 不存在目录 | **SIGNAL** `"nonexistent or permission denied"` |
| 不存在父目录 | **SIGNAL** |
| **文件路径** | **SIGNAL** `"not a directory"` |
| `""` 空串 | **SIGNAL** `"nonexistent or permission denied"` |
| `nil` | **SIGNAL** `"argument #1 should be either a string or a symbol"` |

**文档对照**：完全一致。`getDirFiles` **永远不返回 nil**——成功返回列表，失败 signal。

---

### 2.4 `infile(path)` — 文档：port/nil

| 输入 | 结果 |
|------|:--:|
| 755目录+644文件 | port |
| 755目录+444文件 | port |
| 755目录+000文件 | nil |
| 555目录+644文件 | port |
| 555目录+000文件 | nil |
| 000目录+任意文件 | nil |
| 不存在文件 | nil |
| 不存在父目录 | nil |
| **目录路径** | **port!** — infile 可以打开目录 |
| `""` 空串 | nil |
| `nil` | **SIGNAL** `"argument #1 should be either a string or a symbol"` |

**文档对照**：一致。新增发现：`infile(dir)` 返回 port——目录也可以被 `infile` 打开。

---

### 2.5 `outfile(path, "w")` — 文档：port/nil

| 输入 | 结果 |
|------|:--:|
| 755目录+新文件名 | port |
| 555目录+新文件名 | nil |
| 000目录+新文件名 | nil |
| 不存在父目录 | nil |
| 目录路径 | nil |
| `""` 空串 | nil |
| `nil` | **SIGNAL** `"argument #1 should be either a string or a symbol"` |

**文档对照**：一致。权限不足返回 nil，不 signal。

---

### 2.6 `fileTimeModified(path)` — 文档：x_time/nil

| 输入 | 结果 |
|------|:--:|
| 755目录+644文件 | timestamp |
| 755目录+444文件 | timestamp |
| 755目录+**000文件** | **timestamp** |
| 555目录+644文件 | timestamp |
| 555目录+**000文件** | **timestamp** |
| 000目录+任意文件 | nil |
| 不存在文件 | nil |
| 不存在父目录 | nil |
| **目录路径** | **timestamp** — 目录也有 mtime |
| `""` 空串 | nil |
| `nil` | **SIGNAL** `"argument #1 should be a string"` |

**文档对照**：一致。文档说"no file found→nil"，未提及权限，实测也是 nil。

---

### 2.7 `deleteFile(path)` — 文档："signals an error if you do not have permission"

| 输入 | 结果 |
|------|:--:|
| 755目录+644文件 | t（删除成功） |
| 755目录+**444文件** | **t（文件权限无关）** |
| 555目录+644文件 | **SIGNAL** `"permission denied"` |
| 555目录+000文件 | **SIGNAL** `"permission denied"` |
| 000目录+任意文件 | nil（找不到文件） |
| 不存在文件(存在父目录) | nil |
| 不存在父目录 | nil |
| **目录路径** | **SIGNAL** `"directory not empty"` |
| `""` 空串 | nil |
| `nil` | **SIGNAL** `"argument #1 should be either a string or a symbol"` |

**文档对照**：一致。文档 `nil` 行写 "or signals an error"——实际是"能遍历到 + 无 w = signal；遍历不到 = nil"。

---

### 2.8 `createDir(path)` — 文档："an error is signaled" on permission/no-parent

共测试 **22 个场景**（脚本：`_cd_final.il`）：

| 场景 | 输入 | 结果 |
|------|------|:--:|
| 成功—可写父目录 | `dir_rw[755]/_UNIQ1_` | ✅ t |
| 成功—子目录可写 | `ro_sub_rw[755]/_UNIQ1_` (555 父中的 755 子) | ✅ t |
| 成功—相对路径 | `./_UNIQ_REL_` | ✅ t |
| 已存在 | `dir_rw[755]/_UNIQ1_` (重复) | nil |
| 无 w (555 父) × 3 | `dir_ro[555]/`, `rw_sub_ro[555]/`, `ro_sub_ro[555]/` | nil |
| 无 x (000 父) × 3 | `dir_na[000]/`, `rw_sub_na[000]/`, `ro_sub_na[000]/` | nil |
| **深层父缺失** × 4 | `rw/deep/missing`, `ro/deep/missing`, `na/deep/missing`, `/_NO_ROOT_/a/b/c` | **nil** |
| 文件做父目录 × 2 | `rw/f_644.txt/sub`, `ro/f_644.txt/sub` | nil |
| 空串 | `""` | nil |
| nil | `nil` | **SIGNAL** `"argument #1 should be either a string or a symbol"` |

**文档对照**：⚠️ **文档说"if the directory cannot be created because you do not have permission... or a parent directory does not exist, an error is signaled"——实测 4 个深层父缺失场景全部返回 nil，不 signal。createDir 不会递归创建目录（非 `mkdir -p`），父目录缺失时静默返回 nil。** IC6.1.8 实现与文档不一致。

---

### 2.9 `renameFile(old, new)` — 文档："throws an error"

| 输入 | 结果 |
|------|:--:|
| 755目录+新文件 | t |
| 555目录+文件 | **SIGNAL** `"permission denied"` |
| 000目录+文件 | nil |
| 源文件不存在 | nil |
| 目标父目录不存在 | nil |
| **源是目录** | nil ← 不 signal |
| `""` 源/目标 | nil |
| `nil` 源/目标 | **SIGNAL** |

**文档对照**：一致。"throws an error"特指无写权限场景。

---

### 2.10 `load(path)` — 文档：仅返回 t，错误 signal

| 输入 | 结果 | 错误消息 |
|------|:--:|------|
| 有效 .il 文件(tb_ro) | t | — |
| .il 文件但坏语法(755/555) | **SIGNAL** | `"error while loading file - ... at line 1"` |
| .il 文件在 000 目录 | **SIGNAL** | `"can't access file"` |
| .txt 文件 | **SIGNAL** | `"error while loading file"` |
| 不存在文件 | **SIGNAL** | `"can't access file"` |
| **目录路径** | **t!** | — |
| `""` 空串 | **SIGNAL** | `"bad file name"` |
| `nil` | **SIGNAL** | `"argument #1 should be a string"` |

**文档对照**：一致。**两种错误消息区分了"不可访问"和"内容无效"**。

---

## 三、Signal 速查表

| 函数 | 会 signal？ | 触发条件 |
|------|:--------:|---------|
| `isFile` | ⚠️ 仅 nil 输入 | 参数类型错误 |
| `isDir` | ⚠️ 仅 nil 输入 | 参数类型错误 |
| `getDirFiles` | ⚠️ **始终** | 目录不可访问/不存在/文件/空串/nil |
| `infile` | ⚠️ 仅 nil 输入 | 参数类型错误 |
| `outfile` | ⚠️ 仅 nil 输入 | 参数类型错误 |
| `fileTimeModified` | ⚠️ 仅 nil 输入 | 参数类型错误 |
| `deleteFile` | ⚠️ | 有x无w/目录/nil输入 |
| `createDir` | ❌ **从不** | — |
| `renameFile` | ⚠️ | 有x无w/nil输入 |
| `load` | ⚠️ **始终** | 不可访问/语法错/空串/nil |

---

## 四、源码审计

| 源码位置 | 调用 | 会 signal？ | errset | 结论 |
|---------|------|:--------:|:----:|------|
| b_file_io:20 | isFile | ❌ | ✅ | 安全网 |
| b_file_io:38 | fileTimeModified | ❌ | ✅ | 安全网 |
| b_file_io:62 | infile | ❌ | ✅ | 安全网 |
| b_file_io:106 | outfile | ❌ | ✅ | 安全网 |
| b_file_io:152 | **deleteFile** | ⚠️ | ✅ | 必要 |
| b_script:33 | **getDirFiles** | ⚠️ | ✅ | 必要 |
| b_script:43 | isFile | ❌ | ❌ | 安全 |
| b_script:105 | **load** | ⚠️ | ✅ | 必要 |
| b_log:57 | infile | ❌ | ❌ | 安全 |
| b_log:66 | outfile | ❌ | ✅ | 安全网 |
| b_log:77 | **renameFile** | ⚠️ | ✅ | 必要 |
| b_persist:21 | isFile | ❌ | ❌ | 安全 |
| b_persist:28 | infile | ❌ | ❌ | 安全 |
| b_persist:114 | outfile | ❌ | ✅ | 安全网 |
| b_persist:143 | createDir | ❌ | ✅ | 安全网 |
| b_cmd:364 | **load** | ⚠️ | ✅ | 必要 |

**全部 16 处调用审计通过。**
