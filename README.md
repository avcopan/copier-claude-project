# Claude Code Project Copier Template

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](https://opensource.org/licenses/MIT)
[![Pixi Badge](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/prefix-dev/pixi/main/assets/badge/v0.json)](https://pixi.sh)
[![Copier](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/copier-org/copier/master/img/badge/badge-grayscale-border.json)](https://github.com/copier-org/copier)

A [copier](https://copier.readthedocs.io/) template for setting up project repositories for working on code with [Claude Code](https://code.claude.com/).
It is a minimal companion to [copier-pixi-python](https://github.com/avcopan/copier-pixi-python) and [copier-pixi-rust](https://github.com/avcopan/copier-pixi-rust).

## How It Works

A project that spans several code repos needs somewhere to keep what Claude should know about all of them: how the codes fit together, what they are meant to do, what has been decided, and what is left.
That goes in a **project repo**, a small private Git repo that you run `claude` in.
The code repos themselves are cloned next to it, into a **code directory** that Claude Code is given access to.
The project repo never tracks the commits or branches of the code repos; it only lists them in `repos.txt`.
For a project named `sm`:

| path | Git repo? | what it holds |
|---|---|---|
| `~/proj/sm/` | yes (private) | The project repo: instructions for Claude, notes, plans, reference files, and the `repos.txt` list of code repos |
| `~/code/sm/` | no | The code directory: just a parent folder for the code repos |
| `~/code/sm/<repo>/` | yes | The code repositories being developed, cloned by `pixi run bootstrap` |

The project repo can live anywhere, and the code directory can be changed per machine (see [`local.env`](#generated-files)).
Claude Code stores session history and memory by the project's absolute path, so keeping the same paths on all your machines is simplest.

Within the project repo, Claude keeps three kinds of context, each in its own files:

| context | files | what it is for |
|---|---|---|
| **Intent** | `intent/` | How the codes are meant to work and be used, and why: the current understanding, by topic, grown from your answers and asides (see [below](#intent-doc)) |
| **Vision and plan** | `VISION.md`, `PLAN.md`, `HISTORY.md`, `guides/` | What is being built, the open work, and the work done, written and kept current by the `/project-plan` skill (see [below](#planning-workflow)) |
| **Instructions** | `CLAUDE.md`, `.claude/rules/project.md` | How Claude should work here: your project's own conventions, and the template's general rules |

Everyone who clones the project repo gets all three, so a collaborator works from the same context as you (see [Sharing a Project](#sharing-a-project)).

## Features

- A `repos.txt` list of code repos, which `pixi run bootstrap` clones into `~/code/<project_name>/`, with `{user}` URLs so each collaborator clones their own forks
- Claude Code access to the code repos, with `.claude/settings.json`
- Instructions for Claude on the layout, and on working with collaborators, in `.claude/rules/project.md`
- A planning workflow, with the `/project-plan` skill: a seed prompt, a vision, a plan of the open work, and a history of the completed work
- A [Pixi](https://pixi.sh/) workspace, for dependencies and tasks to run and test the project's code
- Updates against template changes with `pixi run copier-update`

## Instructions

### Install

First, install Pixi using the command shown [here](https://pixi.prefix.dev/latest/installation/).
Then install Copier as follows.

```sh
pixi global install copier
```

### Create a Project

Use the following command to create a new project from this template.

```sh
copier copy gh:avcopan/copier-claude-project ~/proj/<project_name>
```

Copier will prompt you for the project name, which must match the directory name, the GitHub user or organization that will own the repository, and an optional one-line description.
Then initialize the project as printed at the end:

```sh
cd ~/proj/<project_name>
pixi run init
```

1. **Initialize the repository.**
   `pixi run init` runs `pixi install` (which creates `pixi.lock`), then `git init -b main` and the initial commit, then `pixi run bootstrap`.
   It skips the Git steps in an existing repository, and warns, instead of committing, if your Git identity is not set.
2. **Push to GitHub.**
   `pixi run init` prints the `git remote add origin` and `git push -u origin main` commands for you to run.
   First follow [these instructions](https://docs.github.com/en/repositories/creating-and-managing-repositories/creating-a-new-repository) to create an empty private repository (without a README, license, or `.gitignore`).
3. **Add the code repos.**
   Add them to `repos.txt` and run `pixi run bootstrap` (see [below](#add-code-repos)).
4. **Trust the folder.**
   The first time you run `claude` in the project, accept the workspace trust dialog, since Claude Code only applies the permissions in `.claude/settings.json` to trusted folders.

### Set Up on a New Machine

```sh
git clone <project repo URL> ~/proj/<project_name>
cd ~/proj/<project_name>
pixi run bootstrap
claude
```
If `repos.txt` has `{user}` lines, or you want another code directory, first copy `local.env.example` to `local.env` and fill it in.

### Usage

#### Generated Files

| file | owner | what it does |
|---|---|---|
| `repos.txt` | project | The code repos, one `<name> <url> [branch] [upstream=<url>]` line each |
| `local.env.example` | template | Documents `local.env`, the gitignored per-machine settings: `GITHUB_USER` (for `{user}` URLs) and `CODE_DIR` (the code directory) |
| `scripts/init.sh` | template | Sets up a new project (`pixi run init`, run once) |
| `scripts/bootstrap.sh` | template | Clones the missing repos (`pixi run bootstrap`) and shows the state of each one (`pixi run status`) |
| `CLAUDE.md` | project | Project-specific instructions for Claude |
| `.claude/rules/project.md` | template | General instructions for Claude: the layout, and how to work with the code repos |
| `.agents/skills/project-plan/` | template | The `/project-plan` skill, with skeletons for the planning documents (see [below](#planning-workflow)) |
| `.claude/skills` | template | A symlink to `../.agents/skills`: skills live in the agent-neutral `.agents/`, and Claude Code, which only reads `.claude/`, follows the link |
| `.claude/settings.json` | template | Gives Claude Code access to `~/code/<project_name>/` (for another code directory, `pixi run bootstrap` writes `.claude/settings.local.json`) |
| `pixi.toml` | both | The Pixi workspace, with the `init`, `bootstrap`, `status`, and `copier-update` tasks |
| `README.md` | both | Setup instructions |
| `scripts/copier-update.sh`, `scripts/conflicts.sh` | template | `pixi run copier-update` (see [below](#updating-against-template-changes)) |

Files owned by the project are created once and never touched by template updates (they are listed under `_skip_if_exists` in `copier.yml`).
Files owned by the template should not be edited, since edits to them can conflict with template updates.
Files owned by both are merged on updates as usual.
Put machine-specific settings in `local.env` and `.claude/settings.local.json`, which are ignored by Git.

#### Add Code Repos

Add a line to `repos.txt` for each code repo, as follows.
```
<name>  <url>  [branch]  [upstream=<url>]
```
For a fork, `upstream=<url>` adds the original repo as the `upstream` remote (and fetches it), so the fork can be updated against it.
Then clone the new repos and commit.
```sh
pixi run bootstrap   # clones the missing repos into ~/code/<project_name>/<name>
pixi run status      # shows the state of each repo
```
`pixi run bootstrap` never changes existing clones (no pull, reset, or delete), so it is safe to run again.
The one exception is that it adds a missing `upstream` remote, so `upstream=<url>` can be added to the line of an existing clone.
An existing `upstream` remote is never changed: if its URL differs from `repos.txt`, `pixi run bootstrap` warns and `pixi run status` flags it.
A `<name>` can also be a `<group>/<name>` path, for repos organized into subfolders.
To clone somewhere else than `~/code/<project_name>`, set `CODE_DIR` in `local.env` (or in the environment).
`pixi run bootstrap` then gives Claude Code access to that directory in `.claude/settings.local.json`, or prints the lines to add if that file already exists.

**Forks.**
Write `{user}` for the GitHub user in the URL of a repo that each person works on in their own fork.
`pixi run bootstrap` replaces it with your `GITHUB_USER` (from the environment, else `local.env`, else `git config github.user`), and stops with an error if it isn't set, rather than clone someone else's fork.
An `upstream=` that resolves to the same URL as the repo itself is skipped.
```
autochem  git@github.com:{user}/autochem.git  upstream=git@github.com:avcopan/autochem.git
autoref   https://github.com/foo/autoref.git
```
Here, `avcopan` gets their own `autochem` with no upstream, and anyone else gets their fork with `avcopan/autochem` as `upstream`.
`pixi run status` prints the resolved user and flags a clone whose `origin` differs from `repos.txt` (e.g. after changing `GITHUB_USER`).

**HTTPS instead of SSH.**
If you don't use SSH keys with GitHub, have Git rewrite the `git@github.com:` URLs once:
```sh
git config --global url."https://github.com/".insteadOf git@github.com:
```

#### Claude Code Setup

`.claude/settings.json` adds `~/code/<project_name>/` to
[`permissions.additionalDirectories`](https://code.claude.com/docs/en/permissions), and allows Claude to read and edit files there without asking.
Since the whole folder is added, adding a repo does not require any change to the settings.

Claude Code does not load the `CLAUDE.md` files of additional directories on its own, so `.claude/rules/project.md` tells Claude to read each code repo's `CLAUDE.md`, `AGENTS.md`, and `README.md` before working in it.
Claude Code loads `.claude/rules/*.md` automatically, like `CLAUDE.md`.

#### Planning Workflow

A project is planned in four files at the root of the project repo, plus a `guides/` folder.
None of them is generated with the project: the `/project-plan` skill writes them when you ask for them, so a project without a plan (such as a reference library) stays bare.

| file | what it holds |
|---|---|
| `PROMPT.md` | The seed prompt that the vision and plan are generated from: scope, responsibilities, and the resources to read. Deleted once the plan exists |
| `VISION.md` | What is being built and why: architecture, principles, names, and a dated decision log |
| `PLAN.md` | Open and future work only, starting with a `## Now` section of the steps currently open |
| `HISTORY.md` | Completed work, newest first: what was done, where, and how it differed from the plan |
| `guides/` | Guides for single `PLAN.md` steps, named `YYYY-MM-DD-short-slug.md`: code skeletons and the steps for you to implement, each with a check |

Run `/project-plan` in Claude Code.
It picks its stage from the files that exist:

| state of the repo | stage | what happens |
|---|---|---|
| No `PROMPT.md`, no `PLAN.md` | **Gather** | Claude asks about the goal and your responsibilities, takes stock of the code repos and reference material, helps add what is missing, and writes `PROMPT.md` for you to review |
| `PROMPT.md`, no `PLAN.md` | **Generate** | Claude follows the prompt and writes `VISION.md`, `PLAN.md`, and the first `HISTORY.md` entry. Best done in a fresh session |
| An older `PLAN.md` or `TODO.md` | **Migrate** | Claude sorts every item into open work (`PLAN.md`), completed work (`HISTORY.md`), or architecture and decisions (`VISION.md`), and deletes `TODO.md` and `PROMPT.md` |
| All in place | **Status** | Claude checks the `## Now` steps against the repos, moves the finished ones to `HISTORY.md`, and reports what is left |
| Any, when you ask for a guide to a step | **Write a guide** | Claude reads the code the step touches, asks you for its design decisions, and writes a guide (code skeletons, what to implement, a check per step) linked from the step. You write the code; Claude fills in docstrings and boilerplate on request |

From then on, `.claude/rules/project.md` tells Claude to keep the files current in every session:
a finished step is removed from `PLAN.md` and added to `HISTORY.md` in the same commit, with a note on how the work differed from the plan.
So `PLAN.md` always shows what is left, and `HISTORY.md` shows what was done.
A step's guide is linked from `PLAN.md` while the step is open and from `HISTORY.md` once it is done, and the file is kept.
Once you have reviewed the generated plan, `PROMPT.md` is deleted, with a `HISTORY.md` entry naming the commit to recover it from, and the plan is edited in place from then on.

#### Intent Doc

`intent/` holds the project's current understanding of how its codes are meant to work and be used, and why, by topic and in the present tense.
Unlike the planning files it doesn't need a plan: `.claude/rules/project.md` tells Claude to create it (from the skill's `templates/intent/`) the first time you say how a code is meant to work, and to update it whenever an answer or aside adds to that, in any session.
**Start generic, split over time:** everything goes in `intent/general.md` until a group of statements clearly belongs together, then moves to its own file, named after the package it is about (`autostorage.md`, `autoengine-es.md`) or, for a concept or several packages, after the topic (`kinetics.md`); `intent/README.md` indexes them.
So nothing is lost for lack of a file: an aside with no clear home goes in `general.md`.
**Not a log:** superseded statements are rewritten in place; the dated decisions stay in the `VISION.md` decision log, which links to the sections they changed.
**Converging:** its last section, "What isn't clear yet", lists the gaps Claude has noticed, as questions; Claude asks one when it becomes relevant and moves the answer into the body, and `/project-plan` lists them in its status report.
**Contradictions** with an existing statement are raised with you, not silently replaced; in a shared project, a statement by someone else is never rewritten, and both views are kept as an open question.
**Attributed by name:** a statement says whose it is where a reader needs that, as `(<GitHub handle>, YYYY-MM-DD)`.
It stays in the private project repo; the code repos keep their own docs standalone.

### Sharing a Project

A project repo can be shared with collaborators, who then work from the same intent, vision and plan.

1. **Give them access.**
   Create the project repo under a GitHub organization, or invite them as collaborators to your private repo.
2. **Let each person work in their own forks.**
   For the code repos you develop together, use `{user}` URLs with `upstream=` the canonical repo (see [Add Code Repos](#add-code-repos)).
   Repos used only for reference keep a fixed URL.
3. **They join.**
   The generated README has a "Joining this project" section: fork the `{user}` repos, set `GITHUB_USER` in `local.env`, and run `pixi run bootstrap`.

`.claude/rules/project.md` tells Claude how to work in a shared repo: pull (`git pull --rebase`) before editing the planning or intent files and before pushing, stage only its own files, push code branches to the user's fork and open pull requests against `upstream`, and attribute statements in `intent/` by GitHub handle.
When a new statement contradicts someone else's, Claude keeps both as an open question instead of rewriting it.
Conventions the project depends on must be reachable from the project repo (in `CLAUDE.md`, or `@`-imported from it), never only from one person's `~/.claude/CLAUDE.md`; that file is for purely personal workflow.

### Updating Against Template Changes

To update your project against changes to this template, run the following in a clean working tree.
```sh
pixi run copier-update
```
This works exactly as in
[copier-pixi-python](https://github.com/avcopan/copier-pixi-python#updating-against-template-changes):
it runs `copier update` against the latest [released version](#releasing-the-template) of the template, and commits the update if there are no conflicts, or else prints the conflicted files and the commands to commit the update.
To try out template changes that have not been released yet, run `pixi run copier-update --vcs-ref=HEAD`.
Copier only asks the questions the template added since the last update; to answer them without prompts (e.g. as an agent), pass `-d <key>=<value>` or `--defaults`.

#### Resolving Conflicts

Conflicts are written as inline `<<<<<<<` / `>>>>>>>` markers, and the files are also unmerged in the Git index, so the usual tools work: `git mergetool`, or `git checkout --ours <path>` (the project) and `git checkout --theirs <path>` (the new template).
`git show :1:<path>` shows the old template's version.

- **Keep the project's own content:** the README body, and the dependencies and tasks the project added to `pixi.toml`.
- **Take the template's tooling:** `scripts/*.sh`, `.claude/rules/project.md`, `.claude/settings.json`, and the skills in `.agents/skills/`.
  Put project-specific instructions in `CLAUDE.md` rather than editing these.
- **Don't hand-merge `pixi.lock`.** Resolve `pixi.toml`, then run `pixi lock` and stage the new lock.
  If `pixi.toml` itself has conflict markers, `pixi run` won't work, so run `./scripts/conflicts.sh` directly.
- **Read the [changelog](CHANGELOG.md)** entries between the old and new version to see what each conflicting change is for.

Then finish with the commands that `pixi run copier-update` printed:
```sh
./scripts/conflicts.sh   # checks that no markers are left
git add --all
git commit -m "Update against template <version>"
```
To abort the whole update instead, run `git reset && git checkout . && git clean -d -i` (`git merge --abort` doesn't work here).
If `copier update` fails with "Unknown revision", the project was generated from a template with uncommitted changes; `copier recopy` regenerates it from the saved answers, overwriting local changes, so review the diff.

### Developing the Template

After cloning the template repository, set it up once as follows.
```sh
pixi run init
```
This installs the template repository's own pre-commit hooks, configured in [`lefthook.yaml`](lefthook.yaml).
They check for unresolved merge conflict markers, lint the shell scripts with [ShellCheck](https://www.shellcheck.net/) (`pixi run lint`) and the GitHub Actions workflows with [actionlint](https://github.com/rhysd/actionlint) (`pixi run workflows`), and then check that the working tree is clean.
You can also run them directly with `pixi run pre-commit`, and temporarily disable them with `pixi run hooks off` (and re-enable them with `pixi run hooks on`).
The [test workflow](.github/workflows/test.yml) runs them on GitHub Actions for every push.

### Testing the Template

There is no automated test, since the template is small.
To test a change, generate a scratch project from the working tree (including uncommitted changes) and try it out.
```sh
copier copy --vcs-ref=HEAD --defaults -d project_name=demo "$PWD" /tmp/demo
cd /tmp/demo
CODE_DIR=/tmp/demo-code pixi run init
```
To test `{user}` lines, also set `GITHUB_USER`, e.g. once to your own handle and once to a collaborator's, with a different `CODE_DIR` each time.

### Releasing the Template

The template is versioned and released in the same way as
[copier-pixi-python](https://github.com/avcopan/copier-pixi-python#releasing-the-template).
Describe your changes under the `[Unreleased]` heading in [`CHANGELOG.md`](CHANGELOG.md), and then trigger a release by running this command.
```sh
pixi run release <new version number>
```
This updates the version in `pixi.toml`, turns the `[Unreleased]` section of `CHANGELOG.md` into an entry for the new version, and creates a release commit tagged with the new version number, then pushes both the commit and the tag to GitHub.
The [release workflow](.github/workflows/release.yml) then runs the pre-commit hooks and posts the new release on GitHub.
`copier update` only picks up template changes once they are released.

## License

This project is licensed under the [MIT License](LICENSE).
