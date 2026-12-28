# Markdown 格式细则

写入或修改 Markdown 文档（wiki、docs、方案、要同步到飞书的 md）时适用。原为全局规则 `markdown-style-guide.md`，2026-11-18 按用户要求收敛到本 skill。Mermaid 写法细则在 `mermaid-diagrams` skill。

## 通用

- 中文输出中使用「」代替 ""。
- `**加粗**` 内不嵌套「」引号：Obsidian 对 `**` 内含特殊字符解析不稳定，会导致加粗失效。写 `**工具 × 模型**`，不写 `**「工具 × 模型」**`。
- 如无必要不使用分割线（`---`），章节之间用标题层级区分。
- 不用 ASCII art 画图（`┌──┐`、`│`、`▼` 等）。

## 图与表

- 以图片嵌入的图优先使用 PNG：飞书图片块只接受 PNG、JPEG、GIF、WebP，不接受 SVG；PNG 兼容 Obsidian 和飞书。飞书画板可直接导入 SVG。
- 图表下方的说明文字直接陈述与图关联的关键信息，不加「旁白：」「注：」「说明：」等元前缀（2026-07-29 用户纠正）。
- HTML `<table>`（例如从飞书或保真源转出的宽表、含 `rowspan`/`colspan` 的表）必须外套 `<div style="overflow-x:auto;">...</div>`，否则 Obsidian 等 viewer 会压扁或溢出。纯 Markdown pipe 表不需要。

## 高亮块

使用飞书格式，不用 Obsidian 的 `> [!note]` 语法（飞书不认）：

```html
<callout emoji="💡" background-color="light-orange" border-color="light-orange">

高亮内容（仅支持文本、列表、代码块，不支持表格）

</callout>
```

可选颜色：`light-orange`、`light-blue`、`light-red`、`light-green`、`light-grey`。

## 标题序号（仅技术方案与规划文档）

适用于 `**/plans/**/*.md` 和 `**/docs/*.md` 下的技术方案与规划文档。其他 md（README、skill reference 等）不加序号。

```markdown
## 1. 背景
### 1.1 已有基础设施
### 1.2 当前瓶颈
## 2. 目标
### 2.1 业务目标
```

- 一级标题（`#`）不加序号，用作文档标题。
- 二级标题用 `1.` `2.` `3.`，三级标题用 `1.1` `1.2` `2.1`。
- 新增或调整章节时同步更新序号。
