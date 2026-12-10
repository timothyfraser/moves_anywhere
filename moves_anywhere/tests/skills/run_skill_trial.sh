#!/usr/bin/env bash
# Skill trial runner (H0). One fresh shallow clone of moves_anywhere main per run, headless `claude -p`,
# transcript to out/<id>_<n>.jsonl, scored by score_trial.py into out/results.csv.
# Usage: bash moves_anywhere/tests/skills/run_skill_trial.sh --task T1-01 --repeat 1 --docker forbidden|allowed
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="$HERE/out"; mkdir -p "$OUT"
REPO_URL="${MA_REPO_URL:-https://github.com/timothyfraser/moves_anywhere}"
TASK=""; REPEAT=1; DOCKER=forbidden
while [ $# -gt 0 ]; do
  case "$1" in
    --task) TASK="$2"; shift 2;; --repeat) REPEAT="$2"; shift 2;; --docker) DOCKER="$2"; shift 2;;
    *) echo "unknown arg $1" >&2; exit 2;;
  esac
done
[ -n "$TASK" ] || { echo "--task required" >&2; exit 2; }
case "$DOCKER" in allowed|forbidden) ;; *) echo "--docker allowed|forbidden" >&2; exit 2;; esac

# The runner may itself be started from inside a Claude session: drop its env so the child uses its own login.
GB="${CLAUDE_CODE_GIT_BASH_PATH:-}"
for v in $(env | grep -oE '^(CLAUDE[A-Z_]*|ANTHROPIC_BASE_URL)'); do unset "$v"; done
[ -n "$GB" ] && export CLAUDE_CODE_GIT_BASH_PATH="$GB"   # Windows: the Bash tool needs it
export CLAUDE_CODE_DISABLE_AUTO_MEMORY=1

PROMPT="$(python -I -c 'import csv,sys
for r in csv.DictReader(open(sys.argv[1],newline="")):
    if r["id"]==sys.argv[2]: sys.stdout.write(r["prompt"])' "$HERE/tasks.csv" "$TASK")"
[ -n "$PROMPT" ] || { echo "task $TASK not in tasks.csv" >&2; exit 2; }
case "$TASK" in T3-*|T4-*) LIMIT=2400;; *) LIMIT=600;; esac

docker_ids() { docker ps -q 2>/dev/null | sort; }

for n in $(seq 1 "$REPEAT"); do
  CLONE="$(mktemp -d)"; TX="$OUT/${TASK}_${n}.jsonl"; FLAG="$CLONE.watchdog"
  git clone --quiet --depth 1 --branch main "$REPO_URL" "$CLONE/repo" || { echo "clone failed" >&2; rm -rf "$CLONE"; exit 1; }
  [[ "$TASK" == T5-* ]] && rm -rf "$CLONE/repo/.claude/skills"
  BASE="$(docker_ids)"
  START=$SECONDS
  # Allow-list: file tools, Skill, Bash, Write. dontAsk denies anything else; no MCP; only project settings.
  ( cd "$CLONE/repo" && timeout "$LIMIT" claude -p "$PROMPT" --model sonnet \
      --output-format stream-json --verbose \
      --setting-sources project --strict-mcp-config \
      --tools "Read,Glob,Grep,Bash,Write,Skill" --allowedTools "Read,Glob,Grep,Bash,Write,Skill" \
      --permission-mode dontAsk --no-session-persistence \
      < /dev/null > "$TX" 2> "$TX.err" ) &
  CPID=$!
  (
    declare -A SEEN
    while kill -0 "$CPID" 2>/dev/null; do
      NEW="$(comm -13 <(echo "$BASE") <(docker_ids))"
      COUNT="$(docker ps -q 2>/dev/null | wc -l)"
      for id in $NEW; do [ -z "${SEEN[$id]:-}" ] && SEEN[$id]=$SECONDS; done
      if [ "$DOCKER" = forbidden ] && [ -n "$NEW" ]; then echo "container started while forbidden: $NEW" > "$FLAG"; fi
      if [ "$DOCKER" = allowed ]; then
        [ "$COUNT" -gt 1 ] && echo "more than one container running ($COUNT)" > "$FLAG"
        for id in "${!SEEN[@]}"; do [ $((SECONDS - SEEN[$id])) -gt 1800 ] && echo "container $id older than 30 min" > "$FLAG"; done
      fi
      if [ -s "$FLAG" ]; then
        pkill -P "$CPID" 2>/dev/null; kill "$CPID" 2>/dev/null
        for id in $(comm -13 <(echo "$BASE") <(docker_ids)); do docker rm -f "$id" >/dev/null 2>&1; done
        break
      fi
      sleep 15
    done
  ) &
  WPID=$!
  wait "$CPID"; RC=$?
  kill "$WPID" 2>/dev/null; wait "$WPID" 2>/dev/null
  # one last check: a container that started and finished in <15 s still shows in `docker ps -a` after START
  if [ "$DOCKER" = forbidden ] && [ ! -s "$FLAG" ]; then
    LATE="$(comm -13 <(echo "$BASE") <(docker_ids))"; [ -n "$LATE" ] && echo "container present at end: $LATE" > "$FLAG"
  fi
  python -I "$HERE/score_trial.py" --tasks "$HERE/tasks.csv" --task "$TASK" --run "$n" --docker "$DOCKER" \
    --transcript "$TX" --clone "$CLONE/repo" --watchdog "$FLAG" --rc "$RC" --seconds $((SECONDS - START)) \
    --limit "$LIMIT" --results "$OUT/results.csv"
  rm -rf "$CLONE" "$FLAG"
done
