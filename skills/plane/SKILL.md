---
name: plane
description: >
  Short alias for the plane-cli skill. Summon with $plane or /plane to search, read, create,
  update, comment on, or manage Plane work items, relations, notifications, images, and attachments.
metadata:
  requires:
    bins: ["plane-cli"]
  cliHelp: "plane-cli --help"
---

# plane

Thin alias for `plane-cli`.

1. Read and follow `../plane-cli/SKILL.md` as the single source of truth for all rules, safety boundaries, batching, `--source ai` comment rules, attachments, dates, and upgrade checks.
2. If `../plane-cli/SKILL.md` is unavailable in a standalone installation, run `plane-cli --help` and `plane-cli cache check` first, execute all Plane operations exclusively through `plane-cli`, never hand-craft REST calls, and never print or commit real service URLs or tokens.
