---
name: ruminate
metadata:
  version: 2.0.2
user-invocable: true
description: >-
  统一复盘、Skill 即时纠偏与结构审计工作流。覆盖三种模式：(1) 即时纠偏：当 Skill 执行失败、报错、输出异常、
  用户纠正行为、提供绕过限制的 workaround、临时修改脚本或 prompt、或 Skill 应触发未触发时定位根因并提案修复；
  (2) 会话复盘：回顾当前会话提炼可复用模式，沉淀为 Script、Hook、Skill、Rule 或 Memory；
  (3) 结构审计：检查 Skill 目录范式、frontmatter 合规性与参考文档拆分方案。
  触发词：/ruminate、/reflect、/skill-reflect、/audit-skill、反刍、复盘、反思、沉淀、总结经验、
  审计 skill 结构、优化 skill 目录、skill 结构有问题吗、这个 skill 该怎么优化。
---

# /ruminate: 复盘、即时纠偏与结构审计

`/ruminate` 用于复盘与改进既有工作流及 Skill。吸收外部资料或清理过时配置时，按 `AGENTS.md` 直接读取 `eat` 或 `shit` 的技能文件。

## 模式路由

按触发上下文自动进入对应模式：

| 模式 | 触发场景 | 核心产出 |
|------|----------|----------|
| **Mode 1: 即时纠偏 (Instant Reflect)** | 会话中被动触发：Skill 报错、用户当场纠正、绕过限制的 workaround、临时改脚本/prompt、应触发未触发 | 根因定位 + 影响扫描 + 精简修复提案 |
| **Mode 2: 会话复盘 (Session Ruminate)** | 会话结束或手动执行 `/ruminate`，要求复盘、沉淀本轮经验 | 编号反思报告（自动排除 Mode 1 已落盘项） |
| **Mode 3: 结构审计 (Structure Audit)** | `/ruminate audit <skill>`、用户要求审计结构、或单 Skill 累计 Mode 1 纠偏达 3+ 次 | 目录范式迁移与结构优化方案 |

---

## Mode 1: 即时纠偏 (Instant Reflect)

1. **定位根因类别**：明确问题归属：
   - **指令模糊**：Agent 理解偏差，执行了错误操作
   - **脚本缺陷**：脚本报错、漏扫或输出格式错误
   - **参考过时**：引用的 API、参数或格式已变更
   - **触发过窄 / 过宽**：匹配意图未激活，或在不相关场景误触发
   - **环境依赖**：缺少工具、权限、认证状态或路径依赖
2. **重读原文**：必须重新读取目标文件（`SKILL.md`、相关脚本或规则）原文，确认缺陷确实存在，不凭记忆判断。
3. **影响扫描**：运行扫描脚本获取跨技能、规则与 `CLAUDE.md` 的联动引用：
   ```bash
   bash ~/.dot-agents/skills/ruminate/scripts/impact_scan.sh "<target>" "<keyword>"
   ```
4. **选择修复层级**：阅读 [references/determinism-ladder.md](references/determinism-ladder.md)，按确定性优先级 `Script > Hook > Skill > Rule` 选择修复层（能用脚本固化就不靠指令，能用 Hook 拦截就不依赖模型记忆）。
5. **输出精简提案**：向用户呈现修复方案，包含：
   - **改什么文件**：具体路径与变更要点
   - **如何消除根因**：说明为何能防复发
   - **联动影响**：Step 3 扫描发现的相关文件
   - **风险评估**：是否可能影响其他流程
6. **确认后执行**：经用户确认后再修改文件。本地维护 Skill 需按 `~/.dot-agents/rules/skill-version.md` 递增 `metadata.version`，完成后执行 git commit。

---

## Mode 2: 会话复盘 (Session Ruminate)

1. **扫描会话信号**：回顾整场会话，识别 6 类信号：
   - **用户纠正**（最高优先级）：用户明确指出错误或偏好
   - **重复模式**：同一类搜索、文件处理或命令序列出现 2+ 次
   - **临时 workaround**：遇阻后的绕过方案，需评估是否固化
   - **非显然决策点**：选 A 而非 B 的权衡依据
   - **工具 / API 新发现**：未记录的命令用法、接口行为或项目约定
   - **新工作流**：多步骤组合或工具链协作模式
   - **去重约束**：自动排除本会话内已通过 Mode 1 处理并落盘的项，避免重复提问。
2. **查重与层级判定**：对每项候选运行 `impact_scan.sh` 核对现有 Skill/Rule 重叠度，并按 [references/determinism-ladder.md](references/determinism-ladder.md) 确定沉淀形态（优先级：`改进现有 > 新建 Script / Hook / Skill / Rule / Memory / 知识库`）：
   - **Script**：确定性操作（校验、扫描、转换），归入目标 Skill 的 `scripts/`
   - **Hook**：无须语义判断的固定前后置拦截，归入 `~/.claude/hooks/` + `settings.json`
   - **Skill**：可复用的多步骤工作流，在 `~/.dot-agents/skills/` 或 `~/.dot-agents/skills-pool/` 中按分组维护
   - **Rule**：跨技能行为约束或路由逻辑，归入 `~/.dot-agents/rules/<name>.md`
   - **Memory / 知识库**：用户偏好、项目上下文或领域事实，归入对应 memory 或知识库
3. **输出编号反思报告**：包含会话摘要、编号候选（来源 / 类型 / 理由 / 一句话预览）、不沉淀项及原因，最后询问用户执行哪些编号（如 `1,3`、`all` 或 `none`）。
4. **确认后执行**：按用户选择修改或新建对应资产（新建或修改本地 Skill 维护 `metadata.version`），完成后执行 git commit。

### 沉淀判断标准

- **值得沉淀**：会话中第二次出现的模式；用户明确纠正或偏好；耗时 >3 步且可复用的流程；会话中形成的清晰决策树。
- **不值得沉淀**：项目特定一次性操作；已被 `CLAUDE.md` 或现有 Rule 覆盖的行为；无法写成可执行指令的抽象总结；应直接体现在代码里的模式。
- **执行原则**：宁缺毋滥；改进现有优先于新建；每条建议必须具体可操作；用户纠正优先级高于自发归纳。

---

## Mode 3: 结构审计 (Structure Audit)

1. **运行结构审计脚本**：
   ```bash
   bash ~/.dot-agents/skills/ruminate/scripts/audit_structure.sh <skill-dir-path>
   ```
   获取 JSON 格式审计结果（检测范式、行数、内联 bash 块数、issues 与 suggestions）。
2. **按需加载参考文档**（仅按检出项读取，避免全量加载）：
   - frontmatter 或规范问题：阅读 [references/spec-constraints.md](references/spec-constraints.md)
   - 目录范式与结构拆分：阅读 [references/design-patterns.md](references/design-patterns.md)
   - 反模式检出：阅读 [references/anti-patterns.md](references/anti-patterns.md)
   - 修复层级选择：阅读 [references/determinism-ladder.md](references/determinism-ladder.md)
3. **输出优化方案**：
   - 当前范式 → 目标范式（如 `pure-instruction` → `script-driven+reference-doc`）
   - 需抽取到 `scripts/` 的确定性操作或内联 bash 块
   - 需拆分到 `references/` 的按需章节
   - frontmatter 修复项与预估改动量
4. **确认后执行**：经用户确认后分步修改，递增版本号，并重跑 `audit_structure.sh` 验证 0 issues 后 git commit。

---

## 升级规则

- 同一问题连续触发 Mode 1 达 **2 次**：停止局部修补，重新审视目标 Skill 的整体设计。
- 同一 Skill 累计不同问题触发 Mode 1 达 **3+ 次**：判定为结构性问题，自动建议升级至 Mode 3（结构审计）。
- Mode 3 审计发现 Skill 过时、冗余或应合并删除：建议调用 `/shit`。
- 审计发现需要吸收新的外部领域知识：建议调用 `/eat`。

## 成熟度信号

当本地维护的 Skill 同时满足以下条件时，可主动建议对外发布（完整规范见 [references/spec-constraints.md](references/spec-constraints.md)）：

- 真实任务中成功使用 >= 3 次
- 最近 3 天（或连续 5 次成功执行）无 Mode 1 纠偏修复
- `SKILL.md` <= 300 行，frontmatter 完整且合规
- 无硬编码绝对路径或敏感凭证

包含组织特定逻辑的内部 Skill，或用户已拒绝发布的 Skill，不再建议发布。
