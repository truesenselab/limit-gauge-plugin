# Shared by the Limit Gauge scripts. Everything the plugin keeps is in $DIR, readable by the user only.
umask 077
DIR="${LIMIT_GAUGE_DIR:-$HOME/.limit-gauge}"
SERVER="${LIMIT_GAUGE_SERVER:-https://truesenselab.com}"

# The pairing secret, only in the exact form our server makes. It goes into a curl config, so
# anything else could add lines there (security review R2).
secret() {
  s=$(head -c 200 "$DIR/secret" 2>/dev/null)
  case "$s" in *[!A-Za-z0-9_-]*) s= ;; esac
  [ ${#s} = 43 ] && printf %s "$s"
}

# Earlier pairings that still get the numbers, newest first, one secret per line: the watch face
# and the app on older watches pair separately, and there may be a second watch. "secret" stays
# the newest one alone, as older versions of the plugin expect.
MAX_OTHERS=3
others() {
  head -c 400 "$DIR/others" 2>/dev/null | grep -xE '[A-Za-z0-9_-]{43}' | head -n "$MAX_OTHERS"
}
# set_others: from standard input.
set_others() {
  cat >"$DIR/others.$$"
  if [ -s "$DIR/others.$$" ]; then mv "$DIR/others.$$" "$DIR/others"; else rm -f "$DIR/others.$$" "$DIR/others"; fi
}

# Every change to "secret" and "others" happens between these two, on files read inside the lock:
# a send waits for the network for seconds, and a pairing made meanwhile must not be lost. Nothing
# slow runs inside, so a lock older than a minute was left by a killed run.
lock_keys() {
  n=0
  until mkdir "$DIR/keys.lock" 2>/dev/null; do
    [ -n "$(find "$DIR/keys.lock" -maxdepth 0 -mmin +1 2>/dev/null)" ] && { rmdir "$DIR/keys.lock" 2>/dev/null; continue; }
    n=$((n + 1)); [ "$n" -gt 50 ] && return 1
    sleep 0.1
  done
}
unlock_keys() { rmdir "$DIR/keys.lock" 2>/dev/null; }

# without SECRET: every line of standard input but this one. A shell loop, not grep, so the secret
# never shows in the process list (security review R17).
without() {
  while read -r k; do [ "$k" = "$1" ] || printf '%s\n' "$k"; done
}

# drop_key SECRET: an ended pairing. If it was the newest, the next one takes its place; the last
# one stays in the file, so that unpair.sh and send.sh know of it, with the mark "ended" beside it:
# from then on the hooks ask and send nothing (security review R26). A new pairing removes the mark.
drop_key() {
  lock_keys || return 1
  rest=$(others | without "$1")
  if [ "$(secret)" = "$1" ] && [ -z "$rest" ]; then
    : >"$DIR/ended"
  elif [ "$(secret)" = "$1" ]; then
    printf '%s\n' "$rest" | head -n 1 >"$DIR/secret.$$" && mv "$DIR/secret.$$" "$DIR/secret"
    rest=$(printf '%s\n' "$rest" | tail -n +2)
  fi
  printf '%s\n' "$rest" | grep . | set_others
  unlock_keys
}

# post ROUTE BODY [SECRET]: prints the HTTP status, 000 without a connection. The secret goes in
# on standard input, so it never shows in the process list.
post() {
  printf 'header = "Authorization: Bearer %s"\n' "${3:-$(secret)}" |
    curl -sS -K - -o /dev/null -w '%{http_code}' --max-time 15 \
      -H 'Content-Type: application/json' --data "$2" "$SERVER/v1/limit-gauge/$1" 2>/dev/null
}

# trouble KEY MESSAGE: something the user has to do. Once paired, the next hook shows it in
# Claude Code, once per problem. "solved" clears it.
trouble() {
  [ -s "$DIR/secret" ] || return 0
  [ "$(cat "$DIR/problem" 2>/dev/null)" = "$1" ] && return 0
  echo "$1" >"$DIR/problem"
  printf '{"systemMessage":"Limit Gauge: %s"}\n' "$2" >"$DIR/notice"
}
solved() { rm -f "$DIR/problem" "$DIR/notice" "$DIR/ended"; }
