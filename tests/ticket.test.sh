#!/bin/sh
# Tests for scripts/ticket. Real git in throwaway repositories; gh and claude are
# faked, since they are the network and the agent.
#
#   sh tests/ticket.test.sh
#   TICKET_BIN=/path/to/other/ticket sh tests/ticket.test.sh

set -u
exec </dev/null # never a terminal: nothing here may wait for an answer

here=$(cd "$(dirname "$0")/.." && pwd -P)
ticket=${TICKET_BIN:-$here/scripts/ticket}
tmp=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$tmp"' EXIT

fails=0
ok() { printf 'ok    %s\n' "$1"; }
fail() {
  printf 'FAIL  %s\n      %s\n' "$1" "$2"
  fails=$((fails + 1))
}
is() { if [ "$2" = "$3" ]; then ok "$1"; else fail "$1" "expected: $3 | got: $2"; fi; }
has() { case $2 in *"$3"*) ok "$1" ;; *) fail "$1" "expected to contain: $3 | got: $2" ;; esac; }

# --- fakes -------------------------------------------------------------------
mkdir -p "$tmp/fakebin"
cat >"$tmp/fakebin/gh" <<'EOF'
#!/bin/sh
case "$1 $2" in
  "issue view")
    printf '%s\n' "$*" >"$GH_LOG"
    # FAKE_ISSUE_<nr>, set even when empty, wins over FAKE_ISSUE for that number.
    eval "issue=\${FAKE_ISSUE_$3-\${FAKE_ISSUE:-}}"
    [ -n "$issue" ] || exit 1; printf '%s\n' "$issue" ;;
  "pr list")
    case "$*" in
      *number,state*) printf '%s\n' "${FAKE_PR_LS:-no PR}" ;;
      *) printf '%s\n' "${FAKE_PR_STATE:-NONE}" ;;
    esac ;;
  *) exit 1 ;;
esac
EOF
for agent in claude codex agy; do
  cat >"$tmp/fakebin/$agent" <<'EOF'
#!/bin/sh
printf '%s|%s\n' "$(pwd -P)" "$*" >"$CLAUDE_LOG"
EOF
  chmod +x "$tmp/fakebin/$agent"
done
chmod +x "$tmp/fakebin/gh"
PATH=$tmp/fakebin:$PATH
export PATH
export GRMLIN_WORKTREES="$tmp/wt" CLAUDE_LOG="$tmp/claude.log" GH_LOG="$tmp/gh.log"
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.invalid GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.invalid
unset GRMLIN_AGENT GRMLIN_ISSUES

# --- fixture: origin with main, and a clone that has drifted ------------------
git init -q --bare -b main "$tmp/origin.git"
git clone -q "$tmp/origin.git" "$tmp/seed" 2>/dev/null
(
  cd "$tmp/seed" || exit
  git switch -q -c main 2>/dev/null
  echo one >file && git add file && git commit -q -m one && git push -q origin main
)
git clone -q "$tmp/origin.git" "$tmp/app"
(cd "$tmp/seed" && echo two >>file && git commit -q -am two && git push -q origin main)
origin_main=$(git -C "$tmp/seed" rev-parse HEAD)
(
  cd "$tmp/app" || exit
  git switch -q -c local-work && echo x >local && git add local && git commit -q -m local
  echo dirty >>file
  mkdir sub
)
app=$tmp/app
wt=$tmp/wt/app

# --- a new ticket ---------------------------------------------------------------
export FAKE_ISSUE="OPEN Fix the Parser: crash on ümlauts & (very) long titles that go on and on"
p=$(cd "$app" && "$ticket" 42 --print)
is "path follows the plugin's scheme" "$p" "$wt/ticket-42-fix-the-parser-crash-on-mlauts-very-long"
is "branch follows the plugin's scheme" "$(git -C "$p" branch --show-current)" "ticket/42-fix-the-parser-crash-on-mlauts-very-long"
is "cut from origin's default branch, not the stale dirty checkout" "$(git -C "$p" rev-parse HEAD)" "$origin_main"
is "no upstream on a new branch" "$(git -C "$p" rev-parse --abbrev-ref '@{u}' 2>/dev/null || echo none)" "none"
is "main checkout untouched" "$(git -C "$app" branch --show-current) $(git -C "$app" status --porcelain | tr -d ' \n')" "local-work Mfile"

p2=$(cd "$app/sub" && "$ticket" '#42' --print)
is "second call from a subdirectory reuses the worktree" "$p2" "$p"
p3=$(cd "$p" && "$ticket" 42 -n)
is "call from inside the worktree reuses it" "$p3" "$p"
is "still exactly one worktree for the ticket" "$(git -C "$app" worktree list | grep -c ticket-42)" "1"

p=$(cd "$app" && FAKE_ISSUE="OPEN Envelope: terminal identifiers for Rex restore" "$ticket" 43 --print)
is "a long title is cut between words" "$(git -C "$p" branch --show-current)" "ticket/43-envelope-terminal-identifiers-for-rex"
p=$(cd "$app" && FAKE_ISSUE="OPEN Supercalifragilisticexpialidociousandthensomemore" "$ticket" 44 --print)
is "one overlong word is cut at 40" "$(git -C "$p" branch --show-current)" "ticket/44-supercalifragilisticexpialidociousandthe"

# --- issue states -----------------------------------------------------------------
out=$(cd "$app" && FAKE_ISSUE="CLOSED Old thing" "$ticket" 7 --print 2>&1)
is "closed issue is refused" "$?" "1"
has "closed issue says why" "$out" "issue #7 is CLOSED"
out=$(cd "$app" && FAKE_ISSUE="" "$ticket" 8 --print 2>&1)
has "unreadable issue is refused" "$out" "cannot read issue #8 in this repository"
# --- issues in a central repository ------------------------------------------------
(cd "$app" && FAKE_ISSUE="OPEN Local" "$ticket" 45 --print >/dev/null 2>&1)
case $(cat "$GH_LOG") in *" -R "*) fail "without a setting the issue is read here" "$(cat "$GH_LOG")" ;; *) ok "without a setting the issue is read here" ;; esac
git -C "$app" config grmlin.issues org/issues
p=$(cd "$app" && FAKE_ISSUE="OPEN Central one" "$ticket" 46 --print)
has "git config grmlin.issues names the issue repo" "$(cat "$GH_LOG")" "-R org/issues"
is "branch and worktree stay in this repository" "$(git -C "$p" branch --show-current)" "ticket/46-central-one"
p=$(cd "$p" && FAKE_ISSUE="OPEN Central two" "$ticket" 47 --print)
has "the setting holds inside a worktree" "$(cat "$GH_LOG")" "-R org/issues"
(cd "$app" && FAKE_ISSUE="OPEN Env" GRMLIN_ISSUES=other/tracker "$ticket" 48 --print >/dev/null 2>&1)
has "GRMLIN_ISSUES wins over git config" "$(cat "$GH_LOG")" "-R other/tracker"
out=$(cd "$app" && FAKE_ISSUE="" "$ticket" 49 --print 2>&1)
has "an unreadable central issue names the repo" "$out" "cannot read issue #49 in org/issues"
git -C "$app" config --unset grmlin.issues

out=$(cd "$tmp" && "$ticket" 42 --print 2>&1)
has "outside a repository is refused" "$out" "not inside a git repository"
out=$(cd "$app" && "$ticket" abc 2>&1)
has "missing number is refused" "$out" "which ticket?"

# --- branches that already exist ---------------------------------------------------
(cd "$tmp/seed" && git switch -q -c ticket/50-remote-only && echo r >remote && git add remote && git commit -q -m remote && git push -q origin ticket/50-remote-only && git switch -q main)
remote_tip=$(git -C "$tmp/seed" rev-parse ticket/50-remote-only)
p=$(cd "$app" && FAKE_ISSUE="" "$ticket" 50 --print)
is "remote-only branch is continued" "$(git -C "$p" rev-parse HEAD)" "$remote_tip"
is "remote-only branch tracks origin" "$(git -C "$p" rev-parse --abbrev-ref '@{u}')" "origin/ticket/50-remote-only"

git -C "$app" branch -q ticket/51-local-only origin/main
p=$(cd "$app" && FAKE_ISSUE="" "$ticket" 51 --print)
is "local branch without a worktree is reused" "$(git -C "$p" branch --show-current)" "ticket/51-local-only"

p=$(cd "$app" && FAKE_ISSUE="OPEN Measure it" "$ticket" 60 --spike --print)
is "spike branch" "$(git -C "$p" branch --show-current)" "spike/60-measure-it"
is "spike path" "$p" "$wt/spike-60-measure-it"
out=$(cd "$app" && FAKE_ISSUE="OPEN Measure it" "$ticket" 60 --print 2>&1)
has "a number with a spike branch is not started as a ticket" "$out" "#60 has spike/60-measure-it here — resume it: ticket 60 --spike, or remove it first: ticket rm 60 --spike"
is "and no ticket branch was made" "$(git -C "$app" branch --list 'ticket/60-*')" ""
is "the spike is resumed with --spike" "$(cd "$app" && "$ticket" 60 --spike --print)" "$wt/spike-60-measure-it"
out=$(cd "$app" && FAKE_ISSUE="OPEN x" "$ticket" 51 --spike --print 2>&1)
has "a number with a ticket branch is not started as a spike" "$out" "#51 has ticket/51-local-only here — resume it: ticket 51, or remove it first: ticket rm 51"
(cd "$tmp/seed" && git push -q origin main:refs/heads/spike/62-old-spike)
p=$(cd "$app" && FAKE_ISSUE="OPEN Real work" "$ticket" 62 --print)
is "a spike branch left on origin does not capture the ticket" "$(git -C "$p" branch --show-current)" "ticket/62-real-work"
git -C "$app" branch -q ticket/63-one origin/main && git -C "$app" branch -q ticket/63-two origin/main
out=$(cd "$app" && "$ticket" 63 --print 2>&1)
has "several branches for one number are refused" "$out" "#63 has several branches: ticket/63-one ticket/63-two"

(cd "$tmp/seed" && git switch -q -c release && echo rel >rel && git add rel && git commit -q -m rel && git push -q origin release && git switch -q main)
p=$(cd "$app" && FAKE_ISSUE="OPEN Hotfix" GRMLIN_BASE=release "$ticket" 61 --print)
is "GRMLIN_BASE overrides the default branch" "$(git -C "$p" rev-parse HEAD)" "$(git -C "$tmp/seed" rev-parse release)"

# --- the profile kept out of git ------------------------------------------------------
mkdir -p "$app/.claude" && echo profile >"$app/.claude/workflow.md"
p=$(cd "$app" && FAKE_ISSUE="OPEN Unignored profile" "$ticket" 70 --print)
is "untracked but not ignored profile is not copied" "$([ -e "$p/.claude/workflow.md" ] && echo copied || echo absent)" "absent"
echo ".claude/workflow.md" >"$app/.gitignore"
p=$(cd "$app" && FAKE_ISSUE="OPEN Ignored only here" "$ticket" 72 --print)
is "profile ignored only in the main checkout is not copied" "$([ -e "$p/.claude/workflow.md" ] && echo copied || echo absent)" "absent"
rm "$app/.gitignore"
echo ".claude/workflow.md" >>"$app/.git/info/exclude"
p=$(cd "$app" && FAKE_ISSUE="OPEN Ignored profile" "$ticket" 71 --print)
is "ignored profile is copied" "$(cat "$p/.claude/workflow.md" 2>/dev/null)" "profile"
is "copied profile leaves the worktree clean" "$(git -C "$p" status --porcelain)" ""
(cd "$tmp/seed" && git switch -q -c tracked-profile && mkdir .claude && echo tracked >.claude/workflow.md && git add .claude && git commit -q -m profile && git push -q origin tracked-profile && git switch -q main)
p=$(cd "$app" && FAKE_ISSUE="OPEN Tracked profile" GRMLIN_BASE=tracked-profile "$ticket" 73 --print)
touch "$app/.claude/workflow.md"
(cd "$app" && "$ticket" 73 --print >/dev/null)
is "a tracked profile in the worktree is never overwritten" "$(cat "$p/.claude/workflow.md")" "tracked"
mkdir -p "$app/.agents" && echo agents-profile >"$app/.agents/workflow.md"
echo ".agents/workflow.md" >>"$app/.git/info/exclude"
p=$(cd "$app" && FAKE_ISSUE="OPEN New profile path" "$ticket" 74 --print)
is "ignored profile at .agents/workflow.md is copied" "$(cat "$p/.agents/workflow.md" 2>/dev/null)" "agents-profile"
is "and leaves the worktree clean" "$(git -C "$p" status --porcelain)" ""

# --- starting an agent ----------------------------------------------------------------------
(cd "$app" && FAKE_ISSUE="OPEN Start claude" "$ticket" 80 2>/dev/null)
is "new worktree: claude starts the ticket there" "$(cat "$CLAUDE_LOG")" "$wt/ticket-80-start-claude|/grmlin:ticket 80"
(cd "$app" && "$ticket" 80 2>/dev/null)
is "existing worktree: claude continues" "$(cat "$CLAUDE_LOG")" "$wt/ticket-80-start-claude|--continue"
(cd "$app" && FAKE_ISSUE="OPEN Spike it" "$ticket" 81 --spike 2>/dev/null)
is "new spike: claude gets --spike" "$(cat "$CLAUDE_LOG")" "$wt/spike-81-spike-it|/grmlin:ticket 81 --spike"
(cd "$app" && FAKE_ISSUE="OPEN Codex first" "$ticket" 82 true 2>/dev/null)
(cd "$app" && "$ticket" 82 2>/dev/null)
is "worktree another agent created: claude starts the ticket, not --continue" "$(cat "$CLAUDE_LOG")" "$wt/ticket-82-codex-first|/grmlin:ticket 82"
(cd "$app" && "$ticket" 82 2>/dev/null)
is "and continues from then on" "$(cat "$CLAUDE_LOG")" "$wt/ticket-82-codex-first|--continue"
out=$(cd "$app" && "$ticket" 80 sh -c 'pwd -P; echo "$0 $1"' zero one 2>/dev/null)
is "any other agent runs as given, inside the worktree" "$out" "$wt/ticket-80-start-claude
zero one"
out=$(cd "$app" && GRMLIN_AGENT="pwd" "$ticket" 80 2>/dev/null)
is "GRMLIN_AGENT sets the default agent" "$out" "$wt/ticket-80-start-claude"

(cd "$app" && FAKE_ISSUE="OPEN Codex too" "$ticket" 83 codex 2>/dev/null)
is "codex starts the ticket skill" "$(cat "$CLAUDE_LOG")" "$wt/ticket-83-codex-too|\$grmlin:ticket 83"
(cd "$app" && "$ticket" 83 codex 2>/dev/null)
is "and resumes its last session there" "$(cat "$CLAUDE_LOG")" "$wt/ticket-83-codex-too|resume --last"
(cd "$app" && "$ticket" 83 agy 2>/dev/null)
is "agy starts the ticket skill interactively, by its own marker" "$(cat "$CLAUDE_LOG")" "$wt/ticket-83-codex-too|-i /ticket 83"
(cd "$app" && "$ticket" 83 agy 2>/dev/null)
is "and continues" "$(cat "$CLAUDE_LOG")" "$wt/ticket-83-codex-too|-c"
(cd "$app" && "$ticket" 83 2>/dev/null)
is "claude still starts the ticket where only others ran" "$(cat "$CLAUDE_LOG")" "$wt/ticket-83-codex-too|/grmlin:ticket 83"
(cd "$app" && FAKE_ISSUE="OPEN Spike two" "$ticket" 84 --spike codex 2>/dev/null)
is "codex gets --spike" "$(cat "$CLAUDE_LOG")" "$wt/spike-84-spike-two|\$grmlin:ticket 84 --spike"
(cd "$app" && "$ticket" 84 --spike agy 2>/dev/null)
is "agy gets --spike" "$(cat "$CLAUDE_LOG")" "$wt/spike-84-spike-two|-i /ticket 84 --spike"
(cd "$app" && "$ticket" 84 --spike codex --full-auto 2>/dev/null)
is "an agent with arguments runs as given" "$(cat "$CLAUDE_LOG")" "$wt/spike-84-spike-two|--full-auto"
(cd "$app" && GRMLIN_AGENT=agy "$ticket" 84 --spike 2>/dev/null)
is "GRMLIN_AGENT=agy resumes like agy" "$(cat "$CLAUDE_LOG")" "$wt/spike-84-spike-two|-c"

# --- an extra prompt --------------------------------------------------------------------------
(cd "$app" && FAKE_ISSUE="OPEN Prompted" "$ticket" 85 --prompt "--go  keep it  small" 2>/dev/null)
is "--prompt follows the number when the skill starts, as typed" "$(cat "$CLAUDE_LOG")" "$wt/ticket-85-prompted|/grmlin:ticket 85 --go  keep it  small"
(cd "$app" && "$ticket" 85 --prompt "--now the tests" 2>/dev/null)
is "--prompt is the next message when claude continues, after --" "$(cat "$CLAUDE_LOG")" "$wt/ticket-85-prompted|--continue -- --now the tests"
(cd "$app" && "$ticket" 85 --prompt "look at it" codex 2>/dev/null)
is "--prompt follows the codex skill" "$(cat "$CLAUDE_LOG")" "$wt/ticket-85-prompted|\$grmlin:ticket 85 look at it"
(cd "$app" && "$ticket" 85 --prompt "-and again" codex 2>/dev/null)
is "--prompt goes to codex resume, after --" "$(cat "$CLAUDE_LOG")" "$wt/ticket-85-prompted|resume --last -- -and again"
(cd "$app" && FAKE_ISSUE="OPEN Spike prompted" "$ticket" 88 --spike --prompt "--go" 2>/dev/null)
is "--prompt follows --spike when a spike starts" "$(cat "$CLAUDE_LOG")" "$wt/spike-88-spike-prompted|/grmlin:ticket 88 --spike --go"
(cd "$app" && "$ticket" 84 --spike --prompt "measure twice" agy 2>/dev/null)
is "--prompt goes to agy -c as an interactive prompt" "$(cat "$CLAUDE_LOG")" "$wt/spike-84-spike-two|-c -i measure twice"
(cd "$app" && FAKE_ISSUE="OPEN Agy prompted" "$ticket" 86 --prompt "x y" agy 2>/dev/null)
is "--prompt follows the agy skill" "$(cat "$CLAUDE_LOG")" "$wt/ticket-86-agy-prompted|-i /ticket 86 x y"
out=$(cd "$app" && FAKE_ISSUE="OPEN Never made" "$ticket" 87 --prompt "x" sh -c true 2>&1)
has "--prompt with an agent run as given is refused" "$out" "--prompt goes only with claude, codex or agy"
is "and no worktree was made" "$([ -e "$wt/ticket-87-never-made" ] && echo there || echo absent)" "absent"
out=$(cd "$app" && GRMLIN_AGENT="pwd" "$ticket" 85 --prompt "x" 2>&1)
has "--prompt with another default agent is refused too" "$out" "--prompt goes only with claude, codex or agy"
out=$(cd "$app" && "$ticket" 85 --print --prompt "x" 2>&1)
has "--prompt with --print is refused" "$out" "--prompt starts an agent"
out=$(cd "$app" && "$ticket" 85 --prompt 2>&1)
has "--prompt without a text is refused" "$out" "--prompt needs a text"

# --- several issues in one ticket ---------------------------------------------------------------
export FAKE_ISSUE_100="OPEN Lead issue" FAKE_ISSUE_101="OPEN Second" FAKE_ISSUE_102="OPEN Third"
p=$(cd "$app" && "$ticket" 100 '#101' 102 101 --print)
is "several issues: branch and path follow the first" "$p $(git -C "$p" branch --show-current)" "$wt/ticket-100-lead-issue ticket/100-lead-issue"
is "one worktree for all of them" "$(git -C "$app" worktree list | grep -c -e 'ticket-10[012]')" "1"
is "the issues are kept with the branch, without duplicates" "$(git -C "$app" config --get branch.ticket/100-lead-issue.grmlinIssues)" "100 101 102"
(cd "$app" && "$ticket" 100 2>/dev/null)
is "the first number alone starts the skill with all of them" "$(cat "$CLAUDE_LOG")" "$p|/grmlin:ticket 100 101 102"
(cd "$app" && "$ticket" 100 --prompt "--go" codex 2>/dev/null)
is "another agent starting later gets all of them, then the prompt" "$(cat "$CLAUDE_LOG")" "$p|\$grmlin:ticket 100 101 102 --go"
(cd "$app" && "$ticket" 100 102 101 2>/dev/null)
is "the same numbers, the others in any order, resume it" "$(cat "$CLAUDE_LOG")" "$p|--continue"
out=$(cd "$app" && "$ticket" 100 103 --print 2>&1)
has "a running ticket takes no other issues" "$out" "ticket/100-lead-issue is the ticket of #100 #101 #102 and takes no other issues"
out=$(cd "$app" && "$ticket" 51 52 --print 2>&1)
has "nor does a running ticket of one issue" "$out" "ticket/51-local-only is the ticket of #51 and takes no other issues"
out=$(cd "$app" && "$ticket" 101 --print 2>&1)
has "a number in another's ticket says where it is" "$out" "#101 is part of ticket/100-lead-issue — resume it: ticket 100"
out=$(cd "$app" && "$ticket" 102 --spike --print 2>&1)
has "also as a spike" "$out" "#102 is part of ticket/100-lead-issue"
is "and no branch was made for them" "$(git -C "$app" branch --list 'ticket/10[12]-*' 'spike/10[12]-*')" ""
out=$(cd "$app" && "$ticket" rm 101 2>&1)
has "rm of a number in another's ticket says which to remove" "$out" "#101 is part of ticket/100-lead-issue — remove it: ticket rm 100"

out=$(cd "$app" && FAKE_ISSUE_110="OPEN New" FAKE_ISSUE_111="CLOSED Done" "$ticket" 110 111 --print 2>&1)
has "a closed issue among several is refused" "$out" "issue #111 is CLOSED"
out=$(cd "$app" && FAKE_ISSUE_110="OPEN New" FAKE_ISSUE_112="" "$ticket" 110 112 --print 2>&1)
has "an unreadable issue among several is refused" "$out" "cannot read issue #112"
out=$(cd "$app" && FAKE_ISSUE="OPEN x" "$ticket" 110 51 --print 2>&1)
has "a number with a branch of its own cannot join" "$out" "#51 has ticket/51-local-only here — it cannot join the ticket of #110"
out=$(cd "$app" && FAKE_ISSUE="OPEN x" "$ticket" 110 60 --print 2>&1)
has "nor one with a spike branch" "$out" "#60 has spike/60-measure-it here"
out=$(cd "$app" && FAKE_ISSUE="OPEN x" "$ticket" 110 101 --print 2>&1)
has "nor one in another's ticket" "$out" "#101 is part of ticket/100-lead-issue — it cannot join the ticket of #110"
out=$(cd "$app" && FAKE_ISSUE="OPEN x" "$ticket" 110 111 --spike --print 2>&1)
has "a spike takes one issue" "$out" "--spike takes one issue number"
is "none of these made a branch" "$(git -C "$app" branch --list '*/110-*')" ""

(cd "$app" && "$ticket" rm 100 --force 2>/dev/null)
is "rm takes the kept issues with the branch" "$(git -C "$app" config --get branch.ticket/100-lead-issue.grmlinIssues || echo none)" "none"
p=$(cd "$app" && "$ticket" 101 --print 2>/dev/null)
is "and the numbers are free again" "$(git -C "$p" branch --show-current)" "ticket/101-second"
(cd "$app" && "$ticket" rm 101 --force 2>/dev/null)
unset FAKE_ISSUE_100 FAKE_ISSUE_101 FAKE_ISSUE_102

# --- asking on the terminal -------------------------------------------------------------------
out=$(cd "$app" && printf '80\n\n' | "$ticket" --ask 2>&1)
has "--ask names the repo" "$out" "app: ticket number(s): "
is "--ask: number typed, agent left empty starts the default agent" "$(cat "$CLAUDE_LOG")" "$wt/ticket-80-start-claude|--continue"
out=$(cd "$app" && printf '#80\nsh -c pwd\n' | "$ticket" --ask 2>/dev/null)
is "--ask: a typed agent runs with its arguments" "$out" "$wt/ticket-80-start-claude"
out=$(cd "$app" && printf 'pwd\n' | "$ticket" --ask 80 2>&1)
has "--ask with a number only asks for the agent" "$out" "agent [claude]: "
(cd "$app" && printf '120 #121, 122\n\n' | FAKE_ISSUE="OPEN Asked together" "$ticket" --ask >/dev/null 2>&1)
is "--ask takes several numbers" "$(cat "$CLAUDE_LOG")" "$wt/ticket-120-asked-together|/grmlin:ticket 120 121 122"
out=$(cd "$app" && printf '\n' | "$ticket" --ask --spike 2>&1)
has "--ask for a spike asks for one number" "$out" "app: spike number: "
: >"$CLAUDE_LOG"
(cd "$app" && printf '\n' | "$ticket" --ask >/dev/null 2>&1)
is "--ask: nothing typed does nothing and is no error" "$? $(cat "$CLAUDE_LOG")" "0 "

# --- ls --------------------------------------------------------------------------------------
echo scratch >"$wt/ticket-80-start-claude/scratch"
out=$(cd "$app" && FAKE_PR_LS="#12 OPEN" "$ticket" ls)
has "ls shows a ticket with its PR" "$out" "ticket/80-start-claude"
has "ls shows the PR state" "$out" "#12 OPEN"
has "ls marks a dirty worktree" "$(printf '%s\n' "$out" | grep ticket/80-)" "dirty"
has "ls marks a clean worktree" "$(printf '%s\n' "$out" | grep spike/81-)" "clean"
tabs=$(cd "$app" && FAKE_PR_LS="#12 OPEN" "$ticket" ls --tsv | grep '^ticket/80-')
is "ls --tsv separates the fields with tabs" "$tabs" "$(printf 'ticket/80-start-claude\tdirty\t#12 OPEN\t%s' "$wt/ticket-80-start-claude")"
case $out in *local-work*) fail "ls leaves out other branches" "$out" ;; *) ok "ls leaves out other branches" ;; esac

# --- rm --------------------------------------------------------------------------------------
out=$(cd "$app" && FAKE_PR_STATE=MERGED "$ticket" rm 81 2>&1)
has "rm without --spike does not take the spike" "$out" "no ticket branch for #81 here, but spike/81-spike-it: ticket rm 81 --spike"
out=$(cd "$app" && FAKE_PR_STATE=OPEN "$ticket" rm 81 --spike 2>&1)
has "rm refuses an unmerged PR" "$out" "is OPEN, not merged — nothing removed (--force removes anyway)"
out=$(cd "$app" && FAKE_PR_STATE=NONE "$ticket" rm 81 --spike 2>&1)
has "rm refuses a branch without a PR and says so" "$out" "spike/81-spike-it has no pull request yet — nothing removed"
(cd "$app" && FAKE_PR_STATE=NONE "$ticket" rm 81 --spike >/dev/null 2>&1)
is "a refusal that --force would overrule exits with 2" "$?" "2"
(cd "$app" && FAKE_PR_STATE=MERGED "$ticket" rm 81 >/dev/null 2>&1)
is "any other refusal exits with 1" "$?" "1"
out=$(cd "$app" && FAKE_PR_STATE=MERGED "$ticket" rm 80 2>&1)
has "rm refuses a dirty worktree" "$out" "uncommitted changes"
out=$(cd "$wt/spike-81-spike-it" && FAKE_PR_STATE=MERGED "$ticket" rm 81 --spike 2>&1)
has "rm refuses from inside the worktree" "$out" "leave it first"
is "nothing was removed so far" "$(git -C "$app" worktree list | grep -c -e ticket-80 -e spike-81)" "2"

(cd "$app" && FAKE_PR_STATE=MERGED "$ticket" rm 81 --spike 2>/dev/null)
is "rm removes a merged, clean worktree" "$([ -e "$wt/spike-81-spike-it" ] && echo there || echo gone)" "gone"
is "rm removes its branch" "$(git -C "$app" branch --list 'spike/81-*')" ""
(cd "$app" && "$ticket" rm 80 --force 2>/dev/null)
is "rm --force removes a dirty, unmerged worktree" "$([ -e "$wt/ticket-80-start-claude" ] && echo there || echo gone)" "gone"
(cd "$app" && FAKE_PR_STATE=MERGED "$ticket" rm 50 2>/dev/null)
is "rm leaves the remote branch alone" "$(git -C "$app" ls-remote --heads origin 'ticket/50-*' | wc -l | tr -d ' ')" "1"
out=$(cd "$app" && printf '\n' | FAKE_PR_LS="no PR" "$ticket" rm --ask 2>&1)
has "rm --ask shows the worktrees before asking" "$out" "ticket/82-codex-first"
is "rm --ask: nothing typed removes nothing" "$([ -e "$wt/ticket-82-codex-first" ] && echo there || echo gone)" "there"
(cd "$app" && printf '82\n' | FAKE_PR_STATE=MERGED "$ticket" rm --ask >/dev/null 2>&1)
is "rm --ask removes the typed number" "$([ -e "$wt/ticket-82-codex-first" ] && echo there || echo gone)" "gone"
out=$(cd "$app" && "$ticket" rm 999 2>&1)
has "rm of an unknown ticket says so" "$out" "no ticket branch for #999 here"

# --- a ticket branch checked out in the main checkout ---------------------------------------
git clone -q "$tmp/origin.git" "$tmp/solo"
out=$(cd "$tmp/solo" && "$ticket" ls 2>&1)
has "ls says when there is nothing" "$out" "no ticket worktrees in solo"
git -C "$tmp/solo" switch -q -c ticket/90-in-main
out=$(cd "$tmp/solo" && FAKE_PR_LS="no PR" "$ticket" ls)
has "ls marks the main checkout" "$out" "$tmp/solo (main checkout)"
is "start works in the main checkout that holds the branch" "$(cd "$tmp/solo" && "$ticket" 90 --print 2>/dev/null)" "$tmp/solo"
out=$(cd "$tmp" && cd solo && "$ticket" rm 90 --force 2>&1)
has "rm refuses the main checkout" "$out" "is checked out in the main checkout"
is "and the branch is still there" "$(git -C "$tmp/solo" branch --show-current)" "ticket/90-in-main"

echo
if [ "$fails" -eq 0 ]; then echo "all passed"; else echo "$fails failed"; fi
[ "$fails" -eq 0 ]
