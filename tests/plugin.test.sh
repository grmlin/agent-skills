#!/bin/sh
# Static checks of the plugin as Claude Code, Codex and Antigravity (agy) load
# it from this one tree. With agy installed it also runs agy's own validator.
#
#   sh tests/plugin.test.sh

set -u

root=$(cd "$(dirname "$0")/.." && pwd -P)
cd "$root" || exit 1

fails=0
ok() { printf 'ok    %s\n' "$1"; }
fail() {
  printf 'FAIL  %s\n      %s\n' "$1" "$2"
  fails=$((fails + 1))
}
is() { if [ "$2" = "$3" ]; then ok "$1"; else fail "$1" "expected: $3 | got: $2"; fi; }

# Skills the user starts; every other skill may be picked by the model itself.
user_invoked="setup"

version_of() { sed -n 's/^ *"version": *"\([^"]*\)".*/\1/p' "$1" 2>/dev/null; }
frontmatter() { awk 'NR == 1 && $0 != "---" { exit } NR > 1 && $0 == "---" { exit } NR > 1' "$1"; }
field() { frontmatter "$1" | sed -n "s/^$2: *//p"; }

# --- manifests ---------------------------------------------------------------
claude_version=$(version_of .claude-plugin/plugin.json)
is "Claude and Antigravity manifests have the same version" "$(version_of .antigravity-plugin/plugin.json)" "$claude_version"

# The plugin's description: top level of a plugin manifest (two spaces in), and
# the plugin entry of the marketplace (six spaces in). Neither may be lost or drift.
description_at() { sed -n "s/^$2\"description\": *\"\\(.*\\)\",*\$/\\1/p" "$1" 2>/dev/null; }
claude_description=$(description_at .claude-plugin/plugin.json '  ')
is "the Claude manifest has a description" "$([ -n "$claude_description" ] && echo yes || echo no)" "yes"
is "the Antigravity manifest has the same description" "$(description_at .antigravity-plugin/plugin.json '  ')" "$claude_description"
is "the marketplace entry has the same description" "$(description_at .claude-plugin/marketplace.json '      ')" "$claude_description"
if command -v python3 >/dev/null 2>&1; then
  for m in .claude-plugin/plugin.json .antigravity-plugin/plugin.json .claude-plugin/marketplace.json; do
    is "$m is valid JSON" "$(python3 -m json.tool "$m" >/dev/null 2>&1 && echo yes || echo no)" "yes"
  done
else
  printf 'skip  JSON validity (python3 not installed)\n'
fi

listed=$(sed -n 's|^ *"\./skills/\([^"]*\)",*$|\1|p' .claude-plugin/plugin.json | sort | tr '\n' ' ')
present=$(for d in skills/*/; do basename "$d"; done | sort | tr '\n' ' ')
is "the Claude manifest lists every skill folder" "$listed" "$present"

is "commands/ is gone (Codex and agy load no commands)" "$([ -e commands ] && echo there || echo gone)" "gone"

# --- skills ------------------------------------------------------------------
for d in skills/*/; do
  s=$(basename "$d")
  f=$d/SKILL.md
  is "$s: frontmatter name is the folder name" "$(field "$f" name)" "$s"
  # Antigravity loads only the first 24000 bytes of a skill's body.
  is "$s: body under 24000 bytes (agy loads no more)" \
    "$(awk 'NR == 1 { next } !d && $0 == "---" { d = 1; next } d' "$f" | wc -c | awk '{ print ($1 <= 24000) ? "yes" : "no: " $1 }')" "yes"
  case " $user_invoked " in
    *" $s "*)
      is "$s: only the user invokes it (Claude Code, agy)" "$(field "$f" disable-model-invocation)" "true"
      is "$s: only the user invokes it (Codex)" \
        "$(sed -n 's/^ *allow_implicit_invocation: *//p' "$d/agents/openai.yaml" 2>/dev/null)" "false"
      ;;
    *)
      is "$s: the model may invoke it (Claude Code, agy)" "$(field "$f" disable-model-invocation)" ""
      if [ -f "$d/agents/openai.yaml" ]; then
        is "$s: the model may invoke it (Codex)" \
          "$(sed -n 's/^ *allow_implicit_invocation: *//p' "$d/agents/openai.yaml")" "true"
      fi
      ;;
  esac
done

# Claude-only constructs that the other harnesses leave as they are.
hits=$(grep -rn -e '\$ARGUMENTS' -e 'CLAUDE_PLUGIN_ROOT' -e 'Skill tool' skills agents)
is "no \$ARGUMENTS, CLAUDE_PLUGIN_ROOT or Skill tool in skills and agents" "$hits" ""

# --- skills that load each other ------------------------------------------------
# A part moved out of a skill is only as good as its pointer.
named=$(grep -rhoE '[Ss]kills? `[a-z-]+`' skills agents | sed 's/.*`\(.*\)`/\1/' | sort -u)
missing=$(for s in $named; do [ -d "skills/$s" ] || printf '%s ' "$s"; done)
is "every skill that another one names exists" "$missing" ""
for s in spike design delegate cloud-handoff review-findings ticket-notes implement verify-change; do
  # The sentence that loads it, not just any mention.
  is "ticket loads $s" "$(grep -qiE "(load|follow) [^.]*the skill \`$s\`" skills/ticket/SKILL.md && echo yes || echo no)" "yes"
done

# --- the Agent Reporting rule ---------------------------------------------------
# Every text that recognises the rule does so by both markers and by no fixed
# version, so that none of them misses a rule that another one follows. This
# repository's own AGENTS.md is left out: there a rule carries its real version.
opening='<!-- agent-reporting <version> -->'
closing='<!-- /agent-reporting -->'
for f in $(grep -rlE '<!-- /?agent-reporting' skills agents docs README.md); do
  is "$f: recognises the rule by both markers" \
    "$(grep -qF -e "$opening" "$f" && grep -qF -e "$closing" "$f" && echo yes || echo no)" "yes"
  is "$f: expects no fixed version of the rule" "$(grep -cE '<!-- agent-reporting [0-9]' "$f")" "0"
done
for f in skills/ticket/SKILL.md skills/ticket-notes/SKILL.md skills/setup/SKILL.md docs/workflow-profile.md; do
  is "$f: one marker or the older ones are not the rule" \
    "$(grep -E '(alone|One of the two).*older `ticket-notes` markers' "$f" | grep -qE 'is not the rule|does not count' && echo yes || echo no)" "yes"
done
for f in skills/ticket/SKILL.md skills/ticket-notes/SKILL.md skills/setup/SKILL.md docs/workflow-profile.md README.md; do
  is "$f: knows the rule's markers" "$(grep -qF -e "$opening" "$f" && echo yes || echo no)" "yes"
done

# --- the profile format --------------------------------------------------------
# Every text that names the profile version names the one docs/workflow-profile.md
# defines, so setup and ticket detect old profiles by the same number.
versions_in() { grep -o 'profile_version: [0-9]*' "$@" | sed 's/.*: //' | sort -u | tr '\n' ' '; }
profile_version=$(versions_in docs/workflow-profile.md)
is "the profile format names one version" "$(printf '%s' "$profile_version" | wc -w | tr -d ' ')" "1"
for f in skills/setup/SKILL.md skills/ticket/SKILL.md .agents/workflow.md; do
  is "$f names the current profile version" "$(versions_in "$f")" "$profile_version"
done

# --- agents ------------------------------------------------------------------
for f in agents/*.md; do
  a=$(basename "$f" .md)
  is "$a: no Claude-only tools or model in the frontmatter" "$(frontmatter "$f" | grep -c -e '^tools:' -e '^model:')" "0"
  is "$a: hidden from agy's agent list" "$(field "$f" hidden)" "true"
  is "$a: loads a skill of the same name" "$(frontmatter "$f" | sed -n 's/^ *- grmlin://p')" "$([ "$a" = implementer ] && echo implement || echo "$a")"
done

# --- agy's own validator -------------------------------------------------------
if command -v agy >/dev/null 2>&1; then
  out=$(agy plugin validate . --strict 2>&1)
  # The repo's own AGENTS.md sits at the plugin root on purpose: agy warns that
  # it never loads it as a plugin rule, which is exactly what it should not be.
  findings=$(printf '%s\n' "$out" | grep -e '✗' -e '⚠' | grep -v '⚠ AGENTS.md: never loaded')
  is "agy validate: no errors or warnings but the AGENTS.md one" "$findings" ""
  is "agy validate: every skill and both agents load" \
    "$(printf '%s\n' "$out" | sed -n 's/^ *\(skills [0-9]* · agents [0-9]*\).*/\1/p')" \
    "skills $(ls -d skills/*/ | wc -l | tr -d ' ') · agents 2"
else
  ok "agy validate: skipped, agy not installed"
fi

echo
if [ "$fails" -eq 0 ]; then echo "all passed"; else echo "$fails failed"; fi
[ "$fails" -eq 0 ]
