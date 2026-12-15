#!/usr/bin/env bash
# install-hermes-patch.sh: install, update or remove the hermes-patch command.
# Run with sudo.
# Patch repo: /home/logikisto/Documents/Applications/hermes-patch
# Git dir:    /home/logikisto/Documents/Applications/hermes-patch/.git
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
GIT_DIR="$REPO_DIR/.git"
SRC="$REPO_DIR/hermes-patch"
DEST="/usr/local/bin/hermes-patch"

usage() {
  cat <<'EOF'
install-hermes-patch.sh: install, update or remove the hermes-patch command.

Usage:
  sudo ./install-hermes-patch.sh             show the summary and install to /usr/local/bin
  sudo ./install-hermes-patch.sh --update    git pull the patch repo, then install
  sudo ./install-hermes-patch.sh --uninstall remove /usr/local/bin/hermes-patch
  ./install-hermes-patch.sh --help           show this help

Patch repo: /home/logikisto/Documents/Applications/hermes-patch
Git dir:    /home/logikisto/Documents/Applications/hermes-patch/.git
EOF
}

case "${1:-}" in
  --help|-h) usage; exit 0 ;;
esac

if [ "$(id -u)" -ne 0 ]; then
  echo "install-hermes-patch: run with sudo" >&2
  exit 1
fi

case "${1:-}" in
  --uninstall)
    if [ -f "$DEST" ]; then
      rm -f "$DEST"
      echo "removed: $DEST"
    else
      echo "not installed: $DEST"
    fi
    exit 0
    ;;
  --update)
    [ -d "$GIT_DIR" ] || { echo "install-hermes-patch: git dir missing: $GIT_DIR" >&2; exit 1; }
    git -C "$REPO_DIR" pull --ff-only
    ;;
  ""|--install) ;;
  *) echo "install-hermes-patch: unknown option: $1" >&2; usage; exit 1 ;;
esac

if [ ! -f "$SRC" ]; then
  echo "install-hermes-patch: hermes-patch not found next to this script" >&2
  exit 1
fi

cat <<'EOF'
hermes-patch: summary of what the patch does

Config (config.yaml, via hermes config set)
  - agent.task_completion_guidance = false        disables the "Finishing the job" block
  - agent.parallel_tool_call_guidance = false     disables the "Parallel tool calls" block
  - agent.tool_use_enforcement = false            disables the "Tool-use enforcement" block
  - agent.intent_ack_continuation = false         disables the automatic follow-up after an announcement

Code (Hermes Python files, backed up before writing)
  - agent/prompt_builder.py
      removes <act_dont_ask>, the widening of <tool_persistence>, the useless
      prerequisites of <prerequisite_checks>, the completion criterion of <verification>
      rewrites the memory rule (global index, one line per project, user's language)
      rewrites SKILLS_GUIDANCE and the Skills block (skill only on explicit request)
      adds AGENT_NOTES_GUIDANCE (working notes, honesty, scope, check before
      answering, duty to break nothing, decisions outside the user's circle, language)
  - agent/system_prompt.py
      injects AGENT_NOTES_GUIDANCE into the system prompt
  - agent/transports/chat_completions.py
      default temperature 0.3 on every chat/completions request
  - tools/memory_tool.py
      rewrites the memory tool description (global memory, Projects format, language)
  - agent/background_review.py
      background reviews no longer create a skill by default (NO CHANGE), global memory
  - agent/conversation_loop.py
      a session rebuilds its stored prompt when SOUL.md, the builder code or
      the skills folder changed, instead of keeping the old prompt forever

After applying
  - hermes sessions refresh-prompts: existing sessions rebuild their prompt
  - full Hermes stop (gateway, serve, desktop) to load the new code

Modes
  hermes-patch            apply the patch (checks before writing, backup, verification)
  hermes-patch --revert   restore the original code and config
  hermes-patch --verify   verify the current state
  hermes-patch --update [args]  run hermes update then re-apply the patch
  hermes-patch --update-patch   pull the patch repo, reinstall the script, revert then re-apply
  hermes-patch --uninstall      remove the installed hermes-patch command
  hermes-patch --help           show the help

Backups: ~/.hermes/hermes-patch/backup-<timestamp>/
EOF

install -m 0755 "$SRC" "$DEST"
echo "installed: $DEST"
if command -v hermes-patch >/dev/null 2>&1; then
  echo "command resolved: $(command -v hermes-patch)"
else
  echo "warning: hermes-patch is not in PATH"
fi
