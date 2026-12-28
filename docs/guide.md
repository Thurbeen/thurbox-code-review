# thurbox-code-review: the guide

What the [README](../README.md) leaves out: where the pane sits, how the review
behaves, and how to work on it.

## What it installs

One pane, `review` (`plugins/40_review.lua`), in thurbox's `center` slot
beside thurbox's own agent pane. The review lives in `lib/`. Nothing of
thurbox's is replaced or edited:

- the bundled `mods/20_agent.lua` keeps loading, so Agent and Shell are the
  ones your thurbox ships;
- `mod install` is the only step, and `mod remove` gives back the stock
  interface;
- the `run` capability belongs to the review pane's own file.

The `center` slot is a switch slot: one occupant shows at a time. The agent
pane is the default and the review is an alternate, reached with `F7`, the
**Review** pill in the action band, or `Ctrl+P`. `Ctrl+H` / `Ctrl+L` stop on
the slot once, on the agent pane, and never on the review. `F7` and `Esc` in
the review go back to the pane you came from.

The review's top border has the same toggle and chips as the agent pane's, in
the same columns. When the pane is narrow it drops the key hints first, then
Shell, and always keeps Review:

```text
agent   ┏ ◀ F9 ━ Agent ━ Shell · F8 ━━━━━━━━━━━━━━━━ ▸ weather (claude) [feat/x] [Idle] ┓
review  ┏ ◀ F9 ━ Agent ━ Shell · F8 ━ Review · F7 ━━━━━━━━━━━━━━━━━━━━━━━ ▸ main..HEAD ┓
```

The `Agent` and `Shell` chips run the agent pane's own `terminal.agent` and
`terminal.shell` actions.

## Focus

The review shows whether it has the keys the same way thurbox's panes do:

| Cue | Focused | Unfocused | Survives no colour |
|---|---|---|---|
| border glyphs | thick `┏━┓┃`, and `━` between the chips | thin, rounded `╭─╮│` | yes |
| title | ` ▸ Title `, bold, on a filled badge | ` Title `, plain | yes |
| colour | `border_focused` | `border_unfocused` | no |

The title badge is the range under review (` ▸ main..HEAD `). The chips say
which view is up, not which pane has the keys: the active chip uses the
selection colours and the others are muted text. Every colour is a theme role,
so every thurbox theme restyles the pane.

## Upgrading from v0.2 or v0.3, the agent pane fork

v0.2 and v0.3 installed `plugins/20_agent.lua`, a copy of the agent pane, and
`mods.toml` still names that file. After `mod update` there is nothing at that
path to load. Remove the old entry by its file and install again:

```bash
thurbox-cli mod remove thurbox-code-review/plugins/20_agent.lua
thurbox-cli mod install git+https://github.com/Thurbeen/thurbox-code-review
```

If you deleted the bundled `mods/20_agent.lua` as the old README said, bring
it back: `Ctrl+,` → `]` → `mods/20_agent.lua` → `r`. Notes and the four view
settings belonged to the old file, so they do not carry over; the settings are
now under the `review` pane.

v0.1.0 installed `plugins/40_review.lua`, the same file as now, so
`mod update` is enough.

## Troubleshooting

**`F7` does nothing.** Run `thurbox-cli mod check`.

- no `review` in `loaded`: the pane is off. Turn it on in `Ctrl+,` → `]`. A
  load error shows on its row there, and in `thurbox-cli mod list`.
- `agent` twice: a v0.2 or v0.3 entry is still installed. See
  [Upgrading](#upgrading-from-v02-or-v03-the-agent-pane-fork).
- no `agent`: the bundled agent pane was deleted. `Ctrl+,` → `]` →
  `mods/20_agent.lua` → `r`.
- `thurbox-cli version` below 3.38.0: upgrade thurbox.

**`F7` does something else.** Another mod binds `f7` too, and `mod check`
names it. Rebind either action in `ui.json` `bindings`, or in `F1`. The Review
pill and `Ctrl+P` reach the review whatever `F7` does.

## Keys in detail

The [README](../README.md#keys-and-palette-actions) lists them. Every key but
`F7` is scoped to the review pane, so the agent's terminal keeps all its
letters. `F1` and `Ctrl+P` list every action under `review`.

The wheel scrolls the view and leaves the cursor where it is until the view
would leave it behind. The page and half-page keys move the cursor with the
view, so it keeps its place on screen. Scrolling stops at the diff's ends: the
last row sits on the last line, never above blank space. A jump (`⇥`, `[` `]`,
`n`, a click in the list) puts its target on the first line. A line cut by the
edge ends in `›` and starts with `‹` once you have scrolled right, and the
footer shows `h/l pan` while one is on screen.

The wheel over the changed-files list scrolls the list alone, so a long list
can be read without moving the diff. The next move of the diff brings the list
back to the file you are in.

Half pages are `d`/`u`, as in `less`. `Ctrl+D` and `Ctrl+U` are thurbox's
global delete-session and restore chords.

`r` recomputes the diff, as `r` refreshes in other panes. Marking a file seen
is `m`.

`v`, `w`, `f` and the syntax switch write the four settings under the review
pane in `Ctrl+,`: `side`, `wrap`, `files` and `syntax`. The settings modal
always shows what the keys did, and resetting a setting there works.

## Choosing what to review

`t` opens a picker: the branch (`base..HEAD`), the working changes
(uncommitted), or one commit. It opens on the target already shown, so `t ↵`
changes nothing.

thurbox computes one of those: the branch when a session has a base branch,
the working changes when it does not. The others come from running `git`,
which is why the review pane declares the `run` capability. The other one,
`sessions`, lets `e` send your notes to the session's agent:

```lua
capabilities = { "run", "sessions" },
```

thurbox grants both when the pane loads. Without `run`, the review still draws
thurbox's diff, `t` still opens, and the targets it cannot build are marked
`needs run`. Nothing runs until you open the picker, and nothing runs for the
target thurbox already computes.

The working changes include files git has never seen. `git diff HEAD` does
not show an untracked file, and new files are most of what an agent writes.
Each untracked file is diffed against nothing (`--no-index`), one process per
file, so the walk stops at 200 and the banner says how many it did not reach.
Ignored files stay out, and nothing is written to the repository.

thurbox's own working diff, which a session with no base branch shows by
default, includes untracked files the same way, with its own cap of 200. Past
either cap, the banner says how many untracked files are not listed.

The two sources differ in three ways:

- **The cap.** thurbox cuts a diff at 4 MiB; a `run` output is cut at 256 KiB.
  The banner names the one that applied: "4.0 of 21.1 MB" for thurbox's,
  "the first 256 KB git printed" for a `run`.
- **The file list.** It is never cut with the body. One `--numstat --raw -M -z`
  gives the complete list whatever the patch cost.
- **The cut.** thurbox cuts on a line boundary and a `run` capture does not, so
  the review drops the half line rather than parse it as an added line.

[KERNEL-GAPS.md](../KERNEL-GAPS.md) §4 describes the change to thurbox that
would make it serve every target.

## How it is built

`plugins/40_review.lua` draws the chips on the top border and passes the
render, keys and clicks to `lib/review.lua`. The review puts its key hints on
the bottom border and its scrollbar on the right border column, both overlays
of the same frame, so they take no content row or column. If the review
throws, the error is drawn inside its own frame; the agent pane is a separate
mod and keeps working.

The review pane is not `pure`. The parser reads a large diff a part per
render, and thurbox does not render a pure pane again until something it reads
changes. The review renders only while it is the slot's visible occupant.

One logical diff row is one selectable unit. Wrapping adds visual lines only;
the cursor, the scroll anchor, the scrollbar thumb and every hitbox are indices
into one flat list of logical rows, which is what lets a note keep its anchor.
`lib/rows.lua` is the only file that knows a row can take more than one line.

Inside the frame:

- the changed-files list is `text` rows carrying `id` and `role = "row"`, so
  they are selectable and clickable;
- the diff body is a `surface`: cells placed by character measurement against
  the width thurbox resolved, so wrapping, horizontal scrolling and colouring
  are decided from `ctx.width`.

Side by side is two column groups and a divider inside one line of cells. The
review uses only the `text`, `box`, `input` and `surface` node kinds, and
`tests/run.sh --render` asserts it.

The body takes clicks without an `id` per line: a click on a node with no `id`
reaches the pane in the pane's own coordinates, and the review maps it to a
logical row from the layout it drew. The body carries no `id` on purpose: a
wheel event is reported in the coordinates of the identified node under the
pointer and does not say which node that was, so an identified body and an
identified file row would report the same numbers.
[KERNEL-GAPS.md](../KERNEL-GAPS.md) §5 has the fix.

Colour is theme roles only: `diff_added`, `diff_removed`, `diff_added_bg`,
`diff_removed_bg`, `branch_name`, `selection_*`.

`lib/syntax.lua` colours the code with a small lexer: comments, strings,
numbers, keywords and capitalised names. With it on, the sign column and the
row's background tint show what was added or removed, and the foreground
colour belongs to the code. Only the visible lines are lexed, so the cost does
not grow with the diff. Turn it off with `syntax` in `Ctrl+,`.

thurbox has no syntax roles, so the lexer uses existing ones. On a theme where
`branch_name` and `diff_added` are the same colour, a string inside an added
line has the colour of its `+` sign.

The parser is incremental: it reads 8,000 lines per frame and the review draws
what exists so far. [MEASUREMENTS.md](../MEASUREMENTS.md) has the costs.

The review draws five states differently, so a slow diff never looks like a
clean worktree:

| State | Drawn as |
|---|---|
| no entry in `thurbox.diffs` | `⠴ Asking for the diff…`, animated |
| `pending` | `⠦ Building diff…` and the range, animated |
| `failed` | thurbox's reason, in the `danger` role |
| `ready`, no files | a static `No changes` and the range that was diffed |
| `truncated` | a banner counting what is missing: "77 of 400 changed files are shown (4.0 of 21.1 MB)" |

With no session selected, the review says so and asks you to pick one in the
session list.

## Notes

Press `c` on a line and type. `⇥` cycles the classification (issue,
suggestion, note, praise), `↵` saves, `esc` discards. `s` writes a note about
the whole review. Notes appear as rows in the diff under what they are about,
one row each, so `↵` on one edits it and `x` deletes it. `e` sends them all to
the session's agent as Markdown and shows the agent pane:

```markdown
# Code review

Reviewing `main..HEAD`.

## src/one.lua
- **[Issue]** (new:12) this needs a test
- **[Note]** (file) worth splitting up

## Summary
- **[Praise]** clean change overall
```

Notes are lost when thurbox quits. They live in the pane's `state`, which
survives an `F10` reload and not a restart. The note editor says so on the
line where you type. [KERNEL-GAPS.md](../KERNEL-GAPS.md) §1 describes what
thurbox would need to keep them.

## Marking and folding

A file is folded when it is marked seen or its fold is toggled, not both.
Marking a file seen folds it. `↵` then toggles the fold, so you can open a file
you have marked without unmarking it, or fold one you have not. The header
shows both: `✓` is seen, the chevron is folded.

```text
 ▾M src/one.lua  +4 -2      not seen, open
✓▸M src/one.lua  +4 -2      seen, folded by the mark
✓▾M src/one.lua  +4 -2      seen, opened again
```

Folding applies to unified and side-by-side views alike.

## Empty and not yet loaded

| Where | Rule |
|---|---|
| the diff | `ready` with no files means nothing changed; `pending` means not yet. One is a static line, the other animates |
| the file list | a file whose patch was cut is muted and not clickable. A file the parse has not reached yet stays clickable, and the click takes effect when the parse reaches it |
| a binary file | listed with zero counts, since `--numstat` has nothing to count |

thurbox lists every changed file and caps only the patch, so on a large diff
the list is complete while the body is not, and the banner says so. The list
has a cursor of its own and `⇥` walks it. Where the body can follow, it does;
where it cannot, only the list moves and lands on a muted row. Any move of the
body puts the list back in step with it. `m` marks the file the list is on, so
a file you read elsewhere can still be marked seen.

## Developing

```bash
# The Lua tests need thurbox's `ui/` at the tag CI pins:
# git -C <thurbox> archive v3.38.0 ui thurbox.yml | tar -x -C <dir>
export THURBOX_REPO=/path/to/that/dir

selene . && stylua --check .  # the sandbox, checked statically
tests/independence.sh         # no other mod reached, Interface documented
tests/recipe.sh               # mod.toml's [agent] and RECIPE.md follow thurbox's recipe contract
tests/media.sh                # no media in git, the demo records in Doom
tests/run.sh                  # the pure modules, under Lua 5.4
tests/run.sh --render         # the review's node tree
tests/run.sh --measure        # the cost, in thurbox's own unit
tests/e2e/review.sh           # install, F7, the ring, the palette, remove
demo/record.sh                # demo.gif and demo.mp4 into .demo/
```

`.publish.yaml` declares lint, `tests/independence.sh`, `tests/recipe.sh`,
`tests/media.sh` and both `tests/run.sh` runs as the gate. CI (`.github/workflows/ci.yml`) runs
those against the pinned thurbox tag, and `tests/e2e/review.sh` with that
release's binaries. The vendored `thurbox.yml` must match the tag's; CI fails
when it differs.

`tests/e2e/review.sh` runs a real `fleet` on `runtime-mux` and a real thurbox
in a private tmux server, under a throwaway HOME, with a stub agent whose
worktree has an uncommitted change. It installs a commit of the working copy
with `git+file://` and checks that:

- `mod check` loads `agent` once and `review` once, with no chord or slot
  warning, and the bundled agent pane is untouched;
- `F7` opens the review, and `F7` and `Esc` leave it;
- `Ctrl+H` / `Ctrl+L` never stop on it;
- every action is in the palette, and `review.open` (`F7`) is the only global
  one;
- `mod remove git+https://github.com/Thurbeen/thurbox-code-review` gives back
  the stock list.

`THURBOX_BIN=<dir>` names the release binaries to use.

The three test layers check different things:

- `mod check` loads the interface but never calls `render`, so it cannot tell
  a pane that draws from one that throws.
- `tests/run.sh --render` calls `render` against a faked snapshot and asserts
  on the node tree.
- `tests/e2e/review.sh` checks what only a real thurbox decides: focus, the
  ring, the registry and install.

The demo is a release asset, not a file in git. `demo/record.sh` installs the
working copy (or `SRC=<checkout>`) in the same sandbox, sets thurbox's theme
to `doom`, drives thurbox with tmux keys, records the pane with its colours
into an asciicast, and renders `demo.gif`, `demo.mp4` and a PNG still of each
step with agg and ffmpeg into the git-ignored `.demo/`. The README links the
latest release's `demo.gif` and `demo.mp4`, so each release must carry both.
`tests/media.sh` fails when git tracks an image, video or cast, or when the
demo does not pin the Doom theme.
