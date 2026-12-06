# thurbox-code-review

A [thurbox](https://github.com/Thurbeen/thurbox) mod that reviews a session's
diff beside its terminal. Press `F7` and the review takes the agent's place:
fold files, mark them seen, search, write notes on lines and send the notes to
the session's agent. `F7` again takes you back.

![F7 opens the review of a session beside its agent: lines, side by side, a note on a line, a file marked seen, then Esc back to the agent](https://github.com/Thurbeen/thurbox-code-review/releases/latest/download/demo.gif)

[Demo video (MP4)](https://github.com/Thurbeen/thurbox-code-review/releases/latest/download/demo.mp4).
`demo/record.sh` records the demo from a real thurbox.

The review is its own pane, `review`, in the centre slot beside thurbox's
agent pane. It does not replace or edit the agent pane, and its border draws
the same `◀ F9`, `Agent` and `Shell · F8` chips in the same columns, then
`Review · F7`.

## Install

```sh
thurbox-cli mod install git+https://github.com/Thurbeen/thurbox-code-review
thurbox-cli mod check
```

That is the only step. `mod check` lists `agent` and `review` once each.
`thurbox-cli mod update` fetches a newer version.

Upgrading from v0.2 or v0.3, which replaced the agent pane: see
[the guide](docs/guide.md#upgrading-from-v02-or-v03-the-agent-pane-fork).

## Keys and palette actions

`F7` is the only global key. The others work while the review has focus, so
the agent's terminal never loses a letter. `Ctrl+P` lists every action, and
`ui.json` `bindings` or `F1` rebinds any of them.

| Key | Action |
|---|---|
| `F7` | open the review; in the review, back to where you were |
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
| `e` | send the notes to the agent, and show the agent |
| `Esc` | close the search, picker or note, or go back to where you were |

The **Review** pill in the action band opens it too. `Ctrl+H` / `Ctrl+L` walk
columns as before and never stop on the review.

Mouse: click the `Agent` or `Shell` chip to go back to that view, click a
line, a file in the list or a choice in the `t` picker to pick it, and scroll
the wheel over the diff or the file list.

Notes and seen marks survive an `F10` reload, not a restart of thurbox.

## Settings

Under the review pane in `Ctrl+,`:

| Setting | Default | Meaning |
|---|---|---|
| `side` | off | start with the diff side by side (`v`) |
| `syntax` | on | colour the code, not only the change |
| `wrap` | off | start with long lines soft-wrapped (`w`) |
| `files` | on | show the changed-files list (`f`) |

## Remove

```sh
thurbox-cli mod remove review
```

thurbox is then as it shipped: the agent pane was never touched.

## Requirements

- thurbox 3.38.0 or later.
- Capability `run`, to run `git` for the two targets thurbox does not compute:
  the uncommitted changes of a session that has a base branch, and a single
  commit. thurbox grants it on load. Without it, `t` lists those targets as
  needing trust.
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
THURBOX_REPO=<thurbox v3.38.0 ui/ tree> tests/run.sh
THURBOX_REPO=<thurbox v3.38.0 ui/ tree> tests/run.sh --render
tests/e2e/review.sh
```

CI pins the thurbox tag in `.github/workflows/ci.yml`. See
[docs/guide.md](docs/guide.md) for troubleshooting, upgrading, review targets
and how the pane is built, [KERNEL-GAPS.md](KERNEL-GAPS.md) for what thurbox
would need to change, and [MEASUREMENTS.md](MEASUREMENTS.md) for the cost per
frame.

## Licence

MIT. See [LICENSE](LICENSE).
