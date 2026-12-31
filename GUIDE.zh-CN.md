# plane-cli 完整操作与验收指南

本文档面向日常使用 `plane-cli` 的工程师、团队成员与 AI Agent，涵盖安装、本机配置、缓存策略、全部核心命令、常见边界与端到端验收清单。

> 安全约定：本文档所有服务地址、工作区名称、项目代号与 Token 均为占位示例（如 `https://plane.example.internal`、`PROJ-12`、`<your-plane-api-key>`）。请仅在本机配置文件或本机环境变量中填写实际服务地址与密钥，绝不写入任何仓库或聊天记录。

---

## 1. 架构定位与兼容性边界

- **标准 Plane API（读写）**：通过 `baseUrl`、`workspaceSlug` 与 `apiKey` 完成任务 CRUD、父子任务、关系、评论、正文图片、任务附件、个人通知、项目/模块/周期/状态/标签/外链/估算/收件箱管理。
- **Pro Task API（可选只读）**：默认关闭。仅当同时设置 `enableProTaskApi=true`、`proBaseUrl` 与 `proPersonalToken` 时启用，用于跨项目搜索、工作区上下文与个人摘要只读查询；标准 `apiKey` 永远不发往 Pro。
- **结构化 JSON 契约**：标准输出始终为 JSON，成功时 `ok: true`，失败时 `ok: false` 并返回稳定 `code`（如 `USAGE`、`AUTH`、`NOT_FOUND`、`CONFLICT`、`UNSUPPORTED`、`WRITE_VERIFY`）与非零退出码。

---

## 2. 安装、升级与多 Agent 技能配置

### 2.1 二进制安装

- **macOS / Linux（Homebrew）**：通过团队仓库地址添加 tap 后执行 `brew install plane-cli`，日常升级运行 `brew upgrade plane-cli`。
- **Windows（Winget）**：执行 `winget install --id RenderCoder.PlaneCLI --exact`，日常升级运行 `winget upgrade --id RenderCoder.PlaneCLI --exact`；或从 Release 下载 `plane-cli-windows-x64.zip` 并校验 `.sha256`。
- **跨平台自升级（推荐）**：

```bash
plane-cli update check            # 默认 3 天缓存；输出最新正式版与当前平台升级方式
plane-cli update check --force    # 强制联网检查最新正式 Release
plane-cli update apply            # 下载当前平台归档、校验 .sha256 并原子替换本机二进制
plane-cli update apply --prefix /usr/local/bin
```

> 说明：默认免 GitHub Token 直连检查与下载；仅当出口 IP 触发 GitHub API `403`/`429` 限流时，CLI 才会惰性读取 `PLANE_CLI_GITHUB_TOKEN` / `GITHUB_TOKEN` / `GH_TOKEN` 或 `gh auth token` 重试一次。检查与升级过程绝不携带 Plane API Key。

### 2.2 多 Agent 技能与中英文召唤

仓库在根目录提供标准 `skills/` 结构与 `.claude-plugin/marketplace.json`：

- `skills/plane-cli/SKILL.md`：主技能（`$plane-cli` / `/plane-cli`）
- `skills/plane/SKILL.md`：英文短别名（`$plane` / `/plane`）
- `skills/任务系统/SKILL.md`：中文别名（`$任务系统` / `/任务系统`）

在 **Codex**、**Grok**、**agy** 或 **Claude Code** 中通过内部技能安装工具或客户端技能管理器安装后，即可使用上述中英文入口或自然语言直接召唤。升级二进制后请同步更新技能文件，确保新子命令和约束一致。

---

## 3. 本机初始化配置

```bash
plane-cli config init
plane-cli config set baseUrl https://plane.example.internal
plane-cli config set workspaceSlug your-workspace
plane-cli config set apiKey <your-plane-api-key>
plane-cli config show
```

可选启用 Pro 只读接口：

```bash
plane-cli config set enableProTaskApi true
plane-cli config set proBaseUrl https://plane-pro.example.internal
plane-cli config set proPersonalToken <your-plane-pro-token>
```

配置检查要点：
- 目录 `~/.config/plane-cli` 权限为 `0700`，`config.json` 权限为 `0600`；
- `plane-cli config show` 只返回 `apiKeyConfigured` / `proTokenConfigured`，绝不输出明文密钥；
- 缓存 TTL 默认 3 天，可通过 `plane-cli config set catalogTtlDays 3` 与 `plane-cli config set updateCheckTtlDays 3` 调整（设为 `0` 可关闭被动版本提示）。

---

## 4. 目录缓存与高效批处理

### 4.1 目录缓存（Catalog）

```bash
plane-cli cache status
plane-cli cache check --project PROJ
plane-cli cache refresh --project PROJ
```

- 项目 identifier、模块名、状态名均基于本地 `$home/catalog.json` 解析，避免每次操作都重复枚举元数据。
- `cache check` 在版本检查 TTL 到期时会自动附带非阻塞 `update` 字段。

### 4.2 批处理最佳实践

处理多个同项目任务时，推荐固定 5 阶段：
1. **准备**：一次 `plane-cli cache check --project PROJ`；
2. **读取与去重**：先集中 `search`、`issue get`、`relation list` 收集证据；
3. **决策**：在本地或临时清单文件计算差异；
4. **写入**：优先使用原生批量参数（如 `issue relation create KEY --target K1,K2`、`module add-issues --issues K1,K2`）；长描述/评论先用 `mktemp` 写入临时文件，再通过 `--body "$(cat "$file")"` 传参；
5. **集中验收**：统一回读受影响的任务 key 与关系。

---

## 5. 任务核心操作详解

### 5.1 创建、读取、更新与生命周期

```bash
# 读取精简视图 / 原始完整视图
plane-cli issue get PROJ-12
plane-cli issue get PROJ-12 --raw

# 按项目或全工作区列出
plane-cli issue list --project PROJ --state "In Progress" --limit 20
plane-cli issue list --workspace --limit 30

# 创建任务（默认强制要求起止日期）
plane-cli issue create --project PROJ --title "完善发布流水线" \
  --start-date 2026-09-14 --target-date 2026-09-16 \
  --module "平台工程" --state "In Progress" --priority high --assignee alice

# 仅在用户明确授权无日期时才使用例外参数
plane-cli issue create --project PROJ --title "待排期调研" --allow-missing-dates

# 更新状态、标题、描述、多人指派、标签
plane-cli issue update PROJ-12 --state "Done" --description "$desc"
plane-cli issue assignee set PROJ-12 --member alice,bob
plane-cli issue label set PROJ-12 --label release,cli

# 归档、恢复与软删除
plane-cli issue archive PROJ-12
plane-cli issue unarchive --id <issue-uuid> --project PROJ
plane-cli issue remove PROJ-12 --yes
```

注意事项：
- `issue update --assignee NAME` 会**整列表替换**为单个负责人；多人指派请使用 `issue assignee set KEY --member a,b`。
- `issue assignee add/remove` 与 `issue label add/remove` 返回 `UNSUPPORTED`（公开 API 无增量修改接口，CLI 拒绝易产生竞态覆盖的先读后写）。
- `issue remove` 未带 `--yes` 时零请求拒绝执行；删除后服务端无公开撤销接口，请谨慎操作。

### 5.2 父子层级（`--parent`）与任务关系（`relation`）

父子层级与任务关系属于两套独立能力，切勿混用：

```bash
# 父子任务（同项目，写入后自动回读校验）
plane-cli issue create --project PROJ --title "子任务 A" \
  --start-date 2026-09-14 --target-date 2026-09-15 --parent PROJ-12
plane-cli issue update PROJ-13 --parent PROJ-12
plane-cli issue update PROJ-13 --parent none

# 依赖、阻塞、关联与时间顺序关系
plane-cli issue relation create PROJ-13 --type blocked_by --target PROJ-12
plane-cli issue relation create PROJ-12 --type relates_to --target PROJ-20,PROJ-21
plane-cli issue relation list PROJ-13
plane-cli issue relation list PROJ-13 --type blocked_by
```

- 后端可能对称存储 `blocking` / `blocked_by`，请以 `issue relation list` 回读的 `stored_relation_type` 为准。
- `issue relation remove` 返回 `UNSUPPORTED`（公开 API 无删除关系端点）。

### 5.3 富文本、多行换行与写后验收

- `--description` 与 `--body` 支持受限 Markdown（`#` 标题、有序/无序列表、粗体/斜体、链接、行内代码、fenced code block），并自动转义原始 HTML。
- **多行文本请使用临时文件或 `$'...'`**：

```bash
body_file="$(mktemp)"
trap 'rm -f "$body_file"' EXIT
cat <<'MD' > "$body_file"
## 阶段进展

- 已完成单元测试与构建检查
- 下一步准备合入并验证发布产物
MD
plane-cli issue comment PROJ-12 --body "$(cat "$body_file")"
```

- 写入后查看返回的 `comment.comment_html`（或 `issue get PROJ-12 --raw` 中的 `description_html`），确保没有字面 `\n` 坍缩；如发现字面 `\n`，当轮用 `issue comment update` / `issue update` 修正。

### 5.4 自动化评论来源（`--source ai`）

当服务端返回 `X-Plane-Comment-Source: 1` 时，可显式区分 Agent 自动化进展与人类普通发言：

```bash
plane-cli issue comment PROJ-12 --source ai --body "$(cat "$body_file")"
plane-cli issue comment list PROJ-12 --limit 20                 # 先读全量评论
plane-cli issue comment list PROJ-12 --source ai --limit 20     # 仅看 AI 自动进展
plane-cli issue comment list PROJ-12 --source standard --limit 20
plane-cli issue comment get PROJ-12 <comment-id> --raw
```

恢复与防重复规则：
- 写前只读预检返回 `UNSUPPORTED` 时零 `POST` 退出；
- 若写入返回 `WRITE_RESULT_UNKNOWN`、`COMMENT_SOURCE_MISMATCH` 或 `ASSET_BIND`，**严禁盲目重发 `POST` 或补发普通副本**，先执行 `issue comment get` / `issue comment list` 只读核查落库状态。

### 5.5 正文图片、评论附件与任务附件

```bash
# 正文图片（嵌入描述或评论，仅限 JPEG/PNG/WebP/GIF）
plane-cli issue update PROJ-12 --description "架构图如下" --image ./arch.png
plane-cli issue comment PROJ-12 --body "验收截图" --image ./s1.png,./s2.png
plane-cli issue comment update PROJ-12 <comment-id> --body "补充截图" --image ./s3.png
plane-cli issue image download PROJ-12 <image-id> --output ./arch.png

# 评论附件（挂载在某条评论下方，不改写 comment_html）
plane-cli issue comment PROJ-12 --body "附上测试包与 HTML 报告" --file ./bundle.zip --file ./report.html
plane-cli issue comment attachment upload PROJ-12 <comment-id> --file ./extra.pdf
plane-cli issue comment attachment list PROJ-12 <comment-id>
plane-cli issue comment attachment download PROJ-12 <comment-id> <attachment-id> --output ./bundle.zip
plane-cli issue comment attachment preview PROJ-12 <comment-id> <attachment-id> --output ./report.html
plane-cli issue comment attachment remove PROJ-12 <comment-id> <attachment-id> --yes

# 任务级附件（ZIP/PDF/文档等，挂载在任务附件面板）
plane-cli issue attachment upload PROJ-12 --file ./release-notes.pdf
plane-cli issue attachment upload PROJ-12 --file ./data.custom --content-type text/csv
plane-cli issue attachment list PROJ-12
plane-cli issue attachment download PROJ-12 <attachment-id> --output ./release-notes.pdf
```

安全与防重要点：
- `--output PATH` 默认拒绝覆盖已有文件，仅传 `--force` 覆盖；
- 上传、下载与预览均不输出直传签名 URL 或表单凭证（含 `--raw`），评论附件下载手动跟随 302 跳转且绝不向存储目标转发 `X-Api-Key`；
- `issue comment --file` 出现部分失败时会返回 `COMMENT_ATTACHMENT_PARTIAL` 与已创建 `comment_id`，请改用 `issue comment attachment upload` 补传剩余文件，严禁重跑 `issue comment`；
- `issue comment update` 不支持 `--file`，已有评论补传或删除附件请使用 `issue comment attachment upload` / `remove --yes`；
- 附件上传确认/回读失败时先执行对应 `list` 命令核查，避免重复上传。

### 5.6 个人通知

```bash
plane-cli notification list --read false --per-page 20
plane-cli notification list --read false --per-page 20 --cursor <next-cursor>
plane-cli notification list --mentioned true --per-page 20
plane-cli notification mark-read <notification-id>
```

分页续页时必须保持与首次请求相同的 `--per-page`。

---

## 6. 项目、模块、周期、状态、标签、外链、估算与收件箱

```bash
# 项目与特性开关
plane-cli project list
plane-cli project get PROJ
plane-cli project create --name "Platform" --identifier PLAT --lead alice
plane-cli project update PLAT --description "Core platform" --lead bob
plane-cli project features get PLAT
plane-cli project features set PLAT --feature module_view=true,cycle_view=true
plane-cli project archive PLAT
plane-cli project unarchive PLAT

# 模块
plane-cli module list --project PROJ
plane-cli module create --project PROJ --name "API" --status in-progress
plane-cli module add-issues --project PROJ "API" --issues PROJ-12,PROJ-13
plane-cli module issues --project PROJ "API"
plane-cli module remove-issue --project PROJ "API" --issue PROJ-13
plane-cli module archive --project PROJ "API"
plane-cli module list-archived --project PROJ
plane-cli module unarchive --project PROJ <module-id>

# 周期（Cycle）
plane-cli cycle list --project PROJ
plane-cli cycle create --project PROJ --name "Sprint 10" --start-date 2026-09-14 --end-date 2026-09-28
plane-cli cycle add-issues --project PROJ "Sprint 10" --issue PROJ-12,PROJ-13
plane-cli cycle transfer --project PROJ "Sprint 10" --to "Sprint 11"
plane-cli cycle complete --project PROJ "Sprint 10"
plane-cli cycle archive --project PROJ "Sprint 10"

# 状态与标签
plane-cli state list --project PROJ
plane-cli state create --project PROJ --name "QA" --group started --color "#3B82F6"
plane-cli label list --project PROJ
plane-cli label create --project PROJ --name "backend" --color "#10B981"

# 外链与动态
plane-cli issue link list PROJ-12
plane-cli issue link create PROJ-12 --url https://plane.example.internal/spec --title "Spec"
plane-cli issue activity list PROJ-12 --limit 20

# 估算与收件箱（Intake）
plane-cli estimate list --project PROJ
plane-cli estimate create --project PROJ --name "Story Points" --type points
plane-cli estimate point create --project PROJ <estimate-id> --key 1 --value "1"
plane-cli intake list --project PROJ --status pending
plane-cli intake create --project PROJ --title "客户反馈问题"
```

---

## 7. 端到端验收检查清单

在新环境部署或升级后，建议按以下顺序做 3 分钟验收：

1. **版本与帮助**：`plane-cli --version` 与 `plane-cli --help` 正常输出且无源码路径报错。
2. **配置与权限**：`plane-cli config show` 确认 `apiKeyConfigured: true` 且无明文密钥输出；`config.json` 权限为 `0600`。
3. **目录与搜索**：`plane-cli cache check --project PROJ` 返回 `ok: true`；`plane-cli search "关键词"` 可正常返回精简结果。
4. **写后验收**：在测试项目中完成一次 `issue create`（含起止日期与多行 Markdown）、`issue get --raw`（核验日期与 `description_html`）与 `issue comment`（核验 `comment_html` 无字面 `\n`）。
5. **升级通道**：运行 `plane-cli update check --force` 确认免鉴权可查询最新正式版本且返回当前平台升级方式。
6. **技能联动**：在所用 Agent 中用 `$plane-cli` / `$plane` / `$任务系统`（或对应 `/` 指令）验证技能正确加载。
