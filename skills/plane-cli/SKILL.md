---
name: plane-cli
description: >
  Operate the Plane task management system through plane-cli. Triggers on $plane-cli, /plane-cli,
  $plane, /plane, $任务系统, /任务系统, and natural-language requests to search, read, create, update,
  comment on, or organize Plane work items (任务/工单), parent/sub-issue hierarchies, issue relations
  (blocking/blocked_by/relates_to/…), notifications, inline images, file attachments, modules,
  cycles, states, labels, links, estimates, and intake items.
metadata:
  requires:
    bins: ["plane-cli"]
  cliHelp: "plane-cli --help"
---

# Plane CLI（任务系统）

Plane 是团队任务系统。所有读写都通过 `plane-cli` 完成。命令、参数和输出形状以本机 `plane-cli --help` 及对应子命令 `--help` 为准，不要手拼 REST 请求。

标准 Plane API 负责所有读写与个人通知。只有显式打开 Pro（`enableProTaskApi` 或 `PLANE_ENABLE_PRO_TASK_API=true`）并同时配置了 `proBaseUrl` 与 `proPersonalToken` 时，跨项目搜索、工作区上下文和个人摘要才走 Pro 只读接口；Pro 永远只读，且绝不向 Pro 发送标准 `apiKey`。

## 核心行为策略

**先目录，后动作。** 项目 identifier、模块名、状态名都从本地 catalog 解析。缺缓存或缓存过期时，CLI 会自动刷新；创建或指派前仍应先跑一次 `plane-cli cache check --project IDENT`，确认当前目录状态。

**过期再拉，不要每次都拉。** 默认 TTL 为 3 天，配置在 `~/.config/plane-cli/config.json` 的 `catalogTtlDays`（或环境变量 `PLANE_CLI_CATALOG_TTL_DAYS`）。未过期直接复用，减少 API 次数与 token 消耗。

**对人说 key，对 CLI 说名字。** 和用户沟通使用 `PROJ-12` 这种任务 key、项目 identifier 和模块名，不要把内部 UUID 念给用户；CLI 会自动把名称解析为 ID。

**读宽、写准。** 模糊查找用 `plane-cli search`，精确定位某个任务用 `plane-cli issue get KEY`。创建任务默认必须带 `--project`、`--title`、`--start-date YYYY-MM-DD` 和 `--target-date YYYY-MM-DD`；能确定模块时一并带 `--module`。

**少回传。** CLI 默认输出精简 JSON。向用户转述时只保留 key、标题、状态、负责人、模块与必要结论，不要把整包原始 API JSON 贴进对话。

**写之前看一眼。** 更新或评论前先执行 `plane-cli issue get KEY`。状态、模块、负责人以 catalog 现名为准，不要猜测旧名。

**凭据与服务地址保密。** `baseUrl`、`proBaseUrl`、`apiKey`、`proPersonalToken` 仅保存在本机配置文件（`~/.config/plane-cli/config.json`，目录 `0700`、文件 `0600`）或本机环境变量中，禁止打印、回显或写入任何仓库文件与对话记录。

## 版本检查与升级约定

**定期检查新版本（默认每 3 天）。** `plane-cli` 在 `$home/update-check.json` 缓存最新版本检查结果，默认周期为 **3 天**（配置项 `updateCheckTtlDays` / 环境变量 `PLANE_CLI_UPDATE_CHECK_TTL_DAYS`，设为 `0` 关闭周期检查）：

1. **检查时机**：执行 `plane-cli cache check` 时，若超出周期，CLI 会自动附带一次短超时、非阻塞的版本检查摘要（`update` 字段）；也可主动运行 `plane-cli update check`（未过期读缓存）或 `plane-cli update check --force`（立即联网查询最新正式 `plane-cli-v*` Release，绝不携带 `PLANE_API_KEY`）。
2. **发现新版本先询问用户确认**：当 `update.updateAvailable === true` 时，简洁告知「当前版本 → 最新版本」与升级方式，并**先征得用户同意**；未经确认不得擅自覆盖本机全局 `plane-cli` 二进制。
3. **支持的升级方式**：
   - 一键校验升级（推荐，支持 macOS / Linux / Windows，自动校验 `.sha256` 并原子替换）：`plane-cli update apply`（可加 `--prefix DIR` 指定目录）；
   - Homebrew（macOS / Linux）：`brew upgrade plane-cli`；
   - Winget（Windows）：`winget upgrade --id RenderCoder.PlaneCLI --exact`。
4. **区分 CLI 与技能同步**：升级二进制后，同时提醒用户通过团队技能安装工具或 Agent 技能管理器更新 `plane-cli` 技能，确保指令约定与新子命令一致。
5. **弱网降级**：版本检查失败或限流时不得阻塞正常任务读写。

## 批处理协议

同类 Plane 操作按批次推进，避免把一个目标拆成大量工具回合。**批处理仅合并同一项目、同一权限边界、同一失败策略且互不依赖的操作**；涉及不同负责人、不同确认节点、不同项目或前一项写入决定后一项内容的操作必须分批。

### 固定阶段

1. **准备**：一次 `plane-cli cache check --project IDENT`；仅缓存缺失或过期时刷新。确认 CLI 语法时一次读取相关 `--help`，禁止用无参数或故意失败命令探测。
2. **读取与去重**：合并同类 `search`、`issue get`、`module list`、`relation list`；将候选 key 写入系统临时目录（如 `mktemp` 创建的临时文件），由单次脚本顺序或受限并发读取，只输出 key、标题、状态、负责人、模块与错误摘要。
3. **决策**：在内存或临时清单文件中完成去重、名称解析与差异计算，不要逐条询问或逐条汇报。
4. **写入**：合并同类且已获授权的写入。优先使用 CLI 原生批量参数（如 `issue relation create KEY --target KEY[,KEY...]`、`module add-issues`）；无批量参数时用受控清单脚本串行执行，禁止从搜索结果或错误输出动态生成额外写入。
5. **集中验收**：写入完成后统一回读所有受影响 key 与关系；仅在前一项回读决定后一项写入时提前验收。

### 批处理约束

- 长描述、评论和操作清单先写入临时文件（`mktemp`），通过安全引用传参（`--body "$(cat "$file")"`），用完即删；不要在命令行拼接超长文本或转义换行。
- 任一网络、权限、限流、参数或写后验收失败都必须停止后续同类写入、以非零状态退出并保留精确错误摘要，不得对失败项逐条盲重试。
- 最终汇报只列成功项、跳过项、失败项与明确下一步，不贴整包 JSON 或逐命令日志。

## 父子任务与任务关系

以本机 `plane-cli issue --help` / `plane-cli issue relation --help` 为准：

```text
plane-cli issue create --project PROJ --title TEXT --start-date YYYY-MM-DD --target-date YYYY-MM-DD --parent PROJ-12
plane-cli issue update PROJ-13 --parent PROJ-12
plane-cli issue update PROJ-13 --parent none

plane-cli issue relation list PROJ-12 [--type TYPE]
plane-cli issue relation create PROJ-12 --type TYPE --target PROJ-13[,PROJ-14...]
```

`TYPE` 为：`blocking` | `blocked_by` | `duplicate` | `relates_to` | `start_before` | `start_after` | `finish_before` | `finish_after`。

1. **父子层级（parent / sub-issue）** 与 relation **不是同一套 API**。先建父任务，再用 `issue create --parent PARENT_KEY` 或 `issue update CHILD_KEY --parent PARENT_KEY` 建立同项目父子关系（CLI 会回读校验）；仅明确要解除父任务时传 `--parent none`。禁止用 `relates_to` 或改标题前缀冒充父子关系。
2. **依赖/阻塞** → 用 `issue relation create`（优先 `blocked_by` / `blocking`）；关联 → `relates_to`；时间顺序 → `start_*` / `finish_*`。
3. 后端可能把 `blocking` 存成对端的 `blocked_by`（方向对称）；创建后用 `issue relation list KEY` 以回读的 `stored_relation_type` 为准。
4. `relation remove` 会返回 `UNSUPPORTED`（公开 API 无删除接口），按 CLI 说明处理，不要反复重试。

## 个人通知

`plane-cli notification list` 走标准 API，不需要打开 Pro。分页收到 `next_cursor` 时必须沿用首请求的 `--per-page`；常用过滤为 `--read false`、`--mentioned true`。用户确认某条通知已处理后，使用 `plane-cli notification mark-read <notification-id>` 标记已读；只在命令返回成功后视为已读。

## 正文图片、评论附件与任务附件（严格区分三类路径）

三类资源相互隔离，**禁止混用或互相降级**：

1. **正文图片（`--image`）**：在任务描述或评论正文嵌入图片时使用 `--image PATH[,PATH]`，不要拼 URL、base64 或原始 HTML。文件必须为非空 JPEG、PNG、WebP 或 GIF。若服务端未部署 `description-assets` 增强接口，CLI 会返回 `DESCRIPTION_ASSET_API_UNAVAILABLE`，立即停止并汇报边界，不要回退为附件。下载正文图片用 `plane-cli issue image download KEY IMAGE_ID --output PATH`（默认拒绝覆盖已有文件，除非传 `--force`）。
2. **评论附件（`issue comment --file` / `issue comment attachment`）**：在发评论时附带文件，或对已有评论补传、查看、下载、预览、删除文件附件（挂载在具体某条评论下方，不改写 `comment_html`）：

```bash
# 发评论并附带一个或多个文件（支持与 --source ai、--image 组合；可重复传多个 --file）
plane-cli issue comment PROJ-12 --body "附上日志包和报告" --file ./bundle.zip --file ./report.html
plane-cli issue comment PROJ-12 --source ai --body "阶段产物已上传" --file ./result.pdf

# 对已有评论管理附件
plane-cli issue comment attachment upload PROJ-12 <comment-id> --file ./extra.zip
plane-cli issue comment attachment upload PROJ-12 <comment-id> --file ./data.custom --content-type text/csv
plane-cli issue comment attachment list PROJ-12 <comment-id>
plane-cli issue comment attachment download PROJ-12 <comment-id> <attachment-id> --output ./bundle.zip
plane-cli issue comment attachment preview PROJ-12 <comment-id> <attachment-id> --output ./report.html
plane-cli issue comment attachment remove PROJ-12 <comment-id> <attachment-id> --yes
```

   - **部分失败严禁重发评论**：`issue comment --file` 先建评论再逐个上传附件；若评论已成功而某附件失败，CLI 会返回 `COMMENT_ATTACHMENT_PARTIAL`，并给出已创建的 `comment_id`、已成功附件列表和精确补传命令。**绝不重跑 `issue comment`**（否则会产生重复评论），改用 `issue comment attachment upload KEY COMMENT_ID --file PATH` 补传剩余文件，也不得静默降级为任务附件。
   - **已有评论补传**：`issue comment update` 只改正文/正文图片，不接受 `--file`；给已有评论补传或删除附件统一用 `issue comment attachment upload` / `remove --yes`。
   - **HTML 与安全约束**：`text/html` 附件文件名必须以 `.html` 或 `.htm` 结尾；`preview` 用于通过服务端安全预览接口保存 HTML 附件；`download` 与 `preview` 均默认拒绝覆盖已有文件（仅传 `--force` 覆盖），且绝不输出上传凭证或签名存储 URL。
3. **任务附件（`issue attachment`）**：上传文件到**任务整体附件面板**（非某条评论下方）时使用 `issue attachment upload`，不要误用 `--image`：

```bash
plane-cli issue attachment upload PROJ-12 --file ./bundle.zip
plane-cli issue attachment upload PROJ-12 --file ./report.pdf
plane-cli issue attachment upload PROJ-12 --file ./export.custom --content-type text/csv
plane-cli issue attachment list PROJ-12
plane-cli issue attachment download PROJ-12 <attachment-id> --output ./bundle.zip
```

每次上传单个可读、非空普通文件，路径含空格须加引号；附件接口走标准 Plane API，即使 `--raw` 也不输出上传凭证或签名 URL。直传失败不继续确认；确认/回读失败时先执行 `list` 核查，避免重复上传。

## 自动化评论来源（`--source`）

当本机 `plane-cli issue --help` 列出 `--source` 且目标服务端返回 `X-Plane-Comment-Source: 1` 时：

- Agent 自主记录的阶段进展、阻塞与交接评论使用 `--source ai`；
- 用户明确委托代发的普通评论及人工回复保留普通语义（省略 `--source` 或传 `--source standard`）。

```bash
plane-cli issue comment PROJ-12 --source ai --body "$body"
plane-cli issue comment list PROJ-12 --limit 20
plane-cli issue comment list PROJ-12 --source ai --limit 20
plane-cli issue comment get PROJ-12 <comment-id> --raw
```

- **恢复上下文先读全部评论**：先运行 `issue comment list KEY` 读取全量评论（避免漏掉同事更正与验收意见），再按需用 `--source ai` 筛选自动进展。
- **能力协商与禁发探测单**：传 `--source` 时 CLI 会先只读预检 `X-Plane-Comment-Source: 1`；若返回 `UNSUPPORTED` 则不发写入请求，禁止发探测评论试探兼容性。
- **单次写入与失败恢复**：若返回 `WRITE_RESULT_UNKNOWN`、`COMMENT_SOURCE_MISMATCH` 或 `ASSET_BIND`，**绝不自动重发 POST 或补发普通副本**，先用 `issue comment get KEY COMMENT_ID --raw` 或 `issue comment list KEY --limit 20` 只读核查。

## 日期、富文本与写后验收契约

**创建前确认日期。** `issue create` 默认拒绝缺日期请求。用户未提供日期时先询问确认，可建议当地日历日当天为 `--start-date`、次日为 `--target-date`，但未经确认不得静默创建。仅用户明确授权时才允许传 `--allow-missing-dates`。

**受限 Markdown 转安全 HTML。** `--description` 与 `--body` 支持标题、无序/有序列表、粗体/斜体、链接、行内代码与 fenced code block；原始 HTML 会被转义。

**换行陷阱（必读）。** bash 单引号或常规双引号不会把 `\n` 展开为真实换行。多段内容必须写入临时文件后用 `--body "$(cat "$file")"`（或 `$'...\n\n...'`）。写入后检查返回的 `comment.comment_html`（或 `issue get KEY --raw` 的 `description_html`），若出现字面 `\n`，当轮用 `update` 修正后再宣布成功。

**写后验收。** 创建或更新 Issue 后 CLI 会自动回读核验日期与富文本结构（未落库报 `WRITE_VERIFY`）；关键写入后仍应以 `issue get KEY --raw` 或写入响应中的 `comment.comment_html` 复核结果。

## 常用命令速查

```bash
# 1. 目录检查（附带到期非阻塞版本检查）
plane-cli cache check --project PROJ

# 2. 查找与读取
plane-cli search "关键词"
plane-cli issue get PROJ-12
plane-cli issue get PROJ-12 --raw

# 3. 创建与更新（含父任务、模块、状态、负责人）
plane-cli issue create --project PROJ --title "任务标题" \
  --start-date 2026-09-14 --target-date 2026-09-15 \
  --module "后端" --state "In Progress" --assignee "alice"
plane-cli issue update PROJ-12 --state "Done" --parent PROJ-10

# 4. 评论（普通 / AI 进展 / 带正文图片 / 带评论附件）
plane-cli issue comment PROJ-12 --body "$body"
plane-cli issue comment PROJ-12 --source ai --body "$body"
plane-cli issue comment PROJ-12 --body "$body" --image ./screenshot.png
plane-cli issue comment PROJ-12 --body "$body" --file ./bundle.zip --file ./report.html
plane-cli issue comment attachment list PROJ-12 <comment-id>
plane-cli issue comment attachment download PROJ-12 <comment-id> <attachment-id> --output ./bundle.zip
plane-cli issue comment attachment preview PROJ-12 <comment-id> <attachment-id> --output ./report.html
plane-cli issue comment attachment remove PROJ-12 <comment-id> <attachment-id> --yes

# 5. 任务关系与通知
plane-cli issue relation create PROJ-12 --type blocked_by --target PROJ-11
plane-cli issue relation list PROJ-12
plane-cli notification list --read false --per-page 20
plane-cli notification mark-read <notification-id>

# 6. 附件与图片下载
plane-cli issue attachment upload PROJ-12 --file ./bundle.zip
plane-cli issue attachment download PROJ-12 <attachment-id> --output ./bundle.zip
plane-cli issue image download PROJ-12 <image-id> --output ./result.png

# 7. 版本检查与升级
plane-cli update check
plane-cli update apply
```

## 首次本机配置

安装预编译二进制并确认 `plane-cli --version` 可用后，在本机初始化配置（不要把真实服务地址或 Token 写入对话或仓库）：

```bash
plane-cli config init
plane-cli config set baseUrl https://plane.example.internal
plane-cli config set workspaceSlug your-workspace
plane-cli config set apiKey <your-plane-api-key>
```

如需启用可选只读 Pro Task API（必须同时配置开关、地址与 Pro Token）：

```bash
plane-cli config set enableProTaskApi true
plane-cli config set proBaseUrl https://plane-pro.example.internal
plane-cli config set proPersonalToken <your-plane-pro-token>
```
