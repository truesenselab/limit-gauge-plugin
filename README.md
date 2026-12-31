# Limit Gauge: Claude Code usage limits on your Garmin watch

A free Claude Code plugin that brings your plan's usage limits to a Garmin watch, in the Limit Gauge app or on the watch face Limit Gauge Face: the 5-hour session, the weekly limits and when they reset. There is no cookie, token or API key to paste. It asks your own Claude Code.

**Free in the Connect IQ store:** [Limit Gauge](https://truesenselab.com/go/limit-gauge?from=plugin) (app) and [Limit Gauge Face](https://truesenselab.com/go/limit-gauge-face?from=plugin) (watch face).

![Limit Gauge on a Garmin watch: 82% of the Claude Code session used, with the time until the reset and the time it runs out](images/session.png)

[How it works and supported watches](https://truesenselab.com/limit-gauge) · [Support](https://truesenselab.com/support) · [Privacy](https://truesenselab.com/privacy)

## What you need
- A Garmin watch with the Limit Gauge app or Limit Gauge Face (about 100 models), and your phone nearby with Garmin Connect. Both are in 36 languages; this plugin and its messages are in English.
- A Claude plan with usage limits (Pro, Max, Ultra, Team or seat-based Enterprise) that you use with Claude Code. A verified Ultra account has only weekly limits, no 5-hour session. API billing and usage-based Enterprise have no such limits.
- A Mac or Linux computer (not Windows yet)
- Claude Code for the terminal, the `claude` command, even if you only use the desktop app, and one sign-in there: `claude auth login`
- `jq`. Type `jq --version` to see if you have it; newer Macs do. Otherwise on a Mac: `brew install jq`

## Rather let Claude Code do it?
Copy these instructions and paste them into Claude Code on your computer. It checks what is needed and installs the plugin. Then it tells you what is left for you: the app on your watch and the code.
```
Set up Limit Gauge on this computer for me. It is a free Claude Code plugin by TrueSenseLab that shows my Claude Code usage limits on my Garmin watch: https://truesenselab.com/limit-gauge

1. Check what it needs and tell me what is missing: macOS or Linux (not Windows), the claude command (claude --version), a sign-in there (claude auth status) and jq (jq --version). If jq is missing, ask me before you install it (on a Mac: brew install jq).
2. Install the plugin with this command:
claude plugin marketplace add truesenselab/limit-gauge-plugin && claude plugin install limit-gauge@truesenselab
3. Then stop and tell me my part, which only I can do:
- type /reload-plugins here, or start a new Claude Code session;
- open the Limit Gauge app on my watch, or choose Limit Gauge Face as my watch face, and keep it open: it shows a code, good for 10 minutes;
- type /limit-gauge:pair and that code here.

Don't run the plugin's scripts yourself, don't make up a code, and change nothing else on this computer.
```

## Install and pair
One line for the terminal:
```
claude plugin marketplace add truesenselab/limit-gauge-plugin && claude plugin install limit-gauge@truesenselab
```
1. Start a new Claude Code session, or type `/reload-plugins` in the open one.
2. Open Limit Gauge on the watch and keep it open. It shows a code, good for 10 minutes.
3. In Claude Code, type `/limit-gauge:pair` and the code, for example `/limit-gauge:pair 7K2P-9XQ4`. Claude says that it is paired, and the watch shows your session within a minute.
4. Add the glance: open your glances, then Edit › Add › Limit Gauge. Menu names differ a little by model.

![The watch face Limit Gauge Face: the time, 62% of the Claude Code session used and when it resets](images/face.jpg)

**Prefer it on the watch face? [Limit Gauge Face](https://truesenselab.com/limit-gauge#face) is free in the store too.** It shows the same limits beside the time and pairs in the same way, with the code it shows. On watches with Connect IQ 4.2 or newer it uses the pairing of the Limit Gauge app and needs no code.

One computer per watch: pairing a watch with a second computer replaces the first. One computer can feed up to four pairings, for example two watches, or the app and the watch face on an older watch. `/limit-gauge:unpair` ends all of them, `/limit-gauge:unpair others` all but the newest.

**Selling or giving away a watch?** End its pairing first, or the next owner could see your percentages: `/limit-gauge:unpair`, or `/limit-gauge:unpair others` if you have already paired the new watch.

## Three things to try
1. **Pair a watch:** `/limit-gauge:pair 7K2P-9XQ4`, with the code from your watch. Claude says that it is paired, and your limits show within a minute.
2. **Before a big job:** look at the glance. "82% · out 16:09" means that at this pace the session is used up at 16:09, before its reset.
3. **Sold a watch?** Pair the new one, then type `/limit-gauge:unpair others`. Only the new one gets numbers.

## What it reads and sends
After a reply, during long tasks, and when a usage limit stops Claude Code, it runs `claude -p "/usage"` in the background, normally at most every 5 minutes. That used no tokens and cost nothing when we measured it. A reply that comes sooner schedules one read for the end of the 5 minutes, so the last replies always count.

Until you pair a watch, and once the last pairing has ended, it does nothing at all: it doesn't ask Claude Code and sends us nothing. After pairing, it sends percentages, reset times, the names of limits and models, which limit is marked as the active one, and the age of the reading to truesenselab.com, together with a pairing key. The server keeps only the latest numbers and passes them to your watch, which identifies itself with its device ID; only a one-way code of that ID is stored. The plugin never reads your Claude login, your prompts or your code.

It keeps its files in `~/.limit-gauge`: the last numbers, a short log and the pairing key.

## No new numbers?
- The watch checks every 15 minutes, and at once when you open the app. Use on the web or your phone shows after your next Claude Code reply.
- If something is missing on the computer, the plugin says so in Claude Code, once per problem. The details are in `~/.limit-gauge/log.txt`.
- If Claude Code can't reach Anthropic, it may return numbers up to an hour old without saying so.

## Update
```
claude plugin marketplace update truesenselab
claude plugin update limit-gauge@truesenselab
```
Then start a new session. Or turn on automatic updates in Claude Code: `/plugin`, Marketplaces, truesenselab.

## Stop or remove
`/limit-gauge:unpair` stops sending and deletes your numbers on the server at once. Otherwise they are deleted after 30 days without new numbers or without the watch connecting.

```
claude plugin uninstall limit-gauge@truesenselab
```
Then you can delete the folder `~/.limit-gauge`.

Security problems: see [SECURITY.md](SECURITY.md).

MIT licence. Not affiliated with Anthropic or Garmin. Claude is a trademark of Anthropic.
