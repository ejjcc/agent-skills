#!/usr/bin/env bash
# Run one command in a real PTY through a throwaway Herdr session, answer
# prompts in order, print the final output, and exit with the command's code.
#
# Usage:
#   herdr_pty_run.sh [--cwd DIR] [--timeout MS] -- '<command>' [<prompt-regex> <answer>]...
#
# Each prompt regex is matched only against the end of the last lines of the
# pane, so an already answered prompt with the same text is not matched again.
# Answers are typed literally and followed by Enter. Never pass secrets as
# answers: they would land in the process list and tool logs.
set -euo pipefail

cwd="$PWD"
timeout_ms=300000
while [[ $# -gt 0 ]]; do
  case "$1" in
    --cwd) cwd="$2"; shift 2 ;;
    --timeout) timeout_ms="$2"; shift 2 ;;
    --) shift; break ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done
[[ $# -ge 1 ]] || { echo "usage: $0 [--cwd DIR] [--timeout MS] -- '<command>' [<prompt-regex> <answer>]..." >&2; exit 2; }
cmd="$1"; shift
(( $# % 2 == 0 )) || { echo "prompt regex and answer must come in pairs" >&2; exit 2; }

# Inside a Herdr pane HERDR_SOCKET_PATH points at the user's main server and
# takes precedence over HERDR_SESSION; without this unset every command below
# would create and leave workspaces in the user's main session.
unset HERDR_SOCKET_PATH
export HERDR_SESSION="interactive-shell-$$-$RANDOM"
log="$(mktemp -t interactive-shell-herdr.XXXXXX)"
nohup herdr server >"$log" 2>&1 &
server_pid=$!

cleanup() {
  herdr session stop "$HERDR_SESSION" >/dev/null 2>&1 || true
  herdr session delete "$HERDR_SESSION" >/dev/null 2>&1 || true
  kill "$server_pid" >/dev/null 2>&1 || true
  rm -f "$log"
}
trap cleanup EXIT

# Require the throwaway server's own socket, not just any running server.
ready=0
for _ in {1..50}; do
  status="$(herdr status server 2>/dev/null || true)"
  if grep -q '^status: running$' <<<"$status" \
      && grep -q "^socket: .*/sessions/${HERDR_SESSION}/herdr\.sock$" <<<"$status"; then
    ready=1; break
  fi
  sleep 0.1
done
if [[ "$ready" != 1 ]]; then
  printf '%s\n' "$status" >&2
  sed -n '1,120p' "$log" >&2
  exit 1
fi

pane="$(herdr workspace create --cwd "$cwd" --label interactive-shell --no-focus | jq -r '.result.root_pane.pane_id')"
[[ -n "$pane" && "$pane" != null ]] || { echo "failed to create pane" >&2; exit 1; }

# The marker is assembled by printf so the echoed command line never matches it.
herdr pane run "$pane" "$cmd; printf '\n__PTY%s:%s\n' _EXIT \"\$?\""

while [[ $# -gt 0 ]]; do
  if ! herdr pane wait-output "$pane" --source recent-unwrapped --lines 2 \
      --regex "(?m)(${1})[[:space:]]*\$" --timeout "$timeout_ms" >/dev/null; then
    echo "prompt not seen: $1" >&2
    herdr pane read "$pane" --source recent-unwrapped --lines 40 >&2
    exit 124
  fi
  herdr pane send-text "$pane" "$2"
  herdr pane send-keys "$pane" enter
  shift 2
done

if ! herdr pane wait-output "$pane" --source recent-unwrapped --regex '__PTY_EXIT:[0-9]+' --timeout "$timeout_ms" >/dev/null; then
  echo "command did not finish within ${timeout_ms}ms" >&2
  herdr pane read "$pane" --source recent-unwrapped --lines 40 >&2
  exit 124
fi

out="$(herdr pane read "$pane" --source recent-unwrapped --lines 200)"
printf '%s\n' "$out"
code="$(printf '%s\n' "$out" | sed -n 's/.*__PTY_EXIT:\([0-9][0-9]*\).*/\1/p' | tail -1)"
exit "${code:-1}"
