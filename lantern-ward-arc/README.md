# Lantern Ward Arc

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Lantern Ward with an arc lantern whose light jumps from one gloom to the next.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Lantern Ward Arc* |
| Built on | [Lantern Ward](../lantern-ward) |
| What it adds | an arc lantern made from a script that extends the parent's lantern |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Extend the parent's script](https://docs.godot.bitflinger.net/guide/ways-to-extend/extend-the-parents-script.html) |

## What you can change when you extend it

Lantern Ward, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Lantern Ward Arc sets:

| Rule | Type | What it does |
|---|---|---|
| `lanterns` | Dictionary | Adds `arc`, with three more numbers of its own: `jumps` (how many more gloom the light jumps to), `jump_reach` in squares, and `jump_keeps` (how much of its harm is left after each jump, 0 to 1). |

Scripts a game built on it can load:

| Name | What it is |
|---|---|
| `arc.gd` | The arc lantern. Extend it to keep its jumps and change the rest. |

From [Lantern Ward](../lantern-ward):

Rules Lantern Ward sets:

| Rule | Type | What it does |
|---|---|---|
| `map` | Array | Rows of text. `S` is where gloom starts, `.` is road, `G` is the gate, `o` is a stone to build on, anything else is moor. The road must be one unbroken line. |
| `lanterns` | Dictionary | Each lantern by name: `cost`, `reach` in squares, `harm`, seconds between `beats`, `slow` (0 to 1, how much it slows what it hits), `splash` in squares and a hex `colour`. With a `script` that extends `lantern.gd`, the lantern is made from that script. |
| `waves` | Array | Each wave as `[count, health, speed, bounty]`. Speed is squares a second. |
| `purse.start` | int | Coins you begin with. |
| `gate.lives` | int, 1 to 99 | Gloom the gate can take. |
| `brighten.most` | int, 1 to 9 | How many times a lantern can be brightened. |
| `colours` | Dictionary | Hex colours for `moor`, `road`, `stone`, `gloom`, `gate`, `ink` and `button`. |

Events Lantern Ward sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The ward is on screen. | `ward` (Control) |
| `lantern.built` | A lantern was built or brightened. | `lantern` (String), `level` (int) |
| `wave.sent` | A wave started down the road. | `wave` (int) |
| `gloom.faded` | A gloom was put out. | `bounty` (int) |
| `gate.reached` | A gloom got to the gate. | `lives` (int) |
| `ward.ended` | Every wave is done, or the gate fell. | `held` (bool), `lives` (int) |

Scripts a game built on it can load:

| Name | What it is |
|---|---|
| `lantern.gd` | The base every lantern extends. Override `aim(ward)` to choose what to shine at, or `strike(ward, gloom)` to change what happens when it does. The ward offers `glooms()`, `place(gloom)`, `hurt(gloom, amount)`, `slow(gloom, by, seconds)` and `flash(from, to, colour, splash)`. |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`arc.gd`](arc.gd) | The arc lantern. |
| [`layer.gd`](layer.gd) | Lantern Ward Arc: a fourth lantern. |

## Making your own game from it

You don't change Lantern Ward Arc. You build a new game on top of it, which is yours.

1. In the app, open Lantern Ward Arc and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Lantern Ward Arc and puts
   it in the catalogue.

To read Lantern Ward Arc exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/lantern-ward-arc.git
```

## Who can change what

- **Lantern Ward Arc:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Lantern Ward Arc can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
