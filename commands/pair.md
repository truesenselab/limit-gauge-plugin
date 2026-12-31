---
description: Link this computer to Limit Gauge on your Garmin watch, the app or the watch face
argument-hint: <code on the watch>
disable-model-invocation: true
allowed-tools: Bash("${CLAUDE_PLUGIN_ROOT}"/scripts/pair.sh:*)
---

!`"${CLAUDE_PLUGIN_ROOT}"/scripts/pair.sh "$ARGUMENTS"`

Tell the user what the line above says, and nothing else, in the language they write to you in. If you can't tell, use the line as it is. Keep commands, codes, addresses and product names exactly as they are. Add no advice. Run no tools.
