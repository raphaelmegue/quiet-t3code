# Maintenance routine

`watch.sh` starts you when T3 Code has a new version. You rebuild Quiet, our T3 Code interface, for that version. The README explains the scripts. Run every command from this folder. This is upkeep, not development: fix nothing yourself. Keep your reply short, in the user's language.

1. **Is there anything to do?**

   ```bash
   [ "v$(defaults read '/Applications/T3 Code (Beta).app/Contents/Info' CFBundleShortVersionString)" = "$(cat built)" ] && echo "up to date"
   git status --short   # files changed by someone
   ```

   - "up to date" and no changed file: say so and stop.
   - Changed files: someone is working on them. List them, say whether Quiet is behind the app, and stop without building.

   Then see whose repo this is: if `.webhook-adapt` exists, this folder is the user's **own copy**, which you update; if its current branch isn't `main`, say so and stop. Otherwise it **follows** someone else's repo: never commit, tag or push.

2. **Get the latest Quiet, then build**: `git pull --ff-only`, as it may already support this version. If the pull fails, keep the local version, carry on, and mention it at the end. Then run `./install.sh`.

   - If it refuses because `src` was changed, someone is working on it: don't force it, say so and stop.
   - If a download or the network failed, try once more, then say so and stop: the next check starts you again.
   - If a test failed, run it again with `VITEST_MAX_WORKERS=2` in front: some tests time out when the Mac is busy.
   - If it still fails, or fails for any other reason, go to step 4.

3. **Update the repo, only in the user's own copy**: run `./save.sh`, so Quiet is now written for this version, and put the version in the README's "Tested with" line. Commit `quiet/` and `README.md` ("chore: support T3 Code vX.Y.Z") and tag that commit `vX.Y.Z`, with release notes as the tag's message: see "Release notes" in the README. Here one line is enough: Quiet now supports that version, and nothing else changes. If that tag exists, use the next free one: `vX.Y.Z-2`, `vX.Y.Z-3`… Never move a tag. The repo may be public: run `./check-private.sh` just before pushing, and read what you are about to publish (`git log -p origin/main..HEAD`), as the script only knows some words. No name, email, client, private project, account, machine, path, chat or thread id, token or webhook URL may be in the code, tests, comments or commit messages. If it refuses or you see one, don't push: keep the commit and the tag as they are and name the files, without repeating the private text. Push both at once, never by force: `git push --atomic origin main <tag>`. If `save.sh` changed nothing and the commit already has its tag, there is nothing to push. If the push fails, keep the commit and the tag as they are and say so. Delete `adapt.txt` if there is one. Then go to step 5.

4. **Hand over, only if the build failed.** T3 Code has already gone back to its official interface in the meantime.

   - If the folder follows someone else's repo: compare the app with `quiet/version`. If the app is newer, say that this repo doesn't support it yet and that the next daily check tries again. If it is older, say to update T3 Code. Go to step 5.
   - If `adapt.txt` already names this version, the hand-over is done: say that the adaptation is waiting for the user.
   - Otherwise write `adapt.txt`, in your own words: the T3 Code version, the error and the files involved. Then run `./watch.sh adapt` as your very last command: the routine that follows `ADAPT.md` starts once your reply is finished.
   - If that command fails, delete `adapt.txt` so the next check can try again, and offer to do the adaptation here.

5. **Sum up**: the T3 Code version, and whether Quiet is active, being adapted or waiting for an update, and the tag if you made one. If the build succeeded, mention that the T3 Code window reloads.

Install nothing else, change no T3 Code setting, open no issue or PR, and push nowhere else.
