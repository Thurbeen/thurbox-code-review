# thurbox-code-review: the guide

Everything the [README](../README.md) leaves out: where the mod sits, how it
behaves, why, and how to work on it.

## What it installs

One pane, `review` (`plugins/40_review.lua`), in thurbox's `center` switch
slot beside thurbox's own agent pane. The review itself lives in `lib/`.
Nothing of thurbox's is replaced or edited:

- the bundled `mods/20_agent.lua` keeps loading, so Agent and Shell are always
  the ones your thurbox ships;
- `mod install` is the only step, and `mod remove review` leaves the stock
  interface;
- the `run` grant is made to the review pane's own file.

In a switch slot one occupant shows at a time. The agent pane is the default;
the review is an alternate, reached with `F7`, the **Review** pill in the
action band, or `Ctrl+P`. `Ctrl+H` / `Ctrl+L` stop once on the slot, on the
agent, and never on the review. `F7` and `Esc` in the review go back to the
pane you came from.

The review's top border carries the same toggle and chips as the agent pane's,
in the same columns, so it reads as a third tab. When the pane is narrow it
drops the key hints first, then Shell, and always keeps Review:

```text
agent   ┏ ◀ F9 ━ Agent ━ Shell · F8 ━━━━━━━━━━━━━━━━ ▸ weather (claude) [feat/x] [Idle] ┓
review  ┏ ◀ F9 ━ Agent ━ Shell · F8 ━ Review · F7 ━━━━━━━━━━━━━━━━━━━━━━━ ▸ main..HEAD ┓
```

`Agent` and `Shell` there run the agent pane's own `terminal.agent` and
`terminal.shell` actions.

## Focus

The review says whether it has the keys the way every thurbox pane does:

| cue | focused | unfocused | survives no colour |
|---|---|---|---|
| border glyphs | thick `┏━┓┃`, and `━` between the chips | thin, rounded `╭─╮│` | yes |
| title | ` ▸ Title `, bold, on a filled badge | ` Title `, plain | yes |
| colour | `border_focused` | `border_unfocused` | no |

The title badge is the range under review (` ▸ main..HEAD `). The chips say
which view is up, not which pane has the keys, so the active one is the neutral
selection pair and the others are muted text. Every colour is a theme role, so
all 36 palettes restyle it.

## Upgrading from v0.2 or v0.3, the agent pane fork

v0.2 and v0.3 installed `plugins/20_agent.lua`, a copy of the agent pane, and
`mods.toml` still names that file. After `mod update` there is nothing at that
path to load. Remove the old entry by its file and install again:

```bash
thurbox-cli mod remove thurbox-code-review/plugins/20_agent.lua
thurbox-cli mod install git+https://github.com/Thurbeen/thurbox-code-review
```

If you deleted the bundled `mods/20_agent.lua` as the old README said, bring
it back: `Ctrl+,` → `]` → `mods/20_agent.lua` → `r`. Notes, the four view
settings (now under the `review` pane) and a `run` grant belong to a file, so
they do not carry over.

v0.1.0 installed `plugins/40_review.lua`, the same file as now: `mod update`
is enough.

## Troubleshooting

**`F7` does nothing.** Run `thurbox-cli mod check`.

- no `review` in `loaded` — the pane is off. Turn it on in `Ctrl+,` → `]`.
  A load error shows on its row there, and in `thurbox-cli mod list`.
- `agent` twice — a v0.2 or v0.3 entry is still installed. See
  [Upgrading](#upgrading-from-v02-or-v03-the-agent-pane-fork).
- no `agent` — the bundled agent pane was deleted. `Ctrl+,` → `]` →
  `mods/20_agent.lua` → `r`.
- an older thurbox — `thurbox-cli version` below 3.38.0. Upgrade thurbox.

**`F7` does something else.** Another mod declares `f7` too, and `mod check`
names it. Rebind either action in `ui.json` `bindings`, or in `F1`. The Review
pill and `Ctrl+P` reach the review whatever `F7` does.

## Keys in detail

The [README](../README.md#keys) lists them. They are scoped to the review
pane, so the agent's terminal never sees them claimed. `F1` and `Ctrl+P` list
every one under `review`.

**Scrolling moves the view, not only the cursor.** The wheel scrolls and leaves
the cursor where it is until the view would leave it behind; the page and
half-page keys carry the cursor with the view, so it keeps its place on screen.
Every offset stops at the diff's ends — the last row sits on the last line, never
above blank space. A jump (`⇥`, `[` `]`, `n`, a click in the list) puts what you
asked for on the **first** line rather than wherever the view happened to reach
it. A line cut by the edge ends in `›`, starts with `‹` once you have scrolled
right, and the footer offers `h/l pan` while one is on screen.

The wheel over the changed-files list scrolls the list alone, so a long list can
be read without moving the diff; the next move of the diff brings the list back
to the file you are in.

Half pages are `d`/`u`, as in `less`, not Vim's `Ctrl+D`/`Ctrl+U`: those two are
thurbox's global delete-session and restore chords.

`r` is refresh rather than v1's mark-reviewed, because `r` is refresh in every
other pane and a chord that means two different things depending on where you
are standing is worse than one spelled differently here. Marking is `m`.

`v`, `w`, `f` and the syntax switch are the **same** four settings you see in
`Ctrl+,`, under the review pane as `side`, `wrap`,
`files` and `syntax` — the key writes the setting rather than
shadowing it, so the modal always shows what the keys did and resetting it there
works.

## Choosing what to review

`t` opens v1's picker: **the branch** (`base..HEAD`), the **working changes**
(uncommitted), or **one commit**. It opens on the row you are already looking at,
so `t ↵` changes nothing.

The kernel computes exactly one of those — the branch when a session has a base,
the working changes when it does not. The rest are asked for by running `git`,
which is why the review pane declares one capability:

```lua
capabilities = { "run" },
```

**Untrusted, everything else still works.** `run` is simply absent until you
grant it ([Capabilities](../README.md#capabilities)), and without it the review draws the kernel's diff —
`t` still opens, and names the choices it cannot serve rather than hiding them.
**Nothing is run until you open the picker**, and nothing at all for the target
the kernel already has.

**Uncommitted means uncommitted, including files git has never seen.** `git diff
HEAD` does not show an untracked file, and writing new files is most of what an
agent does — so a working diff without them is the wrong answer to the question
the target is asking. Each one is diffed against nothing (`--no-index`), which
costs a process apiece, so the walk stops at 200 and says how many it did not
reach. Ignored files stay out, and the repository is never written to: the
one-process alternative (a scratch `GIT_INDEX_FILE` plus `git add -A`) puts loose
objects in the repo you are reviewing, every few seconds, while an agent edits in
it.

The kernel's own working diff — what a session with **no base branch** shows by
default — includes untracked files the same way, with a cap of its own. Past
either cap, the banner says how many untracked files are not listed.

Two sources for one diff is a real cost and the review does not pretend
otherwise:

- **The cap differs.** The kernel cuts a body at 4 MiB; a run's output is cut at
  256 KiB. The banner names whichever one applied, so "the first 256 KB git
  printed" and "4.0 of 21.1 MB" are two different sentences on purpose.
- **The file list is never cut with the body.** One `--numstat --raw -M -z`
  gives the complete list whatever the patch cost — the same split the kernel
  made in `962aef7`, for the same reason.
- **A cut capture is trimmed to a line.** The kernel cuts on a line boundary and
  a capture does not, so the half line goes rather than being parsed as an
  addition of a line that does not exist.

`KERNEL-GAPS.md` §4 has the shape a kernel-side `DiffStore` keyed on
`(session, target)` would take, and what it would fix that this cannot.

## Not pure

The review parses a large diff a bite per render, and a pure pane is not
rendered again until something it read changes, so the review pane is not
`pure`. It renders only while it is the slot's visible occupant.
`MEASUREMENTS.md` has the cost.

## The one rule

**One logical diff row is one selectable unit.** Wrapping expands *visual* rows
only; the cursor, the scroll anchor, the scrollbar thumb and every hitbox stay
indices into one flat logical list. That is v1's rule and it is what makes a
comment anchor mean anything later. `lib/rows.lua` is the only file that knows a
row can occupy more than one line — deliberately, because the moment those two
ideas share a variable the rule is gone.

## How it is built

`plugins/40_review.lua` draws the chips on the top border and hands the render,
keys and clicks to `lib/review.lua`. The review puts its key hints on the bottom
border and its scrollbar on the right border column, both overlays of the same
kernel frame, so they cost no content row or column. A review that throws is
drawn as an error inside its own frame; the agent pane is a different mod and
keeps working.

Two shapes inside the frame, which is design.md **D2**:

- the **changed-files list is a tree** — `text` rows carrying `id` and
  `role = "row"`, so they are selectable, clickable and decoratable by a pane
  that has never heard of this one;
- the **diff body is a surface** — cells positioned by character measurement
  against the width the kernel resolved, so wrapping, horizontal scrolling and
  colouring are decisions this mod makes from `ctx.width`.

**D3 held: the body needed no new node kind**, and side-by-side is the proof
rather than the exception. Two columns with one selectable row spanning both are
two run-groups and a divider inside one line of cells — the mod owns the
geometry, so the arithmetic is its own. Everything here is `text`, `box` and
`surface`. There are still four, and `tests/run.sh --render` asserts it
mechanically.

The body is **clickable** without per-line identity: a click on a node with no
`id` reaches the pane in the pane's own coordinates, and the review resolves it
to a logical row from the map it drew — which it can, because it decided where
every row went. The body deliberately carries **no** `id`: a wheel report is in
the coordinates of the identified node under the pointer and does not say which
node that was, so an identified body and an identified file row reported the same
numbers. `KERNEL-GAPS.md` §8 has the one-field fix.

Colour is roles only — `diff_added`, `diff_removed`, `diff_added_bg`,
`diff_removed_bg`, `branch_name`, `selection_*` — so the review is themed by all
36 presets, and by any theme you wrote, without this file knowing they exist.

**The code is coloured too**, by a small language-agnostic lexer in
`lib/syntax.lua` — comments, strings, numbers, keywords and capitalised names.
With it on, the add/remove signal moves entirely to the **sign column and the
row's background tint** and the foreground belongs to the code, because a line
cannot carry two meanings in one colour. It costs about 0.75 of one instruction
batch per frame and does not grow with the diff, since only the visible lines are
ever lexed. Turn it off in `Ctrl+,`.

There is no syntax palette to draw on — no `syntax_keyword` — so the classes
borrow roles that already exist, mapped exactly as v1 mapped them. The cost of
that is real and worth knowing: on a theme where `branch_name` and `diff_added`
resolve to the same colour, a string inside an added line matches its `+` sign.

The parser is **incremental**: it reads a bounded number of lines per frame and
the review draws what exists so far. `MEASUREMENTS.md` records why, and what was
measured to pick the number.

Five states, each drawn differently, because the kernel is explicit that they
must be distinguishable:

| | |
|---|---|
| no entry in `thurbox.diffs` | `⠴ Asking for the diff…`, animated |
| `pending` | `⠦ Building diff…` + the range, animated |
| `failed` | the kernel's own reason, in the `danger` role |
| `ready`, no files | a **static** `No changes` + the range that was diffed |
| `truncated` | a banner counting what is missing — "77 of 400 changed files are shown (4.0 of 21.1 MB)" |

The first two move and the fourth does not, which is what the eye actually
reads. A slow diff must never look like a clean worktree.

## What is missing, and why it is missing rather than faked

**Comments and review marks do not persist.** The kernel still has the storage
v1 used — `storage::review`, `review_comments` and `review_marks`, schema v38,
keyed on the write-once `sessions.base_branch` — but none of it is published to
Lua and there is no command to write one. `m` keeps its marks in `state`, which
survives a reload and **not** a restart; the footer calls them "seen" rather than
"reviewed" for that reason.

`KERNEL-GAPS.md` states the exact read and command that would close comments, and
the smaller gaps ranked by what using the review actually made me want.

## Notes

Press `c` on a line and type. `⇥` cycles the classification (issue / suggestion /
note / praise), `↵` saves, `esc` discards. `s` writes a note about the review
rather than a line. Notes appear as rows in the diff under what they are about —
one row each, selectable like any other — so `↵` on one edits it and `x` deletes
it. `e` sends them all to the session's agent — and once there is a note, the
footer offers `e send` beside `c note` rather than last, where a narrow pane
trimmed it — in the markdown v1 sent:

```markdown
# Code review

## src/one.lua
- **[Issue]** (new:12) this needs a test
- **[Note]** (file) worth splitting up

## Summary
- **[Praise]** clean change overall
```

**Notes are lost when thurbox quits.** They survive an `F10` reload and not a
restart, because `state` — the mod store — is an in-memory map the kernel
never writes to disk, whatever the docs used to say. The review tells you so on
the line where you are typing, not only here.

That is the sitting they are for: read a diff, note what you find, send it. The
**sending** is not provisional — `command("send", …)` has always worked. Durable
notes need the kernel to persist mod state, or to publish the
`review_comments` table it already carries; `KERNEL-GAPS.md` §1 has both shapes,
and the general one is the better ask. If it lands, these notes stop evaporating
without the review changing.

## Marking and folding are two things

A file is collapsed when `reviewed XOR override` — v1's rule, kept exactly.
Marking a file seen folds it, because the point of marking it is that you are
done; `↵` then flips the override, so you can **peek into a file you have marked
without unmarking it**, or fold one you have not. Both states are on the header
at once: `✓` is seen, the chevron is folded.

```text
 ▾M src/one.lua  +4 -2      seen? no    folded? no
✓▸M src/one.lua  +4 -2      seen        folded (marking did it)
✓▾M src/one.lua  +4 -2      seen        peeked into, still seen
```

Folding filters whichever list is in force, so it composes with side-by-side
rather than being a third view of the diff.

## Absent because there is nothing, or because it has not happened yet

One rule, in three places, and worth stating because the second and third read as
inconsistency otherwise:

| | |
|---|---|
| the kernel | `ready` with no files is "nothing changed"; `pending` is "not yet". One is a static line, the other animates |
| the file list | a file whose **patch was cut** is muted and not a click target — there is nothing behind it. A file the **parse has not reached** stays clickable, and the click is honoured the moment it arrives |
| a binary file | listed with **zero** counts rather than dropped: it changed, and `--numstat` simply has nothing to count |

The middle row is the one that bites. The kernel lists every changed file and caps
only the patch, so on a large diff the list is complete while the body is not —
the banner says which ("the patch is capped: 77 of 400 changed files are shown").
Those extra files are real and reachable: **the list has a cursor of its own**,
and `⇥` walks it. Where the body can follow it does, and the two stay in step;
where it cannot, only the list moves and lands on a muted row. Any movement of
the body puts the list back to following it, so the two can never silently
disagree. `m` marks whatever the list is on, so a file you had to read elsewhere
can still be ticked off.

## Developing

```bash
# The Lua tests need thurbox's `ui/` at the tag CI pins:
# git -C <thurbox> archive v3.38.0 ui thurbox.yml | tar -x -C <dir>
export THURBOX_REPO=/path/to/that/dir

selene . && stylua --check .  # the sandbox contract, statically
tests/run.sh                  # the pure modules, under a real Lua
tests/run.sh --render         # the review's node tree
tests/run.sh --measure        # the cost, in the kernel's own unit
tests/e2e/review.sh           # install, F7, the ring, the palette, remove
demo/record.sh                # demo.gif and demo.mp4 into .demo/
```

`.publish.yaml` declares the same checks as the gate, and CI runs them against
the pinned thurbox tag. The vendored `thurbox.yml` must match the tag's; CI
says so when it drifts.

`tests/e2e/review.sh` runs a real `fleet` on `runtime-mux` and a real thurbox
in a private tmux server, under a throwaway HOME, with a stub agent whose
worktree has an uncommitted change. It installs a commit of the working copy
with `git+file://` and checks: `mod check` loads `agent` once and `review` once
with no chord or slot warning; the bundled agent pane is untouched; `F7` opens
the review and `F7` and `Esc` leave it; `Ctrl+H` / `Ctrl+L` never stop on it;
every action is listed for the palette and `review.open` (`F7`) is the only
global one; and
`mod remove review` gives back the stock list. `THURBOX_BIN=<dir>` names the
release binaries to use.

Three layers, because each catches what the one below cannot:

- **`mod check`** loads the interface but never calls `render`, so it cannot
  tell a pane that draws from a pane that throws.
- **`tests/run.sh --render`** calls `render` against a faked snapshot and
  asserts on the node tree. A screenshot shows *what* was painted; this shows
  *why*.
- **`tests/e2e/review.sh`** is where the things only a real kernel decides are
  asserted: focus, the ring, the registry and install.

The demo is a release asset, never a file in git. `demo/record.sh` installs
the working copy (or `SRC=<checkout>`) in the same sandbox, drives thurbox
with tmux keys (vhs cannot send `F7`), captures the pane with its colours each
tick into an asciicast, and renders `demo.gif`, `demo.mp4` and a PNG still of
each step with agg and ffmpeg into the git-ignored `.demo/`. The README links
the latest release's `demo.gif` and `demo.mp4`, so each release must carry
both.
