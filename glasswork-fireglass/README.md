# Glasswork Fireglass

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Glasswork with a fire boon: for six seconds your beads melt through glass. Sixteen windows of iron and ice to use it on.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Glasswork Fireglass* |
| Built on | [Glasswork](../glasswork) |
| What it adds | a fire boon that switches a rule on, then puts it back when the time is up; sixteen windows where fire is needed, or must wait |
| Version here | 1.2.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Switch something on for a while](https://docs.godot.bitflinger.net/guide/ways-to-extend/switch-something-on-for-a-while.html) |

## What you can change when you extend it

Glasswork, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Glasswork Fireglass sets:

| Rule | Type | What it does |
|---|---|---|
| `fire.seconds` | float, 0.5 to 60 | How long one fire boon burns. |

From [Glasswork](../glasswork):

Rules Glasswork sets:

| Rule | Type | What it does |
|---|---|---|
| `panes` | Array | The old wall, as rows of text. `1`, `2` and `3` are panes that take that many knocks, `+` is a bright pane that drops a boon, anything else is a gap. |
| `windows` | Array | The windows, in order, each a Dictionary: `id`, `name`, `room`, `say` (a hint), `rows`, `par` (returns for the third star on a wide screen; a try begun on a tall one gets four fifths of it, and keeps it when the screen turns), and any of `fold` (1 or 2: only the left half is written), `goal` (`jewels`: only those count), `boons` (instead of the rule), `extra` (as well as the rule), `gift` ([boon, seconds]: one falls when there is none), `beads` (more than `lives`), `slides` ({row: [panes, seconds]}), `sinks` (units a second), `echo` (seconds) and `quickens`. A row is two letters a pane, with spaces between: the kind, then the colour. Kinds: `1`, `2`, `3` knocks, `+` drops a boon, `?` hides one, `#` lead that never breaks, `*` jewel, `K` breaks last, `E` breaks with every other `E`, `M` mends, `B` shatters its neighbours, `I` iron that only a piercing bead breaks, `C` cold glass that a piercing bead thickens, `.` a gap. Colours: `r o y g a s b p w k`. Empty for a game that is only the old wall; so is a game that changes `panes` and leaves this alone. |
| `boons` | Array | What bright panes may drop: `wide` (a longer bat), `split` (every bead becomes two), `slow`, `net` (saves one bead) and `hold` (the bat holds a bead so you can aim). Any other name drops too, and a game built on this one does what it means when it hears `boon.caught` and `boon.ended`. |
| `boon.seconds` | float | How long `wide`, `slow` and `hold` last. |
| `*.seconds` | float | How long the boon with that name lasts, such as `fire.seconds`. Give one to a boon of your own and it gets a timer, a ring on screen and `boon.ended`. |
| `boon.looks` | Dictionary | How a boon you add looks, by its name: `colour` (hex), `sign` (`flame`, or one of the boons here) and `says`, the words when it is caught. Without it, its first letter shows. |
| `guide.after` | float, 0 to 60 | Seconds without a hit before a rising bead bends towards one of the last panes. After three times as long it slips through lead too. 0 turns it off. |
| `bead.pierces` | bool | While true, beads break every pane they touch and fly straight on. Can change while playing. |
| `bead.speed` | float, 100 to 1500 | How fast the bead flies, in board units a second. The board is 1280 wide, or 720 on a tall screen. |
| `bat.width` | float, 40 to 600 | How wide the bat is. A tall screen shows it at three quarters. |
| `lives` | int, 1 to 9 | Beads you may lose. |
| `colours` | Dictionary | Hex colours for `back`, `bat`, `bead`, `bright`, `ink`, `panes` (the old wall's, a list from weakest to strongest) and `glass` (a Dictionary from a window's colour letters). |

Events Glasswork sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The panes are up. | `board` (Control) |
| `window.began` | A window is on screen. | `id` (String), `way` (String) |
| `window.ended` | A window was finished. | `id` (String), `way` (String), `returns` (int), `lost` (int) |
| `pane.broken` | A pane shattered. `left` counts the ones that still have to go. | `left` (int), `points` (int) |
| `boon.caught` | The bat caught a boon. | `boon` (String) |
| `boon.ended` | A boon's time ran out, or the last bead fell, or the game ended. Put back what you switched on. | `boon` (String) |
| `bead.lost` | The last bead in play fell. | `lives` (int) |
| `game.ended` | Every pane that has to go is gone, or every life is. | `cleared` (bool), `points` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Glasswork Fireglass: a new boon. |
| [`windows.gd`](windows.gd) | Fireglass's own sixteen windows, written the way Glasswork writes its own (see its `windows` rule). |

## Making your own game from it

You don't change Glasswork Fireglass. You build a new game on top of it, which is yours.

1. In the app, open Glasswork Fireglass and tap **Extend this**. That makes your own
   game, built on this one. The app's editor is enough to change rules and
   add code, and **Save** keeps a new version.
2. To work on a computer instead, the **New variation** screen shows your
   game's address under **Or work on a computer**. Clone it, change it, then
   commit and push:

   ```sh
   git clone https://prod.godot.bitflinger.net/git/<you>/<your-game>.git
   cd <your-game>
   # change layer.gd, add files
   git commit -am "Say what you changed"
   git push
   git pull   # gets anything you saved from the app since
   ```

   A push saves a new version. Nobody plays it until you publish. Signing
   in to push uses your Bitflinger Games account.
3. **Publish** in the app builds your latest version over Glasswork Fireglass and puts
   it in the catalogue.

To read Glasswork Fireglass exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/glasswork-fireglass.git
```

## Who can change what

- **Glasswork Fireglass:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Glasswork Fireglass can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
