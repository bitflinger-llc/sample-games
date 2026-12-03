# Pier Row Parade

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Pier Row with a brass band parade every third day that brings a crowd to your stalls.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Pier Row Parade* |
| Built on | [Pier Row](../pier-row) |
| What it adds | a parade |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Send events the parent understands](https://docs.godot.bitflinger.net/guide/ways-to-extend/send-events-the-parent-hears.html) |

## What you can change when you extend it

Pier Row, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Pier Row Parade sets:

| Rule | Type | What it does |
|---|---|---|
| `parade.every` | int, 1 to 30 | A parade comes every this many days. |
| `parade.crowd` | int, 0 to 200 | How many visitors it brings. |
| `parade.at` | float, 0 to 60 | When it arrives, in seconds after the pier opens. |
| `parade.words` | String | The line shown when the crowd arrives. |

From [Pier Row](../pier-row):

Rules Pier Row sets:

| Rule | Type | What it does |
|---|---|---|
| `pier.plots` | int, 2 to 10 | Plots along the pier. |
| `stalls` | Dictionary | Each stall by name: its `cost`, the `price` of what it sells, the chance from 0 to 1 that a passing visitor `buys`, the `draw` it adds to the crowd and a hex `colour`. |
| `week.days` | int, 1 to 30 | Days in the game. |
| `day.visitors` | int | Visitors on a day with an empty pier. Each stall's draw adds to it. |
| `variety.bonus` | float, 0 to 1 | Extra chance to sell when the stalls either side are of other kinds. |
| `purse.start` | int | Coins to begin with. |
| `colours` | Dictionary | Hex colours for `sky`, `sea`, `boards`, `plot`, `visitor`, `ink` and `button`. |

Events Pier Row sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The pier is empty and yours. | `pier` (Control) |
| `stall.built` | A stall was built or improved. | `stall` (String), `level` (int) |
| `day.opened` | The pier opened for the day and the first visitors are on their way. | `day` (int) |
| `crowd.arrived` | Pier Row listens for this one. Send it while the pier is open and `count` more visitors come, up to 200. `why`, if you send it, is shown as the day's note. | `count` (int), `why` (String) |
| `day.closed` | The last visitor left. | `day` (int), `takings` (int) |
| `week.ended` | The last day closed. | `coins` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Pier Row Parade: on every third day a brass band marches onto the pier at midday and brings a crowd with it. |

## Making your own game from it

You don't change Pier Row Parade. You build a new game on top of it, which is yours.

1. In the app, open Pier Row Parade and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Pier Row Parade and puts
   it in the catalogue.

To read Pier Row Parade exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/pier-row-parade.git
```

## Who can change what

- **Pier Row Parade:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Pier Row Parade can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
