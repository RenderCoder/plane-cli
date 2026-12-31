---
name: 任务系统
description: >
  Plane 任务系统技能中文入口。使用 $任务系统、/任务系统 或直接提及查任务、建任务、更新工单、发评论、
  关联依赖、上传附件与查通知时触发，所有操作均通过 plane-cli 执行。
metadata:
  requires:
    bins: ["plane-cli"]
  cliHelp: "plane-cli --help"
---

# 任务系统（plane-cli 中文入口）

本技能为 `plane-cli` 的中文薄别名入口。

1. 请先完整阅读并严格遵守同级目录的 `../plane-cli/SKILL.md`（唯一规范真相源），包括目录缓存、批处理协议、日期与富文本契约、父子与依赖关系、附件与正文图片、`--source ai` 评论来源及版本升级确认约定。
2. 若当前环境仅单独安装了本目录而缺少 `../plane-cli/SKILL.md`，请先运行 `plane-cli --help` 与 `plane-cli cache check`，所有读写一律经由 `plane-cli` 完成，禁止手拼 REST 请求，严禁在对话或仓库中泄露真实服务地址或任何 Token。
