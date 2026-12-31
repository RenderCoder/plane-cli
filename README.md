# plane-cli

[简体中文](./README.zh-CN.md) | [完整操作与验收指南（中文）](./GUIDE.zh-CN.md) | [Agent Skill (`skills/plane-cli`)](./skills/plane-cli/SKILL.md)

`plane-cli` is a standalone, AI-agent-friendly command-line interface and multi-agent skill distribution for Plane. It provides compact JSON output, local catalog caching, verified rich-text/date writes, parent/sub-issue hierarchies, relations, inline images, file attachments, personal notifications, automated comment source tagging (`--source ai`), and checksum-verified self-upgrades.

> **Compatibility boundary**: This distribution is built for a customized Plane deployment API surface. It is not an official Plane CLI and is not guaranteed to work against stock open-source Plane instances that lack matching endpoints or response headers.

---

## Contents of This Distribution

This repository distributes **prebuilt binaries (via Releases), Homebrew Formula, documentation, and standard Agent Skills** — no runtime dependency on Bun or Node.js is required:

- **Prebuilt binaries (Releases)**:
  - macOS Apple Silicon (`darwin-arm64`) — `.tar.gz` + `.sha256`
  - macOS Intel (`darwin-x64`) — `.tar.gz` + `.sha256`
  - Linux x64 (`linux-x64`) — `.tar.gz` + `.sha256`
  - Windows x64 (`windows-x64`) — `.zip` + `.sha256`
- **Homebrew Formula**: [`Formula/plane-cli.rb`](./Formula/plane-cli.rb)
- **Multi-Agent Skills** (compatible with **Codex**, **Claude Code**, **Grok**, **agy**, and internal skill installers):
  - [`skills/plane-cli/SKILL.md`](./skills/plane-cli/SKILL.md) — Canonical skill (`$plane-cli` / `/plane-cli`)
  - [`skills/plane/SKILL.md`](./skills/plane/SKILL.md) — Short English alias (`$plane` / `/plane`)
  - [`skills/任务系统/SKILL.md`](./skills/任务系统/SKILL.md) — Chinese alias (`$任务系统` / `/任务系统`)
  - [`.claude-plugin/marketplace.json`](./.claude-plugin/marketplace.json) — Claude Code marketplace manifest

---

## Installation

### macOS / Linux (Homebrew)

Add this repository as a Homebrew tap using your team's repository URL, trust the tap if required by your Homebrew version, and install:

```bash
brew tap <tap-name> <repo-url>
brew trust --tap <tap-name>   # Required on Homebrew 7+ for third-party taps
brew install plane-cli
```

Upgrade later with:

```bash
brew upgrade plane-cli
```

### Windows (Winget or Portable Archive)

Install via Winget:

```powershell
winget install --id RenderCoder.PlaneCLI --exact
```

Upgrade via Winget:

```powershell
winget upgrade --id RenderCoder.PlaneCLI --exact
```

Or download `plane-cli-windows-x64.zip` and `plane-cli-windows-x64.zip.sha256` from the latest Release, verify the SHA-256 hash, extract `plane-cli.exe`, and place it on `PATH`.

### Verify Installation

```bash
plane-cli --version
plane-cli --help
```

---

## Agent Skill Installation & Summoning

This repository follows the standard `skills/<name>/SKILL.md` layout (plus `.claude-plugin/marketplace.json` for Claude Code), so you can install it directly with your internal skill manager or agent client (**Codex**, **Claude Code**, **Grok**, **agy**).

| Agent / Client | Explicit Summon Examples | Discovery Source |
| --- | --- | --- |
| **Codex / Grok** | `$plane-cli`, `$plane`, `$任务系统` | `skills/plane-cli`, `skills/plane`, `skills/任务系统` |
| **agy** | `/plane-cli`, `/plane`, `/任务系统` | `skills/plane-cli`, `skills/plane`, `skills/任务系统` |
| **Claude Code** | `/plane-cli`, `/plane` (plus natural-language trigger `任务系统`) | `.claude-plugin/marketplace.json` + `skills/` |

> Keep the CLI binary and the installed skill in sync: after upgrading `plane-cli`, update the skill in your skill manager so instructions match any new commands or flags.

---

## Configuration & Backend Boundaries

Configuration is stored locally at `~/.config/plane-cli/config.json` (directory mode `0700`, file mode `0600`). Never commit real Plane URLs or API tokens to any repository or paste them into chat logs.

```bash
plane-cli config init
plane-cli config set baseUrl https://plane.example.internal
plane-cli config set workspaceSlug your-workspace
plane-cli config set apiKey <your-plane-api-key>
plane-cli config show
```

`plane-cli config show` never prints secret values; it only reports `apiKeyConfigured` and `proTokenConfigured`.

### Two Distinct Backends

1. **Standard Plane API (default, read + write)**:
   - Uses `baseUrl`, `workspaceSlug`, and `apiKey`.
   - Powers all creates, updates, comments, relations, parent links, inline images, attachments, personal notifications, projects, modules, cycles, states, labels, links, estimates, and intake items.
2. **Pro Task API (optional, strictly read-only)**:
   - Disabled by default. Requires **all three** settings to activate:
     - `enableProTaskApi=true` (`PLANE_ENABLE_PRO_TASK_API=true`)
     - `proBaseUrl` (`PLANE_PRO_BASE_URL`)
     - `proPersonalToken` (`PLANE_PRO_PERSONAL_TOKEN`)
   - Powers cross-project search, workspace context, and personal digest read queries. Standard `apiKey` is **never** sent to Pro endpoints.

```bash
plane-cli config set enableProTaskApi true
plane-cli config set proBaseUrl https://plane-pro.example.internal
plane-cli config set proPersonalToken <your-plane-pro-token>
```

### Environment Variables

Environment variables override values from `config.json`:

| Variable | Purpose | Default |
| --- | --- | --- |
| `PLANE_BASE_URL` | Standard Plane API base URL | `https://api.plane.so` |
| `PLANE_WORKSPACE_SLUG` | Plane workspace slug | — |
| `PLANE_API_KEY` | Standard Plane API key | — |
| `PLANE_ENABLE_PRO_TASK_API` | Enable optional read-only Pro Task API (`true`/`false`) | `false` |
| `PLANE_PRO_BASE_URL` | Optional Pro Task API base URL | — |
| `PLANE_PRO_PERSONAL_TOKEN` | Optional Pro Task API personal token | — |
| `PLANE_CLI_HOME` | Override config and cache directory | `~/.config/plane-cli` |
| `PLANE_CLI_CATALOG_TTL_DAYS` | Local catalog cache TTL in days | `3` |
| `PLANE_CLI_UPDATE_CHECK_TTL_DAYS` | Update check cache TTL in days (`0` disables passive check) | `3` |
| `PLANE_CLI_UPDATE_URL` | Override releases API endpoint (advanced/testing) | Published Releases API |
| `PLANE_CLI_GITHUB_TOKEN` / `GITHUB_TOKEN` / `GH_TOKEN` | Optional fallback token used **only** if GitHub API returns 403/429 rate-limit | — |

---

## Checking for Updates & Self-Upgrading

`plane-cli` checks published Releases without requiring any GitHub token by default (and never sends Plane credentials). Results are cached in `$home/update-check.json` for 3 days (`updateCheckTtlDays`):

```bash
plane-cli update check            # Uses 3-day cache when fresh; shows platform upgrade methods
plane-cli update check --force    # Queries latest published Release immediately
plane-cli update apply            # Downloads archive, verifies .sha256, atomically replaces binary
plane-cli update apply --prefix /usr/local/bin
plane-cli config set updateCheckTtlDays 7
```

`plane-cli cache check` also includes a short-timeout, non-blocking `update` summary whenever the TTL has elapsed. Network or rate-limit errors never block normal Plane operations.

---

## Core Workflows & Command Reference

### Global Flags

- `--home DIR`: Override config/cache directory
- `--refresh`: Force catalog refresh before executing the command
- `--raw`: Return full backend payload (upload credentials and signed storage URLs are still redacted)
- `--pretty`: Pretty-print JSON output
- `--help` / `--version`

### Catalog Cache

```bash
plane-cli cache status
plane-cli cache check --project PROJ
plane-cli cache refresh --project PROJ
```

### Search, Context & Digest

```bash
plane-cli search "deployment checklist" --limit 20
plane-cli context --include-members
plane-cli digest --person alice --window-days 7
```

### Work Items, Parent Links, Dates & Rich Text

Creating a work item requires `--start-date YYYY-MM-DD` and `--target-date YYYY-MM-DD` (unless an explicitly authorized `--allow-missing-dates` flag is passed). `--description` and `--body` accept a safe Markdown subset (headings, lists, emphasis, links, inline code, fenced code blocks) and escape raw HTML. After create/update, the CLI reads back the persisted item and returns `WRITE_VERIFY` if dates or rich-text structure failed to persist.

```bash
plane-cli issue get PROJ-12
plane-cli issue get PROJ-12 --raw
plane-cli issue list --project PROJ --state "In Progress" --limit 20
plane-cli issue list --workspace --limit 30

plane-cli issue create --project PROJ --title "Design API contract" \
  --start-date 2026-09-14 --target-date 2026-09-15 \
  --module "Backend" --state "In Progress" --priority high --assignee alice

plane-cli issue create --project PROJ --title "Sub-task" \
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

> **Multiline tip**: Avoid passing literal `\n` inside single quotes (`--body 'line1\n\nline2'`). Write multiline Markdown to a temp file and pass `--body "$(cat "$file")"` or ANSI-C quoting `$'...\n\n...'`.

### Comments & Automated Comment Source (`--source`)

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

Explicit `--source ai|standard` probes `X-Plane-Comment-Source: 1` read-only before creating a comment or uploading images, and verifies the header on every list page. If the server does not advertise the capability, the command fails cleanly with `UNSUPPORTED` without posting a comment.

### Issue Relations

Supported types: `blocking`, `blocked_by`, `duplicate`, `relates_to`, `start_before`, `start_after`, `finish_before`, `finish_after`.

```bash
plane-cli issue relation list PROJ-12
plane-cli issue relation list PROJ-12 --type blocked_by
plane-cli issue relation create PROJ-12 --type blocked_by --target PROJ-10,PROJ-11
```

### Inline Images, Comment Attachments & Issue Attachments

Three media/file surfaces are strictly isolated and never fall back to one another:

- **Inline images (`--image`)** embed JPEG/PNG/WebP/GIF images inside Issue descriptions or comments via `description-assets` (if unavailable on the server, returns `DESCRIPTION_ASSET_API_UNAVAILABLE`).
- **Comment attachments (`issue comment --file` / `issue comment attachment`)** attach general files (ZIP, PDF, HTML reports, logs, Office docs, CSV, etc.) to a specific comment without altering `comment_html`. Repeat `--file PATH` to upload multiple files when creating a comment. If a later attachment fails after the comment is created, the CLI returns `COMMENT_ATTACHMENT_PARTIAL` with `comment_id`, uploaded metadata, and exact `issue comment attachment upload` retry commands (never re-run `issue comment`). `download` follows the 302 redirect manually without forwarding `X-Api-Key`; `preview` fetches HTML attachment bytes directly through the server preview endpoint; `remove` requires `--yes`.
- **Issue attachments (`issue attachment`)** upload general files to the work-item attachment panel. Upload credentials and signed storage URLs are never printed, even with `--raw`.

```bash
# Inline images
plane-cli issue comment PROJ-12 --body "Screenshot attached" --image ./result.png
plane-cli issue update PROJ-12 --description "Updated diagram" --image ./a.png,./b.png
plane-cli issue image download PROJ-12 <image-id> --output ./result.png

# Comment attachments (single-step on create or manage on an existing comment)
plane-cli issue comment PROJ-12 --body "Report and logs attached" --file ./bundle.zip --file ./report.html
plane-cli issue comment attachment upload PROJ-12 <comment-id> --file ./extra.pdf
plane-cli issue comment attachment list PROJ-12 <comment-id>
plane-cli issue comment attachment download PROJ-12 <comment-id> <attachment-id> --output ./bundle.zip
plane-cli issue comment attachment preview PROJ-12 <comment-id> <attachment-id> --output ./report.html
plane-cli issue comment attachment remove PROJ-12 <comment-id> <attachment-id> --yes

# Issue-level attachments
plane-cli issue attachment upload PROJ-12 --file ./bundle.zip
plane-cli issue attachment upload PROJ-12 --file ./export.custom --content-type text/csv
plane-cli issue attachment list PROJ-12
plane-cli issue attachment download PROJ-12 <attachment-id> --output ./bundle.zip
```

All download and preview commands require `--output PATH` and refuse to overwrite existing files unless `--force` is specified. `text/html` attachments require a `.html` or `.htm` filename extension.

### Personal Notifications

```bash
plane-cli notification list --read false --per-page 20
plane-cli notification list --mentioned true --per-page 20 --cursor <next-cursor>
plane-cli notification mark-read <notification-id>
```

### Projects, Modules, Cycles, States, Labels, Links, Estimates & Intake

```bash
# Projects & members
plane-cli project list
plane-cli project get PROJ
plane-cli project create --name "Platform" --identifier PLAT --lead alice
plane-cli project features get PROJ
plane-cli member list --project PROJ
plane-cli whoami

# Modules
plane-cli module list --project PROJ
plane-cli module create --project PROJ --name "Backend" --status in-progress
plane-cli module add-issues --project PROJ "Backend" --issues PROJ-12,PROJ-13
plane-cli module remove-issue --project PROJ "Backend" --issue PROJ-13

# Cycles
plane-cli cycle list --project PROJ
plane-cli cycle create --project PROJ --name "Sprint 1" --start-date 2026-09-14 --end-date 2026-09-28
plane-cli cycle add-issues --project PROJ "Sprint 1" --issue PROJ-12,PROJ-13
plane-cli cycle complete --project PROJ "Sprint 1"

# States, labels, links, activities, estimates, intake
plane-cli state list --project PROJ
plane-cli label list --project PROJ
plane-cli issue link create PROJ-12 --url https://plane.example.internal/docs --title "Spec"
plane-cli issue activity list PROJ-12 --limit 20
plane-cli estimate list --project PROJ
plane-cli intake list --project PROJ --status pending
```

---

## Common Error Codes

| Code | Meaning & Recommended Action |
| --- | --- |
| `USAGE` | Missing or invalid flag/positional argument; inspect `plane-cli <cmd> --help`. |
| `CONFIG_MISSING` / `CONFIG_INVALID` | Missing or malformed config value; run `plane-cli config show` and fix via `config set`. |
| `AUTH` | Invalid API key or insufficient permission (e.g. workspace/project admin endpoint). |
| `NOT_FOUND` | Unknown project, key, module, state, or ID; run `plane-cli cache refresh --project IDENT`. |
| `CONFLICT` | Duplicate resource or backend conflict (e.g. deleting a default/in-use state). |
| `UNSUPPORTED` | Endpoint not supported by the target Plane API (e.g. `relation remove`, missing `--source` capability). |
| `WRITE_VERIFY` | Post-write readback detected that explicit dates or rich-text structure did not persist. |
| `WRITE_RESULT_UNKNOWN` | Comment write timed out or returned incomplete state; inspect read-only before retrying. |
| `COMMENT_ATTACHMENT_PARTIAL` | Comment was created, but one or more `--file` uploads failed; use the returned `comment_id` and `issue comment attachment upload` to retry remaining files without re-posting the comment. |
| `DESCRIPTION_ASSET_API_UNAVAILABLE` | Server has not deployed `description-assets`; do not fall back to attachments. |
| `CHECKSUM_MISMATCH` | Downloaded release archive failed `.sha256` verification; binary was not replaced. |

---

## License

MIT — see [LICENSE](./LICENSE).
