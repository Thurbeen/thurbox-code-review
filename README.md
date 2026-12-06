# thurbox-code-review

A [thurbox](https://github.com/Thurbeen/thurbox) mod that adds a Review tab to
the agent pane, beside Agent and Shell. The tab shows the diff of a session's
worktree against its base branch. You can fold files, mark them seen, search,
write notes on lines and send the notes to the session's agent.

![The Review tab beside Agent and Shell: F8 and F7 switch tabs, a note is written on a line and sent to the agent](media/demo.gif)

`demo/record.sh` records the demo from a real thurbox.

A mod cannot add a tab to a pane it does not own, so this mod ships its own
agent pane. It replaces the bundled one and cannot be combined with another
fork of it.

## Install

```sh
thurbox-cli mod install git+https://github.com/Thurbeen/thurbox-code-review
rm "$(thurbox-cli mod dir --text | head -1)/mods/20_agent.lua"
thurbox-cli mod check
```

The `rm` deletes the bundled agent pane, which `install` leaves in place.
`mod check` must list `agent` once, not `agent, agent`. No upgrade of thurbox
puts the bundled pane back.
`thurbox-cli mod update` fetches a newer version.

The pane declares `run`, to run `git`. thurbox 3.33.0 and later grant it on
load. Before 3.33.0, trust the file: `Ctrl+,` → `]` → select
`thurbox-code-review/plugins/20_agent.lua` → press `t` twice.

## Keys and palette actions

`F7` works from anywhere, `Ctrl+X` from outside the agent pane. The other keys
work on the Review tab only; on Agent and Shell they go to the terminal.

| Key | Action |
|---|---|
| `F7`, `Ctrl+X` | show the Review tab, or go back to Agent |
| `j` `k` `↓` `↑` | next, previous line |
| `d` `u`, `PgDn` `PgUp` | scroll half a page, a page |
| `g` `G` | first, last line |
| `Tab` `Shift+Tab` | next, previous file |
| `]` `[` | next, previous hunk |
| `h` `l` `←` `→` | scroll sideways |
| `v` | side by side, or unified |
| `w` | soft-wrap long lines |
| `f` | show or hide the changed-files list |
| `/`, `n` `N` | find, next / previous match |
| `Enter` | keep the search, or fold this file |
| `m` | mark this file seen |
| `t` | review the branch, the working changes, or one commit |
| `r` | recompute the diff |
| `c` | note on this line or file |
| `s` | note on the whole review |
| `x` `Delete` | delete the note under the cursor |
| `e` | send the notes to the agent |
| `Esc` | close the search, picker or note, or go back to Agent |

Palette actions (`Ctrl+P`): `show the review tab`, `show the agent tab`,
`show the shell tab`, `focus the agent terminal`, `scroll back to the last
search result`.

Mouse: click a tab on the border to show it, click a line, a file in the list
or a choice in the `t` picker to pick it, and scroll the wheel over the diff
or the file list.

Notes and seen marks survive an `F10` reload, not a restart of thurbox.

## Settings

Under the agent pane in `Ctrl+,`:

| Setting | Default | Meaning |
|---|---|---|
| `review_side` | off | start with the diff side by side (`v`) |
| `review_syntax` | on | colour the code, not only the change |
| `review_wrap` | off | start with long lines soft-wrapped (`w`) |
| `review_files` | on | show the changed-files list (`f`) |

`code_review = false` under `[features]` in thurbox's config turns the Review
tab off.

## Remove

```sh
thurbox-cli mod remove git+https://github.com/Thurbeen/thurbox-code-review
```

Then restore thurbox's own agent pane: `Ctrl+,` → `]` → select
`20_agent.lua` (shown as deleted) → `r`.

## Requirements

- thurbox 3.24.0 or later.
- Capability `run`, to run `git` for the two targets thurbox does not compute:
  the uncommitted changes of a session that has a base branch, and a single
  commit. Without it, `t` lists those targets as needing trust.
- `git` on the machine.

## Develop

```sh
selene .
stylua --check .
THURBOX_REPO=<thurbox v3.24.0 checkout> tests/run.sh
THURBOX_REPO=<thurbox v3.24.0 checkout> tests/run.sh --render
```

CI pins the thurbox tag in `.github/workflows/ci.yml`. See
[docs/guide.md](docs/guide.md) for troubleshooting, review targets and how the
fork is kept current, [KERNEL-GAPS.md](KERNEL-GAPS.md) for what thurbox would
need to change, and [MEASUREMENTS.md](MEASUREMENTS.md) for the cost per frame.

## Licence

MIT. See [LICENSE](LICENSE).
