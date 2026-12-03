# Knotwork Daily

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Two new tangles every day, the same for every player, so friends can compare their moves.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Knotwork Daily* |
| Built on | [Knotwork](../knotwork) |
| What it adds | a daily seed |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Seeds: the same puzzle for everyone](https://docs.godot.bitflinger.net/guide/ways-to-extend/seeds.html) |

## What you can change when you extend it

Knotwork, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

From [Knotwork](../knotwork):

Rules Knotwork sets:

| Rule | Type | What it does |
|---|---|---|
| `tangles` | Array | How many knots each tangle has, in the order they are played. |
| `threads.per_knot` | float, 1 to 2.8 | Threads for every knot. More is harder. |
| `seed` | int | The number the tangles are made from. The same seed gives the same tangles, for every player. 0 gives new tangles every time. |
| `colours` | Dictionary | Hex colours for `back`, `knot`, `held`, `thread` and `crossed`. |

Events Knotwork sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The first tangle is on screen. | `board` (Control) |
| `knot.moved` | A knot was let go. | `crossings` (int) |
| `tangle.solved` | No threads cross. | `tangle` (int), `moves` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Knotwork Daily: new tangles every day, the same for everyone that day. |

## Making your own game from it

You don't change Knotwork Daily. You build a new game on top of it, which is yours.

1. In the app, open Knotwork Daily and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Knotwork Daily and puts
   it in the catalogue.

To read Knotwork Daily exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/knotwork-daily.git
```

## Who can change what

- **Knotwork Daily:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Knotwork Daily can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
