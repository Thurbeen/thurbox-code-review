# What the review needs from thurbox

Each gap names where it shows in the review and the smallest thurbox change
that would close it. All were checked against thurbox v3.40.0. None is worked
around with a fake: notes kept in `state` and presented as durable would look
like they worked until the next restart.

## 1. Notes do not survive a restart

A mod's `state` "survives a reload; **not** a restart" (`docs/thurbox/mods.md`),
and thurbox has no storage for review notes that Lua can read or write. So `c`
and `s` notes, and the seen marks of `m`, are lost when thurbox quits, and the
note editor says so.

Either change would fix it:

- persist mod `state` across restarts, which helps every mod; or
- publish review notes per session and take a command to write them:

```lua
thurbox.review[<session id>] = {
  base_branch = "main",
  comments = {
    { id = 41, file = "src/one.lua", side = "new", line = 12, class = "issue", body = "…" },
    { id = 42, file = "src/one.lua", class = "note", body = "…" },
    { id = 43, class = "note", body = "…" },
  },
  marks = { { file = "src/one.lua" } },
}

command("review", { session = id, action = "comment", file = "src/one.lua", side = "new", line = 12, class = "issue", text = "…" })
command("review", { session = id, action = "edit",   id = 41, text = "…" })
command("review", { session = id, action = "delete", id = 41 })
command("review", { session = id, action = "mark",   file = "src/one.lua" })
```

A comment with a file and a line is a line note, a file alone is a file note,
and neither is a note on the whole review.

## 2. A mod cannot put text on the clipboard

`command("copy", …)` takes only `session` and copies that session's terminal
(`Command::Copy { session }` in `crates/thurbox/src/kernel/command/mod.rs`).
There is no way for a mod to copy a given text. The review offers `e`, which
sends the notes to the agent; it cannot put them on the clipboard for a pull
request.

The change: a `text` field on `copy`.

```lua
command("copy", { text = "…" })
```

## 3. Nothing says how old a diff is

thurbox recomputes a `ready` diff older than 5 seconds (`DIFF_TTL` in
`crates/thurbox/src/kernel/diff.rs`) and keeps the old one published until the
new one is ready. The entry does not say when it was computed, so the title
cannot show "computed 4 s ago", and a refresh that returns the same diff looks
like nothing happened.

The change: a `computed_at_ms` field on each `thurbox.diffs` entry.
`thurbox.taken_at_ms` is the time of the whole snapshot, not of the diff.

## 4. `thurbox.diffs` has one target per session

thurbox diffs a session against its base branch, or its working changes when
it has no base branch. A mod cannot ask for another target:
`command("diff", { session })` only recomputes the current one
(`Command::Diff { session }`).

So the `t` picker builds the working changes of a session with a base branch,
and single commits, by running `git` through the `run` capability
(`lib/target.lua`). The two sources differ:

- A `run` output is cut at 256 KiB (`OUTPUT_CAP` in
  `crates/thurbox/src/kernel/runs.rs`), thurbox's diff at 4 MiB
  (`MAX_DIFF_BYTES`). The banner names the cap that applied.
- A `run` capture is not cut on a line boundary, so the review drops the last
  partial line.

The change: a target on the request, published back on the entry, and the
recent commits for the picker.

```lua
command("diff", { session = id, target = "working" })   -- or "branch", or a commit
-- thurbox.diffs[id].target names what the entry shows
```

With that, `lib/target.lua` would drop its `git` half and keep the picker.

## 5. A wheel event does not say what it was over

`on_scroll` gets `up`, `x` and `y` (`Scroll` in
`crates/thurbox/src/kernel/host/mod.rs`). The coordinates are relative to the
innermost node with an `id` under the pointer, or the pane when there is none,
and nothing says which. `on_click` gets the node's `id` and `role`; `on_scroll`
does not.

So two scrollable regions that both carry an `id` cannot be told apart. The
review leaves the diff body without an `id`, so its wheel events arrive in pane
coordinates, and tells the body from the file list by `x`.

The change: give `Scroll` the `id` and `role` that `Click` carries, filled from
the same hit target in `crates/thurbox/src/coordinator/mouse.rs`. That file
also ignores `ScrollLeft` and `ScrollRight`; passing them on would let the
review pan long lines with a horizontal wheel.

## 6. `F7` is reserved in thurbox's tests

`crates/thurbox/tests/keymap.rs` lists `ctrl+x` and `f7` in
`CHORDS_AWAITING_THEIR_PANE` and asserts that the bundled interface leaves them
unbound for a review pane. The test covers only the bundled interface, so this
mod binding `f7` breaks nothing. If thurbox ever bundles a review, those rows
are the edit.
