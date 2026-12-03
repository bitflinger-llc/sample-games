# Hushwick

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A stealth game: slip past the wardens' lamplight, take the ledger and get out unseen.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Hushwick* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Replace the HUD](https://docs.godot.bitflinger.net/guide/ways-to-extend/replace-the-hud.html) |
| Games built on it | [Hushwick Heartbeat](../hushwick-heartbeat) |

## What you can change when you extend it

Hushwick, the root of this game, opens `rules.*`, `slots.hud`.
A game built on this one can change those, except what's sealed.

Rules Hushwick sets:

| Rule | Type | What it does |
|---|---|---|
| `map` | Array | Rows of text. `#` is a wall, `~` is shadow, `P` is where you start, `L` is the ledger, `E` is the way out, anything else is floor. |
| `wardens` | Array | Each warden's round as a list of squares `[x, y, x, y, ...]`, walked there and back. |
| `warden.speed` | float | How fast a warden walks, in squares a second. |
| `lamp.reach` | float, 1 to 12 | How far lamplight reaches, in squares. |
| `lamp.spread` | float, 10 to 170 | How wide the cone of lamplight is, in degrees. |
| `alarm.seconds` | float, 0.1 to 5 | How long you can stand in lamplight before you are caught. |
| `thief.speed` | float | How fast you creep, in squares a second. |
| `colours` | Dictionary | Hex colours for `floor`, `wall`, `shadow`, `thief`, `warden`, `lamp`, `ledger`, `exit` and `ink`. |

Events Hushwick sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The house is quiet. | `house` (Control) |
| `thief.seen` | A warden's lamp found you. | `alarm` (float) |
| `ledger.taken` | You have the ledger. Now get out. |  |
| `thief.caught` | The alarm filled and the night started over. | `tries` (int) |
| `thief.escaped` | You left with the ledger. | `seconds` (float), `tries` (int) |

Slots:

| Name | What it is |
|---|---|
| `hud` | A Control laid over the house. Hushwick calls its `show_state(state)` every frame with `note`, `alarm` from 0 to 1, `has_ledger`, `tries`, `seconds` and `hidden`. Hushwick's own draws the note and an alarm bar. |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`house.gd`](house.gd) | Everything is measured in squares. |
| [`layer.gd`](layer.gd) | Hushwick: a stealth root. |
| [`meter.gd`](meter.gd) | Hushwick's own HUD: the note at the top left and the alarm as a bar at the top right. |

## Making your own game from it

You don't change Hushwick. You build a new game on top of it, which is yours.

1. In the app, open Hushwick and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Hushwick and puts
   it in the catalogue.

To read Hushwick exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/hushwick.git
```

## Who can change what

- **Hushwick:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Hushwick can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
