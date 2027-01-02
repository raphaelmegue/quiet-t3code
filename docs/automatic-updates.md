# Automatic updates

Each time T3 Code gets a new version, its interface must be rebuilt. An agent can do it for you, in T3 Code.

## How it works

```text
T3 Code starts ─▶ watch.sh ─▶ webhook 1 ─▶ ROUTINE.md: rebuild, test, install
                 (new version?)                │
                                               └─ Quiet no longer fits, in your own copy
                                                  ─▶ webhook 2 ─▶ ADAPT.md: adapt, test, install
```

- **A routine** is a scheduled task in T3 Code: a prompt that an agent runs. Here, each prompt only says which file to follow.
- **A webhook** is a private URL that starts a routine. T3 Code creates one for each routine that has the "On webhook" schedule.
- **`watch.sh`** compares the versions each time T3 Code starts, and once a day at 12:30. It only calls the webhook when your interface is behind, at most once a day for a given version. The rest of the time, no agent runs and nothing is spent.

`watch.sh` calls T3 Code directly on your Mac (`127.0.0.1`), so you need neither T3 Connect nor a public address.

## Choose your setup

| | Follow this repo | Keep your own copy |
| --- | --- | --- |
| For you if | you use Quiet as it is | you change Quiet, or don't want to wait for this repo |
| Routines | the first one | both |
| New version of T3 Code | pulls this repo, then rebuilds | rebuilds, then commits, tags and pushes to your copy |
| Quiet no longer fits | the official interface is back until this repo is updated; it tries again every day | the second routine adapts Quiet, and asks you before changing a feature or the look |

> Following this repo automatically means running what it publishes without reading it first, with everything T3 Code can do on your Mac. To review each change, [update by hand](../README.md#update) instead.

For your own copy, fork the repo on GitHub, then install Quiet from your fork. Already installed from here? Run `git remote set-url origin https://github.com/<you>/quiet-t3code.git` in the folder. `git push` must work from that folder without asking for a password. Later changes made here don't reach your copy by themselves. GitHub turns off Actions in a fork: enable them in its **Actions** tab, so each new tag gets its release notes.

## Set it up

Install Quiet first, and stay on the `main` branch. T3 Code must be in its usual place, `/Applications/T3 Code (Beta).app`: the routines look for it there. Then open a new conversation in T3 Code: the reports will arrive there. Give it full access, otherwise each run waits for your approval. Replace `~/quiet-t3code` if your folder is elsewhere, and paste one of these two messages.

**To follow this repo:**

```text
Set up the automatic updates of Quiet. Stop if a step fails.

1. Create a scheduled task bound to this conversation, with a fresh session for each run and a webhook schedule, without signature.
   Title: Quiet: new T3 Code version
   Prompt: T3 Code has a new version. In ~/quiet-t3code, follow ROUTINE.md step by step, within its limits. Reply briefly, in English.
2. In ~/quiet-t3code, pass its webhook URL to ./watch.sh on through standard input. Never write the URL in the conversation. If you don't have it, ask me to copy it to the clipboard, not to paste it here, then run: pbpaste | ./watch.sh on
3. As your very last command, run ./watch.sh test. The routine must start here after your reply and say that Quiet is up to date.
```

**To keep your own copy:**

```text
Set up the automatic updates of Quiet. Stop if a step fails.

1. Create two scheduled tasks bound to this conversation, each with a fresh session for each run and a webhook schedule, without signature.
   First title: Quiet: new T3 Code version
   First prompt: T3 Code has a new version. In ~/quiet-t3code, follow ROUTINE.md step by step, within its limits. You may push to the main branch of my copy, with its version tag, never by force. Reply briefly, in English.
   Second title: Quiet: adapt
   Second prompt: Quiet no longer fits the new version of T3 Code. In ~/quiet-t3code, follow ADAPT.md step by step, within its limits. You may change Quiet and push to the main branch of my copy, with its version tag, never by force. Ask me before removing something or changing the look. Reply briefly, in English.
2. In ~/quiet-t3code, pass the first webhook URL to ./watch.sh on and the second to ./watch.sh link, both through standard input. Never write a URL in the conversation. If you don't have them, ask me to copy them to the clipboard one at a time, not to paste them here, and run: pbpaste | ./watch.sh on, then pbpaste | ./watch.sh link
3. As your very last commands, run ./watch.sh test, then ./watch.sh adapt. Both routines must start here after your reply and say that there is nothing to do.
```

Without T3 Connect, the agent doesn't see the URLs and asks you to copy them. To find one, open the task in **Settings → Scheduled tasks**.

**By hand**, if the agent can't create the tasks: in **Settings → Scheduled tasks**, create them with the same titles and prompts. Choose **On webhook**, then **One thread, fresh session each run** and the conversation that will receive the reports. Leave **Require signature** off: `watch.sh` doesn't sign its calls. Save, then open the task again to copy its URL.

1. Copy the first task's URL, then run `pbpaste | ./watch.sh on`.
2. In your own copy only, copy the second task's URL, then run `pbpaste | ./watch.sh link`.
3. Run `./watch.sh test`.

`watch.sh link` is what makes the folder your own copy: without it, the first routine never commits or pushes.

Before each push, the routines run `./check-private.sh`. It looks for your home folder, name, email and webhook URLs. Add your own words, such as client or project names, to a `private.txt` file, one per line: Git ignores it.

## Keep the webhook URLs secret

Anyone who has one and can reach T3 Code can start the agent on your Mac. They can't change its prompt.

- `watch.sh` keeps what it needs in `.webhook` and `.webhook-adapt`. Only you can read these files, and Git ignores them.
- Don't paste a URL in an issue, a commit or a screenshot.
- If one leaks, open the task in **Settings → Scheduled tasks**, click **Rotate**, then pass the new URL to `./watch.sh on` or `./watch.sh link`.

## If something goes wrong

| What you see | What to do |
| --- | --- |
| "Doesn't support this version" every day, and your T3 Code is older than the one in `quiet/version` | Update T3 Code |
| Nothing started after an update | Read `watch.log`, then run `./watch.sh test` |
| "T3 Code refused the signal (HTTP 404)" | The routine was deleted or its URL changed: pass the new URL to `watch.sh` |
| The same with HTTP 401 | Turn off **Require signature** in the task |
| The same with HTTP 409 | The task is paused: turn it back on |
| "T3 Code did not answer" | Open T3 Code; the next check tries again |
| The signal is accepted, but no report arrives | Open **Deliveries** in the task's menu, and check that the conversation isn't waiting for an approval |
| You moved the folder | Run `./watch.sh on` again with the URL, choose the new `dist` folder in T3 Code, and change the folder in each task's prompt |

To check that the watch is on: `launchctl print gui/$(id -u)/quiet-t3code.watch`.

## Turn it off

Run `./watch.sh off`, then delete the tasks in **Settings → Scheduled tasks**.
