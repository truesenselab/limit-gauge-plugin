#!/bin/sh
# Sends the latest numbers for the paired watches: percentages, reset times, limit and model names,
# which one is marked, and how old the reading is. Does nothing until /limit-gauge:pair has been
# run. Prints one line for the log.
. "$(dirname "$0")/common.sh"
[ -s "$DIR/secret" ] && [ -s "$DIR/usage.json" ] || exit 0
[ -n "$(secret)" ] || { echo "send error: the saved pairing is damaged, pair again"; trouble pairing "the saved pairing is damaged. In the Limit Gauge app on your watch, go to the last page, press Start and choose the second entry (Pair again)."; exit 1; }

body=$(jq -c --argjson now "$(date +%s)" \
  '{age: ($now - .at), limits: [.limits[] | {kind, percent, resets_at, model, is_active}]}' \
  "$DIR/usage.json" 2>/dev/null) || { echo "send error: usage.json not readable"; exit 1; }
# To every pairing. One that has ended (401) is dropped without a word as long as another lives.
sent=; failed=
main=$(secret)
for s in $main $(others); do
  c=$(post usage "$body" "$s")
  case "$c" in
    204) sent=1 ;;
    401) drop_key "$s" ;;
    *) failed=${failed:-$c} ;;
  esac
done
code=401; [ -n "$sent" ] && code=204; [ -n "$failed" ] && code=$failed
case "$code" in
  204) solved; echo "sent" ;;
  401) echo "send error: no longer paired"
       trouble pairing "your watch is no longer paired with this computer. To pair it again, open Limit Gauge on the watch and type the command it shows."; exit 1 ;;
  000) echo "send error: no connection"; exit 1 ;;
  *) echo "send error: server answered $code"; exit 1 ;;
esac
