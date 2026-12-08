# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

## [0.1.3] - 2026-12-08

### Added

- `pixi run release` (this template repo's own release) stops if `CHANGELOG.md` has no entries under `[Unreleased]` (the new `changelog-check` task, `scripts/changelog-check.sh`), before it changes anything. Before, an empty `[Unreleased]` became an empty version entry and empty GitHub release notes. Generated projects aren't versioned, so they don't change.

## [0.1.2] - 2026-12-04

### Changed

- A guide is a folder, `guides/YYYY-MM-DD-slug/`: its `README.md`, and a tested prototype (`prototype.py`, `prototype_test.py`, saved program outputs in `data/`) that Claude builds first and the user consults as an answer key when stuck. The README gives each step's detailed order (items marked boilerplate or core, each with its stub and a test with concrete values), what to take from prior art and what to leave out, and why non-obvious rules hold. A single-file guide becomes a folder when a step of it is next worked on

## [0.1.1] - 2026-11-30

### Changed

- Claude records more context in `intent/`, and records it sooner. In a 2026-11-30 session an analogy the user gave mid-question went unrecorded: a handoff prompt had scheduled intent capture for after the decisions, the trigger didn't obviously cover an analogy, and nothing reminded Claude mid-turn. Now the "Intent doc" rule covers hypotheses, analogies, worked examples, rules of thumb and physical or chemical intuitions as well as decisions (marked proposed until decided), and has them recorded before answering, as the turn's first edit. A prompt for a later session (and the `project-plan` skill's `PROMPT.md` and guides) never lists intent capture as a later step. A `UserPromptSubmit` hook in `.claude/settings.json` adds a one-line reminder to each message

## [0.1.0] - 2026-11-30

### Added

- Per-person forks: `{user}` in a `repos.txt` URL (and in `upstream=`) is replaced by `GITHUB_USER`, so each collaborator clones their own fork from the same line. `GITHUB_USER` comes from the environment, else `local.env`, else `git config github.user`; if it isn't set, `pixi run bootstrap` stops with an error for those lines instead of cloning someone else's fork. An `upstream=` that resolves to the repo's own URL is skipped
- `local.env` (gitignored, documented in the new template-owned `local.env.example`) holds the per-machine `GITHUB_USER` and `CODE_DIR`. For a non-default code directory, `pixi run bootstrap` writes `.claude/settings.local.json` giving Claude Code access to it (or prints the lines to add if the file exists)
- `pixi run status` prints the resolved `GITHUB_USER` and flags a clone whose `origin` differs from `repos.txt`; `pixi run bootstrap` warns about it
- A "Working with collaborators" section in `.claude/rules/project.md`: `git pull --rebase` before editing the planning or intent files and before pushing, stage only your own files, push code branches to your fork and open pull requests against `upstream`, and keep the conventions the project depends on reachable from the project, not only from one person's `~/.claude/CLAUDE.md`
- A "Joining this project" section in the generated README

### Changed

- Pushing code repos: Claude pushes a feature branch after committing, but pushes `main` only when the user asks for that push, and never force-pushes or releases (before, the user decided every push)
- Intent statements and decisions are attributed by GitHub handle (`(<name>, YYYY-MM-DD)`) instead of `(the user, …)`. A new statement that contradicts someone else's doesn't rewrite it: both views are kept as an open question under "What isn't clear yet"
- The rules no longer assume `~/proj/<name>` and `~/code/<name>`: they speak of this repo and the code directory
- The README explains how the template works, how to share a project, and how to resolve update conflicts

### Removed

- The rules' and the `project-plan` skill's references to a private reference library at `~/proj/ref` (the shared reference library is read only if your global instructions name one), and the pointer to its notes on resolving update conflicts (now in the README)

## [0.0.9] - 2026-11-30

### Changed

- The intent doc is always an `intent/` folder: `README.md` (an index naming the packages each file touches) and `general.md`, a catch-all for anything without a clearer home, so no aside is skipped for lack of a file. Files are split out of it by topic over time, named after the importable package (`autostorage.md`, or `autoengine-es.md` for a subpackage) or, for a concept or several packages, after the topic. The single-file `INTENT.md` is gone, and the skill's skeletons are `templates/intent/README.md` and `templates/intent/general.md`. A project with an `INTENT.md` moves it to `intent/general.md` and adds the README

## [0.0.8] - 2026-11-30

### Added

- An intent doc: `INTENT.md` (or an `intent/` folder, one file per code, for a project spanning several codes) holds the current understanding of how the project's codes are meant to work and be used, and why. A new "Intent doc" section of `.claude/rules/project.md` tells Claude to read it before designing, to update it whenever an answer or aside says how a code is meant to work, to raise contradictions, and to keep a "What isn't clear yet" list of open questions. The `project-plan` skill has its skeleton (`templates/INTENT.md`), writes it in the Generate stage, reads it in Gather, and lists its open questions in Status

## [0.0.7] - 2026-11-20

### Added

- `pixi run init`: sets up a new project once after `copier copy` (`pixi install`, `git init -b main`, the initial commit, `pixi run bootstrap`), then prints the `git remote add origin` and `git push -u origin main` commands. It skips the Git steps in an existing repo and warns when the Git identity is not set

### Changed

- New question `github_org_name` (no default), used for the remote URL that `pixi run init` prints. Existing projects are asked for it on `copier update`
- The message after `copier copy` now points to `pixi run init`

## [0.0.6] - 2026-11-18

### Changed

- Step walkthroughs are now step **guides** in `guides/`: code skeletons (types, signatures, test stubs) and the steps for you to implement, each with a check, plus a `## Progress` checklist that replaces "Where I left off". The "Walk through a step" stage of `project-plan` is now "Write a guide for a step", and `templates/WALKTHROUGH.md` is now `templates/GUIDE.md`. Drills are dropped, readings are only for highly relevant material, and there is no decisions section
- Skills live in `.agents/skills/` (the agent-neutral location); `.claude/skills` is a symlink to it (`_preserve_symlinks: true` in `copier.yml`), because Claude Code only reads `.claude/`

### Migration

Projects made from an earlier version, before `copier update`:

1. `git mv walkthroughs guides` and fix the links to it (`grep -rn walkthrough`).
2. `git rm -r .claude/skills` and commit (copier can't replace a real folder with the symlink).
3. Run `pixi run copier-update`. It deletes the new skill files through the symlink, so restore them: copy `template/.agents/skills` from the template clone into `.agents/skills/`.

## [0.0.5] - 2026-11-13

### Added

- Step walkthroughs: `walkthroughs/YYYY-MM-DD-short-slug.md`, a detailed how-to for one `PLAN.md` step, linked from the step while it is open and from its `HISTORY.md` entry once done
  - A "Walk through a step" stage in the `project-plan` skill, which reads the code the step touches, asks for its design decisions, and writes the walkthrough from a new `WALKTHROUGH.md` skeleton
  - The `walkthroughs/` folder and its lifecycle in the "Planning documents" section of `.claude/rules/project.md`

### Changed

- `PROMPT.md` is deleted once the plan has been generated and reviewed, instead of being kept with a status line: the Generate stage of `project-plan` reminds you to delete it, the Migrate stage deletes it, and a `HISTORY.md` entry names the commit to recover it from

## [0.0.4] - 2026-11-11

### Added

- A planning workflow for projects, built on four files: `PROMPT.md` (the seed prompt), `VISION.md` (architecture and decision log), `PLAN.md` (open and future work only, starting with `## Now`), and `HISTORY.md` (completed work, and how it differed from the plan)
  - A `project-plan` skill (`/project-plan`) in `.claude/skills/`, which gathers resources and writes `PROMPT.md`, generates the vision and plan from it, migrates an older `PLAN.md` or `TODO.md` to this layout, and reports what is left to do
  - A "Planning documents" section in `.claude/rules/project.md`, which has Claude move each finished step from `PLAN.md` to `HISTORY.md`

## [0.0.3] - 2026-11-09

### Added

- An optional `upstream=<url>` field in `repos.txt`, for forks: `pixi run bootstrap` adds it as the `upstream` remote (also to existing clones that lack one, never changing an existing one), and `pixi run status` shows it and flags a missing or different one

## [0.0.2] - 2026-11-07

### Added

- A rule in `.claude/rules/project.md` to keep each code repo's `CLAUDE.md` standalone, with facts about the workspace kept in the project repo

## [0.0.1] - 2026-11-07

### Added

- Initial release of the template, generating Claude Code project repos with:
  - A `repos.txt` manifest of code repos, and `pixi run bootstrap` / `pixi run status` to clone them into `~/code/<project_name>/` and show their state
  - `.claude/settings.json`, which gives Claude Code access to `~/code/<project_name>/`
  - `.claude/rules/project.md`, with instructions for Claude on the project layout, and a `CLAUDE.md` for project-specific instructions
  - A minimal Pixi workspace, and `pixi run copier-update` for template updates
