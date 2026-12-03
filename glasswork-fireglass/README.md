# Glasswork Fireglass

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Glasswork with a fire boon: for six seconds your beads melt through every pane they touch.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Glasswork Fireglass* |
| Built on | [Glasswork](../glasswork) |
| What it adds | a fire boon that switches a rule on, then puts it back when the time is up |
| Version here | 1.1.0, the version in the catalogue |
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
| `panes` | Array | Rows of text. `1`, `2` and `3` are panes that take that many knocks, `+` is a bright pane that drops a boon, anything else is a gap. |
| `boons` | Array | What bright panes may drop: `wide` (a longer bat), `split` (every bead becomes two) and `slow`. Any other name drops too, and a game built on this one does what it means when it hears `boon.caught`. |
| `boon.seconds` | float | How long `wide` and `slow` last. |
| `bead.pierces` | bool | While true, beads break every pane they touch and fly straight on. Can change while playing. |
| `bead.speed` | float, 100 to 1500 | How fast the bead flies, in board units a second. The board is 1280 wide. |
| `bat.width` | float, 40 to 600 | How wide the bat is. |
| `lives` | int, 1 to 9 | Beads you may lose. |
| `colours` | Dictionary | Hex colours for `back`, `bat`, `bead`, `bright`, `ink`, and `panes`, a list from weakest to strongest. |

Events Glasswork sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The panes are up. | `board` (Control) |
| `pane.broken` | A pane shattered. | `left` (int), `points` (int) |
| `boon.caught` | The bat caught a boon. | `boon` (String) |
| `bead.lost` | The last bead in play fell. | `lives` (int) |
| `game.ended` | Every pane is gone, or every life is. | `cleared` (bool), `points` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Glasswork Fireglass: a new boon. |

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
