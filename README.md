# Claude Code Project Copier Template

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](https://opensource.org/licenses/MIT)
[![Pixi Badge](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/prefix-dev/pixi/main/assets/badge/v0.json)](https://pixi.sh)
[![Copier](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/copier-org/copier/master/img/badge/badge-grayscale-border.json)](https://github.com/copier-org/copier)

A [copier](https://copier.readthedocs.io/) template for **project repos**: small Git repos that you run [Claude Code](https://code.claude.com/) in, to work on several code repos at once with shared context.
This README is the documentation for anyone who works in such a project, whether you created it or are joining one.

**Contents:**
[What a project repo is](#what-a-project-repo-is) ·
[Getting started](#getting-started) ·
[Working in a project](#working-in-a-project) ·
[Reference](#reference) ·
[Troubleshooting](#troubleshooting) ·
[Developing the template](#developing-the-template)

## What a Project Repo Is

Real work often spans several code repos, and Claude needs to know things that don't belong in any one of them: how the codes fit together, what they are meant to do, what has been decided, and what is left.
A project repo holds that context.
You start `claude` in the project repo, and it works on the code repos, which are cloned next to it:

| path (for a project named `sm`) | Git repo? | what it holds |
|---|---|---|
| `~/proj/sm/` | yes (private) | The **project repo**: context for Claude, and `repos.txt`, the list of code repos |
| `~/code/sm/` | no | The **code directory**: just a parent folder for the code repos |
| `~/code/sm/<repo>/` | yes | The **code repos**, cloned by `pixi run bootstrap` |

The project repo lists the code repos but never tracks their commits or branches.
Each code repo keeps its own history, branches and pull requests as usual.

The context in the project repo comes in three kinds, and everyone who clones it gets all three:

| context | files | what it is for |
|---|---|---|
| **Instructions** | `CLAUDE.md`, `.claude/rules/project.md` | How Claude should work here: the project's own conventions (`CLAUDE.md`), and the template's general rules (`project.md`) |
| **Intent** | `intent/` | How the codes are meant to work and be used, and why. It grows from what people say in sessions ([more](#intent-how-the-codes-are-meant-to-work)) |
| **Vision and plan** | `VISION.md`, `PLAN.md`, `HISTORY.md`, `guides/` | What is being built, the open work, and the work done ([more](#planning-what-is-being-built-and-what-is-left)) |

You rarely edit these files yourself.
The rules in `.claude/rules/project.md` tell Claude to keep them current: you talk to Claude, and it records decisions, intent and progress as it goes, and commits them.

## Getting Started

### Install the Tools

You need [Pixi](https://pixi.prefix.dev/latest/installation/), [Claude Code](https://code.claude.com/), and Git with access to GitHub.
To create new projects, you also need Copier:
```sh
pixi global install copier
```

### Join an Existing Project

Someone has given you access to a project repo on GitHub.

1. **Fork the shared code repos.**
   In `repos.txt`, the lines with `{user}` in the URL are the repos that each person works on in their own fork.
   Fork each of them on GitHub (the `upstream=` URL on the line is the one to fork).
   The other lines are cloned as they are.
2. **Tell the project your GitHub username**, once per machine:
   ```sh
   git config --global github.user <your GitHub username>
   ```
   (Or set `GITHUB_USER` in the project's `local.env`; see [Per-machine settings](#per-machine-settings-localenv).)
3. **Clone the project repo and its code repos:**
   ```sh
   git clone <project repo URL> ~/proj/<name>
   cd ~/proj/<name>
   pixi run bootstrap   # clones your forks, and the other repos, into ~/code/<name>
   pixi run status      # shows the state of each code repo
   ```
4. **Start Claude Code** with `claude` in the project repo, and accept the workspace trust dialog.
   (Claude Code only applies the project's permissions, such as access to the code directory, in a trusted folder.)
5. **Get oriented.**
   Ask Claude for a summary, or read `intent/README.md`, `VISION.md` and `PLAN.md` yourself.
   `/project-plan` reports what is open in the plan.

If you don't use SSH keys with GitHub, see [HTTPS instead of SSH](#https-instead-of-ssh).

### Set Up Another Machine

The same as joining, minus the forks:
```sh
git config --global github.user <your GitHub username>   # if not set on this machine yet
git clone <project repo URL> ~/proj/<name>
cd ~/proj/<name>
pixi run bootstrap
claude
```
Claude Code stores session history and memory by the project's absolute path, so using the same paths on every machine is simplest.

### Create a New Project

```sh
copier copy gh:avcopan/copier-claude-project ~/proj/<name>
cd ~/proj/<name>
pixi run init
```
Copier asks for the project name (which must match the directory name), the GitHub user or organization that will own the project repo, and an optional one-line description.
`pixi run init` installs the Pixi environment, makes the initial commit, and runs `pixi run bootstrap`.
It then prints the commands to push the project repo to GitHub: first [create an empty private repository](https://docs.github.com/en/repositories/creating-and-managing-repositories/creating-a-new-repository) there, without a README, license or `.gitignore`.

Next, [add the code repos](#add-a-code-repo), start `claude`, and accept the trust dialog.
To plan the project, run `/project-plan` (see [Planning](#planning-what-is-being-built-and-what-is-left)).
To share it, see [Sharing a project](#sharing-a-project).

## Working in a Project

### A Session

Run `claude` in the project repo, never in a code repo, so that Claude has the project's context.
Claude Code loads `CLAUDE.md` and `.claude/rules/project.md` by itself.
Before working in a code repo, Claude reads that repo's `CLAUDE.md`, `AGENTS.md` and `README.md` and follows its conventions.

What Claude does without being asked:
- **Commits in the right repo.** Code changes are committed in the code repo; notes, intent and plans in the project repo.
- **Records context.** When you say how a code, or the science it models, works or should work, even in passing, it goes in `intent/` before Claude answers: decisions, but also hypotheses, analogies, worked examples and rules of thumb. A hook in `.claude/settings.json` reminds Claude of this with one line on each message. A decision goes in the `VISION.md` decision log, and finished work moves from `PLAN.md` to `HISTORY.md`.
- **Pushes with care.** In a code repo, Claude pushes a feature branch after committing, so you can open the pull request and see CI. It pushes `main` only when you ask for that push, and never force-pushes or releases. Changes to the project repo's context files are committed and pushed as they happen.
- **Stays in sync.** It runs `git pull --rebase` in the project repo before editing the context files and before pushing, and stages only the files it edited, so a collaborator's work in progress is never swept into its commit.

### Code Repos

`repos.txt` lists the code repos, one per line:
```
<name>  <url>  [branch]  [upstream=<url>]
```
- `<name>` is the folder in the code directory; it can be a `<group>/<name>` path, to sort repos into subfolders.
- `branch` is the branch to clone, if not the default one.
- `upstream=<url>` adds the original of a fork as the `upstream` remote, so the fork can be updated from it.
- `{user}` in a URL stands for each person's GitHub username (see [Forks](#forks-one-line-for-everyone)).
- Blank lines and lines starting with `#` are ignored.

Two tasks work with the list:
```sh
pixi run bootstrap   # clones the repos that are missing
pixi run status      # shows the state of each repo, and flags anything that differs from repos.txt
```
`pixi run bootstrap` never changes an existing clone (no pull, reset or delete), so it is always safe to run.
The one exception: it adds a missing `upstream` remote, so you can add `upstream=` to the line of a repo that is already cloned.

#### Add a Code Repo

Add its line to `repos.txt`, run `pixi run bootstrap`, and commit `repos.txt`.
Or ask Claude to do it.

#### Forks: One Line for Everyone

When several people develop a code repo, each works in their own fork, and pull requests go to the original.
One line in `repos.txt` covers everyone:
```
autochem  git@github.com:{user}/autochem.git  upstream=git@github.com:avcopan/autochem.git
autoref   https://github.com/foo/autoref.git
```
`pixi run bootstrap` replaces `{user}` with your GitHub username, so you clone your own fork of `autochem` with `avcopan/autochem` as its `upstream`.
For `avcopan`, the fork and the original are the same repo, so no `upstream` is added.
`autoref` has no `{user}`, so everyone clones the same repo; use that for repos you only read.

Your username comes from `GITHUB_USER` in the environment, else in `local.env`, else from `git config github.user`.
If none is set, `pixi run bootstrap` stops with an error for the `{user}` lines rather than clone someone else's fork.
Claude pushes your branches to `origin` (your fork) and opens pull requests against `upstream`.

#### Per-Machine Settings (`local.env`)

`local.env` holds settings for one machine, and Git ignores it.
To create it, copy `local.env.example`, which documents each setting:
```sh
cp local.env.example local.env
```

| setting | default | what it does |
|---|---|---|
| `GITHUB_USER` | `git config github.user` | Your GitHub username, for `{user}` in `repos.txt` |
| `CODE_DIR` | `~/code/<name>` | Where the code repos are cloned |

A variable set in the environment wins over `local.env`.
When `CODE_DIR` is not the default, `pixi run bootstrap` gives Claude Code access to it in `.claude/settings.local.json` (also ignored by Git), or prints the lines to add if that file already exists.

#### HTTPS Instead of SSH

The URLs in `repos.txt` are usually SSH URLs (`git@github.com:...`).
If you use HTTPS with GitHub instead, have Git rewrite them, once per machine:
```sh
git config --global url."https://github.com/".insteadOf git@github.com:
```

### Intent: How the Codes Are Meant to Work

`intent/` is the project's current understanding of how its codes are meant to work and be used, and why.
You don't write it as a document: Claude adds to it whenever you explain something, answer a design question, or make an aside, in any session.
It starts as `intent/general.md` and splits into files by topic over time (`autostorage.md`, `kinetics.md`), indexed in `intent/README.md`.

- **Current, not a log.** A statement that is superseded is rewritten in place; the dated decisions are in the `VISION.md` decision log.
- **Attributed.** Where a reader needs to know whose a statement is, it says so: `(avcopan, 2026-11-30)`, by GitHub username.
- **Honest about conflicts.** Claude raises a new statement that contradicts an existing one with you, rather than silently replacing it. If the existing one is someone else's, it is never rewritten: both views are kept as an open question.
- **Converging.** Each file ends with "What isn't clear yet", a list of open questions. Claude asks one when it becomes relevant, and moves the answer into the body.

Claude reads the intent files before designing anything, so they are the best way to pass on how you think about the code.

### Planning: What Is Being Built and What Is Left

A project with a plan keeps it in these files:

| file | what it holds |
|---|---|
| `VISION.md` | What is being built and why: architecture, principles, names, and a dated decision log |
| `PLAN.md` | Open work only, starting with `## Now`, the steps currently open |
| `HISTORY.md` | Finished work, newest first: what was done, and how it differed from the plan |
| `guides/` | Step-by-step guides for single `PLAN.md` steps, one folder each: code skeletons and what to implement, each step with a check, and a tested prototype to look at when stuck |
| `PROMPT.md` | The seed prompt the vision and plan are written from; deleted once the plan exists |

None of them exist in a new project.
Run `/project-plan` in Claude Code, and it does the next thing the project needs:

| state of the project | what `/project-plan` does |
|---|---|
| No plan yet | **Gather:** asks about the goal and your responsibilities, takes stock of the code repos and reference material, and writes `PROMPT.md` for you to review |
| `PROMPT.md`, no plan | **Generate:** writes `VISION.md`, `PLAN.md` and `HISTORY.md` from the prompt (best in a fresh session) |
| An older `PLAN.md` or `TODO.md` | **Migrate:** sorts each item into open work, finished work, or decisions |
| A plan in place | **Status:** checks the open steps against the code, moves finished ones to `HISTORY.md`, and reports what is left and what isn't clear yet |
| You ask for a guide to a step | **Write a guide:** reads the code the step touches, asks for its design decisions, works the step out in a tested prototype, and writes a guide for you to implement from, with the prototype beside it as an answer key. Claude fills in docstrings and boilerplate on request, but you write the code |

From then on, Claude keeps the files current in every session: `PLAN.md` always shows what is left, and `HISTORY.md` what was done.

### Sharing a Project

To share a project with a collaborator:

1. **Give them access** to the project repo: put it under a GitHub organization, or invite them to your private repo.
2. **Use `{user}` lines** for the code repos you will both develop, with `upstream=` the original (see [Forks](#forks-one-line-for-everyone)).
   Keep fixed URLs for the repos only one of you works on, or that are only read.
3. **Send them this README.** They follow [Join an existing project](#join-an-existing-project).

Keep in mind what travels with the project and what doesn't:
- **The project repo travels:** `CLAUDE.md`, the rules, `intent/`, and the plan.
- **Your `~/.claude/CLAUDE.md` doesn't.** Keep only personal workflow there (editor, model choice, machines).
  A convention the project depends on, such as how code is written, tested or organized, goes in the project's `CLAUDE.md`, or in a file that `CLAUDE.md` `@`-imports.
  When Claude notices it is relying on a preference that only your global file gives, it suggests moving it.
- **Each person's clones and `local.env` don't.** Everyone has their own forks and code directory.

When the template is updated, one person runs `pixi run copier-update` and pushes; everyone else just pulls.

## Reference

### Files in a Project

| file | owner | what it does |
|---|---|---|
| `CLAUDE.md` | project | The project's own instructions for Claude |
| `repos.txt` | project | The code repos (see [Code repos](#code-repos)) |
| `README.md` | both | How to set up the project |
| `pixi.toml` | both | The Pixi workspace, with the `init`, `bootstrap`, `status` and `copier-update` tasks; add the project's own dependencies and tasks here |
| `.claude/rules/project.md` | template | The general rules for Claude: the layout, the code repos, intent, planning, and collaborators |
| `.claude/settings.json` | template | Gives Claude Code access to `~/code/<name>/`, and adds the one-line intent reminder to each message |
| `.agents/skills/project-plan/` | template | The `/project-plan` skill, and the skeletons of the planning and intent files |
| `.claude/skills` | template | A link to `../.agents/skills`, since Claude Code only reads `.claude/` |
| `local.env.example` | template | Documents `local.env` |
| `scripts/` | template | `init.sh`, `bootstrap.sh` (bootstrap and status), `copier-update.sh`, `conflicts.sh` |
| `local.env`, `.claude/settings.local.json` | you | Per-machine settings, ignored by Git |

The **project** owns its files after they are created: template updates never touch them.
The **template** owns its files: don't edit them, since your edits would conflict with template updates; put project-specific instructions in `CLAUDE.md` instead.
Files owned by **both** are merged on updates.

### Claude Code Access to the Code Repos

`.claude/settings.json` adds the code directory to [`permissions.additionalDirectories`](https://code.claude.com/docs/en/permissions) and lets Claude read and edit files there without asking.
Since it covers the whole directory, adding a code repo needs no change to the settings.
Claude Code applies these settings only after you accept the workspace trust dialog.
It doesn't load the `CLAUDE.md` files in those directories by itself, which is why the rules tell Claude to read each code repo's `CLAUDE.md`, `AGENTS.md` and `README.md`.

### Updating Against Template Changes

To pull in a new release of this template, run this in a clean working tree of the project repo:
```sh
pixi run copier-update
```
It moves the project to the latest release, and commits the update if there are no conflicts.
Otherwise it lists the conflicted files and the commands to finish.
Copier only asks the questions that the template added since the last update; to answer them without prompts (e.g. as an agent), pass `-d <key>=<value>` or `--defaults`.
To try out unreleased template changes, run `pixi run copier-update --vcs-ref=HEAD`.

#### Resolving Conflicts

Conflicts are written as inline `<<<<<<<` / `>>>>>>>` markers, and the files are also unmerged in the Git index, so the usual tools work: `git mergetool`, or `git checkout --ours <path>` (the project's version) and `git checkout --theirs <path>` (the new template's).
`git show :1:<path>` shows the old template's version.

- **Keep the project's own content:** the README body, and the dependencies and tasks the project added to `pixi.toml`.
- **Take the template's tooling:** `scripts/*.sh`, `.claude/rules/project.md`, `.claude/settings.json`, and `.agents/skills/`.
- **Don't hand-merge `pixi.lock`.** Resolve `pixi.toml`, then run `pixi lock` and stage the new lock.
  If `pixi.toml` itself has conflict markers, `pixi run` won't work, so run `./scripts/conflicts.sh` directly.
- **Read the [changelog](CHANGELOG.md)** entries between the old and new versions to see what each change is for.

Then finish with the commands that `pixi run copier-update` printed:
```sh
./scripts/conflicts.sh   # checks that no markers are left
git add --all
git commit -m "Update against template <version>"
```
To abort the whole update instead, run `git reset && git checkout . && git clean -d -i` (`git merge --abort` doesn't work here).

## Troubleshooting

| message or symptom | what to do |
|---|---|
| `repos.txt uses {user}, but GITHUB_USER is not set` | Run `git config --global github.user <your username>`, or set `GITHUB_USER` in `local.env` |
| `git clone` fails for a `{user}` line | Fork that repo on GitHub first (the `upstream=` URL on its line) |
| `Permission denied (publickey)` | Set up an SSH key with GitHub, or use [HTTPS instead of SSH](#https-instead-of-ssh) |
| `pixi run status` says `origin ... DIFFERS from repos.txt` | The clone came from a different fork than `repos.txt` gives you now, e.g. after changing `GITHUB_USER`. Fix it with `git remote set-url origin <url>` in that clone, or clone it again |
| `pixi run status` says `MISSING` | Run `pixi run bootstrap` |
| Claude asks for permission to read the code repos | Accept the workspace trust dialog (restart `claude` in the project repo). With a custom `CODE_DIR`, check `.claude/settings.local.json` |
| `copier update` fails with "Unknown revision" | The project was generated from a template with uncommitted changes. `copier recopy` regenerates it from the saved answers, overwriting local changes, so review the diff |

## Developing the Template

This section is for working on the template itself.
`template/` is what gets generated; the rest of the repo is its tooling.
[`CLAUDE.md`](CLAUDE.md) has the conventions.

### Set Up

After cloning the template repository, run once:
```sh
pixi run init
```
This installs the pre-commit hooks configured in [`lefthook.yaml`](lefthook.yaml).
They check for unresolved merge conflict markers, lint the shell scripts with [ShellCheck](https://www.shellcheck.net/) (`pixi run lint`) and the GitHub Actions workflows with [actionlint](https://github.com/rhysd/actionlint) (`pixi run workflows`), and then check that the working tree is clean.
Run them directly with `pixi run pre-commit`, and turn them off and on with `pixi run hooks off` and `pixi run hooks on`.
The [test workflow](.github/workflows/test.yml) runs them on GitHub Actions for every push.

### Test

There is no automated test, since the template is small.
To test a change, generate a scratch project from the working tree (including uncommitted changes) and try it out:
```sh
copier copy --vcs-ref=HEAD --defaults -d project_name=demo "$PWD" /tmp/demo
cd /tmp/demo
CODE_DIR=/tmp/demo-code pixi run init
```
To test `{user}` lines, also set `GITHUB_USER`: once to your own username and once to a collaborator's, with a different `CODE_DIR` each time.

### Release

The template is versioned and released in the same way as
[copier-pixi-python](https://github.com/avcopan/copier-pixi-python#releasing-the-template).
Describe your changes under the `[Unreleased]` heading of [`CHANGELOG.md`](CHANGELOG.md), then run:
```sh
pixi run release <new version number>
```
This stops if the `[Unreleased]` section is empty (`pixi run changelog-check`), then updates the version in `pixi.toml`, turns the `[Unreleased]` section into an entry for the new version, makes a release commit tagged with the version, and pushes both to GitHub.
The [release workflow](.github/workflows/release.yml) then runs the pre-commit hooks and posts the release on GitHub.
`pixi run copier-update` only picks up template changes once they are released.

## License

This project is licensed under the [MIT License](LICENSE).
