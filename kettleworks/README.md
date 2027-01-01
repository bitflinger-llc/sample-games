# Kettleworks

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Run a tea works for a season: heat, steep and pour through six contracts, or race to a million cups in the classic clicker.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Kettleworks* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.2.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [A rule can be a function](https://docs.godot.bitflinger.net/guide/ways-to-extend/a-rule-can-be-a-function.html) |
| Games built on it | [Kettleworks Easy Does It](../kettleworks-easy-does-it) |

## What you can change when you extend it

Kettleworks, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Kettleworks sets:

| Rule | Type | What it does |
|---|---|---|
| `machines` | Dictionary | Each machine by name, cheapest first: its first `cost` in cups and the cups it `brews` each second. |
| `price.growth` | float, 1 to 2 | Each machine of a kind costs this many times the one before. |
| `price` | Callable | A function `(cost: float, owned: int) -> float` that says what the next machine costs, from its first `cost` and how many you own. Kettleworks' own grows by `price.growth` each time. The answer is rounded up to a whole cup. |
| `tap.cups` | float | Cups a tap brews. |
| `hold.taps` | float, 0.5 to 20 | Taps a second while the kettle, or the space key, is held. |
| `tap.share` | float, 0 to 1 | A tap also brews this share of what the machines brew in a second. |
| `goal` | float | Cups to brew in the classic race. Reaching it ends the race and shows your time. |
| `colours` | Dictionary | Hex colours for `back`, `kettle`, `steam`, `card`, `ink` and `dim`, and for `brass`, `wall`, `floor`, `panel`, `good` and `bad`. A light `back` makes it day outside. |
| `season.contracts` | Array | The contracts, in the order they open. Each has an `id`, `name`, `place`, `about`, `intro`, `outro` and `stages`. `contracts.gd` shows every kind of stage: `serve`, `floor` and `taste`. |
| `season.teas` | Dictionary | Each leaf by name: its `colour`, the `heat` it likes (0 gentle, 1 hot, 2 boiling), seconds to `steep`, `price` a cup, `taste`, and how guests ask for it in `says`. |
| `season.upgrades` | Dictionary | The machines the shop sells: `name`, `about`, and a `cost` for each one of a kind. |
| `season.helpers` | Dictionary | Who can help for a shift: `name` and `about`. |
| `season.relaxed` | bool | Whether a new season starts with no clocks: guests and trains wait, and the needle stops in the band. |
| `season.ease` | Dictionary | Multiplies how long guests wait (`patience`), what a star takes (`targets`), the time between guests (`gaps`) and how long tea keeps (`fresh`). |

Events Kettleworks sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The kettle is on. | `works` (Control) |
| `machine.bought` | A machine was bought. | `machine` (String), `owned` (int) |
| `goal.reached` | The race's goal was brewed. | `seconds` (float), `taps` (int) |
| `shift.started` | A stage of a contract began. | `contract` (String), `stage` (int) |
| `shift.finished` | A stage ended. No stars means it has to be tried again. | `contract` (String), `stage` (int), `stars` (int), `coins` (int) |
| `contract.finished` | A contract's last stage was done. | `contract` (String), `stars` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`art.gd`](art.gd) | Everything drawn in the works: kettles, leaves, people, trains and the places outside the window. |
| [`backdrop.gd`](backdrop.gd) | The place behind the works: a view outside over the workshop's own wall. |
| [`chime.gd`](chime.gd) | Small sounds, made from numbers so the game ships no files: brass, water and a whistle. |
| [`contracts.gd`](contracts.gd) | What the season is made of: the leaves, the machines the workshop can buy, the helpers, and the six contracts. |
| [`floor.gd`](floor.gd) | An empty shed and a tray of machines. |
| [`layer.gd`](layer.gd) | Kettleworks: a tea works to run. |
| [`look.gd`](look.gd) | The drawing and pressing every screen shares. |
| [`race.gd`](race.gd) | The classic race: one kettle, five kinds of machine and a goal to brew in one sitting. |
| [`service.gd`](service.gd) | A shift at the stove. |
| [`tasting.gd`](tasting.gd) | The judges' secret: three different leaves in three layers. |
| [`works.gd`](works.gd) | The works: the title, the season of contracts, the classic race, and what is kept between them. |

## Making your own game from it

You don't change Kettleworks. You build a new game on top of it, which is yours.

1. In the app, open Kettleworks and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Kettleworks and puts
   it in the catalogue.

To read Kettleworks exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/kettleworks.git
```

## Who can change what

- **Kettleworks:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Kettleworks can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
