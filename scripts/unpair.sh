#!/bin/sh
# /limit-gauge:unpair: deletes every pairing and its numbers on the server, then here.
# /limit-gauge:unpair others: only the earlier ones, the newest goes on.
. "$(dirname "$0")/common.sh"
case "$(printf %s "$1" | tr -d ' ')" in
  '') only= ;;
  others) only=1 ;;
  *) echo "Nothing changed. Type /limit-gauge:unpair to end every pairing, or /limit-gauge:unpair others to keep only the newest."; exit 0 ;;
esac
later="Not unpaired: truesenselab.com can't be reached right now. Try again later."
[ -s "$DIR/secret" ] || [ -n "$(others)" ] || { echo "This computer isn't paired with a watch."; exit 0; }
ended=0
for s in $(others); do
  case "$(post unpair '{}' "$s")" in
    204|401) drop_key "$s"; ended=$((ended + 1)) ;;
    *) echo "$later"; exit 0 ;;
  esac
done
if [ -n "$only" ]; then
  [ "$ended" = 0 ] && { echo "There is no earlier pairing. Nothing changed."; exit 0; }
  echo "Ended $ended earlier pairing(s) and deleted their numbers on the server. The newest pairing goes on."; exit 0
fi
[ -s "$DIR/secret" ] || { solved; echo "Unpaired. Nothing more is sent, and the numbers on the server are deleted."; exit 0; }
if [ -z "$(secret)" ]; then
  rm -f "$DIR/secret"; solved
  echo "Unpaired on this computer. The newest saved pairing was damaged, so its numbers on the server could not be deleted now; they go after 30 days without use."; exit 0
fi
case "$(post unpair '{}')" in
  204) rm -f "$DIR/secret"; solved; echo "Unpaired. Nothing more is sent, and the numbers on the server are deleted." ;;
  401) rm -f "$DIR/secret"; solved; echo "Unpaired. The server had no pairing with this computer any more." ;;
  *) echo "$later" ;;
esac
