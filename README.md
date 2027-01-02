# Quiet for T3 Code

A calmer interface for [T3 Code](https://github.com/pingdotgg/t3code), without a fork: the official app stays installed and keeps updating as usual. This repo only builds its interface, at the same version, with:

- **a redesign**: sidebar with sub-chats and routines, panels, composer, model menu, context, motion, phone layout;
- **a theme**, for colors and corner radii.

![The Quiet interface](docs/quiet.png)

Tested with: **T3 Code v0.1.18**

> Unofficial: not made, endorsed or supported by T3 Tools. If something breaks, go back to the official interface first, and report problems with Quiet here, not to T3 Code.

## Install

You need a Mac, T3 Code (Beta) opened at least once, `git`, `jq` and 5 GB of free space.

> The interface can do anything T3 Code can do on your machine. Review `quiet/quiet.patch` before you install.

1. Clone the repo and run the installer. Node and the test browser are downloaded into this folder. Outside it, only the theme file is added, and npm and pnpm use their usual caches.

   ```bash
   git clone https://github.com/raphaelmegue/quiet-t3code.git ~/quiet-t3code
   cd ~/quiet-t3code
   ./install.sh
   ```

   Not on the version above? Before `./install.sh`, run `git checkout vX.Y.Z` with your T3 Code version. `git tag` lists the supported ones: if yours has several, such as `v0.1.18` and `v0.1.18-2`, take the highest. If yours is older than all of them, update T3 Code.

2. In T3 Code, open **View → Use Custom Frontend…** and choose the new `dist` folder in `~/quiet-t3code`.
3. In **Settings → Appearance**, choose the **Quiet** theme.

Tests must pass before the interface is replaced. If something fails, nothing changes, unless the app was updated in the meantime: the old interface is then set aside and T3 Code goes back to the official one. The Quiet theme stays selected: pick another one in **Settings → Appearance** if the official interface looks wrong.

## Update

When T3 Code moves to a new version, rebuild the interface:

```bash
git checkout main   # only matters if you had picked a tag
git pull
./install.sh
```

If it says "Quiet does not apply", this repo isn't ready for that version yet: T3 Code goes back to its official interface. Try again later, or [adapt Quiet yourself](#adapt-quiet-to-a-new-version).

**To do it automatically**, an agent in T3 Code can rebuild the interface at each new version, and adapt Quiet if you keep your own copy. See [Automatic updates](docs/automatic-updates.md).

## Go back

Open **View → Restore Bundled Frontend**, then pick another theme in **Settings → Appearance**. If you turned on automatic updates, run `./watch.sh off` and delete the routines. If you turned on [Claude cloud routines](#claude-cloud-routines), turn off **Check once a day** first: the checks are T3 Code routines, and would go on without Quiet. You can then delete the folder. The theme file is `~/.t3/userdata/themes/quiet.json`.

## Change Quiet

| To change | Edit | Then run |
| --- | --- | --- |
| Colors, radii, spacing | `quiet/quiet.css` and `quiet/quiet.theme.json` | `./install.sh --theme` |
| Components, motion, texts | the code in `src/`, translations included, after a `./build.sh` | `./save.sh`, then `./install.sh` |

`./build.sh` resets `src/`. It refuses to run if `src/` holds work that `./save.sh` hasn't picked up.

T3 Code refuses a theme with more than 100,000 characters of CSS, and `quiet.css` is close to that.

Two settings are yours alone. Put them in a `local.env` file, which Git ignores, then run `./install.sh`:

```bash
# Skills to show first in the "/" menu, until Quiet learns which ones you use
VITE_QUIET_SKILLS="review commit"
# Lines to ignore when Quiet checks if a reply asks you something (regular expression)
VITE_QUIET_IGNORED_LINES='^Reminder:'
```

### Sub-chats

The sidebar nests the chats an agent started under the chat that started them. To gather other chats the same way, put them in a group whose name starts with 🎛️.

### Claude cloud routines

The **Routines** tab can also list the routines that run on claude.ai. This is off until you choose **Show Claude cloud routines**, then **Check once a day**. It needs Claude Code 2.1.358 or later.

Quiet then adds one routine per Claude account to T3 Code. Once a day, it asks Claude for the list, on its smallest model, which uses a little of your plan. It runs in a folder of its own, where Claude can only read that list.

### Adapt Quiet to a new version

1. Run `./install.sh`. It stops at "Quiet does not apply".
2. Check `src/` with `git -C src status --short apps packages`:
   - lines starting with `UU`: resolve the conflicts in those files;
   - only `translations/` files listed: a file was moved or deleted. Run `git -C src apply --reject ../quiet/quiet.patch`, then redo by hand every `.rej` (delete them afterwards) and every file reported as missing.
3. Run `./save.sh`, then `./install.sh`.

### Versions

Each tag has the number of the T3 Code version it was tested with: `v0.1.18`. A later change to Quiet for the same version adds a number: `v0.1.18-2`, then `v0.1.18-3`. A tag is only made once the tests pass, and never moves.

### Release notes

Every tag has them. They are written in the tag's message, and GitHub publishes them as a [release](https://github.com/raphaelmegue/quiet-t3code/releases) once the tag is pushed. The first line is the title. After an empty line come a few short points: what changes for someone using Quiet, then anything they have to do.

```bash
git tag -a v0.1.18-3 --cleanup=whitespace -F - <<'EOF'
Quiet for T3 Code v0.1.18 (3)

- The sidebar remembers its width.
- Fixed: the model menu no longer closes by itself.
EOF
```

## What's inside

| File | Role |
| --- | --- |
| `install.sh` | Checks the Mac, builds, installs the theme |
| `build.sh` | Assembles the interface, tests it, replaces `dist/` |
| `save.sh` | Rewrites `quiet/quiet.patch` from `src/` |
| `watch.sh` | Starts the routines when T3 Code has a new version |
| `check-private.sh` | Refuses a push that holds private text |
| `quiet/` | Quiet: code, sidebar included, theme, translations and licenses |
| `ROUTINE.md` | What the first routine does: rebuild |
| `ADAPT.md` | What the second routine does: adapt Quiet |
| `docs/automatic-updates.md` | How to set up both routines |

## License

[MIT](LICENSE). Quiet contains code from T3 Code, see [quiet/NOTICE](quiet/NOTICE).
