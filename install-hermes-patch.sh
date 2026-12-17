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
  - agent.stall_guards = false                    disables the continue-intent re-prompts
  - agent.coding_context = false                  disables the coding brief (off)

Code (Hermes Python files, no backup; revert uses git restore)
  - agent/prompt_builder.py
      edits only the conflicting execution-guidance lines (tool persistence, mandatory
      tool use intro, act_dont_ask removal, prerequisite checks, completion criterion,
      ambiguity wording) instead of rewriting the whole block
      rewrites the memory rule (global index, one line per project, user's language)
      rewrites SKILLS_GUIDANCE and the Skills block (skill only when the task requires it)
      adds AGENT_NOTES_GUIDANCE (working notes, honesty, scope, check before
      answering, duty to break nothing, decisions outside the user's circle, language)
  - agent/system_prompt.py
      injects AGENT_NOTES_GUIDANCE into the system prompt for every agent
  - agent/transports/chat_completions.py
      default temperature 0.3 on every chat/completions request, forced after request
      overrides; a profile fixed_temperature or OMIT_TEMPERATURE is respected
  - agent/transports/anthropic.py
      default temperature 0.3 on Anthropic Messages requests when the model accepts
      sampling and no thinking block already owns temperature
  - agent/transports/bedrock.py
      default temperature 0.3 on Bedrock Converse requests when the model accepts
      sampling (the adapter still strips forbidden models)
  - agent/transports/codex.py
      default temperature 0.3 on Responses endpoints outside official OpenAI, Codex,
      xAI and Azure routes, after request overrides
  - tools/memory_tool.py
      rewrites the memory tool description (global memory, Projects format, language)
      fixes the single-target override to match the new description
  - agent/background_review.py
      background reviews no longer create a skill or save memory by default (NO CHANGE)
  - agent/conversation_loop.py
      a session rebuilds its stored prompt when SOUL.md, the builder code or
      the skills folder changed, instead of keeping the old prompt forever
  - tools/clarify_tool.py
      asks when the user's word or intent is ambiguous instead of deciding low-stakes questions
  - agent/learn_prompt.py
      asks the user when the scope is ambiguous instead of choosing for them
  - tools/delegate_task_tool.py
      does not do work on the delegated subject while waiting for subagents
  - agent/thinking_timeout_guidance.py
      reports the timeout without adding unrequested options
  - agent/plan_prompt.py
      does not offer to execute the plan
  - agent/context_compressor.py
      memory is an index, not an authority; no "keep calling tools" push

How edits are applied
  - every edit is located by exact text, never by line number
  - snippets must be unique and edits must not overlap; otherwise nothing is applied
  - replacements are minimal: only the conflicting lines, never a whole function
  - verification checks compilation, markers, forbidden strings, expected strings,
    and both chat-completions temperature paths

After applying
  - hermes sessions refresh-prompts: existing sessions rebuild their prompt
  - full Hermes stop (gateway, serve, desktop) to load the new code

Modes
  hermes-patch            apply the patch (checks before writing, verification)
  hermes-patch --revert   restore the original code and config
  hermes-patch --verify   verify the current state
  hermes-patch --update [args]  run hermes update then re-apply the patch
  hermes-patch --update-patch   pull the patch repo, reinstall the script, revert then re-apply
  hermes-patch --uninstall      remove the installed hermes-patch command
  hermes-patch --help           show the help

No backups: revert restores the original files with git restore.
EOF

install -m 0755 "$SRC" "$DEST"
echo "installed: $DEST"
if command -v hermes-patch >/dev/null 2>&1; then
  echo "command resolved: $(command -v hermes-patch)"
else
  echo "warning: hermes-patch is not in PATH"
fi
