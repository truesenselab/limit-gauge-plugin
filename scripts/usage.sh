#!/bin/sh
# Asks the user's own Claude Code for /usage and keeps the numbers only. Never reads the Claude
# login, the hook's input (it holds conversation data) or the text report.
#   usage.sh        after a reply (Stop hook): starts "run" in the background, returns at once
#   usage.sh tool   after each tool call, for long tasks: the same, but only if a read is due
#   usage.sh limit  a usage limit stopped Claude Code (StopFailure hook): reads at once
#   usage.sh run    reads now, or at the end of the 5 minutes, then sends if paired
#   usage.sh once   for pair.sh: reads now without sending; prints ok, claude, jq,
#                   limits (no plan limits) or format (a report we can't read)
# The hook always exits 0: a problem here must not disturb the session.

[ -n "$LIMIT_GAUGE_INNER" ] && exit 0     # started by our own claude call: stop, no loop
exec </dev/null                           # ignore the hook input
SELF=$(cd "$(dirname "$0")" && pwd)
. "$SELF/common.sh"

# Read in a process group of its own (set -m): Claude Code ends its hooks when it exits, which
# right after the last reply would cut the read off.
# Only the Stop hook shows messages: Claude Code ignores what the StopFailure hook prints.
last=$(cat "$DIR/last" 2>/dev/null); case "$last" in ''|*[!0-9]*) last=0 ;; esac
EVERY="${LIMIT_GAUGE_EVERY:-300}"         # seconds between reads
# Without a pairing nobody gets the numbers, so the hooks don't ask for them (security review R21),
# nor when the server has ended the last one (R26).
paired() { [ ! -e "$DIR/ended" ] && { [ -s "$DIR/secret" ] || [ -s "$DIR/others" ]; }; }
case "${1:-}" in
  ''|tool|limit)
    # Before "paired": that the pairing has ended is the last thing to say.
    if [ $# = 0 ] && [ -e "$DIR/notice" ] && mv "$DIR/notice" "$DIR/notice.$$" 2>/dev/null; then cat "$DIR/notice.$$"; rm -f "$DIR/notice.$$"; fi
    paired || exit 0
    now=$(date +%s); mode=run
    [ "$1" = limit ] && mode=now
    # Runs after every tool call, so it must cost next to nothing.
    [ "$1" = tool ] && [ "$last" -le "$now" ] && [ $((now - last)) -lt "$EVERY" ] && exit 0
    set -m
    nohup "$0" $mode >/dev/null 2>&1 &
    exit 0 ;;
esac

OUT="$DIR/usage.json"; LOG="$DIR/log.txt"; LOCK="$DIR/lock"
mkdir -p "$DIR" || exit 0
now=$(date +%s)
log() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') ${CLAUDE_CODE_ENTRYPOINT:-unknown} $1" >>"$LOG"
  if [ "$(wc -l <"$LOG")" -gt 400 ]; then tail -n 200 "$LOG" >"$LOG.$$" && mv "$LOG.$$" "$LOG"; fi
}
# A single miss can be a bad connection: tell the user from the third in a row, whatever was wrong.
missed() {
  miss=$(cat "$DIR/misses" 2>/dev/null); case "$miss" in ''|*[!0-9]*) miss=0 ;; esac
  miss=$((miss + 1)); echo $miss >"$DIR/misses"
  [ $miss -ge 3 ]
}
done_with() { [ "$1" = once ] && echo "$2"; exit 0; }

[ "$last" -gt "$now" ] && last=0          # clock was set back
wait=$((EVERY - (now - last)))
if [ "$1" = run ] && [ "$wait" -gt 0 ]; then
  # Too soon: plan one read for the end of the interval, so the last replies are never missed.
  # Later replies share it. A plan older than the interval + 2 minutes was left by a killed run.
  PLAN="$DIR/planned"
  [ -n "$(find "$PLAN" -maxdepth 0 -mmin +$((EVERY / 60 + 2)) 2>/dev/null)" ] && rmdir "$PLAN" 2>/dev/null
  mkdir "$PLAN" 2>/dev/null || { log "skip: a read is already planned"; exit 0; }
  trap 'rmdir "$PLAN" 2>/dev/null' EXIT
  trap 'exit 0' INT TERM
  log "planned: read in $wait s"
  sleep "$wait"
  rmdir "$PLAN" 2>/dev/null
  trap - EXIT
  paired || { log "skip: unpaired meanwhile"; exit 0; }
  now=$(date +%s)
fi

# One read at a time. The lock names its owner, who alone removes it. A read ends itself after a
# minute, so a lock older than 2 minutes was left by a killed run.
tries=0
until mkdir "$LOCK" 2>/dev/null; do
  if [ -n "$(find "$LOCK" -maxdepth 0 -mmin +2 2>/dev/null)" ]; then rm -f "$LOCK/pid"; rmdir "$LOCK" 2>/dev/null; continue; fi
  [ "$1" != run ] && [ $tries -lt 20 ] || { log "skip: another read is running"; done_with "$1" limits; }
  tries=$((tries + 1)); sleep 1
done
echo $$ >"$LOCK/pid"
trap '[ "$(cat "$LOCK/pid" 2>/dev/null)" = $$ ] && { rm -f "$LOCK/pid"; rmdir "$LOCK"; }; rm -f "$OUT.$$"' EXIT
trap 'exit 0' INT TERM
echo "$now" >"$DIR/last"

CLAUDE=$(command -v claude) || CLAUDE="$HOME/.local/bin/claude"
[ -x "$CLAUDE" ] || { log "error: claude not found"; trouble claude "the claude command is missing, so your watch gets no new numbers. Install Claude Code for the terminal."; done_with "$1" claude; }
command -v jq >/dev/null || { log "error: jq not found"; trouble jq "jq is missing, so your watch gets no new numbers. On a Mac: brew install jq. On Linux, use your package manager."; done_with "$1" jq; }

# An API key would hide the plan, so the inner call goes without one. Run in $DIR, not in the
# project; no settings sources means no user hooks or plugins, and the strict MCP flag no
# connectors. perl (macOS has no timeout command) runs it in a process group of its own and ends
# the whole group: after a minute, or when the call is done but left something running that would
# keep the output open.
limit() {
  command -v perl >/dev/null || { "$@"; return; }
  perl -e '$s = shift; $p = fork; if (!$p) { setpgrp(0, 0); exec @ARGV; exit 127 }
    $SIG{ALRM} = sub { kill "TERM", -$p; sleep 1; kill "KILL", -$p };
    alarm $s; waitpid $p, 0; alarm 0; kill "TERM", -$p' "${LIMIT_GAUGE_TIMEOUT:-60}" "$@"
}
cd "$DIR" || exit 0
unset ANTHROPIC_API_KEY ANTHROPIC_AUTH_TOKEN
export LIMIT_GAUGE_INNER=1
# One line: the numbers, or "limits" (a report without plan limits: not signed in, or a plan that
# has none), or "format" (a report that looks different from what we know), or nothing (no answer).
limit "$CLAUDE" -p "/usage" --output-format stream-json --verbose --no-session-persistence \
  --setting-sources "" --strict-mcp-config 2>/dev/null |
jq -cn --argjson now "$now" '[inputs | objects] as $all
  | ([$all[] | .usage_report | objects] | last) as $r
  | if $r == null then (if any($all[]; .type == "result" and .is_error != true) then "format" else empty end)
    elif $r.rate_limits == null or $r.rate_limits.limits == [] then "limits"
    else (try ($r.rate_limits.limits
        | map({kind: (.kind | strings), percent: (.percent | numbers), resets_at, model: .scope.model.display_name, is_active})
        | if length > 0 then {at: $now, limits: .} else "format" end) catch "format")
    end' >"$OUT.$$" 2>/dev/null
unset LIMIT_GAUGE_INNER

case "$(head -c 10 "$OUT.$$" 2>/dev/null)" in
  '{'*) ;;
  '"format"'*)
    log "error: the usage report has changed"
    missed && trouble format "Claude Code's usage report has changed, so your watch gets no new numbers. Update the plugin: claude plugin marketplace update truesenselab, then claude plugin update limit-gauge@truesenselab"
    done_with "$1" format ;;
  *)
    log "error: no plan limits (signed in? run: claude auth login)"
    missed && trouble limits "Claude Code shows no plan limits, so your watch gets no new numbers. If your Claude plan has usage limits, run in a terminal: claude auth login"
    done_with "$1" limits ;;
esac
rm -f "$DIR/misses"
mv "$OUT.$$" "$OUT"; log "ok ($(( $(date +%s) - now )) s)"
[ "$1" = once ] && done_with once ok
sent=$("$SELF/send.sh"); [ -n "$sent" ] && log "$sent"     # only once paired
exit 0
