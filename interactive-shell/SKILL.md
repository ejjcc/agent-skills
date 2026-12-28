---
name: interactive-shell
description: 跑确实需要 stdin 或持续终端交互的命令（OAuth 登录、SSH 首次确认、REPL 等），以及 CLI 拒绝在非交互环境执行、要求到终端确认的命令（如返回 CDN_IFE_CONFIRM_REQUIRED、"must be confirmed interactively"、需要 TTY 的 y/N 确认）。使用 Codex unified exec 的 PTY/session 工作流：exec_command 设置 tty=true 启动，再用 write_stdin 轮询或输入。非交互命令直接使用普通 exec_command。
metadata:
  version: 0.3.2
  requires:
    bins: ["herdr"]
  cliHelp: "herdr --help"
---

# interactive-shell

仅在命令确实需要终端交互时使用，例如 OAuth 登录、SSH 首次连接确认、REPL，或必须从 stdin 输入的命令。CLI 在非交互会话返回「需要交互确认」类错误时，先按下文「确认提示的授权边界」判断能否由 Agent 确认；能确认就用本 skill 直接完成，不要把命令交给用户用 `!` 执行。能通过参数非交互完成的命令，直接使用普通 `exec_command`。

## 工作流

1. 用 `exec_command` 启动命令，设置 `tty=true`，并给出合适的 `yield_time_ms`。
2. 如果命令尚未退出，记录返回的 `session_id`。
3. 用 `write_stdin` 操作该会话：
   - 仅等待新输出：省略 `chars`，设置合适的 `yield_time_ms`。
   - 回答提示：通过 `chars` 写入文本；需要回车时包含 `\n`。
   - 中断命令：写入 `\u0003`（Ctrl-C）。
4. 持续使用同一个 `session_id`，直到命令返回退出码；根据退出码和最终输出判断结果。

## 交互边界

- 密码、验证码、2FA、OAuth 授权页等敏感输入，明确提示用户，并等待用户操作或提供输入；不要猜测或绕过。
- 不要把密钥、密码或 token 直接写进命令行，避免进入 shell history 或工具日志。
- 不要无期限轮询。等待外部人工操作时定期报告状态，必要时中断并说明如何继续。
- 使用 PTY 不代表获得额外权限；仍遵守当前审批、沙箱和外部操作约束。

## 确认提示的授权边界

CLI 的 y/N、`type yes to confirm` 一类确认提示，按目标对象分两档：

- **Agent 可直接确认**：清理本次任务中 Agent 自己创建的临时产物，如测试文件、探测页、临时分支或临时对象，且已核对确认目标仅限这些产物（先 list 或读回目标路径）。确认后核验结果，例如资源列表为空、URL 返回 404。
- **先取得用户明确确认**：删除或覆盖用户已有的资源、开通计费、变更凭证或权限，以及其他 skill 明确要求交还真人的操作（如开通付费模型）。用户确认后，只回答与确认内容一致的那一个提示；提示中的目标与确认内容不一致时，中断（Ctrl-C）并重新确认。

其他 skill 对同一操作有更严格的要求时，以那个 skill 为准。

## 示例

启动交互命令：

```text
exec_command({ cmd: "gh auth login", tty: true, yield_time_ms: 1000 })
```

命令返回 `session_id` 后，等待输出或回答提示：

```text
write_stdin({ session_id: 123, yield_time_ms: 5000 })
write_stdin({ session_id: 123, chars: "y\n", yield_time_ms: 1000 })
```

## Fallback：exec_command 运行时不可用时

部分会话（如 CCD/headless）没有加载 Codex unified exec 工具（`exec_command` / `write_stdin` 不存在，
ToolSearch 也查不到）。此时退回 Herdr 的命名 session + pane API。

提示和回答能事先确定时，用脚本一次完成。脚本负责启动临时 server、按顺序回答提示、透传退出码并清理会话；等不到提示或命令超时返回 124：

```bash
~/.claude/skills/interactive-shell/scripts/herdr_pty_run.sh [--cwd DIR] [--timeout MS] -- \
  '<command>' '<prompt-regex>' '<answer>' ['<prompt-regex>' '<answer>' ...]

# 例：删除本次任务上传的测试文件
~/.claude/skills/interactive-shell/scripts/herdr_pty_run.sh -- \
  'my-cli storage delete --dir <dir> --file <name>' 'type y/yes to confirm:' y
```

提示正则只匹配面板最后两行的行尾，已回答过的同文案提示不会重复命中。回答不得包含密钥或口令。需要根据中途输出决定下一步时，改用下面的手动 pane API。

在 Herdr pane 里运行时，环境继承了指向用户主 server 的 `HERDR_SOCKET_PATH`，它的优先级高于 `HERDR_SESSION`。不先 `unset HERDR_SOCKET_PATH`，后续命令都会发到主 server：临时 workspace 建在用户的主 session 里，`session stop/delete` 也清理不到。就绪检查要同时核对 `socket:` 路径落在 `sessions/<session>/` 下，不能只看 `status: running`。

先启动独立的 headless server：

```bash
unset HERDR_SOCKET_PATH
herdr_session="interactive-shell-$$"
herdr_log="$(mktemp -t interactive-shell-herdr.XXXXXX)"
nohup env HERDR_SESSION="$herdr_session" herdr server >"$herdr_log" 2>&1 &

herdr_ready=0
for _ in {1..50}; do
  herdr_status="$(HERDR_SESSION="$herdr_session" herdr status server 2>/dev/null || true)"
  if grep -q '^status: running$' <<<"$herdr_status" \
      && grep -q "^socket: .*/sessions/${herdr_session}/herdr\.sock$" <<<"$herdr_status"; then
    herdr_ready=1
    break
  fi
  sleep 0.1
done
if [[ "$herdr_ready" != 1 ]]; then
  sed -n '1,120p' "$herdr_log"
  exit 1
fi
```

创建 workspace 后，从 JSON 响应的 `.result.root_pane.pane_id` 记录 `<pane-id>`，再启动并驱动交互命令：

```bash
HERDR_SESSION="$herdr_session" herdr workspace create --cwd "$PWD" --label interactive-shell --no-focus
HERDR_SESSION="$herdr_session" herdr pane run <pane-id> '<command>; printf "\nCMD_EXIT:%s\n" "$?"'

# 等待提示，不要用固定时长的裸 sleep。
HERDR_SESSION="$herdr_session" herdr pane wait-output <pane-id> --regex '<prompt-pattern>' --timeout 30000

# 普通文本与 Enter 分开发送；中断时发送 ctrl+c。
HERDR_SESSION="$herdr_session" herdr pane send-text <pane-id> '<answer>'
HERDR_SESSION="$herdr_session" herdr pane send-keys <pane-id> enter
# HERDR_SESSION="$herdr_session" herdr pane send-keys <pane-id> ctrl+c

HERDR_SESSION="$herdr_session" herdr pane wait-output <pane-id> --regex 'CMD_EXIT:[0-9]+' --timeout 300000
HERDR_SESSION="$herdr_session" herdr pane read <pane-id> --source recent-unwrapped --lines 120
HERDR_SESSION="$herdr_session" herdr session stop "$herdr_session"
HERDR_SESSION="$herdr_session" herdr session delete "$herdr_session"
```

`pane run` 用于提交 shell 命令；`pane send-text` + `pane send-keys` 用于回答交互提示。Herdr 管理真实 PTY，因此 clack 等 TUI 场景优先使用 pane API，不要改用管道 stdin。敏感输入的边界规则与上文一致。
