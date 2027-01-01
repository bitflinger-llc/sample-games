# Seedbed Lane

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A cosy farming puzzle: eight gardens round the year, each with its own ground, weather, crops and neighbours to feed, or one quick season for a score.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Seedbed Lane* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.2.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Add to the parent's list without copying it](https://docs.godot.bitflinger.net/guide/ways-to-extend/add-to-a-list.html) |
| Games built on it | [Seedbed Berries](../seedbed-berries) |

## What you can change when you extend it

Seedbed Lane, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Seedbed Lane sets:

| Rule | Type | What it does |
|---|---|---|
| `field.size` | Array | Plots across and down, in the quick season. |
| `season.days` | int, 1 to 60 | Days in the quick season. The market shuts at the end of the last one. |
| `day.energy` | int, 1 to 99 | Jobs you can do in a day of the quick season. Planting, watering and picking cost one each. |
| `purse.start` | int | Coins you begin the quick season with. |
| `rain.chance` | float, 0 to 1 | Chance that a night's rain waters everything planted for the next day. |
| `seed` | int | The number the first quick season's weather is made from. Each season after it adds one. |
| `crops` | Dictionary | Each crop by name: `cost` to plant, `days` of watered growth, what it `sells` for, and a hex `colour`. `look` picks its drawing (`root`, `squash`, `tree`, `leaf`, `vine`, `flower`, `spike`, `berry`, `cane`, `bush`) and `many` is its plural. A crop added here also grows in every garden of the year. |
| `colours` | Dictionary | Hex colours for `back`, `soil`, `wet`, `leaf`, `ink` and `button`. |
| `year.gardens` | Array | The gardens of the year, in order: each has an `id`, `title`, `map`, `days`, `energy`, `coins`, `weather`, `seeds`, `tools`, `orders` and `goals`. See year.gd. Empty leaves only the quick season. |
| `year.crops` | Dictionary | The crops the gardens grow, like `crops`, with habits: `again` and `bears`, `feeds`, `bees`, `dry`, `rain`, `swells`, `hardy`, `sweet`, `runs`, `fence` and `pool`. |
| `year.tools` | Dictionary | The `name` of each tool and what it does, in words. What one costs is in a garden's `tools`. |
| `year.words` | Dictionary | The words around the gardens: `title`, `year`, `year_say` and `done`. |

Events Seedbed Lane sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The game is on screen. | `field` (Control) |
| `crop.planted` | A seed went into a plot. | `crop` (String), `plot` (Vector2i) |
| `crop.picked` | A ripe crop was sold. | `crop` (String), `coins` (int) |
| `day.began` | A new morning. | `day` (int), `rained` (bool) |
| `season.ended` | The last day is over, in a quick season or a garden. | `coins` (int) |
| `order.filled` | A neighbour has everything they asked for. | `who` (String) |
| `garden.finished` | A garden of the year is over. | `garden` (String), `stars` (int), `coins` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`art.gd`](art.gd) | Draws what grows, in flat shapes. |
| [`farm.gd`](farm.gd) | One garden, from the first morning to the last: the plots, the purse, the weather and the orders. |
| [`field.gd`](field.gd) | The field, the seed tray and the day. |
| [`game.gd`](game.gd) | Everything on the screen: the lane, the list of gardens, the field with its seeds and orders, and the cards over them. |
| [`layer.gd`](layer.gd) | Seedbed Lane: a farming root. |
| [`sounds.gd`](sounds.gd) | A few short sounds, made from numbers when the game starts. |
| [`year.gd`](year.gd) | A Year on the Lane: eight gardens, two to a season, as data. |

## Making your own game from it

You don't change Seedbed Lane. You build a new game on top of it, which is yours.

1. In the app, open Seedbed Lane and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Seedbed Lane and puts
   it in the catalogue.

To read Seedbed Lane exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/seedbed-lane.git
```

## Who can change what

- **Seedbed Lane:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Seedbed Lane can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
