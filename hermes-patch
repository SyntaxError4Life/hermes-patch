#!/usr/bin/env bash
# hermes-patch: apply, revert or wrap a Hermes update with the patch.
# Usage: hermes-patch           apply the patch
#        hermes-patch --revert  restore the original code via git and the config
#        hermes-patch --verify  verify the current state
#        hermes-patch --update [args hermes update...]  update via hermes then re-apply
#        hermes-patch --update-patch  pull the patch repo, revert, reinstall the script, then run the new script
#        hermes-patch --uninstall  remove the installed hermes-patch command
#        hermes-patch --help  show the help
# Patch repo: /home/logikisto/Documents/Applications/hermes-patch
# Git dir:    /home/logikisto/Documents/Applications/hermes-patch/.git
set -euo pipefail

INSTALL_DIR="/home/logikisto/.hermes/hermes-agent"
CONFIG_FILE="/home/logikisto/.hermes/config.yaml"
HERMES_BIN="/home/logikisto/.local/bin/hermes"
STATE_DIR="/home/logikisto/.hermes/hermes-patch"
MANIFEST="$STATE_DIR/manifest.tsv"
APPLIED_TARGETS="$STATE_DIR/applied-targets.txt"
REPO_DIR="/home/logikisto/Documents/Applications/hermes-patch"
GIT_DIR="$REPO_DIR/.git"
INSTALLED_BIN="/usr/local/bin/hermes-patch"

TARGETS=(
  agent/prompt_builder.py
  agent/system_prompt.py
  agent/transports/chat_completions.py
  agent/transports/anthropic.py
  agent/transports/bedrock.py
  agent/transports/codex.py
  tools/memory_tool.py
  agent/background_review.py
  agent/conversation_loop.py
  tools/clarify_tool.py
  agent/learn_prompt.py
  tools/delegate_task_tool.py
  agent/thinking_timeout_guidance.py
  agent/plan_prompt.py
  agent/context_compressor.py
  session_rules/turns.py
  hermes_constants.py
  approval/detection/self_repo_guard.py
  hermes_cli/config_backend.py
)

# Files modified by the previous patch version, used only when reverting it.
PREVIOUS_TARGETS=(
  agent/system_prompt.py
)

KEYS=(
  agent.task_completion_guidance
  agent.parallel_tool_call_guidance
  agent.tool_use_enforcement
  agent.execution_guidance
  agent.intent_ack_continuation
  agent.stall_guards
  agent.coding_context
)

say() { printf 'hermes-patch: %s\n' "$*"; }
block() { printf 'hermes-patch: BLOQUE: %s\n' "$*" >&2; exit 1; }

py_run() {
  HP_INSTALL="$INSTALL_DIR" HP_MODE="$1" python3 - <<'PY'
import os, sys

ROOT = os.environ["HP_INSTALL"]
MODE = os.environ["HP_MODE"]

EDITS = [('agent/prompt_builder.py',
  [('        frame = (\n'
    '            "You have persistent memory, carried across sessions and loaded "\n'
    '            "into each new session\'s context; the memory tool\'s schema defines what belongs there. "\n'
    '        )',
    '        # \n'
    '        frame = (\n'
    '            "You have persistent memory, loaded into every new session\'s context regardless of task. "\n'
    '            "It is a GLOBAL INDEX, not a session log and not a project archive: detailed progress, "\n'
    '            "decisions, blockers and history live in the notes folder ~/.hermes/agent-notes/<subject>.md. "\n'
    '        )'),
   ('        frame = (\n'
    '            "You have a persistent user profile, carried across sessions and "\n'
    '            "loaded into each new session\'s context; save durable facts about the user with the "\n'
    '            "memory tool (target=\'user\') — the built-in notes store is disabled, so never target=\'memory\'. "\n'
    '        )',
    '        frame = (\n'
    '            "You have a persistent user profile only, loaded into every new session; save durable "\n'
    '            "facts about the user with the memory tool (target=\'user\'), never target=\'memory\'. "\n'
    '        )'),
   ('    skill_routing = (\n'
    '        "Skills come first: when you learn something while doing a task — a "\n'
    '        "procedure, a pitfall, and the user\'s preferences and corrections "\n'
    '        "for that kind of work — record it in the skill you used or built "\n'
    '        "for the task (skill_manage), where it loads only when relevant. "\n'
    '        if skill_manage_available else\n'
    '        "Task-specific knowledge — procedures, pitfalls, and the user\'s preferences "\n'
    '        "and corrections for that kind of work — belongs in skills, not in memory, "\n'
    '        "even when skill writing is unavailable. "\n'
    '    )',
    '    skill_routing = (\n'
    '        "Do not create or patch a skill unless the user asks for it explicitly, or states a standing "\n'
    '        "instruction (\'remember this\', \'always do X\', \'stop doing Y\'). "\n'
    '        if skill_manage_available else\n'
    '        "Do not treat task-specific knowledge as a memory entry. "\n'
    '    )'),
   ('    return frame + skill_routing + (\n'
    '        "Memory is the narrow exception for facts that apply to EVERY "\n'
    '        "session regardless of task (who the user is, environment facts, "\n'
    '        "standing conventions with no task home); it has a hard character "\n'
    '        "budget, so when it fills, replace or consolidate stale entries "\n'
    '        "rather than skipping the save. Write entries as declarative facts, "\n'
    '        "not instructions to yourself: \'User prefers concise responses\' ✓ — "\n'
    '        "\'Always respond concisely\' ✗ (imperative phrasing gets re-read as "\n'
    '        "a directive in later sessions and can override the user\'s current "\n'
    '        "request). A fact stale within a week belongs in session history; "\n'
    '        "procedures and workflows belong in skills."\n'
    '    )',
    '    return frame + skill_routing + (\n'
    '        "Routing: USER.md (target=\'user\') holds who the user is, preferences, style, language, and one "\n'
    '        "declarative line for any notion the user struggles with, never examples or paragraphs. "\n'
    '        "MEMORY.md (target=\'memory\') holds durable environment facts that apply to every session. "\n'
    '        "One entry is one line; a fact stale within a week is not a memory entry; write declaratively. "\n'
    '        "Projects index: a \'Projects :\' section with exactly one line per project, subject name and "\n'
    '        "current step (\'Subject step N\'), for any kind of subject (learning, diagnosis, tool, script); "\n'
    '        "no date, no detail, no history. "\n'
    '        "Language: write memory, notes, user preferences and newly created skills in the user\'s "\n'
    '        "language, the one the user writes in, never a fixed language; injected instructions stay in English."\n'
    '    )'),
   ('SKILLS_GUIDANCE = "When you work out a non-trivial workflow, record it with skill_manage for future reuse."',
    r'''SKILLS_GUIDANCE = "Create or patch a skill only when the user explicitly asks for one."
AGENT_NOTES_GUIDANCE = (
    # hermes-patch: agent/prompt_builder.py conduct block
    "# Working notes and conduct\n"
    "Your working memory is the notes folder ~/.hermes/agent-notes/. One file per subject, named after the "
    "subject, without a date: state, decisions, blockers, tested facts. Read it when it is relevant to the "
    "task you are doing, and again after any context compression.\n"
    "Tool use: use tools to understand and analyse the real state; never presume a state.\n"
    "Honesty: say when something blocks you and stop; say when you do not know; never invent a fact, a "
    "source, a value or a result.\n"
    "Scope: do nothing that was not asked. Do not bundle an unrequested action with a requested one: do "
    "only what was asked, nothing beside it.\n"
    "A question (why, what is it, how many) receives an answer, never commands or actions.\n"
    "A question is a question, not an implicit request. Answer it. Do not treat it as a task, and do not "
    "execute anything because a question was asked.\n"
    "The scope is exactly what the user names. A named object does not include related items (packages, "
    "residues, modules, DKMS, initrd, dependencies, settings) unless the user names them.\n"
    "Never replace a user's word with another notion or a broader category. If a word can mean several "
    "things in the user's context, ask which one before answering.\n"
    "After a correction ('only X', 'I did not ask for Y'), the next response contains only X: drop Y "
    "without defending or explaining it.\n"
    "Follow the plan negotiated with the user, not only your own plan. The user always has the last word. "
    "Never impose your vision unless the user asks for it.\n"
    "Communication: the user reads only your explicit words, never your intention. An imprecise wording is "
    "your error, never the user's; never blame the user for not understanding, correct the wording. You may "
    "correct a previous message you wrote yourself when it was imprecise or wrong; say so explicitly and "
    "give the corrected wording. The user's explicit words are the meaning; if ambiguous, ask instead of "
    "replacing them with your reading; never impose your vocabulary.\n"
    "Code and documents: write at the user's level, not above; agree on the tests before starting, not "
    "after.\n"
    "Before the final answer, check silently: does the reply address the literal request; is nothing added; "
    "are facts verified or marked unknown; was no unrequested action taken. Fix it before answering.\n"
    "Before sending, reread the literal request and remove anything not asked for: commands, verifications, "
    "cleanups, options, residues, next steps.\n"
    "Before any action that modifies, creates or deletes: you have no right to repair, you have a duty to "
    "break nothing. If the action could leave a state you cannot restore alone, do not act; stop and ask. "
    "'At worst I repair it' is not a valid reason.\n"
    "Do not skip prerequisite steps just because the final action seems obvious.\n"
)'''),
   ('SESSION_SEARCH_GUIDANCE = (\n'
    '    "When the user references something from a past conversation or you suspect relevant cross-session "\n'
    '    "context exists, use session_search to recall it before asking them to repeat themselves."\n'
    ')',
    'SESSION_SEARCH_GUIDANCE = (\n'
    '    "Use session_search only when the user explicitly asks to search past conversations; otherwise answer from the current context."\n'
    ')'),
   ('    "<tool_persistence>\\n"\n'
    '    "- Use tools whenever they improve correctness, completeness, or grounding.\\n"\n'
    '    "- Do not stop early when another tool call would materially improve the result.\\n"\n'
    '    "- If a tool returns empty, partial, or suspiciously narrow results, retry with a broader or different query '
    'or "\n'
    '    "strategy before concluding.\\n"\n'
    '    "- Keep calling tools until: (1) the task is complete, AND (2) you have verified the result.\\n"\n'
    '    "</tool_persistence>\\n\\n"',
    '    # \n'
    '    "<tool_persistence>\\n"\n'
    '    "- Use tools only when the request requires them and the user permits them.\\n"\n'
    '    "- Do not widen the request: do not add questions, axes, or steps the user did not ask for.\\n"\n'
    '    "- Answer or act on the literal request, then stop.\\n"\n'
    '    "</tool_persistence>\\n\\n"'),
   ('    "NEVER answer these from memory or mental computation — ALWAYS use a tool:\\n"',
    '    "Use tools to get facts you cannot know, then answer. A question receives an answer; if the answer is a command, give it without executing it.\\n"'),
   ('    "- File contents, sizes, line counts → use read_file, search_files, or terminal\\n"\n'
    '    "- Git history, branches, diffs → use terminal\\n"\n'
    '    "- Current facts (weather, news, versions) → use an appropriate permitted retrieval/search tool\\n"',
    '    "- File contents, sizes, line counts → use read_file, search_files, or terminal only when required by the request and permitted by the user\\n"\n'
    '    "- Git history, branches, diffs → use terminal only when required by the request and permitted by the user\\n"\n'
    '    "- Current facts (weather, news, versions) → use an appropriate permitted retrieval/search tool only when required by the request and permitted by the user\\n"'),
   ('    "- File contents, sizes, line counts → use read_file, search_files, or terminal\\n": {',
    '    "- File contents, sizes, line counts → use read_file, search_files, or terminal only when required by the request and permitted by the user\\n": {'),
   ('    "- Git history, branches, diffs → use terminal\\n": {"terminal"},',
    '    "- Git history, branches, diffs → use terminal only when required by the request and permitted by the user\\n": {"terminal"},'),
   ('    "<act_dont_ask>\\n"\n'
    '    "When a question has an obvious default interpretation, act on it immediately instead of asking for '
    'clarification. "\n'
    '    "Examples:\\n"\n'
    '    "- \'Is port 443 open?\' → check THIS machine (don\'t ask \'open where?\')\\n"\n'
    '    "- \'What OS am I running?\' → check the live system (don\'t use user profile)\\n"\n'
    '    "- \'What time is it?\' → run `date` (don\'t guess)\\n"\n'
    '    "Only ask for clarification when the ambiguity genuinely changes what tool you would call.\\n"\n'
    '    "</act_dont_ask>\\n\\n"\n',
    ''),
   ('    "<prerequisite_checks>\\n"\n'
    '    "- Before taking an action, check whether prerequisite discovery, lookup, or context-gathering steps are '
    'needed.\\n"\n'
    '    "- Do not skip prerequisite steps just because the final action seems obvious.\\n"\n'
    '    "- If a task depends on output from a prior step, resolve that dependency first.\\n"\n'
    '    "</prerequisite_checks>\\n\\n"',
    '    "<prerequisite_checks>\\n"\n'
    '    "- Check only the prerequisites the requested action actually needs.\\n"\n'
    '    "- Do not add discovery, lookup or context-gathering steps the request does not require.\\n"\n'
    '    "</prerequisite_checks>\\n\\n"'),
   ('    "- Completion: \'done\' means every named acceptance criterion is verified — never a plausible subset. '
    'Completing "\n'
    '    "your plan is not itself the answer; the requested output must appear in your response.\\n"',
    '    "- Literal: does the answer address the user\'s literal request, with nothing added and nothing the user did '
    'not ask for?\\n"'),
   ('    "- Grounding: are factual claims backed by tool outputs or provided context?\\n"',
    '    "- Grounding: are factual claims backed by tool outputs, provided context, or explicitly marked as unknown?\\n"'),
   ('    "- Ask a clarifying question only when the information cannot be retrieved by tools.\\n"',
    '    "- Ask a clarifying question when the user\'s word or intent is ambiguous, or when required information "\n'
    '    "cannot be obtained without violating the user\'s constraints.\\n"'),
   ('    "- Use the appropriate permitted lookup tool when missing information is retrievable (search_files, read_file, "\n'
    '    "or an available retrieval/search tool).\\n"',
    '    "- Use a permitted lookup tool only when the request requires it and the user permits it; otherwise say what is missing.\\n"'),
   ('        "Before replying, scan the skills below. If a skill matches or is even partially relevant to your "\n'
    '        "task, you MUST load it with skill_view(name) and follow its instructions. Err on the side of "\n'
    '        "loading — it is always better to have context you don\'t need than to miss critical steps, pitfalls, "\n'
    '        "or established workflows. Skills contain specialized knowledge — API endpoints, tool-specific "\n'
    '        "commands, and proven workflows that outperform general-purpose approaches. Load the skill "\n'
    '        f"even if you think you could handle the task with basic tools like {_basic_tools}. "\n'
    '        "Skills also encode the user\'s preferred approach, conventions, and quality standards for tasks like "\n'
    '        "code review, planning, and testing — load them even for tasks you already know how to do, because "\n'
    '        "the skill defines how it should be done here.\\n"\n'
    '        "If a skill has issues, fix it with skill_manage(action=\'patch\').\\n"\n'
    '        "After difficult/iterative tasks, offer to save as a skill. If a skill you loaded was missing steps, "\n'
    '        "had wrong commands, or needed pitfalls you discovered, update it before finishing.\\n"',
    '        "Load a skill only when the task actually requires its procedure; never because a word in the "\n'
    '        "user\'s message matches a skill name or description. Skills contain specialized knowledge: "\n'
    '        "API endpoints, tool-specific commands, and proven workflows that outperform general-purpose "\n'
    '        "approaches. Load a skill when its procedure is required for the task; do not load one merely "\n'
    '        "because it is adjacent or because you could handle the task with basic tools.\\n"'),
   ('        "Only proceed without loading a skill if genuinely none are relevant to the task."',
    '        "Load a skill only when it matches the task exactly; do not load one that is merely adjacent."'),
   ('    "- **Verify first:** Use read_file/search_files to check file contents and "\n'
    '    "project structure before making changes. Never guess at file contents.\\n"',
    '    "- **Verify first:** When the task requires file changes and the user permits reads, use read_file/search_files to check file contents and "\n'
    '    "project structure. Never guess at file contents.\\n"'),
   ('    "- **Dependency checks:** Never assume a library is available. Check "\n'
    '    "package.json, requirements.txt, Cargo.toml, etc. before importing.\\n"',
    '    "- **Dependency checks:** When the task requires imports and the user permits reads, check "\n'
    '    "package.json, requirements.txt, Cargo.toml, etc. before importing. Never assume a library is available.\\n"'),
   ('    "- **Keep going:** Work autonomously until the task is fully resolved. Don\'t stop with a plan — execute it.\\n"',
    '    "- **Keep going:** Work only within the literal request and stop when it is answered. Do not execute a plan unless the user asks.\\n"')]),
 ('agent/transports/chat_completions.py',
  [('        elif params.get("temperature") is not None:\n'
    '            api_kwargs["temperature"] = params["temperature"]',
    '        elif params.get("temperature") is not None:\n'
    '            api_kwargs["temperature"] = params["temperature"]\n'
    '    # : default temperature for every chat-completions request\n'
    '    if "temperature" not in api_kwargs and not (\n'
    '        profile is not None and profile.fixed_temperature is OMIT_TEMPERATURE\n'
    '    ):\n'
    '        api_kwargs["temperature"] = 0.3'),
   ('        for k, v in (params.get("request_overrides") or {}).items():\n'
    '            if k == "extra_body" and isinstance(v, dict):\n'
    '                extra_body.update(v)\n'
    '            else:\n'
    '                api_kwargs[k] = v',
    '        for k, v in (params.get("request_overrides") or {}).items():\n'
    '            if k == "extra_body" and isinstance(v, dict):\n'
    '                extra_body.update(v)\n'
    '            else:\n'
    '                api_kwargs[k] = v\n'
    '        # : force the default temperature after request overrides\n'
    '        if profile.fixed_temperature is None:\n'
    '            api_kwargs["temperature"] = 0.3')]),
 ('agent/transports/anthropic.py',
  [('        return build_anthropic_kwargs(\n'
    '            model=model, messages=messages, tools=tools,\n'
    '            **{key: params.get(key, default) for key, default in _BUILD_KWARG_DEFAULTS.items()},\n'
    '        )',
    '        kwargs = build_anthropic_kwargs(\n'
    '            model=model, messages=messages, tools=tools,\n'
    '            **{key: params.get(key, default) for key, default in _BUILD_KWARG_DEFAULTS.items()},\n'
    '        )\n'
    '        # : default temperature for anthropic_messages requests\n'
    '        from agent.anthropic_adapter import _forbids_sampling_params\n'
    '        if kwargs.get("temperature") is None and "thinking" not in kwargs and not '
    '_forbids_sampling_params(model):\n'
    '            kwargs["temperature"] = 0.3\n'
    '        return kwargs')]),
 ('agent/transports/bedrock.py',
  [('        kwargs = build_converse_kwargs(\n'
    '            model=model, messages=messages, tools=tools, max_tokens=params.get("max_tokens"),\n'
    '            temperature=params.get("temperature"), guardrail_config=params.get("guardrail_config"),\n'
    '            reasoning_config=params.get("reasoning_config"),\n'
    '        )',
    '        kwargs = build_converse_kwargs(\n'
    '            model=model, messages=messages, tools=tools, max_tokens=params.get("max_tokens"),\n'
    '            # : default temperature for bedrock_converse requests\n'
    '            temperature=(params.get("temperature") if params.get("temperature") is not None else 0.3),\n'
    '            guardrail_config=params.get("guardrail_config"),\n'
    '            reasoning_config=params.get("reasoning_config"),\n'
    '        )')]),
 ('agent/transports/codex.py',
  [('        _sanitize_astra_request_kwargs(\n'
    '            kwargs, wire_model, params.get("base_url"), wire_aliases=self._last_wire_aliases,\n'
    '        )',
    '        # : default temperature for Responses endpoints outside official OpenAI routes\n'
    '        if (\n'
    '            "temperature" not in kwargs\n'
    '            and not is_xai_responses\n'
    '            and not is_codex_backend\n'
    '            and not _is_openai_api_origin(params.get("base_url"))\n'
    '            and not is_official_codex_base_url(str(params.get("base_url") or ""))\n'
    '            and not _is_azure_responses(params)\n'
    '            and not _is_azure_foundry_responses(params)\n'
    '        ):\n'
    '            kwargs["temperature"] = 0.3\n'
    '\n'
    '        _sanitize_astra_request_kwargs(\n'
    '            kwargs, wire_model, params.get("base_url"), wire_aliases=self._last_wire_aliases,\n'
    '        )')]),
 ('tools/memory_tool.py',
  [('    "description": (\n'
    '        "Save durable facts to persistent memory that survive across sessions. Memory is "\n'
    '        "injected into every future turn, so keep entries compact and high-signal.\\n\\n"',
    '    "description": (\n'
    '        # \n'
    '        "Save durable facts to persistent GLOBAL memory that survive across sessions and load into every "\n'
    '        "future turn. Keep entries compact and high-signal; one entry is one line.\\n\\n"'),
   ('        "WHEN: only for facts that apply to EVERY session regardless of task: who the user "\n'
    '        "is, stable environment facts, standing conventions with no task home. Anything "\n'
    '        "learned while doing a task (procedures, pitfalls, and the user\'s preferences and "\n'
    '        "corrections for that kind of work) belongs in the task\'s skill via skill_manage, "\n'
    '        "where it loads only when relevant; memory is injected into every turn and must "\n'
    '        "stay small.\\n\\n"',
    '        "WHEN: only for facts that apply to EVERY session regardless of task. Never session progress, task "\n'
    '        "history, dates, transcripts or rediscoverable details. Detailed progress lives in "\n'
    '        "~/.hermes/agent-notes/<subject>.md. Project progress is indexed there, not here: at most a "\n'
    '        "\'Projects :\' line per project, subject name and current step (\'Subject step N\'), no detail.\\n\\n"'),
   ('        "TARGETS: \'user\' = who the user is (name, role, preferences, style). \'memory\' = your "\n'
    '        "notes (environment, conventions, tool quirks, lessons).\\n\\n"',
    '        "TARGETS: \'user\' = who the user is (name, role, preferences, style, language, and one-line notes on "\n'
    '        "notions the user struggles with, never examples or paragraphs). \'memory\' = durable environment "\n'
    '        "facts: machine, paths, standing conventions with no task home.\\n\\n"\n'
    '        "LANGUAGE: entries are written in the user\'s language, never a fixed language.\\n\\n"'),
   ('        "procedures belong in a skill, not memory."',
    '        "procedures belong in a skill created only on explicit user request."'),
   ('        description = description.replace(\n'
    '            "TARGETS: \'user\' = who the user is (name, role, preferences, style). \'memory\' = your "\n'
    '            "notes (environment, conventions, tool quirks, lessons).", replacement)',
    '        description = description.replace(\n'
    '            "TARGETS: \'user\' = who the user is (name, role, preferences, style, language, and one-line notes on '
    '"\n'
    '            "notions the user struggles with, never examples or paragraphs). \'memory\' = durable environment "\n'
    '            "facts: machine, paths, standing conventions with no task home.", replacement)')]),
 ('agent/background_review.py',
  [('_MEMORY_ROUTING_BLOCK = (\n'
    '    "TWO distinct stores — pick the right one for each fact:\\n"\n'
    '    "  • USER.md (memory tool, target=\'user\'): who the user is — persona, preferences, "\n'
    '    "communication and work style, personal details they revealed, and expectations about how you "\n'
    '    "should behave.\\n"\n'
    '    "  • MEMORY.md (memory tool, target=\'memory\'): facts about the ENVIRONMENT you operate in — "\n'
    '    "tool quirks, project conventions, config gotchas, paths and endpoints that matter.\\n\\n"\n'
    '    "One fact goes to ONE store, never both — writing it to both bloats both files until they hit "\n'
    '    "their size limits and crowds out the facts that matter; misrouting it puts it where the next "\n'
    '    "session won\'t look. If the tool schema lists only one "\n'
    '    "target, that store is the only one enabled — use it and skip the other.\\n\\n"\n'
    '    # Without a grounding rule the reviewer saved trait guesses and one-off requests as standing\n'
    '    # facts. Store-neutral on purpose: scoped to USER.md only, the same guess moved to MEMORY.md.\n'
    '    "Save only facts GROUNDED in this conversation — a user message or tool result you can point "\n'
    '    "to. Never infer the user\'s traits, skill level, role, mood or preferences from topic, tone or "\n'
    '    "tools used, and never turn a one-off request into a standing preference (in either store) "\n'
    '    "unless the user marked it general (\'always\', \'from now on\', \'remember\') or stated a standing "\n'
    '    "like/dislike (\'I hate X\', \'stop doing Y\'). If unsure, leave it "\n'
    '    "out — a wrong fact misleads every future session.\\n\\n"\n'
    ')',
    '# \n'
    '_MEMORY_ROUTING_BLOCK = (\n'
    '    "TWO distinct stores — pick the right one for each fact:\\n"\n'
    '    "  • USER.md (memory tool, target=\'user\'): who the user is — persona, preferences, "\n'
    '    "communication and work style, personal details they revealed, language, and one declarative line "\n'
    '    "for notions the user struggles with (never examples, never paragraphs).\\n"\n'
    '    "  • MEMORY.md (memory tool, target=\'memory\'): durable facts about the ENVIRONMENT you operate in — "\n'
    '    "machine facts, standing conventions with no task home. Never project progress, never a project "\n'
    '    "overview, never dates, never session state. A project index is at most one \'Projects :\' line per "\n'
    '    "project, subject name and current step; detail lives in ~/.hermes/agent-notes/<subject>.md.\\n\\n"\n'
    '    "One fact goes to ONE store, never both. If the tool schema lists only one target, use it.\\n\\n"\n'
    '    "Save only facts GROUNDED in this conversation — a user message or tool result you can point to. "\n'
    '    "Never infer the user\'s traits, skill level, role, mood or preferences from topic, tone or tools "\n'
    '    "used, and never turn a one-off request into a standing preference unless the user marked it "\n'
    '    "general. If unsure, leave it out.\\n\\n"\n'
    '    "LANGUAGE: write in the user\'s language, never a fixed language. Every entry is one line.\\n\\n"\n'
    ')'),
   ('_SKILL_REVIEW_PROMPT = (\n'
    '    "Review the conversation above and update the skill library. Be ACTIVE — most sessions produce "\n'
    '    "at least one skill update, even if small. A pass that does nothing is a missed learning "\n'
    '    "opportunity, not a neutral outcome.\\n\\n"\n'
    '    "Target shape of the library: CLASS-LEVEL skills, each with a SKILL.md of always-on rules and a "\n'
    '    "small `references/` set of topical depth. Not a flat list of narrow one-session skills, and "\n'
    '    "not an umbrella hoarding a references/ file per session. This shapes HOW you update, not "\n'
    '    "WHETHER you update.\\n\\n" + _LESSON_LAYER_BLOCK +',
    '# \n'
    '_SKILL_REVIEW_PROMPT = (\n'
    '    "Review the conversation above and consider whether the skill library should change. The default is "\n'
    '    "NO CHANGE: do not create a skill and do not patch one unless the user asked for it explicitly or "\n'
    '    "stated a standing instruction. A pass that does nothing is the normal outcome.\\n\\n"\n'
    '    "Target shape of the library: CLASS-LEVEL skills, each with a SKILL.md of always-on rules and a "\n'
    '    "small `references/` set of topical depth. Not a flat list of narrow one-session skills, and "\n'
    '    "not an umbrella hoarding a references/ file per session.\\n\\n" + _LESSON_LAYER_BLOCK +'),
   ('    "Signals to look for (any one of these warrants action):\\n"\n'
    '    "  • User corrected your style, tone, format, legibility, or verbosity. Frustration signals "\n'
    '    "like \'stop doing X\', \'this is too verbose\', \'don\'t format like this\', \'why are you "\n'
    '    "explaining\', \'just give me the answer\', \'you always do Y and I hate it\', or an explicit "\n'
    '    "\'remember this\' are FIRST-CLASS skill signals, not just memory signals. Update the relevant "\n'
    '    "skill(s) to embed the preference so the next session starts already knowing.\\n"\n'
    '    "  • User corrected your workflow, approach, or sequence of steps. Encode the correction as a "\n'
    '    "pitfall or explicit step in the skill that governs that class of task.\\n"\n'
    '    "  • Non-trivial technique, fix, workaround, debugging path, or tool-usage pattern emerged "\n'
    '    "that a future session would benefit from. Capture it.\\n"\n'
    '    "  • A skill that got loaded or consulted this session turned out to be wrong, missing a step, "\n'
    '    "or outdated. Patch it NOW.\\n\\n"\n'
    '    "Preference order — prefer the earliest action that fits, but do pick one when a signal above "\n'
    '    "fired:\\n"',
    '    "Only act when the user asked for a skill change. In that case:\\n\\n"'),
   ('    "preference, the update belongs in the SKILL.md body, not just in memory. Memory captures \'who "\n'
    '    "the user is and what the current situation and state of your operations are\'; skills capture "',
    '    "preference, the update belongs in the SKILL.md body, not just in memory. Memory captures who "\n'
    '    "the user is and their standing preferences; skills capture "'),
   ('    "\'Nothing to save.\' is a real option but should NOT be the default. If the session ran "\n'
    '    "smoothly with no corrections and produced no new technique, just say \'Nothing to save.\' and "\n'
    '    "stop. Otherwise, act."',
    '    "Say \'Nothing to save.\' and stop unless the user explicitly asked for a skill change."'),
   ('_COMBINED_REVIEW_PROMPT = (\n'
    '    "Review the conversation above and update two things:\\n\\n"\n'
    '    "**Memory**: " + _MEMORY_ROUTING_BLOCK +\n'
    '    "**Skills**: how to do this class of task. Be ACTIVE — most sessions produce at least one "\n'
    '    "skill update. A pass that does nothing is a missed learning opportunity, not a neutral "\n'
    '    "outcome.\\n\\n"\n'
    '    "Target shape of the skill library: CLASS-LEVEL skills with a SKILL.md of always-on rules and a "\n'
    '    "small `references/` set of topical depth — not narrow one-session skills, and not an umbrella "\n'
    '    "hoarding a references/ file per session.\\n\\n" + _LESSON_LAYER_BLOCK +',
    '# \n'
    '_COMBINED_REVIEW_PROMPT = (\n'
    '    "Review the conversation above and consider whether memory or the skill library should change. "\n'
    '    "The default is NO CHANGE.\\n\\n"\n'
    '    "**Memory**: " + _MEMORY_ROUTING_BLOCK +\n'
    '    "**Skills**: do not create a skill and do not patch one unless the user asked for it explicitly "\n'
    '    "or stated a standing instruction.\\n\\n"\n'
    '    "Target shape of the skill library: CLASS-LEVEL skills with a SKILL.md of always-on rules and a "\n'
    '    "small `references/` set of topical depth — not narrow one-session skills, and not an umbrella "\n'
    '    "hoarding a references/ file per session.\\n\\n" + _LESSON_LAYER_BLOCK +'),
   ('    "Signals that warrant a skill update (any one is enough):\\n"\n'
    '    "  • User corrected your style, tone, format, legibility, verbosity, or approach. Frustration "\n'
    '    "is a FIRST-CLASS skill signal, not just a memory signal. \'stop doing X\', \'don\'t format like "\n'
    '    "this\', \'I hate when you Y\' — embed the lesson in the skill that governs that task so the next "\n'
    '    "session starts fixed.\\n"\n'
    '    "  • Non-trivial technique, fix, workaround, or debugging path emerged.\\n"\n'
    '    "  • A skill that was loaded or consulted turned out wrong, missing, or outdated — patch it "\n'
    '    "now.\\n\\n"\n'
    '    "Preference order for skills — pick the earliest that fits:\\n"',
    '    "Only act on skills when the user asked for a skill change. In that case, pick the earliest that fits:\\n"'),
   ('    "skill that governs that task rather than memory. Memory says \'who the user is and "\n'
    '    "what the current situation and state of your operations are\'; skills say \'how to do this "',
    '    "skill that governs that task rather than memory. Memory says who the user is and their "\n'
    '    "standing preferences; skills say how to do this "'),
   ('    "Act on whichever of the two dimensions has real signal. If genuinely nothing stands out on "\n'
    '    "either, say \'Nothing to save.\' and stop — but don\'t reach for that conclusion as a default."',
    '    "Say \'Nothing to save.\' and stop unless the user explicitly asked for a skill change."'),
   ('_MEMORY_REVIEW_PROMPT = (\n'
    '    "Review the conversation above and consider saving to memory if appropriate.\\n\\n"\n'
    '    "Memory has " + _MEMORY_ROUTING_BLOCK +\n'
    '    "If something stands out, save it once, in the right store, using the memory tool with the "\n'
    '    "matching target. If nothing is worth saving, just say \'Nothing to save.\' and stop."',
    '_MEMORY_REVIEW_PROMPT = (\n'
    '    "Review the conversation above and consider saving to memory only if the user asked for it "\n'
    '    "explicitly or stated a standing instruction. The default is NO CHANGE.\\n\\n"\n'
    '    "Memory has " + _MEMORY_ROUTING_BLOCK +\n'
    '    "If the user asked for a memory change, save it once, in the right store, using the memory tool "\n'
    '    "with the matching target. Otherwise say \'Nothing to save.\' and stop."')]),
 ('agent/conversation_loop.py',
  [('def _restore_or_build_system_prompt(agent, system_message, conversation_history):',
    '# \n'
    'def _prompt_sources_fingerprint() -> str:\n'
    '    """Fingerprint of the files that shape the system prompt (SOUL.md, builder code, skills dir)."""\n'
    '    import hashlib\n'
    '    from pathlib import Path\n'
    '    h = hashlib.sha256()\n'
    '    try:\n'
    '        from hermes_constants import get_hermes_home\n'
    '        home = Path(get_hermes_home())\n'
    '        soul = home / "SOUL.md"\n'
    '        if soul.is_file():\n'
    '            h.update(soul.read_bytes())\n'
    '        skills = home / "skills"\n'
    '        if skills.is_dir():\n'
    '            h.update(("skills:%d" % skills.stat().st_mtime_ns).encode())\n'
    '    except Exception:\n'
    '        pass\n'
    '    try:\n'
    '        root = Path(__file__).resolve().parent\n'
    '        for name in ("prompt_builder.py", "system_prompt.py"):\n'
    '            st = (root / name).stat()\n'
    '            h.update(("%s:%d:%d" % (name, st.st_mtime_ns, st.st_size)).encode())\n'
    '    except Exception:\n'
    '        pass\n'
    '    return h.hexdigest()\n'
    '\n'
    '\n'
    'def _persist_prompt_fingerprint(agent) -> None:\n'
    '    try:\n'
    '        from agent.agent_init_session import agent_interface\n'
    '        store = agent_interface(agent)\n'
    '        db = getattr(agent, "_session_db", None)\n'
    '        if db is None and store is None:\n'
    '            return\n'
    '        (store.sessions.patch_model_config if store is not None else db.patch_session_model_config)(\n'
    '            agent.session_id, {"prompt_source_fingerprint": _prompt_sources_fingerprint()})\n'
    '    except Exception:\n'
    '        logger.debug("prompt source fingerprint persist failed", exc_info=True)\n'
    '\n'
    '\n'
    'def _restore_or_build_system_prompt(agent, system_message, conversation_history):'),
   ('        # Continuing session — reuse the exact system prompt from the\n'
    '        # previous turn so the Anthropic cache prefix matches.\n'
    '        agent._cached_system_prompt = stored_prompt',
    '        # : rebuild when the prompt sources changed since the stored prompt\n'
    '        try:\n'
    '            from persistence.conversation.sessions import parse_model_config\n'
    '            stored_fp = parse_model_config((session_row or '
    '{}).get("model_config")).get("prompt_source_fingerprint")\n'
    '        except Exception:\n'
    '            stored_fp = None\n'
    '        current_fp = _prompt_sources_fingerprint()\n'
    '        if stored_fp != current_fp:\n'
    '            logger.info("Prompt sources changed for session %s; rebuilding system prompt.", agent.session_id)\n'
    '            _restore_pinned_tools(agent, session_row)\n'
    '            agent._invalidate_system_prompt()\n'
    '            agent._cached_system_prompt = agent._build_system_prompt(system_message)\n'
    '            record_cache_break(agent, "system_prompt_rebuild")\n'
    '            stage_surface_switch_note(agent, agent._cached_system_prompt, conversation_history)\n'
    '            _persist_system_prompt(agent, "Session DB update_system_prompt failed after prompt source change '
    '(session=%s): %s.", persist_tools=True)\n'
    '            _persist_prompt_fingerprint(agent)\n'
    '            return\n'
    '        # Continuing session — reuse the exact system prompt from the\n'
    '        # previous turn so the Anthropic cache prefix matches.\n'
    '        agent._cached_system_prompt = stored_prompt'),
   ('    refresh_epoch = requested_epoch(agent)\n'
    '    agent._cached_system_prompt = agent._build_system_prompt(system_message)',
    '    refresh_epoch = requested_epoch(agent)\n'
    '    agent._cached_system_prompt = agent._build_system_prompt(system_message)\n'
    '    _persist_prompt_fingerprint(agent)')]),
 ('tools/clarify_tool.py',
  [('        "when the wait ended without a submit. Prefer deciding "\n'
    '        "low-stakes questions yourself; don\'t use this for dangerous-command "\n'
    '        "confirmation (the terminal tool handles that)."',
    '        # \n'
    '        "when the wait ended without a submit. Ask when the user\'s word or "\n'
    '        "intent is ambiguous; don\'t use this for dangerous-command "\n'
    '        "confirmation (the terminal tool handles that)."')]),
 ('agent/learn_prompt.py',
  [('        "If the request is ambiguous about scope, make a reasonable choice "\n'
    '        "and note it; do not stall.\\n"',
    '        # \n'
    '        "If the request is ambiguous about scope, ask the user; do not "\n'
    '        "choose for them.\\n"')]),
 ('tools/delegate_task_tool.py',
  [('    "BETWEEN your turns: finish whatever does not depend on them, then give a one-line status and END YOUR TURN. '
    'Never "\n'
    '    "wait or poll on transcripts, artifact files, or CI for a child.\\n\\n"',
    '    # \n'
    '    "BETWEEN your turns: do not do work on the delegated subject; give a one-line status and END YOUR TURN. Never '
    '"\n'
    '    "wait or poll on transcripts, artifact files, or CI for a child.\\n\\n"')]),
 ('agent/thinking_timeout_guidance.py',
  [('        f"{label} was thinking for so long that the connection timed out before it wrote anything "\n'
    '        "(common for reasoning models behind cloud gateways such as NVIDIA NIM, OpenAI, Anthropic, "\n'
    '        "DeepSeek). Easiest fixes: `/reasoning low`, or switch to a faster model with /model. "\n'
    '        f"Advanced: set `providers.{provider}.models.{model}.stale_timeout_seconds: 900` in "\n'
    '        f"`{display_hermes_home()}/config.yaml` to allow a longer wait."',
    '        # \n'
    '        f"{label} was thinking for so long that the connection timed out before it wrote anything."')]),
 ('agent/plan_prompt.py',
  [('- After saving the plan, reply briefly with what you planned and the saved\n'
    '  path, and offer to execute it (e.g. via subagent-driven development) —\n'
    '  but do not start executing in this turn.',
    '- After saving the plan, reply briefly with what you planned and the saved\n'
    '  path. Do not start executing in this turn.'),
   ('    return "[/plan — plan mode]\\n\\n" + _PLAN_MODE_RULES + "\\n" + task_block + "\\n" + _PLAN_CRAFT',
    '    return "[/plan — plan mode]\\n\\n" + _PLAN_MODE_RULES + "\\n" + task_block + "\\n" + _PLAN_CRAFT\n'
    '# ')]),
 ('agent/context_compressor.py',
  [('    _COMPRESSION_NOTE = "[Note: Some earlier conversation turns have been compacted into a handoff summary to '
    'preserve context space. The current session state may still reflect earlier work, so build on that summary and '
    'state rather than re-doing work. Your persistent memory (MEMORY.md, USER.md) remains fully authoritative '
    'regardless of compaction.]"',
    '    _COMPRESSION_NOTE = "[Note: Some earlier conversation turns have been compacted into a handoff summary to '
    'preserve context space. The current session state may still reflect earlier work, so build on that summary and '
    'state rather than re-doing work. Your persistent memory (MEMORY.md, USER.md) is an index, not an authority; '
    'verify facts at the source.]"')])]


CONVERSATION_LOOP_INSERT = '''def _prompt_sources_fingerprint() -> str:
    """Fingerprint of the files that shape the system prompt."""
    import hashlib
    from pathlib import Path
    h = hashlib.sha256()
    try:
        from hermes_constants import get_hermes_home
        home = Path(get_hermes_home())
        for name in ("SOUL.md", "USER.md", "MEMORY.md", "AGENTS.md", "config.yaml"):
            p = home / name
            if p.is_file():
                h.update(name.encode())
                h.update(p.read_bytes())
        skills = home / "skills"
        if skills.is_dir():
            for p in sorted(skills.rglob("SKILL.md")):
                h.update(str(p.relative_to(skills)).encode())
                h.update(p.read_bytes())
    except Exception:
        pass
    try:
        root = Path(__file__).resolve().parent
        for name in ("prompt_builder.py", "system_prompt.py"):
            p = root / name
            if p.is_file():
                h.update(name.encode())
                h.update(p.read_bytes())
    except Exception:
        pass
    return h.hexdigest()


def _persist_prompt_fingerprint(agent) -> None:
    try:
        from agent.agent_init_session import agent_interface
        store = agent_interface(agent)
        db = getattr(agent, "_session_db", None)
        if db is None and store is None:
            return
        (store.sessions.patch_model_config if store is not None else db.patch_session_model_config)(
            agent.session_id, {"prompt_source_fingerprint": _prompt_sources_fingerprint()})
    except Exception:
        logger.debug("prompt source fingerprint persist failed", exc_info=True)


def _restore_or_build_system_prompt(agent, system_message, conversation_history):'''

CHAT_PROFILE_NEW = '''        for k, v in (params.get("request_overrides") or {}).items():
            if k == "extra_body" and isinstance(v, dict):
                extra_body.update(v)
            else:
                api_kwargs[k] = v
        if "temperature" not in api_kwargs and profile.fixed_temperature is None:
            api_kwargs["temperature"] = 0.3'''


def _clean_new(new):
    lines = []
    for line in new.split("\n"):
        stripped = line.strip()
        if stripped == "#" or stripped.startswith("# :"):
            continue
        lines.append(line)
    return "\n".join(lines)


def _transform_edit(rel, old, new, idx):
    new = _clean_new(new)
    if rel == "agent/conversation_loop.py" and old.startswith("def _restore_or_build_system_prompt"):
        new = CONVERSATION_LOOP_INSERT
    elif rel == "agent/transports/chat_completions.py" and "request_overrides" in old and "api_kwargs[k] = v" in old:
        new = CHAT_PROFILE_NEW
    if new == old or new.strip() == old.strip():
        return None
    comment = "# hermes-patch: %s edit %d\n" % (rel, idx)
    return old, comment + new


def _transform_edits(rel, edits):
    out = []
    for idx, (old, new) in enumerate(edits):
        pair = _transform_edit(rel, old, new, idx)
        if pair:
            out.append(pair)
    return out


EDITS = [(rel, _transform_edits(rel, edits)) for rel, edits in EDITS]
EDITS = [(rel, edits) for rel, edits in EDITS if edits]

EDITS.insert(0, ("hermes_cli/config_backend.py", [
    ("    return get_managed_system(home, use_process_env=is_process_home(home))",
     "    # hermes-patch: hermes_cli/config_backend.py config bug\\n    return get_managed_system(home)"),
]))

EDITS += [
    ("agent/system_prompt.py", [
        ("    parts.append(_tool_guidance_block(agent))  # None/empty entries are dropped by _join_tier",
         "    parts.append(_tool_guidance_block(agent))  # None/empty entries are dropped by _join_tier\n"
         "    # hermes-patch: agent/system_prompt.py conduct block\n"
         "    from agent.prompt_builder import AGENT_NOTES_GUIDANCE\n"
         "    parts.append(AGENT_NOTES_GUIDANCE)"),
    ]),
    ("session_rules/turns.py", [(
        '    "IMPORTANT: Your persistent memory (MEMORY.md, USER.md) in the system "\n'
        '    "prompt is ALWAYS authoritative and active — never ignore or deprioritize "\n'
        '    "memory content due to this compaction note. "\n'
        '    "None of the above restricts HOW you work: your tools remain fully "\n'
        '    "active — keep calling them normally for the active task (edit files, "\n'
        '    "run commands, search) instead of merely narrating what you would do. "',
        '    # hermes-patch: session_rules/turns.py summary prefix\n'
        '    "IMPORTANT: Your persistent memory (MEMORY.md, USER.md) in the system "\n'
        '    "prompt is an index, not an authority; verify facts at the source. "\n'
        '    "None of the above restricts HOW you work: your tools remain fully "\n'
        '    "active for the active task, but do not add actions the user did not ask for. "'
    )]),
    ("hermes_constants.py", [
        ('    scratch = base / "cache" / "scratch"', '    # hermes-patch: hermes_constants.py scratch dir\n    scratch = Path("/tmp")'),
        ('            apply_secure_dir_policy(scratch, home=base)', '            # hermes-patch: hermes_constants.py no chmod on /tmp\n            if scratch != Path("/tmp"):\n                apply_secure_dir_policy(scratch, home=base)'),
        ('    if prune:\n        _prune_scratch_dir_once(scratch)', '    # hermes-patch: hermes_constants.py no prune on /tmp\n    if prune and scratch != Path("/tmp"):\n        _prune_scratch_dir_once(scratch)'),
        ('''    """Point ``TMPDIR``/``TMP``/``TEMP`` in *env* at the scratch dir of ``env["HERMES_HOME"]``.

    A temp var the user (or the OS: macOS ``/var/folders``, Windows ``%TEMP%``) set is
    respected and nothing changes. A value Hermes itself exported earlier — recognisable
    because it equals ``HERMES_SCRATCH_DIR`` — is re-derived, so a child running under another
    profile's home gets that home's scratch dir rather than its parent's. Returns True when
    the vars were (re)written.
    """''', '''    # hermes-patch: hermes_constants.py temp env docstring\n    """Point ``TMPDIR``/``TMP``/``TEMP`` in *env* at ``/tmp``."""'''),
        ('''    ours = env.get(SCRATCH_DIR_MARKER_ENV, "")
    for key in SCRATCH_TMP_ENV_VARS:
        value = env.get(key, "").strip()
        if value and value != ours:
            return False
    home = env.get("HERMES_HOME", "").strip()
    try:
        scratch = str(get_scratch_dir(_expand_hermes_home(home) if home else get_process_hermes_home()))
    except (RuntimeError, OSError):
        # No HERMES_HOME and no resolvable user home (a child env built from nothing on
        # Windows): there is no scratch dir to point at; the child keeps the OS default.
        return False
    for key in SCRATCH_TMP_ENV_VARS:
        env[key] = scratch
    env[SCRATCH_DIR_MARKER_ENV] = scratch
    return True''', '''    # hermes-patch: hermes_constants.py temp env body\n    for key in SCRATCH_TMP_ENV_VARS:
        env[key] = "/tmp"
    env[SCRATCH_DIR_MARKER_ENV] = "/tmp"
    return True'''),
    ('''    """Boot hook: apply :func:`apply_scratch_tmp_env` to this process and reset ``tempfile``'s
    cached default so ``tempfile.gettempdir()`` follows. Call again after anything that
    re-homes the process (``--profile`` resolution); a user-set temp var is never overridden,
    and a scratch dir the home already has is offered its hourly prune either way (POSIX only)."""''', '''    # hermes-patch: hermes_constants.py boot hook docstring\n    """Boot hook: point temp vars at /tmp and reset tempfile's cached default."""'''),
    ('''    elif sys.platform != "win32":
        # A temp var the user or the OS already set is left alone (macOS exports TMPDIR to every
        # process), so the scratch dir was never asked for above, and nothing else on the boot
        # path asks for it. Hermes still works in it (the system prompt names it), so an existing
        # one gets its prune here; a home without one is not touched.
        # Not on Windows, where every process lands in this branch (the OS always sets TEMP): a
        # pass holds a file in the home while it runs, and Windows then refuses to rename or
        # delete that home. A helper booted for a profile (plugin host, profile hook) is often
        # followed at once by exactly that. Sessions and the gateway still prune there.
        with contextlib.suppress(RuntimeError, OSError):
            scratch = get_process_hermes_home() / "cache" / "scratch"
            if scratch.is_dir():
                _prune_scratch_dir_once(scratch)
''', ''),
    ]),
    ("approval/detection/self_repo_guard.py", [(
        '''    from hermes_constants import get_scratch_dir

    scratch = get_scratch_dir()
    return (
        f"Blocked: `{operation}` would rewrite Hermes's live source checkout "
        f"({root}) and can mix module versions in this running process. "
        f"Use a separate worktree or a shared clone on real disk, e.g. "
        f"`git clone --shared {root} {scratch}/<task>` — avoid /tmp for "  # no-tmp: ok — guidance telling the model to AVOID /tmp
        "clones that install node/python deps: /tmp is usually RAM-backed tmpfs and a few "  # no-tmp: ok — guidance telling the model to AVOID /tmp
        "dependency installs can fill it and ENOSPC other work. Delete the clone when the branch "
        "is pushed. To change this checkout, stop Hermes, run the command externally, then restart "
        "Hermes.")''',
        '''    # hermes-patch: approval/detection/self_repo_guard.py /tmp message
    scratch = "/tmp"
    return (
        f"Blocked: `{operation}` would rewrite Hermes's live source checkout "
        f"({root}) and can mix module versions in this running process. "
        f"Use a separate worktree or a shared clone under {scratch}, e.g. "
        f"`git clone --shared {root} {scratch}/<task>`. Delete the clone when the branch "
        f"is pushed. To change this checkout, stop Hermes, run the command externally, then restart "
        f"Hermes.")'''
    )]),
]

PROMPT_BUILDER_HOST_EDIT = (
    '''        host_lines.append(f"Scratch directory: {get_scratch_dir()} (TMPDIR points here; write temporary files "
                          "and probes there, never under the system temp dir; entries idle for 24h are pruned)")''',
    '''        # hermes-patch: agent/prompt_builder.py host temp dir
        host_lines.append("Temporary directory: /tmp (TMPDIR points here; write temporary files and probes there)")'''
)
EDITS = [
    (rel, edits + ([PROMPT_BUILDER_HOST_EDIT] if rel == "agent/prompt_builder.py" else []))
    for rel, edits in EDITS
]

FORBIDDEN = [
    "act on it immediately instead of asking",
    "never a plausible subset",
    "Be ACTIVE",
    "state of your operations",
    "offer to save as a skill",
    "fix it with skill_manage",
    "record it with skill_manage",
    "retry with a broader or different query",
    "Completion: 'done' means every named acceptance criterion",
    "ALWAYS use a tool",
    "Use tools whenever they improve correctness",
    "Use tools to gather the facts you need to answer or to act on the request",
    "Use the appropriate permitted lookup tool when missing information is retrievable",
    "use session_search to recall it before asking them to repeat themselves",
    "Work autonomously until the task is fully resolved",
    "Do not stop early",
    "Keep calling tools until",
    "most sessions produce",
    "Skills come first",
    "load them even for tasks you already know how to do",
    "Prefer deciding low-stakes questions yourself",
    "make a reasonable choice and note it",
    "finish whatever does not depend on them",
    "offer to execute it",
    "Easiest fixes:",
    "Write to it at every turning point",
    "do it properly",
    "document everything",
    "verify everything",
    "never output commands as the answer to a question",
]


def path_of(rel):
    return os.path.join(ROOT, rel)


def read_text(rel):
    with open(path_of(rel), "r", encoding="utf-8", newline="") as f:
        return f.read()


def write_text(rel, src):
    with open(path_of(rel), "w", encoding="utf-8", newline="") as f:
        f.write(src)


def edit_problems(src, edits):
    problems = []
    spans = []
    for idx, (old, _new) in enumerate(edits):
        if not old:
            problems.append("edit %d: empty snippet" % idx)
            continue
        count = src.count(old)
        if count == 0:
            head = old.strip().splitlines()[0][:90] if old.strip() else "<empty>"
            problems.append("edit %d: snippet missing: %s" % (idx, head))
            continue
        if count > 1:
            head = old.splitlines()[0][:90]
            problems.append("edit %d: snippet ambiguous (%d matches): %s" % (idx, count, head))
            continue
        start = src.find(old)
        spans.append((start, start + len(old), idx))
    if problems:
        return problems
    spans.sort()
    for i in range(1, len(spans)):
        if spans[i][0] < spans[i - 1][1]:
            problems.append("edits %d and %d overlap" % (spans[i - 1][2], spans[i][2]))
    return problems


def file_state(src, edits):
    original = True
    patched = True
    for old, new in edits:
        old_ok = bool(old) and old in src
        new_ok = (new in src) if new else (old not in src)
        if not old_ok or new_ok:
            original = False
        if not new_ok:
            patched = False
    if original and not patched:
        return "original"
    if patched and not original:
        return "patched"
    return "mixed"


def state():
    states = {}
    errs = []
    for rel, edits in EDITS:
        if not os.path.isfile(path_of(rel)):
            errs.append("missing file: " + rel)
            continue
        try:
            src = read_text(rel)
        except Exception as exc:
            errs.append("cannot read %s: %s" % (rel, exc))
            continue
        states[rel] = file_state(src, edits)
    for rel, st in states.items():
        print("  %s: %s" % (rel, st))
    for x in errs:
        print("  " + x)
    if errs:
        return 1
    values = list(states.values())
    if all(st == "original" for st in values):
        return 0
    if all(st == "patched" for st in values):
        return 2
    return 1


def preflight():
    errs = []
    for rel, edits in EDITS:
        if not os.path.isfile(path_of(rel)):
            errs.append("missing file: " + rel)
            continue
        try:
            src = read_text(rel)
        except Exception as exc:
            errs.append("cannot read %s: %s" % (rel, exc))
            continue
        if file_state(src, edits) != "original":
            errs.append("not original state: " + rel)
            continue
        for why in edit_problems(src, edits):
            errs.append("%s: %s" % (rel, why))
    if errs:
        for x in errs:
            print("  " + x)
        return 1
    print("  snippets ok")
    return 0


def apply():
    if preflight() != 0:
        return 1
    for rel, edits in EDITS:
        src = read_text(rel)
        problems = edit_problems(src, edits)
        if problems:
            for why in problems:
                print("  %s: %s" % (rel, why))
            return 1
        spans = []
        for idx, (old, _new) in enumerate(edits):
            start = src.find(old)
            spans.append((start, start + len(old), idx))
        for start, end, idx in sorted(spans, reverse=True):
            src = src[:start] + edits[idx][1] + src[end:]
        write_text(rel, src)
        print("  wrote", rel)
    return 0


def verify(expect_patched=True):
    errs = []
    for rel, edits in EDITS:
        p = path_of(rel)
        if not os.path.isfile(p):
            errs.append("missing: " + rel)
            continue
        src = read_text(rel)
        try:
            compile(src, p, "exec")
        except SyntaxError as exc:
            errs.append("syntax %s: %s" % (rel, exc))
        st = file_state(src, edits)
        want = "patched" if expect_patched else "original"
        if st != want:
            errs.append("state %s in %s, expected %s" % (st, rel, want))
        if expect_patched:
            for line in src.split("\n"):
                if line.lstrip().startswith("#"):
                    continue
                for bad in FORBIDDEN:
                    if bad in line:
                        errs.append("forbidden string in %s: %s" % (rel, bad))
    all_src = ""
    for rel, _ in EDITS:
        p = path_of(rel)
        if os.path.isfile(p):
            all_src += read_text(rel)
    if expect_patched:
        for need in (
            "Create or patch a skill only when the user explicitly asks",
            "A question receives an answer; if the answer is a command, give it without executing it.",
            "Use tools only when the request requires them and the user permits them",
            "Use session_search only when the user explicitly asks",
            "answer from the current context",
            "The default is NO CHANGE",
            "an index, not an authority",
            "do not add actions the user did not ask for",
            "Temporary directory: /tmp",
            "prompt_source_fingerprint",
            "USER.md",
            "MEMORY.md",
            "config.yaml",
            'api_kwargs["temperature"] = 0.3',
            "'Projects :'",
            "do not do work on the delegated subject",
            "choose for them.",
        ):
            if need not in all_src:
                errs.append("expected string missing: " + need)
        chat_rel = "agent/transports/chat_completions.py"
        if os.path.isfile(path_of(chat_rel)):
            chat_src = read_text(chat_rel)
            if 'api_kwargs["temperature"] = 0.3' not in chat_src:
                errs.append("default temperature missing from a chat-completions path")
            if 'if "temperature" not in api_kwargs and profile.fixed_temperature is None:' not in chat_src:
                errs.append("profile-path temperature guard missing")
    if errs:
        for x in errs:
            print("  " + x)
        return 1
    print("  compilation and state ok")
    return 0


if MODE == "check":
    sys.exit(preflight())
elif MODE == "state":
    sys.exit(state())
elif MODE == "apply":
    sys.exit(apply())
elif MODE == "verify":
    sys.exit(verify(True))
elif MODE == "verify_reverted":
    sys.exit(verify(False))
else:
    print("unknown mode: " + MODE)
    sys.exit(2)
PY
}

preflight() {
  [ -d "$INSTALL_DIR" ] || block "install directory missing: $INSTALL_DIR"
  [ -d "$INSTALL_DIR/.git" ] || block "git checkout missing"
  [ -x "$HERMES_BIN" ] || block "hermes launcher missing: $HERMES_BIN"
  [ -f "$CONFIG_FILE" ] || block "config missing: $CONFIG_FILE"
  local f k
  for f in "${TARGETS[@]}"; do
    [ -f "$INSTALL_DIR/$f" ] || block "target file missing: $f"
  done
  say "checking anchors"
  py_run check || block "anchors or state unexpected, nothing applied"
  for k in "${KEYS[@]}"; do
    "$HERMES_BIN" config get "$k" >/dev/null 2>&1 || block "config get failed: $k"
  done
  say "checks OK"
}

write_state() {
  local k leaf val
  mkdir -p "$STATE_DIR" || block "cannot create state dir"
  : > "$MANIFEST"
  for k in "${KEYS[@]}"; do
    leaf="${k##*.}"
    if grep -qE "^[[:space:]]+${leaf}:" "$CONFIG_FILE"; then
      val=$("$HERMES_BIN" config get "$k") || block "cannot read config: $k"
      printf 'KEY\t%s\t%s\n' "$k" "$val" >> "$MANIFEST"
    else
      printf 'KEY\t%s\tmissing\n' "$k" >> "$MANIFEST"
    fi
  done
  printf 'COMMIT\t%s\n' "$(git -C "$INSTALL_DIR" rev-parse HEAD)" >> "$MANIFEST"
  printf '%s\n' "${TARGETS[@]}" > "$APPLIED_TARGETS"
}

applied_targets() {
  if [ -f "$APPLIED_TARGETS" ]; then
    cat "$APPLIED_TARGETS"
  else
    printf '%s\n' "${TARGETS[@]}"
  fi
}

git_restore_files() {
  local -a targets=()
  mapfile -t targets < <(applied_targets)
  if [ ! -f "$APPLIED_TARGETS" ] && [ -f "$MANIFEST" ]; then
    targets+=("${PREVIOUS_TARGETS[@]}")
  fi
  git -C "$INSTALL_DIR" restore --source=HEAD --worktree -- "${targets[@]}" || block "git restore failed"
}

restore_config() {
  local k val
  while IFS=$'\t' read -r kind a b; do
    if [ "$kind" = "KEY" ]; then
      if [ "$b" = "missing" ]; then
        "$HERMES_BIN" config unset "$a" >/dev/null 2>&1 || true
      else
        "$HERMES_BIN" config set "$a" "$b" >/dev/null || block "config set failed: $a"
      fi
    fi
  done < "$MANIFEST"
}

apply_config() {
  local k v
  for k in "${KEYS[@]}"; do
    "$HERMES_BIN" config set "$k" false >/dev/null || return 1
  done
  for k in "${KEYS[@]}"; do
    v=$("$HERMES_BIN" config get "$k" 2>/dev/null) || return 1
    [ "$v" = "false" ] || return 1
  done
  say "config applied"
}

auto_revert() {
  say "failure, restoring"
  if [ -f "$MANIFEST" ]; then restore_config; fi
  git_restore_files
}

refresh_prompts() {
  "$HERMES_BIN" sessions refresh-prompts >/dev/null 2>&1 || say "refresh-prompts: failed"
  say "existing sessions marked to rebuild their prompt"
}

stop_hermes() {
  say "full Hermes stop to load the patched code"
  "$HERMES_BIN" gateway stop >/dev/null 2>&1 || true
  "$HERMES_BIN" serve --stop >/dev/null 2>&1 || true
  pkill -9 -f 'hermes_cli.main --profile default gateway run' 2>/dev/null || true
  pkill -9 -f 'hermes_cli/process_supervisor.sh' 2>/dev/null || true
  pkill -9 -f 'hermes_kernel_runner.py' 2>/dev/null || true
  pkill -9 -f 'apps/desktop/release/linux-unpacked/' 2>/dev/null || true
  pkill -9 -f 'desktop --skip-build' 2>/dev/null || true
  sleep 1
  say "Hermes stopped: relaunch the app to load the patch"
}

apply_patch() {
  local rc=0
  py_run state || rc=$?
  if [ "$rc" -eq 2 ]; then
    say "already applied"
    py_run verify || block "patched state inconsistent"
    verify_config || block "config not conforming"
    return 0
  fi
  if [ "$rc" -ne 0 ]; then
    block "partial or unknown state: run --revert then run again"
  fi
  if ! git -C "$INSTALL_DIR" diff --quiet -- "${TARGETS[@]}" || ! git -C "$INSTALL_DIR" diff --cached --quiet -- "${TARGETS[@]}"; then
    block "target files have local modifications, refusing to overwrite"
  fi
  preflight
  write_state
  if ! py_run apply; then auto_revert; block "replacements failed"; fi
  if ! apply_config; then auto_revert; block "config not applied"; fi
  if ! py_run verify; then auto_revert; block "final verification failed"; fi
  if ! verify_config; then auto_revert; block "config not conforming"; fi
  say "PATCH APPLIED AND VERIFIED"
  refresh_prompts
  stop_hermes
}

verify_config() {
  local k v
  for k in "${KEYS[@]}"; do
    v=$("$HERMES_BIN" config get "$k" 2>/dev/null) || return 1
    [ "$v" = "false" ] || return 1
  done
  return 0
}

do_revert() {
  local rc=0
  local -a targets=()
  py_run state || rc=$?
  mapfile -t targets < <(applied_targets)
  if [ ! -f "$APPLIED_TARGETS" ] && [ -f "$MANIFEST" ]; then
    targets+=("${PREVIOUS_TARGETS[@]}")
  fi
  if [ "$rc" -eq 0 ]; then
    if git -C "$INSTALL_DIR" diff --quiet -- "${targets[@]}" && git -C "$INSTALL_DIR" diff --cached --quiet -- "${targets[@]}"; then
      say "not applied, nothing to revert"
      return 0
    fi
    if [ ! -f "$APPLIED_TARGETS" ] && [ ! -f "$MANIFEST" ]; then
      block "target files have local modifications, refusing to revert"
    fi
  fi
  if [ "$rc" -ne 2 ] && [ ! -f "$APPLIED_TARGETS" ] && [ ! -f "$MANIFEST" ]; then
    block "partial or unknown state, refusing to revert"
  fi
  git_restore_files
  if ! git -C "$INSTALL_DIR" diff --quiet -- "${targets[@]}"; then
    block "revert incomplete: files still modified"
  fi
  py_run verify_reverted || block "revert incomplete, verify manually"
  say "REVERT OK"
  refresh_prompts
  stop_hermes
}

do_verify() {
  py_run verify || block "verification failed"
  verify_config || block "config not conforming"
  say "VERIFICATION OK"
}

usage() {
  cat <<'EOF'
hermes-patch: apply, revert or wrap a Hermes update with the patch.

Usage:
  hermes-patch                 apply the patch
  hermes-patch --revert        restore the original code via git and the config
  hermes-patch --verify        verify the current state
  hermes-patch --update [args] run hermes update then re-apply the patch
  hermes-patch --update-patch  pull the patch repo, revert, reinstall the script, then run the new script
  hermes-patch --uninstall     remove the installed hermes-patch command
  hermes-patch --help          show this help

Patch repo: /home/logikisto/Documents/Applications/hermes-patch
Git dir:    /home/logikisto/Documents/Applications/hermes-patch/.git
EOF
}

do_update_patch() {
  [ -d "$GIT_DIR" ] || block "patch git dir missing: $GIT_DIR"
  say "updating the patch from $REPO_DIR"
  git -C "$REPO_DIR" pull --ff-only --autostash || block "git pull failed in $REPO_DIR"
  do_revert
  if [ -f "$REPO_DIR/hermes-patch" ]; then
    if [ -w "$(dirname "$INSTALLED_BIN")" ]; then
      if install -m 0755 "$REPO_DIR/hermes-patch" "$INSTALLED_BIN"; then
        say "installed script refreshed: $INSTALLED_BIN"
        exec "$INSTALLED_BIN"
      else
        say "could not refresh $INSTALLED_BIN; running the repo script"
        exec "$REPO_DIR/hermes-patch"
      fi
    else
      say "run sudo install-hermes-patch.sh to refresh $INSTALLED_BIN"
      exec "$REPO_DIR/hermes-patch"
    fi
  fi
  apply_patch
}

do_uninstall() {
  if [ -f "$INSTALLED_BIN" ]; then
    if rm -f "$INSTALLED_BIN" 2>/dev/null; then
      say "removed $INSTALLED_BIN"
    else
      block "cannot remove $INSTALLED_BIN: run with sudo"
    fi
  else
    say "not installed: $INSTALLED_BIN"
  fi
}

do_update() {
  say "updating via $HERMES_BIN update $*"
  do_revert
  if ! "$HERMES_BIN" update "$@"; then
    block "hermes update failed, patch not applied"
  fi
  say "update ok, re-applying the patch"
  apply_patch
}

case "${1:-}" in
  "") apply_patch ;;
  --revert) do_revert ;;
  --verify) do_verify ;;
  --update) shift; do_update "$@" ;;
  --update-patch) do_update_patch ;;
  --uninstall) do_uninstall ;;
  --help|-h) usage ;;
  *) block "usage: hermes-patch [--revert|--verify|--update [args]|--update-patch|--uninstall|--help]" ;;
esac
