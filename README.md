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

## Interface

The mod knows no other mod. Its one pane replaces thurbox's bundled agent pane,
`mods/20_agent.lua`, under the same name `agent` in the `center` slot. This is
everything it reads and offers, for anyone wiring it to something else.

Reads:

| Input | Shape |
| --- | --- |
| Setting `agent.review_side` | boolean, default `false` |
| Setting `agent.review_syntax` | boolean, default `true` |
| Setting `agent.review_wrap` | boolean, default `false` |
| Setting `agent.review_files` | boolean, default `true` |
| `[features]` `shell_pane`, `code_review` | booleans in thurbox's config, default `true` |
| `store.selected` | the selected session id, which the pane shows |
| `store["terminal.reveal"]` | scroll requests, `;`-separated `[-]<session>[#shell] [offset] [row]` |
| `thurbox.sessions` | `id`, `name`, `status`, `agent`, `detected_agent`, `branch`, `base_branch`, `attach_error` |
| `thurbox.diffs` | the kernel's diff of each session against its base branch |
| `thurbox.runs` | answers to its own `run` keys, `rv:<session>:…` |
| `thurbox.registry` | `.settings` for the values above, `.keys` for the chords shown on the border |

Offers:

| Output | Shape |
| --- | --- |
| Pane | `agent`, slot `center`, tabs Agent, Shell and Review |
| Actions | `terminal.agent`, `terminal.shell`, `terminal.review`, `terminal.focus`, `terminal.reveal`, `terminal.scroll_up`, `terminal.scroll_down`, `shell.open`, `review.open` and the Review tab's `review.*` keys |
| Keys | `F7`, `Ctrl+X`, global, run `review.open`; `F8`, `Ctrl+T`, global, run `shell.open`; `PgUp`, `PgDn` on the pane; the Review tab's keys listed above |
| Palette | `show the review tab`, `show the agent tab`, `show the shell tab`, `focus the agent terminal`, `scroll back to the last search result` |
| Capability | `run`, for `git diff`, `git show` and `git log` in the session's worktree |
| Commands | `send` (the notes, as Markdown, to the session's agent), `diff`, `set`, `shell`, `focus` |

It keeps notes, seen marks and positions in its own `state`. It writes no
`store` key, no pill, and no file or CLI.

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
