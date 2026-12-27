# code-review

Review the selected session's diff beside its terminal, and send notes on it
back to the session's agent.

## What you see

A focusable pane, `review`, in the `center` slot as an alternate to thurbox's
agent pane (`slot_mode = "switch"`). It shows the changed-files list and the
diff, unified or side by side, with notes under the lines they are on. Its
border carries `Agent`, `Shell · F8` and `Review · F7` chips. `F7` opens it
from anywhere and `F7` or `Esc` goes back. The **Review** pill in the action
band opens it too.

## Interface

- Reads:
  - settings `review.side` (boolean, default `false`), `review.syntax`
    (boolean, default `true`), `review.wrap` (boolean, default `false`) and
    `review.files` (boolean, default `true`);
  - `[features]` `shell_pane` in thurbox's config (boolean, default `true`),
    which hides the Shell chip when off;
  - `store.selected` and `thurbox.sessions` (`id`, `name`, `base_branch`);
  - `thurbox.diffs`, thurbox's own diff of each session;
  - `thurbox.runs`, its own `rv:<session>:…` run answers;
  - `thurbox.registry` (`.settings`, `.keys`), `thurbox.focus`,
    `thurbox.hover`, and whether the session column is shown.
- Runs: `git diff`, `git show`, `git log` and `git ls-files` (untracked
  files, at most 200) in the selected session's worktree, for the two targets thurbox does not compute: the uncommitted
  changes of a session that has a base branch, and a single commit. It
  declares the `run` capability for that. It also sends commands to thurbox:
  `send` (the notes as Markdown, to the session's agent), for which it declares
  the `sessions` capability, `diff`, `set`, `focus`, and `action` for
  `terminal.agent` and `terminal.shell`.
- Exposes: the four settings above, each a boolean the user flips under the
  review pane in `Ctrl+,`. No store key, no `user.*` event and no file. Notes,
  seen marks and positions stay in the pane's own state.
- Keys: `f7` opens the review or leaves it (global, action `review.open`).
  Every other key works only while the review has focus: `j`/`k`/`↓`/`↑`,
  `d`/`u`, `PgDn`/`PgUp`, `g`/`G`, `Tab`/`Shift+Tab`, `]`/`[`,
  `h`/`l`/`←`/`→`, `v`, `w`, `f`, `/`, `n`/`N`, `Enter`, `m`, `t`, `r`, `c`,
  `s`, `x`/`Delete`, `e` and `Esc`. `Ctrl+P` lists them all as `review.*`
  actions.

## Setup

1. Run `thurbox-cli mod check`. It should list `agent` and `review` once
   each.
2. Make sure `git` is installed on this machine. The review runs it for the
   uncommitted and single-commit targets.

## Integration

This mod provides no topic and accepts none. Its `send` command delivers
notes to the session's agent through thurbox, not to another mod.

## Watch out

- `e` sends every note, with the hunks they sit on, to the selected
  session's agent as a new message.
- A session on another machine gets only the diff thurbox computes: thurbox
  refuses to run a mod's program there, so the uncommitted and single-commit
  targets fail. Do not install `git` on a remote host for this mod.
- A diff run through `git` is cut at 256 KiB, and thurbox's own diff at
  4 MiB. The pane says which cap applied.
- Notes and seen marks survive an `F10` reload, not a restart of thurbox.
- Another mod may claim `F7`. `mod check` names a clash.

## Remove

none. The mod adds no layout line and fills no setting elsewhere, and thurbox's
agent pane was never changed. `review.*` settings the user changed stay under
`settings` in `ui.json`; clear them if the user wants them gone.

## Done when

`thurbox-cli mod check` exits 0 and lists `review` once, and `F7` on a session
with changes shows its diff.
