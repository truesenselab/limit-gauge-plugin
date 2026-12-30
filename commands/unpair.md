---
description: Stop sending to your Garmin watch and delete the numbers on the server
argument-hint: [others]
disable-model-invocation: true
allowed-tools: Bash("${CLAUDE_PLUGIN_ROOT}"/scripts/unpair.sh:*)
---

!`"${CLAUDE_PLUGIN_ROOT}"/scripts/unpair.sh "$ARGUMENTS"`

Tell the user what the line above says, and nothing else, in the language they write to you in. If you can't tell, use the line as it is. Keep commands, codes, addresses and product names exactly as they are. Add no advice. Run no tools.
