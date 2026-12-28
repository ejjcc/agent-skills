# Agent Skills

Curated collection of my **high-frequency, self-authored** skills for Claude Code, Codex, and Antigravity CLI.

Standalone methodology/workflow repos and vendor-shipped skills live in their own repositories (see [Standalone Repos](#standalone-repos) and [Related Collections](#related-collections)).

## Categories

- [Feishu / Lark](#feishu--lark) — 在官方 `lark-cli` 之上的高频文档工作流
- [Skill & Knowledge Management](#skill--knowledge-management) — Skill 的吸收、清理、复盘与知识沉淀
- [Writing, Diagrams & Productivity](#writing-diagrams--productivity) — 技术写作、图表、交互终端与本地效率工具

---

## Feishu / Lark

在官方 [larksuite/cli](https://github.com/larksuite/cli) 及其自带 skills 之上的自研补充层。

| Skill | Description |
| --- | --- |
| [lark-doc-expert](./lark-doc-expert/) | 飞书文档专家层：block 结构诊断、原始 OpenAPI 访问、上传后格式修复 |
| [feishu-comment-loop](./feishu-comment-loop/) | 飞书文档评论处理闭环：分类处理、按 quote 锁定 block 安全修改、resolve |
| [feishu-doc-update](./feishu-doc-update/) | 将本地 Markdown 变更同步回飞书文档（block 级直更 / 冲突修订版 / 评论保护） |
| [feishu-doc-to-md](./feishu-doc-to-md/) | 将飞书文档 / 知识库导出为本地 Markdown（含图片本地化） |
| [lark-animated-flowchart](./lark-animated-flowchart/) | 生成轻量交互动画流程图 HTML 并通过 HTML Box 嵌入飞书文档 |

## Skill & Knowledge Management

| Skill | Description |
| --- | --- |
| [ruminate](./ruminate/) | 统一复盘、Skill 即时纠偏与结构审计工作流（合并原 `skill-reflect`） |
| [codify](./codify/) | 将会话上下文的核心要点、踩坑经验沉淀为结构化 Markdown 文档 |
| [eat](./eat/) | 吸收外部资料（URL / 代码片段 / 文档），内化为可复用的 Skill 或规则 |
| [shit](./shit/) | 排查并清理过时、冗余、冲突的 Skill、Rule 与 Memory |

## Writing, Diagrams & Productivity

| Skill | Description |
| --- | --- |
| [tech-doc-writing](./tech-doc-writing/) | 技术文档写作规范：自顶向下结构化表达与 Markdown 格式细则 |
| [engineering-artifact-design](./engineering-artifact-design/) | 温暖编辑风格的自包含 HTML 技术评审 / 架构说明产物设计规范 |
| [mermaid-diagrams](./mermaid-diagrams/) | 用 Mermaid 语法创建流程图、时序图、类图、ER 图等技术图 |
| [interactive-shell](./interactive-shell/) | 交互式命令工作流：PTY session 或 Herdr headless fallback 处理 OAuth / SSH / REPL / 交互确认 |
| [pdf-edit](./pdf-edit/) | 基于 PyMuPDF 精确编辑 PDF 文字：替换 / 删除文本并保留超链接与排版 |
| [smart-ocr](./smart-ocr/) | 基于 macOS Vision 框架与 Apple Neural Engine 的本地图片文字提取 |

---

## Standalone Repos

需要独立方法论、脚手架或测试套件的项目单独成仓，不在此合集中重复镜像：

- [ejjcc/from-context](https://github.com/ejjcc/from-context) — **Start your coding agent from a Context repo, not a single code repo**：独立项目 Context / Harness 知识工作台脚手架、双层索引 Wiki、两文件决策台账与零依赖自检
- [ejjcc/herdr-team](https://github.com/ejjcc/herdr-team) — 在 [Herdr](https://herdr.dev) 工作区中协调多个编程 Agent 的分层编排与恢复工作流
- [ejjcc/agent-profiles](https://github.com/ejjcc/agent-profiles) — 跨设备与跨客户端（Codex / Claude Code / Antigravity CLI）的 Skill 与指令 Profile 管理

## Install

```bash
# skills CLI (skills.sh) — pick skills interactively
npx skills add ejjcc/agent-skills

# or install a single skill
npx skills add ejjcc/agent-skills --skill <skill-name>

# or plain copy
cp -R <skill-name> ~/.claude/skills/
```

## Related Collections

Skills I use frequently but do not mirror here because they are maintained upstream:

- [larksuite/cli](https://github.com/larksuite/cli) — official Lark CLI, ships 27 `lark-*` skills (doc/base/sheets/im/calendar/...)
- [anthropics/skills](https://github.com/anthropics/skills) — Anthropic official skills (`frontend-design`, `docx`/`pptx`/`xlsx`/`pdf`, ...)
- [fireworks-tech-graph](https://www.npmjs.com/package/@yizhiyanhua-ai/fireworks-tech-graph) — standalone SVG/PNG technical diagrams

## License

[MIT](LICENSE)
