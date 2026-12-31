# plane-cli

[English](./README.md) | [完整操作与验收指南](./GUIDE.zh-CN.md) | [Agent 技能文件（`skills/plane-cli`）](./skills/plane-cli/SKILL.md)

`plane-cli` 是面向 AI Agent 与工程团队的 Plane 独立命令行工具与多 Agent 技能分发仓库。提供精简 JSON 输出、本地目录缓存、日期与富文本写后验收、父子任务、任务关系、正文图片、任务附件、个人通知、自动化评论来源标记（`--source ai`）以及带 SHA-256 校验的一键自升级能力。

> **兼容性边界**：本分发包面向定制部署的 Plane API 行为构建，并非开源版 Plane 官方 CLI，不保证与未配套相关接口/响应头的开源版 Plane 实例完全兼容。

---

## 仓库分发内容

本仓库**仅分发预编译二进制（通过 Releases）、Homebrew Formula、使用文档与标准 Agent 技能文件**，运行时不依赖 Bun 或 Node.js：

- **预编译二进制（Releases）**：
  - macOS Apple Silicon（`darwin-arm64`）— `.tar.gz` + `.sha256`
  - macOS Intel（`darwin-x64`）— `.tar.gz` + `.sha256`
  - Linux x64（`linux-x64`）— `.tar.gz` + `.sha256`
  - Windows x64（`windows-x64`）— `.zip` + `.sha256`
- **Homebrew Formula**：[`Formula/plane-cli.rb`](./Formula/plane-cli.rb)
- **多 Agent 通用技能**（兼容 **Codex**、**Claude Code**、**Grok**、**agy** 与内部技能安装工具）：
  - [`skills/plane-cli/SKILL.md`](./skills/plane-cli/SKILL.md) — 主技能（`$plane-cli` / `/plane-cli`）
  - [`skills/plane/SKILL.md`](./skills/plane/SKILL.md) — 英文短别名（`$plane` / `/plane`）
  - [`skills/任务系统/SKILL.md`](./skills/任务系统/SKILL.md) — 中文别名（`$任务系统` / `/任务系统`）
  - [`.claude-plugin/marketplace.json`](./.claude-plugin/marketplace.json) — Claude Code 插件市场清单

---

## 安装方式

### macOS / Linux（Homebrew）

使用团队提供的仓库地址添加 Homebrew tap（Homebrew 7+ 第三方 tap 需先执行 `brew trust`）并安装：

```bash
brew tap <tap-name> <repo-url>
brew trust --tap <tap-name>   # Homebrew 7+ 第三方 tap 所需
brew install plane-cli
```

后续升级：

```bash
brew upgrade plane-cli
```

### Windows（Winget 或便携压缩包）

通过 Winget 安装与升级：

```powershell
winget install --id RenderCoder.PlaneCLI --exact
winget upgrade --id RenderCoder.PlaneCLI --exact
```

也可从最新 Release 下载 `plane-cli-windows-x64.zip` 与 `plane-cli-windows-x64.zip.sha256`，校验 SHA-256 后解压出 `plane-cli.exe` 并加入 `PATH`。

### 验证安装

```bash
plane-cli --version
plane-cli --help
```

---

## Agent 技能安装与多入口召唤

本仓库遵循标准的 `skills/<name>/SKILL.md` 目录规范（并附带 Claude Code 合规的 `.claude-plugin/marketplace.json`），可直接由内部技能安装工具或各客户端（**Codex**、**Claude Code**、**Grok**、**agy**）识别并安装。

| 客户端 / Agent | 支持的显式召唤方式 | 识别来源 |
| --- | --- | --- |
| **Codex / Grok** | `$plane-cli`、`$plane`、`$任务系统` | `skills/plane-cli`、`skills/plane`、`skills/任务系统` |
| **agy** | `/plane-cli`、`/plane`、`/任务系统` | `skills/plane-cli`、`skills/plane`、`skills/任务系统` |
| **Claude Code** | `/plane-cli`、`/plane`（并支持自然语言触发「任务系统」） | `.claude-plugin/marketplace.json` + `skills/` |

> **CLI 与技能保持同步**：升级 `plane-cli` 二进制后，请同步在内部技能安装工具或 Agent 技能管理器中更新 `plane-cli` 技能，确保命令约束与新参数一致。

---

## 配置与后端边界

配置文件默认保存在 `~/.config/plane-cli/config.json`（目录权限 `0700`，文件权限 `0600`）。请勿将真实 Plane 服务地址或 Token 写入任何仓库或贴进对话日志。

```bash
plane-cli config init
plane-cli config set baseUrl https://plane.example.internal
plane-cli config set workspaceSlug your-workspace
plane-cli config set apiKey <your-plane-api-key>
plane-cli config show
```

`plane-cli config show` 绝不回显密钥原文，仅返回 `apiKeyConfigured` 与 `proTokenConfigured`。

### 两套后端边界

1. **标准 Plane API（默认，支持读写）**：
   - 使用 `baseUrl`、`workspaceSlug` 与 `apiKey`。
   - 负责所有任务创建/更新、评论、关系、父子任务、正文图片、任务附件、个人通知、项目、模块、周期、状态、标签、外链、估算与收件箱操作。
2. **Pro Task API（可选，严格只读）**：
   - 默认关闭，必须**同时配置三项**才会生效：
     - `enableProTaskApi=true`（`PLANE_ENABLE_PRO_TASK_API=true`）
     - `proBaseUrl`（`PLANE_PRO_BASE_URL`）
     - `proPersonalToken`（`PLANE_PRO_PERSONAL_TOKEN`）
   - 仅用于跨项目搜索、工作区上下文与个人摘要只读查询；标准 `apiKey` **绝不**发送到 Pro 接口。

```bash
plane-cli config set enableProTaskApi true
plane-cli config set proBaseUrl https://plane-pro.example.internal
plane-cli config set proPersonalToken <your-plane-pro-token>
```

### 环境变量一览

设置环境变量时会覆盖 `config.json` 中对应项：

| 环境变量 | 说明 | 默认值 |
| --- | --- | --- |
| `PLANE_BASE_URL` | 标准 Plane API 地址 | `https://api.plane.so` |
| `PLANE_WORKSPACE_SLUG` | 工作区 slug | — |
| `PLANE_API_KEY` | 标准 Plane API Key | — |
| `PLANE_ENABLE_PRO_TASK_API` | 是否启用可选只读 Pro Task API（`true`/`false`） | `false` |
| `PLANE_PRO_BASE_URL` | 可选 Pro Task API 地址 | — |
| `PLANE_PRO_PERSONAL_TOKEN` | 可选 Pro Task API 个人令牌 | — |
| `PLANE_CLI_HOME` | 覆盖配置与缓存目录 | `~/.config/plane-cli` |
| `PLANE_CLI_CATALOG_TTL_DAYS` | 本地目录缓存有效期（天） | `3` |
| `PLANE_CLI_UPDATE_CHECK_TTL_DAYS` | 版本检查缓存周期（天，`0` 关闭周期检查） | `3` |
| `PLANE_CLI_UPDATE_URL` | 覆盖 Releases API 地址（高级/测试） | 公共 Releases API |
| `PLANE_CLI_GITHUB_TOKEN` / `GITHUB_TOKEN` / `GH_TOKEN` | 可选兜底令牌，**仅在** GitHub API 返回 403/429 限流时启用 | — |

---

## 版本检查与一键校验升级

`plane-cli` 默认免鉴权直接查询已发布的正式 Release（绝不携带 Plane 凭据），结果缓存于 `$home/update-check.json`，默认每 **3 天**检查一次：

```bash
plane-cli update check            # 未过期读缓存；返回当前/最新版本与当前平台升级方式
plane-cli update check --force    # 忽略缓存立即联网检查最新正式版本
plane-cli update apply            # 下载当前平台压缩包、校验 .sha256 并原子替换二进制
plane-cli update apply --prefix /usr/local/bin
plane-cli config set updateCheckTtlDays 7
```

`plane-cli cache check` 到期时也会附带短超时、非阻塞的 `update` 摘要；弱网或限流绝不会阻塞正常任务读写。

---

## 常用能力与命令速查

### 全局参数

- `--home DIR`：指定配置/缓存目录
- `--refresh`：执行前强制刷新本地 catalog 缓存
- `--raw`：返回完整后端载荷（上传凭证与签名存储 URL 仍强制脱敏）
- `--pretty`：格式化打印 JSON
- `--help` / `--version`

### 目录缓存

```bash
plane-cli cache status
plane-cli cache check --project PROJ
plane-cli cache refresh --project PROJ
```

### 搜索、上下文与个人摘要

```bash
plane-cli search "发布检查清单" --limit 20
plane-cli context --include-members
plane-cli digest --person alice --window-days 7
```

### 任务读写、父子任务、日期与富文本

创建任务默认要求提供 `--start-date YYYY-MM-DD` 与 `--target-date YYYY-MM-DD`（仅在明确授权时才允许传 `--allow-missing-dates`）。`--description` 与 `--body` 支持安全 Markdown 子集（标题、列表、粗斜体、链接、行内代码、代码块）并自动转义原始 HTML。创建/更新后 CLI 自动回读校验，若日期或富文本未正确落库则报 `WRITE_VERIFY`。

```bash
plane-cli issue get PROJ-12
plane-cli issue get PROJ-12 --raw
plane-cli issue list --project PROJ --state "In Progress" --limit 20
plane-cli issue list --workspace --limit 30

plane-cli issue create --project PROJ --title "设计接口契约" \
  --start-date 2026-09-14 --target-date 2026-09-15 \
  --module "后端" --state "In Progress" --priority high --assignee alice

plane-cli issue create --project PROJ --title "子任务" \
  --start-date 2026-09-14 --target-date 2026-09-15 --parent PROJ-12

plane-cli issue update PROJ-13 --parent PROJ-12
plane-cli issue update PROJ-13 --parent none
plane-cli issue update PROJ-12 --state "Done" --description "$description"

plane-cli issue assignee set PROJ-12 --member alice,bob
plane-cli issue label set PROJ-12 --label bug,p1
plane-cli issue archive PROJ-12
plane-cli issue unarchive --id <issue-uuid> --project PROJ
plane-cli issue remove PROJ-12 --yes
```

> **多行传参提示**：不要在单引号中写字面 `\n`（如 `--body '第一段\n\n第二段'`）。请先写入临时文件再用 `--body "$(cat "$file")"`，或使用 `$'...\n\n...'`。

### 评论与自动化来源标记（`--source`）

```bash
plane-cli issue comment PROJ-12 --body "$body"
plane-cli issue comment PROJ-12 --source ai --body "$body"
plane-cli issue comment list PROJ-12 --limit 20
plane-cli issue comment list PROJ-12 --source ai --limit 20
plane-cli issue comment list PROJ-12 --source standard --limit 20
plane-cli issue comment get PROJ-12 <comment-id> --raw
plane-cli issue comment update PROJ-12 <comment-id> --body "$updated"
plane-cli issue comment remove PROJ-12 <comment-id> --yes
```

显式传入 `--source ai|standard` 时，CLI 会在写评论或上传图片前只读预检 `X-Plane-Comment-Source: 1`，并在列表分页每页校验响应头；若目标服务不支持，直接返回 `UNSUPPORTED` 且零写入。

### 任务关系

支持类型：`blocking`、`blocked_by`、`duplicate`、`relates_to`、`start_before`、`start_after`、`finish_before`、`finish_after`。

```bash
plane-cli issue relation list PROJ-12
plane-cli issue relation list PROJ-12 --type blocked_by
plane-cli issue relation create PROJ-12 --type blocked_by --target PROJ-10,PROJ-11
```

### 正文图片、评论附件与任务附件

三类文件能力严格隔离，绝不混用或自动互相降级：

- **正文图片（`--image`）**：将 JPEG/PNG/WebP/GIF 嵌入任务描述或评论正文（依赖服务端 `description-assets` 增强；若未部署则返回 `DESCRIPTION_ASSET_API_UNAVAILABLE`）。
- **评论附件（`issue comment --file` / `issue comment attachment`）**：将 ZIP、PDF、HTML 报告、日志、办公文档、CSV 等文件挂载到指定评论下方（不改写 `comment_html`）。创建评论时可重复传入多个 `--file PATH`；若评论已创建但后续附件失败，CLI 返回 `COMMENT_ATTACHMENT_PARTIAL` 及已创建的 `comment_id`、已上传清单与补传命令（严禁重跑 `issue comment`）。`download` 手动解析 302 跳转且绝不向存储目标转发 `X-Api-Key`；`preview` 通过服务端安全预览接口保存 HTML 附件；`remove` 必须传 `--yes`。
- **任务附件（`issue attachment`）**：通过标准附件接口上传文件到任务整体附件面板。即使传入 `--raw` 也不输出上传凭证或签名存储地址。

```bash
# 正文图片
plane-cli issue comment PROJ-12 --body "已附截图" --image ./result.png
plane-cli issue update PROJ-12 --description "更新架构图" --image ./a.png,./b.png
plane-cli issue image download PROJ-12 <image-id> --output ./result.png

# 评论附件（发评论直带或对已有评论管理）
plane-cli issue comment PROJ-12 --body "已附测试报告与日志" --file ./bundle.zip --file ./report.html
plane-cli issue comment attachment upload PROJ-12 <comment-id> --file ./extra.pdf
plane-cli issue comment attachment list PROJ-12 <comment-id>
plane-cli issue comment attachment download PROJ-12 <comment-id> <attachment-id> --output ./bundle.zip
plane-cli issue comment attachment preview PROJ-12 <comment-id> <attachment-id> --output ./report.html
plane-cli issue comment attachment remove PROJ-12 <comment-id> <attachment-id> --yes

# 任务级附件
plane-cli issue attachment upload PROJ-12 --file ./bundle.zip
plane-cli issue attachment upload PROJ-12 --file ./export.custom --content-type text/csv
plane-cli issue attachment list PROJ-12
plane-cli issue attachment download PROJ-12 <attachment-id> --output ./bundle.zip
```

所有下载与预览命令均要求显式指定 `--output PATH`，默认拒绝覆盖已有文件（仅传入 `--force` 时允许覆盖）；`text/html` 附件要求文件名为 `.html` 或 `.htm` 后缀。

### 个人通知

```bash
plane-cli notification list --read false --per-page 20
plane-cli notification list --mentioned true --per-page 20 --cursor <next-cursor>
plane-cli notification mark-read <notification-id>
```

### 项目、模块、周期、状态、标签、外链、估算与收件箱

```bash
# 项目与成员
plane-cli project list
plane-cli project get PROJ
plane-cli project create --name "Platform" --identifier PLAT --lead alice
plane-cli project features get PROJ
plane-cli member list --project PROJ
plane-cli whoami

# 模块
plane-cli module list --project PROJ
plane-cli module create --project PROJ --name "后端" --status in-progress
plane-cli module add-issues --project PROJ "后端" --issues PROJ-12,PROJ-13
plane-cli module remove-issue --project PROJ "后端" --issue PROJ-13

# 周期
plane-cli cycle list --project PROJ
plane-cli cycle create --project PROJ --name "Sprint 1" --start-date 2026-09-14 --end-date 2026-09-28
plane-cli cycle add-issues --project PROJ "Sprint 1" --issue PROJ-12,PROJ-13
plane-cli cycle complete --project PROJ "Sprint 1"

# 状态、标签、外链、动态、估算与收件箱
plane-cli state list --project PROJ
plane-cli label list --project PROJ
plane-cli issue link create PROJ-12 --url https://plane.example.internal/docs --title "设计文档"
plane-cli issue activity list PROJ-12 --limit 20
plane-cli estimate list --project PROJ
plane-cli intake list --project PROJ --status pending
```

---

## 常见错误码速查

| 错误码 | 含义与建议处理 |
| --- | --- |
| `USAGE` | 参数缺失或格式不合法，先查看 `plane-cli <cmd> --help`。 |
| `CONFIG_MISSING` / `CONFIG_INVALID` | 配置缺失或非法，执行 `plane-cli config show` 并用 `config set` 补正。 |
| `AUTH` | API Key 无效或权限不足（如工作区/项目管理员接口）。 |
| `NOT_FOUND` | 项目、任务 key、模块、状态或 ID 不存在；可尝试 `plane-cli cache refresh --project IDENT`。 |
| `CONFLICT` | 资源冲突（例如删除默认状态或非空状态、重复估算点 key）。 |
| `UNSUPPORTED` | 目标 Plane API 未提供该能力（如 `relation remove`、未开启 `--source` 响应头）。 |
| `WRITE_VERIFY` | 写后回读发现显式日期或富文本结构未正确落库。 |
| `WRITE_RESULT_UNKNOWN` | 评论写入超时或响应不完整；严禁盲目重发，先只读核查。 |
| `COMMENT_ATTACHMENT_PARTIAL` | 评论已创建成功，但部分 `--file` 附件上传失败；使用返回的 `comment_id` 与 `issue comment attachment upload` 补传，严禁重跑 `issue comment`。 |
| `DESCRIPTION_ASSET_API_UNAVAILABLE` | 目标服务端未部署 `description-assets`，停止并汇报，不要降级为附件。 |
| `CHECKSUM_MISMATCH` | 下载的升级包 `.sha256` 校验失败，本机二进制未被改动。 |

---

## 许可协议

MIT — 详见 [LICENSE](./LICENSE)。
