#!/bin/sh
# /limit-gauge:pair CODE: links this computer to the watch that shows the code, reads the limits
# once and says whether the watch will get numbers.
SELF=$(cd "$(dirname "$0")" && pwd)
. "$SELF/common.sh"
code=$(printf %s "$1" | tr -d ' -')
case "$code" in
  ????????) case "$code" in *[!0-9A-Za-z]*) code= ;; esac ;;
  *) code= ;;
esac
[ -n "$code" ] || { echo "Type the code your watch shows, for example: /limit-gauge:pair 7K2P-9XQ4"; exit 0; }
command -v jq >/dev/null || { echo "Not paired: jq is missing. On a Mac, run: brew install jq. On Linux, use your package manager. Then try again."; exit 0; }
mkdir -p "$DIR" || { echo "Not paired: can't write to $DIR."; exit 0; }

answer=$(curl -sS --max-time 15 -w '\n%{http_code}' -H 'Content-Type: application/json' \
  --data "{\"code\":\"$code\"}" "$SERVER/v1/limit-gauge/pair" 2>/dev/null)
case "$(printf %s "$answer" | tail -n 1)" in
  200) ;;
  400|404) echo "Not paired: this code is wrong or has expired. Use the code the watch shows now."; exit 0 ;;
  429) echo "Not paired: too many tries. Wait a minute, then try again."; exit 0 ;;
  *) echo "Not paired: truesenselab.com can't be reached right now. Try again later."; exit 0 ;;
esac
new=$(printf %s "$answer" | sed '$d' | jq -r '.secret // empty' 2>/dev/null)
case "$new" in *[!A-Za-z0-9_-]*) new= ;; esac
[ ${#new} = 43 ] || { echo "Not paired: unexpected answer from truesenselab.com."; exit 0; }
# The pairings before this one stay, so the watch face and the app can both be paired. For the
# same app on the same watch the old one is over, and send.sh drops it at the next answer. The
# oldest goes when there are too many, on the server too.
lock_keys || { echo "Not paired: can't write to $DIR."; exit 0; }
all=$({ secret; echo; others; } | grep . | without "$new")
if printf '%s\n' "$new" >"$DIR/secret.$$" && mv "$DIR/secret.$$" "$DIR/secret"; then
  printf '%s\n' "$all" | grep . | head -n "$MAX_OTHERS" | set_others; unlock_keys
else
  unlock_keys; echo "Not paired: can't write to $DIR."; exit 0
fi
solved
printf '%s\n' "$all" | tail -n +$((MAX_OTHERS + 1)) | while read -r s; do
  [ -n "$s" ] && post unpair '{}' "$s" >/dev/null
done

again="Then start a new Claude Code session and send any message."
tell() {
case "$("$SELF/usage.sh" once)" in
  ok)
    case "$("$SELF/send.sh")" in
      sent) echo "Paired. In the Limit Gauge app your limits show within a minute; the watch face can take 5 minutes. Tip: add its glance to see them without opening the app." ;;
      *) echo "Paired, but sending the first numbers failed. The next ones will follow your next reply in Claude Code." ;;
    esac ;;
  claude) echo "Paired, but the claude command is missing. Install Claude Code for the terminal and run: claude auth login. $again" ;;
  format) echo "Paired, but Claude Code's usage report has changed. Update the plugin: claude plugin marketplace update truesenselab, then claude plugin update limit-gauge@truesenselab. $again" ;;
  *) echo "Paired, but Claude Code shows no plan limits yet. Limit Gauge needs a Claude plan with usage limits (Pro, Max, Ultra, Team or seat-based Enterprise); API billing and usage-based Enterprise have none. If you have one, run in a terminal: claude auth login. Then send any message in Claude Code." ;;
esac
}
said=$(tell)
# A sold or lost watch would go on getting the numbers, so say it.
n=$(others | grep -c .)
[ "$n" -gt 0 ] && said="$said This computer also keeps sending to $n earlier pairing(s), for example another watch or the app beside the watch face. To end those, for example after selling a watch: /limit-gauge:unpair others"
printf '%s\n' "$said"
