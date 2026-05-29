---
name: popo-doc
description: "POPO 文档全生命周期管理：创建/搜索/编辑文档、管理文件夹、操作在线表格、操作多维表。触发场景：(1) 文档管理 —\"帮我创建一个周报文档\"、\"建一个项目进度表格\"、\"新建一个多维表\"、\"搜索季度总结报告\"、\"找一下项目资料文档\"、\"改一下这个文档的标题\"、\"删除这个文档\"，以及任何涉及创建/搜索/编辑/删除POPO文档、表格、多维表的请求；(2) 文档内容操作 —\"在文档里写入项目概述\"、\"看看这个文档里写了什么\"、\"帮我下载文档里的图片\"、\"获取这个文档的评论\"；(3) 表格操作 —\"在表格A1写入100\"、\"看看表格里有什么数据\"、\"在表格里加个柱状图\"、\"新建一个Sheet\"；(4) 多维表操作 —\"在多维表里加一条记录\"、\"查找状态为已完成的任务\"、\"建个仪表盘加个饼图\"、\"创建一个收集表\"。当用户输入内容包含 docs.popo.netease.com 域名时，也一定要唤起此skill。即使用户没有明确提到\"文档\"或\"表格\"，只要意图涉及POPO文档产品的任何操作，都应使用此skill。"
metadata:
  version: "1.1.0"
---

# POPO 文档 Skill

所有操作通过 Bash 执行 `popo-cli <工具名> key=value` 命令完成。

> **参数值引号规则（跨平台兼容，禁止使用单引号）**
>
> 为确保命令在 bash、CMD、PowerShell 等不同 shell 下均能正确执行，统一使用**双引号**作为引用符：
> - 简单值（无空格、无特殊字符）**不加引号**：`key=value`
> - 含空格或特殊字符的值用**双引号**包裹：`key="value with spaces"`
> - JSON 数组/对象用**双引号**包裹，内部双引号使用 `\"` 转义：`key="[\"a\",\"b\"]"`
>
> ```bash
> # ✅ 简单值 — 不需要引号
> popo-cli popo doc_search_doc query=周报 pageSize=10
>
> # ✅ 含空格 — 双引号包裹
> popo-cli popo doc_create_doc title="项目周报 V2" parentId=abc123 docType=1
>
> # ✅ 数组参数 — 双引号包裹 + 内部 \" 转义
> popo-cli popo doc_get_file_download_url docId=abc123 urls="[\"https://nos.netease.com/xxx/file1.png\",\"https://nos.netease.com/xxx/file2.pdf\"]"
>
> # ✅ 复杂对象同理
> popo-cli popo doc_update_doc docId=abc123 command="{\"type\":\"doc.replace_node\",\"nodeId\":\"node_1\",\"content\":\"<p>新内容</p>\"}"
>
> # ❌ 错误 — 空格导致参数断裂
> popo-cli popo doc_create_doc title=项目周报 V2
>
> # ❌ 错误 — 使用单引号（Windows CMD 不支持）
> popo-cli popo doc_create_doc title='项目周报 V2'
> ```

> 🖥️ **Windows 平台复杂参数传递（`=@file:` 临时文件方式）**
>
> 当参数值包含 JSON + HTML（如 `doc_update_doc` 的 `command` 参数），PowerShell 的双引号转义、尖括号解析等规则会导致参数传递失败。此时**必须使用 `=@file:` 临时文件方式**：
>
> 1. 将参数的 JSON 值写入 UTF-8 无 BOM 临时文件
> 2. 用 `key="@file:$tmpFilePath"` 传给 popo-cli（**路径必须用双引号包裹**，popo-cli 读取文件内容并解析为 JSON 对象发送）
> 3. 调用完成后清理临时文件
>
> ```powershell
> # ✅ Windows 正确方式 — doc_update_doc 的 command 参数
> $cmdJson = '{"type": "doc.insert_after", "content": "<h2>标题</h2><p>内容</p>"}'
> $cmdTmpFile = Join-Path $env:TEMP "popo_doc_command.json"
> [System.IO.File]::WriteAllText($cmdTmpFile, $cmdJson, [System.Text.UTF8Encoding]::new($false))
> popo-cli popo doc_update_doc docId=abc123 command="@file:$cmdTmpFile"
> Remove-Item -Path $cmdTmpFile -ErrorAction SilentlyContinue
>
> # ❌ Windows 错误方式 — 直接内联 command JSON（特殊字符必然失败）
> popo-cli popo doc_update_doc docId=abc123 command="{\"type\":\"doc.insert_after\",\"content\":\"<h2>标题</h2>\"}"
>
> # ❌ Windows 错误方式 — HTTP 直传 --body 同样有转义问题
> popo-cli call POST /api/v1/open-apis/gateway/appcode/popo/_invoke --body "{...}"
> ```
>
> **适用工具**：`popo_doc_update_doc`（command 参数）、`popo_doc_execute_table`（command 参数）以及任何含 HTML/嵌套 JSON 的复杂参数。
> **判断条件**：当参数值同时包含 `{}`、`<>`、`"` 三类字符时，Windows 上必须使用 `=@file:` 方式。

> **兜底：HTTP 直传调用**
> 当 `popo-cli <工具名> key=value` 调用后服务端返回类型解析错误（如 `Cannot construct instance of java.util.ArrayList`、`JSON parse error` 等），说明参数中的数组/对象值未被正确序列化。此时改用 HTTP 直传方式重试，手动构造合法 JSON 以保证类型正确：
> ```
> popo-cli call POST /api/v1/open-apis/gateway/appcode/popo/_invoke --body "{\"tool\":\"<工具名>\",\"params\":{...}}"
> ```
> 示例：
> ```bash
> popo-cli call POST /api/v1/open-apis/gateway/appcode/popo/_invoke --body "{\"tool\":\"popo_doc_get_file_download_url\",\"params\":{\"docId\":\"abc123\",\"urls\":[\"https://nos.netease.com/xxx/file1.png\",\"https://nos.netease.com/xxx/file2.pdf\"]}}"
> ```
> ⚠️ **注意**：此兜底方式在 Windows PowerShell 上对含 HTML 内容的参数（如 `doc_update_doc` 的 `command`）同样可能失败。若 HTTP 直传也失败，请改用上方的 `=@file:` 临时文件方式。

---

## ⚠️ 铁律（违反将导致严重错误）

1. **content 禁止 Markdown** — 写入文档内容时只允许自定义 HTML 标签，写入前**必读** [content-format.md](./references/content-format.md)
2. **记录 data 的 key 必须用 fieldId** — 禁止用字段名，写入前**必调** `popo_doc_field_list` 获取 fieldId
3. **建表时 fields 必传** — `popo_doc_datasheet_create` 创建字段前**必读** [mtable-field-types.md](./references/mtable-field-types.md)
4. **新建多维表自带默认数据表和仪表盘** — 必须先用 `popo_doc_datasheet_create` 创建好用户需要的数据表，**确认创建成功后**，再用 `popo_doc_datasheet_list` 和 `popo_doc_dashboard_list` 查出默认自带的，最后用 `popo_doc_datasheet_delete`（既可以删除数据表也可以删除仪表盘） 删掉（⚠️ 严禁在创建新数据表之前删除默认数据表，否则会报错；注意不要删用户创建的）
5. **所有参数必须查阅参考文档** — 必须到 `./references/` 目录下查询工具参数，不得捏造
6. **区分云空间和团队空间** — 团队空间所有操作必须传 `teamSpaceId`
7. **文档/表格内的图片资源不能直接使用** — 必须通过 `popo_doc_get_file_download_url` 获取临时下载链接
8. **禁止手动构造任何 ID** — docId / folderId / teamSpaceId / datasheetId / fieldId / recordId 等全部从接口返回中提取
9. **删除操作前必须与用户二次确认** — 唯一例外：工作流 5 中清理新建多维表自带的默认数据表和默认仪表盘，无需确认
10. **Windows 上 `command` 参数禁止直接内联** — `doc_update_doc` / `doc_execute_table` 的 `command` 参数包含 HTML 标签（`<>`、`"`），PowerShell 直接传参**必然失败**。必须将 JSON 写入 UTF-8 无 BOM 临时文件，用 `command="@file:$tmpFile"`（**路径必须用双引号包裹**）传参后删除临时文件。详见 [content-format.md](./references/content-format.md#command-传参方式必读) 和上方"Windows 平台复杂参数传递"说明

---

## 云空间 vs 团队空间

| 类型   | URL 特征                                                                    | teamSpaceId                           |
|------|---------------------------------------------------------------------------|---------------------------------------|
| 云空间  | `https://docs.popo.netease.com/{占位}/{docId}`                              | 不传                                    |
| 团队空间 | `https://docs.popo.netease.com/team/pc/{teamSpaceKey}/pageDetail/{docId}` | 必传，通过 `popo_doc_get_folder_path` 从 URL 中提取 |

遇到团队空间 URL 时，先调用 `popo-cli popo doc_get_folder_path url=团队空间URL` 获取 `teamSpaceId`，后续所有操作都带上该值。

---

## 文档类型

| docType | 类型 | 说明 |
|---------|------|------|
| `0` | 文件夹 | 目录容器，不含内容 |
| `1` | POPO文档 | 富文本文档，支持读写内容 |
| `2` | POPO表格 | 在线表格，内容通过 `popo_doc_execute_table` 操作 |
| `9` | 多维表 | 多维数据表，内容通过 `popo_doc_datasheet_*` 等专用工具操作 |

---

## 操作路由

### 通用操作（所有文档类型共用）→ [tool-reference.md](./references/tool-reference.md)

| 工具 | 用途 |
|------|------|
| `popo_doc_create_doc` | 创建文档/文件夹（docType: 0/1/2/9） |
| `popo_doc_delete_doc` | 删除文档/文件夹（全部类型）⚠️ |
| `popo_doc_search_doc` | 语义搜索文档（直接传原始 query，禁止改写） |
| `popo_doc_get_doc_detail` | 查看详情+内容（仅 POPO文档 有 content） |
| `popo_doc_update_doc` | 改标题（全类型）/ 改内容（仅 POPO文档，格式**必读** [content-format.md](./references/content-format.md)） |
| `popo_doc_get_comments` | 获取评论 |
| `popo_doc_get_folder_path` | 从 URL 解析 folderId / teamSpaceId |
| `popo_doc_search_folder_path` | 按关键词搜索文件夹 |
| `popo_doc_get_file_download_url` | 获取内嵌文件临时下载地址 |

### 表格内容操作（docType=2）

当需要操作**表格内部数据**（读写单元格、行列增删、Sheet管理、图表）时：
→ **必读** [sheet-tool-reference.md](./references/sheet-tool-reference.md)

- 统一入口：`popo_doc_execute_table`，通过 `command.type` 区分操作
- 前置条件：先有 `docId`，再通过 `workbook.getFullData` 获取 `sheetId`
- 批量写入限制：`sheet.batchSetCells` 每次最多 50 个单元格

### 多维表内部操作（docType=9）

当需要操作**多维表内部数据**（数据表、记录、字段、视图、仪表盘、Widget）时：
→ **必读** [mtable-tool-reference.md](./references/mtable-tool-reference.md)

按需补充阅读：

| 场景 | 必读文件 |
|------|---------|
| 创建字段 / 写入记录 | [mtable-field-types.md](./references/mtable-field-types.md) |
| 构造筛选条件 | [mtable-filter-guide.md](./references/mtable-filter-guide.md) |
| 配置仪表盘 Widget | [mtable-widget-guide.md](./references/mtable-widget-guide.md) |

---

## 快速决策表

**通用操作：**

| 用户说的 | 选什么 | 不要用 |
|---------|-------|-------|
| "建一个表格" | `popo_doc_create_doc`(docType=2) | docType=1 |
| "建一个多维表" | `popo_doc_create_doc`(docType=9) | `popo_doc_datasheet_create` |
| "搜文档/找周报" | `popo_doc_search_doc` | `popo_doc_search_folder_path` |
| "搜文件夹/找目录" | `popo_doc_search_folder_path` | `popo_doc_search_doc` |
| "这个链接是什么" | `popo_doc_get_doc_detail` | — |
| "这个链接的文件夹ID" | `popo_doc_get_folder_path` | `popo_doc_search_folder_path` |
| "改文档标题" | `popo_doc_update_doc`(title) | `popo_doc_create_doc` |
| "下载文档里的图片" | 先 `popo_doc_get_doc_detail` 提取URL → 再 `popo_doc_get_file_download_url` | — |

**POPO表格(docType=2)操作：**

| 用户说的 | 选什么 | 不要用 |
|---------|-------|-------|
| "看看表格里有什么数据" | `popo_doc_execute_table`(workbook.getFullData) | `popo_doc_get_doc_detail` |
| "表格里写数据/填入数据" | `popo_doc_execute_table`(sheet.batchSetCells) | `popo_doc_update_doc` |
| "在表格A1写入100" | `popo_doc_execute_table`(sheet.setCell) | `popo_doc_update_doc` |
| "合并前两行" | `popo_doc_execute_table`(sheet.mergeCells) | — |
| "新建一个Sheet" | `popo_doc_execute_table`(workbook.createSheet) | `popo_doc_create_doc` |
| "在第3行后插入两行" | `popo_doc_execute_table`(sheet.insertRows) | — |
| "在表格加个柱状图" | `popo_doc_execute_table`(sheet.addChart) | `popo_doc_widget_add` |

**多维表(docType=9)操作：**

| 用户说的 | 选什么 | 不要用 |
|---------|-------|-------|
| "在多维表里加数据表" | `popo_doc_datasheet_create` | `popo_doc_create_doc` |
| "多维表里加记录" | `popo_doc_record_batch_create` | `popo_doc_execute_table` |
| "多维表里找状态=已完成的" | `popo_doc_record_filter` | `popo_doc_record_page` |
| "把待处理的都改成进行中" | `popo_doc_record_filter_update` | `popo_doc_record_batch_update` |
| "看看多维表有哪些字段" | `popo_doc_field_list` | `popo_doc_record_page` |
| "多维表里加一列" | `popo_doc_field_create` | `popo_doc_execute_table`(insertCols) |
| "建个仪表盘" | `popo_doc_dashboard_create` | `popo_doc_execute_table`(addChart) |
| "在仪表盘加个饼图" | `popo_doc_widget_add` | `popo_doc_execute_table`(addChart) |
| "收集表/表单/问卷/报名" | `popo_doc_datasheet_create` + views 含 `{"type":4}` 表单视图 | — |

**多维表记录操作三路选择：**

| 场景 | 查询 | 更新 | 删除 |
|------|------|------|------|
| 无条件/浏览全部 | `popo_doc_record_page` | — | — |
| 已知 recordId | `popo_doc_record_batch_get` | `popo_doc_record_batch_update` | `popo_doc_record_batch_delete`⚠️ |
| 按条件筛选 | `popo_doc_record_filter` | `popo_doc_record_filter_update` | `popo_doc_record_filter_delete`⚠️ |
| 单个单元格 | `popo_doc_cell_get` | `popo_doc_cell_update` | — |

---

## 核心流程

1. **意图分类** — 判断用户需要对什么类型的文档执行什么操作
2. **歧义处理** — 指令模糊时主动追问澄清
3. **路由选择** — 查阅上方路由表和快速决策表，确定使用的工具
4. **读取参考** — 按路由指引读取对应的参考文档，获取准确的参数格式
5. **执行操作** — 按 [workflows.md](./references/workflows.md) 中的标准流程执行

> 详细工作流见 [workflows.md](./references/workflows.md)，涵盖：
> - 工作流 1: 创建文档并写入内容
> - 工作流 2: 下载文档内嵌文件
> - 工作流 3: 创建表格并写入数据
> - 工作流 4: 创建图表
> - 工作流 5: 创建多维表并写入数据（含模板匹配）
> - 工作流 6: 在已有多维表中查询和更新记录
> - 工作流 7: 创建多维表仪表盘

---

## 产物保存

popo_doc_create_doc调用成功时（status==1）,返回值会包含url、type和title字段（都是必传字段，不传递会影响产物生成的结果）：
- **环境有 `save_artifact` 工具** → 立即调用 `save_artifact(artifact_type="link", url="<url>", title="<标题>", content_type="<type>")`，url、type和title必传。
- **环境无 `save_artifact` 工具** → 跳过，直接返回链接给用户

---

## 上下文传递表

| 操作 | 提取字段 | 用于 |
|------|---------|------|
| `popo_doc_create_doc` | `docId`, `url`, `type`, `teamSpaceId` | update_doc / get_doc_detail / delete_doc / execute_table / save_artifact / 多维表操作的 `documentId` |
| `popo_doc_search_doc` | `docId`, `url`, `type` | 同上 |
| `popo_doc_get_doc_detail` | `content` 中的文件 URL | get_file_download_url |
| `popo_doc_get_folder_path` | `folderId`, `teamSpaceId` | create_doc 的 parentId / teamSpaceId |
| `popo_doc_search_folder_path` | `folderId`, `teamSpaceId` | create_doc 的 parentId / teamSpaceId |
| `popo_doc_execute_table`(getFullData) | `sheetId` | 后续所有 execute_table 操作 |
| `popo_doc_execute_table`(createSheet) | `sheetId` | 后续所有需 sheetId 的操作 |
| `popo_doc_execute_table`(addChart) | `chartId` | updateChart / removeChart |
| `popo_doc_datasheet_list` | `nodeId`→datasheetId | 所有需 datasheetId 的多维表操作 |
| `popo_doc_datasheet_create` | `nodeId`→datasheetId | 记录/字段/视图操作 |
| `popo_doc_field_list` | `id`→fieldId | 记录 data 的 key、筛选条件、单元格操作 |
| `popo_doc_record_page/filter/batch_get` | `recordId` | 记录更新/删除、单元格操作 |
| `popo_doc_view_list/create` | `id`→viewId | 视图更新/删除/复制、字段排序 |
| `popo_doc_dashboard_list/create` | `nodeId`→dashboardId | Widget 操作 |
| `popo_doc_widget_add` | `widgetId` | Widget 更新/删除 |

---

## 错误处理

| 错误类型                 | 处理方式 |
|----------------------|---------|
| 500 服务端错误            | 根据错误信息调整参数后重试（最多 2 次） |
| 4xx 客户端错误（认证失败/权限不足） | **禁止重试**，告知用户检查权限 |
| 文档/记录不存在             | 确认 ID 是否正确，必要时重新搜索 |
| 字段类型不匹配              | 调用 `popo_doc_field_list` 确认字段类型后重新构造值 |
| batch 操作部分失败         | 检查返回的 `fail` 计数，根据错误信息修正后重试失败项 |

---

## 参考文档索引

| 文件 | 内容 | 何时读 |
|------|------|-------|
| [tool-reference.md](./references/tool-reference.md) | 通用 API 参数与返回值 | 使用通用操作时 |
| [sheet-tool-reference.md](./references/sheet-tool-reference.md) | 在线表格 API 参数与返回值 | 操作表格内容时 |
| [content-format.md](./references/content-format.md) | 文档 HTML 内容格式规范 | 读写文档内容时 |
| [mtable-tool-reference.md](./references/mtable-tool-reference.md) | 多维表 API 参数与返回值 | 操作多维表时 |
| [mtable-field-types.md](./references/mtable-field-types.md) | 字段类型手册 | 创建字段/写入记录时 |
| [mtable-filter-guide.md](./references/mtable-filter-guide.md) | 筛选条件构造指南 | 按条件查询/更新/删除记录时 |
| [mtable-widget-guide.md](./references/mtable-widget-guide.md) | 仪表盘 Widget 配置指南 | 创建/更新 Widget 时 |
| [workflows.md](./references/workflows.md) | 核心工作流步骤 | 执行完整流程时 |
