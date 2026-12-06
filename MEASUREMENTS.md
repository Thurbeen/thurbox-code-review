# What the review costs per frame

thurbox stops a mod call after `INSTRUCTION_BUDGET` = 20,000,000 Lua
instructions, checked by a hook every 100,000 instructions. This file counts
in those batches of 100,000, so every number compares to the 200 a call may
use.

Reproduce with:

```sh
THURBOX_REPO=<thurbox ui at the CI tag> DIFF=<a large diff> tests/run.sh --measure
```

Without `DIFF`, the script diffs the `THURBOX_REPO` checkout and cuts the
result at 4 MiB on a line boundary, as thurbox cuts a diff. The numbers below
come from the diff between thurbox v3.24.0 and v3.40.0, cut the same way:
95,073 lines, 94,029 rows, run under Lua 5.4 against the v3.38.0 interface.

## Parse

| Lines per frame | Batches | Instructions per line |
|---|---|---|
| 2,000 | 2 | 100 |
| 4,000 | 4 | 100 |
| **8,000** | **8** | **100** |
| 16,000 | 17 | 106 |
| 32,000 | 35 | 109 |

The whole capped diff parses in about 95 batches, under the 200 a call
allows. The parser still reads only `LINES_PER_FRAME = 8000` lines a frame
(`lib/diff.lua`), so one frame does not stall the interface while it parses; a
capped diff takes 12 frames, and the review draws what is parsed so far.

## Render

| Case | Batches |
|---|---|
| 120x40, no wrap | 0 |
| 120x40, wrapped | 0 |
| 40x40, wrapped | 0 |
| 120x200, wrapped | 1 |
| a steady frame (parse cached, window redrawn) | 0 |
| a republished table with the same body, on the frame it arrives | 3 |
| the frame after | 0 |

The render draws only the rows in view, so its cost depends on the pane's
height, not on the diff's size. thurbox rebuilds `thurbox.diffs` more often
than the diff changes; the review compares the new body with the one it
parsed and reparses only when they differ.

## Syntax colouring

Over 20 frames, with the lexer off and on:

| Pane | Off | On | Added per frame |
|---|---|---|---|
| 120x40 | 4 | 13 | 0.45 |
| 200x60 | 6 | 20 | 0.70 |

The lexer reads only the visible lines. To know whether a line starts inside a
block comment or string, it walks back to the hunk header, at most
`MAX_LOOKBACK = 400` lines (`lib/syntax.lua`).

## A diff built with `run`

The `t` picker's targets arrive as one string of at most 256 KiB, which the
review splits into lines once per new answer:

| Case | Batches |
|---|---|
| splitting a full 256 KiB capture (5,614 lines) | 1 |
| the cache check, over 20 frames | 0 |
| the changed-file list, one file | 0 |

A `run` body is at most 1/16 of a thurbox body, so the parse and render
numbers above are an upper bound for it.

## The agent pane pays nothing

The review is its own pane, so thurbox's agent pane stays `pure` and costs
nothing here. The review pane sets `pure = false` (`plugins/40_review.lua`),
because the parse advances only when `render` runs. It renders only while it
is the `center` slot's visible occupant.
