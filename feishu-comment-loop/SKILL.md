---
name: feishu-comment-loop
description: 飞书文档评论处理闭环——列出、回复、按评论 quote 锁定唯一 block 并安全修改、resolve，需要时与本地 Markdown 双写并 commit。当用户给出飞书文档链接并要求「解决评论/处理评论/回复评论/只改这条评论锁定的段落/锚定 block 安全修改」时使用。
metadata:
  version: 1.2.0
---

# 飞书文档评论处理闭环

处理飞书文档上的评论。文档由本仓 Markdown 维护时保持云端和本地双写；纯云端文档跳过本地步骤。

## 模式选择

- **锚定模式（默认安全模式）**：用户指定某条 comment ID、说「只处理这条」「只改评论选中的部分」「锚定 block」「安全修改」，或目标是他人维护的纯云端文档时使用。每次只处理一条评论，只允许替换该评论唯一锚定的 block，不处理或 resolve 其他评论。
- **全量闭环模式**：仅当用户明确要求「处理全部未解决评论」时使用，逐条处理直到 unsolved 归零。指令类评论只要能唯一锚定，仍按锚定模式的写入约束处理。

锚定模式中，若用户未给 comment ID 且有多条未解决评论，列出 comment ID + quote 请用户选择；禁止自行选择。

## 流程

### 1. 列未解决评论

```bash
lark-cli drive file.comments list --file-token <DOCX_TOKEN> --file-type docx --as user --page-all
```

- token 用 **docx token**（wiki 链接先经 lark-doc 解析出 obj_token）
- 过滤 `is_solved == false`；每条取 `comment_id`、`quote`（锚点文本）、`reply_list` 里的用户原话
- 锚定模式只保留用户指定的一条 `comment_id`。该评论已 resolve 或不存在时停止，不改选其他评论
- **动笔前对比云端最新 `revision_id` 保护用户手改内容**：若文档存在本地映射（如 `synced_revision`），动笔前先读取云端最新 `revision_id`；若云端 `revision_id` 大于本地 `synced_revision`，必须先核对云端标题与正文差异，严格保留用户在飞书原文中的手动修改（如改定的标题、措辞）并同步回本地，禁止用旧本地文件反向覆盖

### 2. 分类

| 类型 | 判定 | 处理 |
|---|---|---|
| 问答类 | 「怎么理解」「什么意思」「给出依据」「这是什么」「如何做到」「怎么算的」 | 写带证据的回帖；答案对读者普遍有价值时，锚定模式只能融入目标 block，否则只回帖；**因评论 `is_solved: true` 后在飞书界面默认收起，向用户汇报时必须在 CLI 对话正文中逐条直接给出「原评论问题 → 完整解答」** |
| 指令类 | 「删掉」「改成 X」「不要 Y」「给出链接」 | 锚定模式只改目标正文 block；画板、代码或其他产物要求停止并报告超出范围 |
| 自答类 | 「不是问题」「不用管」 | 按批示执行（通常是删除对应内容），回帖确认 |

### 3. 锁定唯一 block（锚定模式必须）

1. 要求评论 `quote` 非空。空 quote 属于文档级评论，只允许回帖，禁止改正文。
2. 用 quote 中有区分度的短句局部读取，不全文 fetch：

   ```bash
   lark-cli docs +fetch --doc <DOC> --scope keyword --keyword '<UNIQUE_QUOTE>' \
     --context-before 1 --context-after 1 --detail with-ids --as user
   ```

3. 只在完整 quote 唯一出现于一个可独立替换的文本叶子 block 时继续。若 API 直接返回锚定 block ID，仍要回读确认 quote 在该 block 内。
4. 把唯一 block ID 固定为本次唯一 allowlist：`TARGET_BLOCK_IDS = {<block_id>}`。同时记录目标 block 的完整 XML/文本、父 block ID、相邻 sibling 顺序与资源 token。从 fetch 结果读取基准 `revision_id`；若结果不含 revision，用只读元数据请求获取：

   ```bash
   lark-cli api GET /open-apis/docx/v1/documents/<DOCX_TOKEN> --as user
   ```
5. 以下任一情况必须 fail closed，只报告原因，不写入、不 resolve：
   - quote 空、不存在或在多个 block 重复出现；
   - quote 跨多个 block；
   - 目标是 table/grid/callout 容器、图片、画板、电子表格、Base 或其他资源 block；
   - 无法获得精确 block ID 或 revision；
   - 评论要求修改锚定 block 之外的内容。

### 4. 生成改动并预览 diff

- 从目标 block 的完整原文生成完整 replacement，只修改评论要求的局部。原样保留非目标文字、样式、`<cite>`、`<img>`、`<source>` 和资源 token。
- 展示 `comment_id`、quote、目标 block ID 和 before/after diff。用户已在初始请求中明确授权立即执行时可继续；否则等待用户确认。
- 同一个 block 的多处改动必须合并为一次 replacement，不对同一 block 连续写入。

### 5. 预检并修改正文

#### 锚定模式

1. 写入前重新读取目标 block 和文档 revision。只有 block ID 仍存在、quote 仍在该 block 内、目标完整原文和基准 revision 均未变化时才写入；否则停止并重新生成 diff。
2. 云端正文只允许执行一次 `block_replace`，且 `--block-id` 必须完全等于 allowlist 中的唯一 ID，`--revision-id` 必须使用基准 revision：

   ```bash
   lark-cli docs +update --doc <DOC> --command block_replace \
     --block-id <TARGET_BLOCK_ID> --revision-id <BASELINE_REVISION> \
     --content @replacement.xml --as user
   ```

3. 禁止 `str_replace`、`overwrite`、`append`、`block_insert_after`、`block_delete`、`block_move_after`、`block_copy_insert_after`、Raw API 批量写入或任何非 allowlist block 写入。写入失败时禁止降级为全文替换，也禁止自动升级到 `lark-doc-expert`。
4. 文档有本地 Markdown 映射时，只修改对应的唯一原文片段；本地匹配不唯一时停止双写并报告，不扩大替换范围。改完用 `git diff -- <file>` 确认。

#### 全量闭环模式

- 指令类评论优先按上述锚定流程逐条修改。
- 只有本 agent 维护的产物且用户明确授权跨 block 修改时，才可按 `lark-doc` 常规精准编辑流程执行；不得把锚定模式的失败当作扩大范围的理由。

### 6. 回读验证

- `block_replace` 可能产生新 block ID；不复用旧 ID。用原 quote 的相邻上下文重新局部 fetch，找到 replacement 所在的新 block。
- 确认 replacement 精确出现一次，父子关系与 sibling 顺序未变，相邻 block 内容和资源 token 与写前快照一致。
- 出现任何额外 block 变化时，不继续写入或 resolve，立即报告 before/after 快照与异常范围。

### 7. 回帖 + resolve

```bash
# 回帖
lark-cli drive file.comment.replys create --file-token <T> --file-type docx --comment-id <ID> \
  --data '{"content":{"elements":[{"type":"text_run","text_run":{"text":"..."}}]}}' --as user
# resolve
lark-cli drive file.comments patch --file-token <T> --file-type docx --comment-id <ID> \
  --data '{"is_solved":true}' --as user
```

只有回读验证成功（且需要时完成本地双写和 commit）后才回帖并 resolve。回帖内容包含：做了什么、comment ID、新 block ID、章节名，以及 commit hash（如有）。措辞过度被质疑时如实改口径，不辩解。

### 8. 终验

- 锚定模式：确认目标 comment ID 已 resolve，其他评论状态与基准一致。
- 全量闭环模式：重新 list 确认 unsolved 归零。
- 有本地映射时，本地和云端分别验证本次唯一改动，并确认未覆盖用户此前在云端的手改内容。
- **问答类评论必须在 CLI 对话中逐条直接作答**：凡本轮包含问答/质疑类评论（「这是什么」「怎么理解」「如何做到」「怎么算的」等），终验向用户汇报时必须在 CLI 聊天正文中先逐条列出「原评论问题 → 直接完整解答」，禁止只给「已在第 X 节补充说明」的位置摘要让用户回长文翻找。

## 已验证的坑

1. **锚定模式禁止 str_replace**：它是文档级文本匹配，不能作为 block allowlist 的实现。
2. **本地 Markdown 与云端样式差异**：本地是 `` `code` `` 反引号，云端是样式化文本。双写时分别做唯一性检查，不共用 pattern。
3. **块级写返回值不可信**：同一块连续两次 `block_replace` 可能静默失效；锚定模式只写一次，且必须回读。
4. **block ID 会因替换而变**：`block_replace` 后重新 fetch `with-ids` 取新 ID，不复用旧 ID。
5. **删除必须保留 block 边界**：锚定模式中「删掉这句」应替换目标 block 的完整内容，不用 `block_delete`。若删除后 block 应为空或会改变容器结构，停止请用户明确授权非锚定编辑。

## 边界

- 不代替用户 resolve 与产物修改无关的讨论型评论（如两人对话中）。他人维护的文档只处理用户明确指定的单条评论，禁止全量闭环
- 评论要求的操作超出文档范围（改代码仓、发消息）时，按对应领域的规则执行，回帖引用结果
- 锚定模式是 Skill 工作流约束，不会改变飞书文档的 ACL；当前用户身份仍需要文档写权限
