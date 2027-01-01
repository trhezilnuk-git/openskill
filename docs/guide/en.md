# openskill guide

How to install the same skills into several AI coding tools at once, and what happens inside when you do.

## 1. What openskill does

### In one sentence

It keeps one copy of each skill in one place, and creates a **shortcut (symbolic link)** in the skill folder of every AI tool you choose.

- **Skill**: written instructions that an AI reads and follows. One folder with a `SKILL.md` file is one skill.
- **Link**: a shortcut to the original instead of a copy. Edit the original and every linked tool sees the change.
- The supported tools are Claude, Codex, Gemini, Antigravity, Cline and Cursor.

### Words to know first

The setup files and screens are in Korean, so the Korean word is given too.

| Word | Meaning |
|---|---|
| Global (`전역`) | Used in every project on your computer |
| Local (`지역`) | Used only in the project where you ran the install |
| Not installed (`미설치`) | Not installed (the default) |
| Tool (`도구`) | A separate program, not a skill. `install.sh` does not install tools |
| STALE | A link that is still there after you removed the skill from your selection |

## 2. Get ready

### Check the programs you need

**Why:** If one is missing, the install stops partway.

**Do this:** Run this in a terminal.

```bash
command -v bash git python3
```

**What you should see:** Three paths. Some skills also need `uv` or Node.js.

### Get the repository

**Why:** The original skills are also stored here, in `works/`. Moving the folder later breaks the links, so pick a permanent place.

**Do this:**

```bash
git clone https://github.com/trhezilnuk-git/openskill.git
```

**What you should see:** A new `openskill` folder.

## 3. First-time setup

### Add the install helper

**Why:** With the helper skill, `openskill`, you can ask your AI to install skills from any project.

**Do this:** Open an AI tool in the folder you cloned and say `스킬 설치해줘` ("install skills"). To do it yourself, run:

```bash
cd openskill
./bootstrap.sh --dry-run
./bootstrap.sh
```

**What you should see:** A `linked .../skills/openskill` line for each AI tool you have.

## 4. Install skills in a project

### Ask your AI

**Why:** The AI walks you through choosing, previewing and checking.

**Do this:** Open an AI tool in the **project folder** where you want the skills and say `/openskill` or `스킬 설치해줘`.

1. The AI checks which AI tools you have.
2. A selection page opens. Choose global, local or not installed for each item.
3. Press **이 선택으로 설치** ("Install this selection"). This button only downloads `picker-selection.json`.
4. Tell the AI you downloaded it, check the selection table and the preview, then approve.

**What you should see:** `Broken links: 0`, and an install report in `reports/` inside the openskill folder.

### Run the commands yourself

**Why:** Use this to install without an AI, or to automate it.

**Do this:** Work in the **project folder where you want the skills**, not in the openskill folder. Set `R` to the path of the repository.

```bash
cd /path/to/project
R=/path/to/openskill
cp -n $R/manifest-setup.md ~/.openskill/manifest-setup.local.md
cp -n $R/manifest-setup.md manifest-setup.local.md
```

Open both files, change `[ ]` to `[x]` for what you want, and clear the `미설치` check on those items. Check global skills and AI tools in the first file, and local skills in the second. Save, then install.

```bash
$R/install.sh --dry-run
$R/install.sh
```

**What you should see:** `Processed N/N entries.` and `Broken links: 0 / Conflicts: 0`.

## 5. Install from the web page

### Choose and install in a browser

**Why:** You see what will change in a table before you install, with no AI and no files to edit.

**Do this:** Start the server in your project folder.

```bash
python3 /path/to/openskill/scripts/serve-picker.py
```

1. In the printed line, find the file after `open:` and run `open <file>`.
2. Choose AI tools and skills, then press **미리보기** ("Preview").
3. If the table is right, press **이대로 설치** ("Install as shown").
4. When it finishes, stop the server with `Ctrl-C`.

**What you should see:** The page shows success, needs checking, or failed. The server is reachable only from your own computer (`127.0.0.1`). If the port is in use, change it, for example with `--port 8800`. Cancelling a preview restores your setup files.

### What the web page cannot do

Use an AI or the commands to install gstack, spec-kit, graphify or any tool, to update originals (`--update-clones`), to remove leftover links (`--prune`), and to uninstall.

## 6. How it works

### The whole picture

![Overview: your selection is saved in two setup files, and install.sh downloads the originals and links them into the tool folders](fig-overview.en.svg)

There are two setup files because the scopes differ. All projects share the global file. The local file belongs to one project.

The detailed design of each feature is in the [feature list](../design/feature_set.md) (in Korean).

### How data flows during an install

![Data flow: selection, setup files, download, link, record, check](fig-flow.en.svg)

| Step | Reads | Creates | Detailed design (Korean) |
|---|---|---|---|
| Select | `picker.html` | `picker-selection.json` | [Selection page](../design/picker/dataflow.md) |
| Set up | `picker-selection.json` | The two setup files | [Setup files](../design/setup-config/dataflow.md) |
| Download | The setup files | `works/<repo>` | [Repository install](../design/repo-install/dataflow.md) |
| Link | The list of skill folders | Links in the tool folders | [Link management](../design/link-management/dataflow.md) |
| Record and check | The new links | `~/.openskill/install-links`, broken link count | [State records](../design/snapshot-report/dataflow.md) |

### Global and local links

![Link structure: tool folders in your home folder and in the project both point to one original](fig-links.en.svg)

| Tool | Global folder | Local folder |
|---|---|---|
| Claude | `~/.claude/skills` | `.claude/skills` |
| Codex, Cline, Gemini | `~/.agents/skills` | `.agents/skills` |
| Cursor | `~/.cursor/skills` | `.agents/skills` |
| Antigravity | `~/.gemini/antigravity/skills` | `.agents/skills` |

Tools that share a folder also share its skills. For example, if you choose only Codex, Gemini sees the same skills.

### Claude plugins are installed differently

Plugin repositories such as superpowers go into Claude through `claude plugin install`. Claude keeps its own copy, so editing the original in `works/` does not change Claude. Other tools link to the original.

### How the install state changes

![State changes: not installed, installed, STALE after deselecting, removed by prune, or moved to a backup by uninstall](fig-states.en.svg)

Deselecting a skill does not remove its links right away. They are only reported as STALE until you run `--prune`.

## 7. Update and remove

### Update the originals

**Why:** The originals stay as they were when first downloaded, until you update them.

**Do this:** Run this in your project folder.

```bash
$R/install.sh --dry-run --update-clones
$R/install.sh --update-clones
```

**What you should see:** `Broken links: 0`.

### Update automatically every day

![Automatic update flow: every day at 6:00 it updates the openskill repository, then the originals and plugins, records the result and notifies you](fig-update.en.svg)

**Why:** Once registered, this updates the openskill repository, the originals of your installed skills, and their Claude plugins every day at 6:00 a.m., without asking. macOS only.

**Do this:** Register it once. To use another time, add an option such as `--at 07:30`.

```bash
$R/schedule.sh install
$R/schedule.sh status
```

If it is already past 6:00 today, the first update starts right away. When a dialog says `openskill-update` wants to access your Documents folder, click **Allow**.

**What you should see:** `등록됨: 매일 06:00` (registered, every day at 06:00). When an update finishes, a notification such as `12개 갱신` (12 updated) appears. If the computer was asleep, the update runs after it wakes. If it was off, it runs at the next login.

| To do this | Run |
|---|---|
| Update right now | `$R/schedule.sh run` |
| See the last result | `$R/schedule.sh status` |
| Turn automatic updates off | `$R/schedule.sh remove` |

It never installs anything new. If one item fails, the others are still updated. A repository that could not be downloaded stays as it was. Skill files you edited are not overwritten.

**Caution:** Instructions and automatic hooks changed by other people arrive without a review. Hold back any repository you are worried about, as shown below.

### Undo an update

**Why:** To go back when a skill misbehaves after an update.

**Do this:** Find the previous commit (second column) in the records, hold the repository back from updates, then reset it. This example uses `impeccable`.

```bash
cat ~/.openskill/updates/*/changes.tsv
echo impeccable >> ~/.openskill/update-hold
git -C $R/works/impeccable reset --keep <previous commit>
$R/install.sh --link-only
```

For a skill installed for a project (`지역`), run the last command in each project folder that uses it.

**What you should see:** `Broken links: 0`. Later updates record `update-hold에 있어 건너뜀` (skipped because it is held). To update it again, delete its line from `update-hold`.

If `reset` fails, that folder has edited files. Check them with `git -C $R/works/impeccable diff`. openskill adds a `reply-language` paragraph to some repositories, such as `hallmark`. If that paragraph is the only change, remove it with `git -C $R/works/hallmark checkout -- .` and start again from `reset`. `--link-only` puts the paragraph back. This does not roll back a Claude plugin. Turn it off with `claude plugin disable <name>`.

### Remove a skill you chose

**Why:** Tools still see leftover links as skills.

**Do this:** Set the item back to `미설치` in the setup file, then run:

```bash
$R/install.sh
$R/install.sh --prune
```

**What you should see:** The first command lists the links to remove as `STALE`. The second lists the removed links and Claude plugins as `pruned`. If you removed every skill you had left, the first command stops with `Nothing selected.`, so run only the `--prune` command.

`--prune` removes only plugins that `install.sh` installed and recorded. For plugins you installed yourself, or that were installed before this feature existed, run `claude plugin uninstall <name>`.

### Remove everything

**Why:** To start over, or to stop using openskill. This covers the links in **every project**.

**Do this:** Check the preview, then run it for real.

```bash
$R/uninstall.sh --dry-run
$R/uninstall.sh
```

**What you should see:** `done fails=0 backup=...`. The records you need to undo it are kept in `~/.openskill-backup/`.

This also removes the install helper, `openskill`, and the daily update schedule. To keep it, add `--keep openskill` to both commands. To add it again, run `./bootstrap.sh` (and `./schedule.sh install` for automatic updates). The downloaded originals and the global setup file stay. To move them out too, add `--purge-store --purge-setup`.

## 8. Try it safely

### .venv alone does not isolate the install

A Python virtual environment (`.venv`) only separates Python packages. openskill installs into your home folder (`HOME`), so you need a **fake home folder** inside `.venv`, with `HOME` pointing to it.

### Make a test box

**Why:** You can try everything from install to uninstall without touching your real AI tool settings.

**Do this:** Run this in an empty folder **outside** the openskill repository.

```bash
python3 -m venv .venv
BOX="$PWD/.venv/box"
mkdir -p "$BOX/home" "$BOX/project"
git clone https://github.com/trhezilnuk-git/openskill.git "$BOX/repo"
cd "$BOX/project"
box() { env -i PATH="$PATH" LANG="$LANG" HOME="$BOX/home" "$@"; }
box "$BOX/repo/bootstrap.sh" --dry-run
```

**What you should see:** Every path in the `link` lines is under `.venv/box/home`. If you see any other path, stop. If they are right, run it for real.

```bash
box "$BOX/repo/bootstrap.sh"
```

### Install and uninstall inside the box

**Do this:** Continue in the same terminal. Two seconds after the server starts, the page from [Install from the web page](#5-install-from-the-web-page) opens.

```bash
(sleep 2; open "$BOX/home/.openskill/open-8765.html") &
box python3 "$BOX/repo/scripts/serve-picker.py"
```

In the printed `open: ~/.openskill/...`, `~` means the home folder inside the box. If you copy it, your terminal looks in your real home folder, so use the `$BOX/home/...` path above to open the page again.

After installing, stop the server with `Ctrl-C` and uninstall inside the box.

```bash
box "$BOX/repo/uninstall.sh" --dry-run
box "$BOX/repo/uninstall.sh"
```

**What you should see:** Your real `~/.claude/skills` is unchanged. When you are done, move the whole `.venv` folder to the trash.

### Results from this method

Tested on 2026-12-27 on macOS with commit `17ee294`, with Claude, Codex, Gemini, Antigravity and Cursor selected.

| Checked | Result |
|---|---|
| Install 4 repositories (3 global, 1 local) | 4/4 processed, 0 broken links, 0 conflicts |
| Install again | No change in the installed state |
| Deselect archify | 4 STALE links reported, 4 removed by `--prune` |
| Uninstall | 55 links removed, 0 failures |
| Skill links and settings in the real home folder | Same before and after |

We did not check that the AI tools use the skills in a conversation. Only Gemini was checked, by listing the skills with `gemini skills list`. The local skill appeared only after the folder was trusted.

## 9. Cautions

### Do not move or delete the repository

The links point into `works/`, so they would all break. If you moved it, run `./bootstrap.sh`, then run `install.sh --link-only` in each project where you installed skills.

### Global choices affect every project

If you remove a global skill in one project, it is gone from the others too. Choose local for a skill you need in only one place.

### Skills are instructions written by other people

Your AI reads and follows them, and Claude plugins can include hooks that run commands automatically. Look at a repository before you install it.

### Run bootstrap again after editing AGENTS.md

The install helper is built from `AGENTS.md`. Run `./bootstrap.sh` after an edit to apply it.

## 10. Common problems

### "저장소 폴더에는 설치하지 않는다" (will not install into the repository folder)

You ran it in the openskill repository or a folder inside it. Go to the project where you want the skills and run it again.

### "전역 설정 파일이 없음" (no global setup file)

You have not chosen any skills yet. Start with [Install skills in a project](#4-install-skills-in-a-project).

### "다른 설치가 실행 중" (another install is running)

You are installing from the terminal and the web page at the same time. Wait for the first one to finish, then run it again.

### A CONFLICT line appears

A skill with the same name already exists, so it was not overwritten. The [name conflict decisions](../../skill-name-conflicts.md) (in Korean) say which one to use.

### Gemini does not show local skills

Gemini reads local skills only in folders you trust. Run `gemini` in that project folder, choose to trust it, then check with `gemini skills list`.
