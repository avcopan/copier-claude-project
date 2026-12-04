---
name: project-plan
description: Set up and maintain this project repo's planning documents (PROMPT.md, VISION.md, PLAN.md, HISTORY.md, guides/, and the intent/ folder). Use when the user wants to start planning a project, gather resources for a plan, write or generate the plan, bring an older PLAN.md or TODO.md into this layout, see what is left to do, or write a guide for a plan step (code skeletons and steps for the user to implement).
---

# Project planning documents

A project is planned in four files at the root of the project repo, plus a `guides/` folder.
`.claude/rules/project.md` ("Planning documents") has the rules for keeping them up to date; this skill has the procedures.
Skeletons for all of them are in [`templates/`](templates/).

| file | what it holds |
|---|---|
| `PROMPT.md` | The seed prompt: scope, responsibilities, the resources to read, and what the vision and plan must contain. Deleted once the plan is generated; git keeps it |
| `VISION.md` | What is being built and why: architecture, principles, names, and a dated decision log |
| `PLAN.md` | Open and future work only, starting with `## Now` |
| `HISTORY.md` | Completed work, newest first |
| `intent/` | How the codes are meant to work and be used, and why: the current understanding, starting in `general.md` and split by topic or package over time, each file ending with "What isn't clear yet"; `README.md` indexes the files. Unlike the others it can exist without a plan; `.claude/rules/project.md` ("Intent doc") says how it grows |
| `guides/YYYY-MM-DD-short-slug/` | A guide for one `PLAN.md` step (the date it was written), a folder: `README.md` (code skeletons and the steps to implement, each with a check), a tested `prototype.py` with `prototype_test.py` (or the language's equivalent), and `data/` for saved program output the tests read |

## Pick the stage

Look at which files exist, tell the user which stage applies, and do that stage only.

| state of the repo | stage |
|---|---|
| No `PROMPT.md` and no `PLAN.md` | [Gather](#gather-write-promptmd) |
| `PROMPT.md` but no `PLAN.md` | [Generate](#generate-write-visionmd-planmd-and-historymd) |
| `PLAN.md` that isn't in the layout: no `HISTORY.md`, ticked boxes in it, no `## Now`, or a `TODO.md` next to it | [Migrate](#migrate-an-older-plan) |
| All in place | [Status](#status) |

[Write a guide](#write-a-guide-for-a-step) is the exception: do it when the user asks for a guide for, or to work out the details of, a `PLAN.md` step, whatever the other files say.
It needs a `PLAN.md` in the layout; migrate first if there isn't one.

In every stage, write the files and leave them uncommitted for the user to review.
Commit when they say so.
In a shared project, run `git pull --rebase` before you start, so you work from everyone's latest files (see "Working with collaborators" in `.claude/rules/project.md`).

## Gather: write `PROMPT.md`

The goal is a prompt that a fresh session could turn into a good vision and plan with no other context.

1. **Ask the user** for what you can't find out yourself: the goal, their own responsibilities in it, the deliverables and deadlines, what is out of scope, and decisions already made.
2. **Take stock of the resources.**
   - The code repos in `repos.txt`: read each one's `README.md`, `CLAUDE.md` and `AGENTS.md`.
   - The intent files (`intent/`), if there are any, and the material already in this repo (papers, proposals, notes, data descriptions).
   - A shared reference library, if your global instructions name one: read its index and note the parts that matter here.
3. **Find the gaps.** List the resources that would help but aren't on disk: papers, manuals, repos to clone, data, prior art, things to ask collaborators for.
   Help the user add them.
   Material for this project alone goes in this repo, with an index file.
   Material that other projects could use goes in the shared reference library, if there is one, following its own instructions.
   Whatever can't be added yet goes in the prompt as a resource still wanted.
4. **Write `PROMPT.md`** from [`templates/PROMPT.md`](templates/PROMPT.md).
   - Put the resources in a numbered "Read first" list, in the order to read them, with a path for each and the part that matters.
   - Prior art (old code, prototypes) goes last, to be read after forming a view from the requirements.
   - Say what the plan should contain, and list the questions it must raise with the user.
   - Don't list intent capture as a step for after something else (see "Intent doc" in `.claude/rules/project.md`); if the prompt mentions intent at all, it says "record answers and asides in `intent/` as they come".
5. Stop there. The user reviews and edits the prompt before the next stage.

## Generate: write `VISION.md`, `PLAN.md` and `HISTORY.md`

This works best in a fresh session, so the plan comes from the prompt and the resources, not from a long conversation.
If this session already holds a lot of other context, suggest starting a new one.

1. Follow `PROMPT.md`: read what it lists, in its order.
2. Write **`VISION.md`** from [`templates/VISION.md`](templates/VISION.md): the architecture and its rationale, the design principles, the names, and a decision log holding the decisions already made, each with its date, its status and, in a shared project, who made it.
3. Write **`PLAN.md`** from [`templates/PLAN.md`](templates/PLAN.md).
   - `## Now` holds the open steps of the first phase as a flat checklist.
   - Later phases have checkable steps, a deliverable, and a way to verify them.
   - Link to files instead of copying their text. Keep architecture and rationale in `VISION.md`.
   - Collect everything the user must answer under "Open questions", each with a recommendation and the phase it blocks.
4. Write **`intent/`** from [`templates/intent/`](templates/intent/) if it doesn't exist (`README.md` and `general.md`, plus a file per package or topic only where the prompt says enough to fill one): how the codes are meant to work and be used, as far as the prompt says, and what it leaves unclear under "What isn't clear yet".
   If it exists, add what the prompt says that it doesn't.
   Decision-log rows that shape it link to its sections.
5. Write **`HISTORY.md`** from [`templates/HISTORY.md`](templates/HISTORY.md), with a first entry for the work done so far: the project set-up and the resources gathered.
6. Update the project's `CLAUDE.md` if it describes these files, and finish by listing the open questions for the user.
7. Remind the user that `PROMPT.md` is deleted once they have reviewed the plan, since the plan is edited in place from then on.
   When they agree, delete it in its own commit, with a `HISTORY.md` entry that names the commit to recover it from (`git show <commit>:PROMPT.md`, where `<commit>` is the one before the deletion).
   Drop any line in `CLAUDE.md` that describes `PROMPT.md`.

## Migrate an older plan

Nothing may be lost: every item in the old files ends up in exactly one of the new ones.

1. Read the current `PLAN.md`, `TODO.md` (if any), `VISION.md` (if any), `CLAUDE.md`, and the git logs of this repo and of the code repos (for dates, versions and what was really done).
2. Sort every item:
   - **Open work** stays in `PLAN.md`. The steps open right now go under `## Now` at the top, including small chores from `TODO.md`.
   - **Finished work** goes to `HISTORY.md`, grouped into entries by unit of work, newest first.
     For each, say what now exists and how it differed from the plan.
     Check doubtful items against the repos instead of trusting a ticked box.
   - **Architecture, rationale and decisions** go to `VISION.md`. Create it if it is missing.
     Keep existing decision ids (such as `D3`), and fix references that cite them as part of `PLAN.md`.
   - **Open questions** become one list in `PLAN.md`, without the ones already decided.
3. Delete `TODO.md`, and `PROMPT.md` if there is one. Record the deletions in the new `HISTORY.md` entry, with the commit to recover each from (`git show <commit>:PROMPT.md`).
4. Update the references to these files in `CLAUDE.md` and elsewhere in the repo.
5. Check the result:
   - `grep -n '\[x\]' PLAN.md` finds nothing;
   - each item of the old files (`git show HEAD:PLAN.md`, `git show HEAD:TODO.md`) is in exactly one new file;
   - relative links resolve.

## Write a guide for a step

A guide turns one `## Now` step into a document the user follows to write the code themselves.
Its value is the skeleton (types, signatures, test stubs), so the user doesn't type boilerplate from memory, the detailed order of what to implement, so they spend their time on the real work, and a tested prototype: an answer key the user looks at when stuck, while going their own way.
It must outlive the session: write it to `guides/`, never only into Claude's plan file.
In plan mode, plan the guide itself, and write the file as the first action once the plan is approved.

1. **Pick the step.** Take the one the user names, or the `## Now` step marked to pick up next; ask if it is unclear.
2. **Read** the files and code the step names, the decision-log rows it cites, and the code repo's `CLAUDE.md`, `AGENTS.md` and `README.md`.
3. **Ask the user** for every design decision the step leaves open, each with a recommendation.
   Don't decide them yourself.
4. **Build the prototype first**, in `guides/<today>-<short-slug>/`: `prototype.py` and `prototype_test.py` (`prototype.rs` with its `#[cfg(test)]` module for Rust), the step's code worked out and tested, runnable against the code repo's environment.
   Whatever code Claude works out while writing the guide goes here, never only in the session.
   Check claims about outside programs by running them, and save the outputs the tests read (successful and failed runs) in `data/`.
   The prototype is an answer key, not a template: it may simplify (a local copy of a type the step changes), and it says where each piece goes in the code repo.
5. **Write `guides/<today>-<short-slug>/README.md`** from [`templates/GUIDE.md`](templates/GUIDE.md), with the skeletons and stubs taken from the prototype.
   Name the folder like the reference library's files: lowercase, hyphens, ASCII.
   - Near the top, link the prototype and say how to run its tests.
   - When the step borrows from prior art, say what to take and what to leave out, with file and line.
   - Code first: for each step, fenced code with the skeleton to start from (definitions, signatures with docstrings, test stubs with `todo!()`/`...` bodies), then what to implement and the edge cases. Don't write the implementation itself into the README.
   - Within a step, give the detailed order: numbered items, each saying whether it is boilerplate or the step's core, with its stub and its test, including the concrete values the test checks.
   - Say why a rule holds when it isn't obvious (a measured behavior of a program, a decision), and link where it is recorded.
   - Keep steps small, each ending in a **Check** the user can run.
   - A `## Progress` checklist at the top tracks the steps and says what is **Next**, so a new session can resume.
   - No drills. Add a `## Reading` only for material that is highly relevant (for example one section of a paper); the user wants to get to the implementation quickly.
   - Don't write a decisions section: the decisions go in the code and prose, and into the `VISION.md` decision log at the end.
   - Never schedule intent capture as a step: answers and asides go in `intent/` as they come, as the rules say.
6. **Link it** from the `PLAN.md` step ("follow [the guide](guides/<folder>/README.md)"), and remove from the step the open decisions it settles.

While the user implements, fill in what they ask for (docstrings, derives, imports, repetitive tests) and review on request, but don't rewrite their code.
A guide written before this layout (a single `.md` file) becomes a folder (`git mv` it to `<slug>/README.md` and fix the links to it) when a step of it is next worked on, and gets its prototype one step at a time.
When work stops part-way, update **Next** in `## Progress`: the branch, any WIP commit, and the next action.
When the step is finished, its `HISTORY.md` entry links to the guide, and the file is kept.

## Status

1. Check `## Now` against reality: for each step, look at the repos (and package indexes, if a step is a release) to see whether it is in fact done.
2. Move finished steps to `HISTORY.md`, as the rules describe, linking each step's guide if it has one.
3. When `## Now` is empty, promote the next phase's steps into it.
4. Report what is left: the `## Now` list, then the open questions that block it, then the questions under "What isn't clear yet" in each intent file.
