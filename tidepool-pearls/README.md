# Tidepool Pearls

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Tidepool Trio with pearls in the pool: every pearl in a match doubles its points.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Tidepool Pearls* |
| Built on | [Tidepool Trio](../tidepool-trio) |
| What it adds | pearls |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Change an outcome through an event](https://docs.godot.bitflinger.net/guide/ways-to-extend/change-an-outcome.html) |

## What you can change when you extend it

Tidepool Trio, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Tidepool Pearls sets:

| Rule | Type | What it does |
|---|---|---|
| `pearl.times` | int, 1 to 10 | What each pearl in a match multiplies its points by. |

From [Tidepool Trio](../tidepool-trio):

Rules Tidepool Trio sets:

| Rule | Type | What it does |
|---|---|---|
| `pool.size` | Array | Shells across and down. |
| `shells` | Array | Hex colours, one for each kind of shell. Fewer kinds is easier. |
| `moves` | int, 1 to 99 | Swaps in a game. |
| `goal` | int | Points to reach before the moves run out. |
| `seed` | int | 0 fills the pool differently every game. Any other number fills it the same way. |
| `colours` | Dictionary | Hex colours for `back`, `pool` and `ink`. |

Events Tidepool Trio sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The pool is filled. | `pool` (Control) |
| `match.found` | Shells are about to clear. `kinds` counts them by colour. Change `points` to change what this clear is worth, and set `note` to say why. | `count` (int), `chain` (int), `kinds` (Dictionary), `points` (int), `note` (String) |
| `shells.cleared` | A line or more cleared. | `count` (int), `chain` (int), `points` (int) |
| `game.ended` | The moves ran out. | `points` (int), `reached` (bool) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Tidepool Pearls: a sixth shell, the pearl, and every pearl in a match doubles what that match is worth. |

## Making your own game from it

You don't change Tidepool Pearls. You build a new game on top of it, which is yours.

1. In the app, open Tidepool Pearls and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Tidepool Pearls and puts
   it in the catalogue.

To read Tidepool Pearls exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/tidepool-pearls.git
```

## Who can change what

- **Tidepool Pearls:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Tidepool Pearls can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
