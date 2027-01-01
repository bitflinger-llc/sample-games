# Knotwork

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Drag the knots until no two threads cross, and see what picture was hiding. 36 pictures in six chapters, and quick tangles without end.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Knotwork* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 2.0.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Seeds: the same puzzle for everyone](https://docs.godot.bitflinger.net/guide/ways-to-extend/seeds.html) |
| Games built on it | [Knotwork Daily](../knotwork-daily) |

## What you can change when you extend it

Knotwork, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Knotwork sets:

| Rule | Type | What it does |
|---|---|---|
| `tangles` | Array | How many knots each quick tangle has, 5 to 36, in the order they are played. With `daily` on, a day has one tangle for each number here. |
| `threads.per_knot` | float, 1 to 2.8 | Threads for every knot in a quick tangle. More is harder. There are always enough to hold it in one piece. |
| `seed` | int | The number the quick tangles are made from. The same seed gives the same tangles, for every player. 0 gives new tangles every time. |
| `colours` | Dictionary | Hex colours for `back`, `knot`, `held`, `thread` and `crossed`. `cloth`, `gold` and `blue` may be left out. |
| `daily` | bool | True when `seed` is a date such as 20261231. The game then plays that day's tangles instead of quick ones, keeps the first try at each, counts days in a row, and offers the five days before for practice. |
| `title` | String | What the game calls itself on its first page. |
| `chapters` | Array | The pictures: a list of chapters, each a Dictionary with `name`, `rule`, `tip` and `tangles`. A tangle has an `id` nobody else uses, a `name`, `knots` (where they lie when untangled, as "500,80 220,380" on a cloth 1000 by 1000), `start` (where they begin), `threads` ("0-1 1-2b", a b for blue) and `best` (the fewest moves you know). It may have `patches` ("r:0-1-2"), `nails` ([0, 4]), `twins` ("1-2"), `stones` ("500,500,100", the last their size) and `allowed` (crossings that may stay). Empty for none. |

Events Knotwork sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The first page, or the tangle the player left, is on screen. The board has `knots`, `threads` and `crossings()`. | `board` (Control) |
| `seed.asked` | The game is about to read `seed`: its first page is coming up, or a day's tangle was just finished. Set the rule here if it may have changed. |  |
| `knot.moved` | A knot was moved and let go. A tap, or a knot that went back, is not a move. `crossings` is what is left to put right. | `crossings` (int) |
| `tangle.solved` | The tangle came free. `tangle` counts quick tangles, or a day's, from 0; `id` is a picture's id. `stars` is 1 to 3, and 1 where no goal is known. | `tangle` (int), `moves` (int), `id` (String), `stars` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`board.gd`](board.gd) | The cloth and the tangle on it: drawn here, dragged here. |
| [`content.gd`](content.gd) | The campaign: six chapters of six tangles. |
| [`layer.gd`](layer.gd) | Knotwork: a puzzle root played entirely by dragging. |
| [`screens.gd`](screens.gd) | Everything around the cloth: the panel with its words and buttons, and the pages of pictures. |
| [`sounds.gd`](sounds.gd) | A plucked string for each move, higher as fewer crossings are left, a soft thud when a knot goes back, and a chord when a tangle comes free. |
| [`tangle.gd`](tangle.gd) | One tangle: where its knots are, how its threads join them, and whether it is untangled. |

## Making your own game from it

You don't change Knotwork. You build a new game on top of it, which is yours.

1. In the app, open Knotwork and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Knotwork and puts
   it in the catalogue.

To read Knotwork exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/knotwork.git
```

## Who can change what

- **Knotwork:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Knotwork can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
