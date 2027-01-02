# Mossling Hollow Snowfall

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Mossling Hollow in winter: mosslings with ears and scarves, pine trees and glints of ice, and ten winter days of their own.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Mossling Hollow Snowfall* |
| Built on | [Mossling Hollow](../mossling-hollow) |
| What it adds | new mossling, bush and glint models, made by registering items with the same names, and a winter season of ten days: berries under snow, a frozen pond, a snowstorm and a midwinter fair |
| Version here | 1.2.1, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Replace a 3D model](https://docs.godot.bitflinger.net/guide/ways-to-extend/replace-a-3d-model.html) |

## What you can change when you extend it

Mossling Hollow, the root of this game, opens `rules.*`, `items`.
A game built on this one can change those, except what's sealed.

Rules Mossling Hollow Snowfall sets:

| Rule | Type | What it does |
|---|---|---|
| `winter.scarf` | String | The hex colour of the mosslings' scarves. |
| `winter.pine` | String | The hex colour of the pine needles. |
| `winter.ice` | String | The hex colour of the ice glints. |

Items:

| Name | What it is |
|---|---|
| `mossling` | Replaced: a mossling with ears and a scarf. |
| `bush` | Replaced: a pine tree. |
| `glint` | Replaced: a shard of ice. |

From [Mossling Hollow](../mossling-hollow):

Rules Mossling Hollow sets:

| Rule | Type | What it does |
|---|---|---|
| `day.seconds` | float, 10 to 900 | How long the day lasts. |
| `hollow.size` | float, 8 to 60 | How far the hollow reaches from the well, in metres. |
| `herd.start` | int, 1 to 20 | Mosslings at dawn. |
| `herd.most` | int, 1 to 60 | The herd stops growing at this size. |
| `herd.feeds_to_split` | int, 1 to 20 | Berries a mossling eats before it splits in two. |
| `herd.colours` | Array | Hex colours mosslings come in. |
| `glint.seconds` | float, 0.5 to 30 | How long after eating a mossling drops a glint. |
| `bush.count` | int, 1 to 30 | Berry bushes in the hollow. |
| `bush.seconds` | float, 1 to 60 | How long a bush takes to grow a new berry. |
| `keeper.speed` | float, 1 to 20 | How fast you walk. |
| `keeper.carries` | int, 1 to 20 | Berries you can carry at once. |
| `seed` | int | The number the hollow is laid out from. |
| `colours` | Dictionary | Hex colours for `sky`, `grass`, `bush`, `berry`, `glint`, `well` and `keeper`. A child can add `path`, `roof`, `tuft`, `print` and the others art.gd reads. |
| `season` | Array | The days of the season, in order: each has an `id`, `title`, `say`, `light` in seconds, `steps` of goals and a `star`, and switches such as `storm`, `cold` and `night`. See season.gd. Empty leaves only the one-day game. |
| `season.herd_start` | int, 1 to 20 | Mosslings on the ranch's first morning. |
| `season.herd_most` | int, 4 to 40 | How many the ranch has room for. |
| `berries` | Dictionary | Each kind of berry: its `name`, `colour` and `shape`. |
| `kinds` | Dictionary | Each kind of mossling: its `name`, `colour`, the meals it comes `from`, the berry it `loves` and what it is good at. |
| `lands` | Dictionary | Each land: where it is, its size, colours, berry and what its gate costs. |
| `places` | Dictionary | Where roofs, beds, lanterns, the nest and the fair ring can stand. |
| `shop` | Array | What the well sells, and what each costs. |
| `cost.roof` | int, 0 to 99 | Glints to put up a roof. |
| `cost.bed` | int, 0 to 99 | Glints to plant a bed. |
| `cost.lantern` | int, 0 to 99 | Glints to light a lantern. |
| `lantern.seconds` | float, 10 to 600 | How long a lantern burns. |
| `cold.seconds` | float, 10 to 600 | How long a mossling lasts in the cold before it needs warming. |

Events Mossling Hollow sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The hollow is built. | `hollow` (Node3D) |
| `mossling.fed` | A mossling ate a berry. | `herd` (int) |
| `mossling.split` | A well-fed mossling became two. | `herd` (int) |
| `glints.banked` | You dropped glints in the well. | `banked` (int) |
| `day.ended` | Dusk. The day is scored. | `banked` (int), `herd` (int) |
| `day.began` | A day of the season starts, or is gone back to. | `day` (int), `id` (String) |
| `goal.reached` | One of the day's goals is done. | `day` (String), `goal` (String) |
| `goals.finished` | All of the day's work is done. | `day` (String) |
| `season.ended` | The last day of the season is over. | `stars` (int), `kinds` (int) |

Items:

| Name | What it is |
|---|---|
| `mossling` | One mossling, standing on the ground at its origin and facing +z. Its part named `Body` takes the mossling's colour. |
| `bush` | A berry bush, standing at its origin. Its berry hangs 1.6 above the ground. |
| `glint` | A glint a fed mossling drops. It spins where it lies. |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Mossling Hollow Snowfall: the hollow in winter. |
| [`winter.gd`](winter.gd) | The winter season: ten days with rules of their own. |

## Making your own game from it

You don't change Mossling Hollow Snowfall. You build a new game on top of it, which is yours.

1. In the app, open Mossling Hollow Snowfall and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Mossling Hollow Snowfall and puts
   it in the catalogue.

To read Mossling Hollow Snowfall exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/mossling-hollow-snowfall.git
```

## Who can change what

- **Mossling Hollow Snowfall:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Mossling Hollow Snowfall can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
