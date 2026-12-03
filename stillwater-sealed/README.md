# Stillwater Sealed

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Stillwater Study with five dial colours and a new answer, sealed so games built on it can't change it.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Stillwater Sealed* |
| Built on | [Stillwater Study](../stillwater-study) |
| What it adds | a new code, five colours, a seal |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Seal what must not change](https://docs.godot.bitflinger.net/guide/ways-to-extend/seal-what-must-not-change.html) |

## What you can change when you extend it

Stillwater Study, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Sealed, so no game built on this one can change it: `rules.lock.code`, `rules.lock.colours`.

From [Stillwater Study](../stillwater-study):

Rules Stillwater Study sets:

| Rule | Type | What it does |
|---|---|---|
| `lock.code` | Array | The three dial colours that open the cabinet, as places in `lock.colours`. |
| `lock.colours` | Array | Hex colours a dial cycles through. |
| `turn.seconds` | float, 0 to 2 | How long a quarter turn takes. |
| `room.colours` | Dictionary | Hex colours for `wall`, `floor`, `wood`, `cloth` and `lamp`. |

Events Stillwater Study sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | You are standing in the room. | `room` (Node3D) |
| `view.turned` | You turned to face another wall. | `facing` (int) |
| `thing.touched` | Something in the room was touched. | `thing` (String) |
| `cabinet.opened` | The dials matched the code. |  |
| `door.opened` | The key was used on the door. The room is solved. |  |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Stillwater Sealed: a new code for the cabinet and new colours for the dials, sealed in variation.json so that no game built on this one can change the answer. |

## Making your own game from it

You don't change Stillwater Sealed. You build a new game on top of it, which is yours.

1. In the app, open Stillwater Sealed and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Stillwater Sealed and puts
   it in the catalogue.

To read Stillwater Sealed exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/stillwater-sealed.git
```

## Who can change what

- **Stillwater Sealed:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Stillwater Sealed can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
