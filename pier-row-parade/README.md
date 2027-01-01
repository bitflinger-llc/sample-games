# Pier Row Parade

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Pier Row with brass band parades: each brings a crowd, and you choose where the band stops to play.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Pier Row Parade* |
| Built on | [Pier Row](../pier-row) |
| What it adds | a parade every third day of the Quick Week, and a Grand Parade week |
| Version here | 2.0.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Send events the parent understands](https://docs.godot.bitflinger.net/guide/ways-to-extend/send-events-the-parent-hears.html) |

## What you can change when you extend it

Pier Row, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Pier Row Parade sets:

| Rule | Type | What it does |
|---|---|---|
| `parade.every` | int, 1 to 30 | In the Quick Week, a parade comes every this many days. |
| `parade.crowd` | int, 0 to 200 | How many visitors a parade brings. |
| `parade.at` | float, 0 to 60 | When it arrives, in seconds after the pier opens (the day's own seconds, at any speed). |
| `parade.stop_boost` | float, 0 to 0.5 | How much likelier the parade's crowd is to buy by the band's stop. |
| `parade.words` | String | The line shown when the crowd arrives. |

From [Pier Row](../pier-row):

Rules Pier Row sets:

| Rule | Type | What it does |
|---|---|---|
| `title` | String | The name on the week list. |
| `pier.plots` | int, 2 to 10 | Plots along the pier. |
| `stalls` | Dictionary | Each stall by name: its `cost`, the `price` of what it sells, the chance from 0 to 1 that a passing visitor `buys`, the `draw` it adds to the crowd, how many it can `serve` a day, its `upkeep` a day, `likes` (weather to a buying factor, such as {"sun": 1.6}), a hex `colour`, and a `name` and `look` if you like. |
| `scenarios` | Array | The weeks on offer, in order. Each is a Dictionary: `id`, `name`, `about`, `days`, `purse`, `weather` (one a day, or "random"), `crowd`, `stalls`, `upkeep`, `goal` {`kind`, `words`}, `stars` [three targets], `seed`, and `quick` for a week scored by coins alone. See scenarios.gd. |
| `weeks.open` | bool | Every week can be played at once, without earning a star on the one before. |
| `week.days` | int, 1 to 30 | Days in the Quick Week. |
| `day.visitors` | int | Visitors on a day with an empty pier. Each stall's draw adds to it. |
| `pier.crowd_most` | int | The most visitors on one day, before booked crowds. |
| `variety.bonus` | float, 0 to 1 | Extra chance to sell when the stalls either side are of other kinds. |
| `purse.start` | int | Coins to begin the Quick Week with. |

Events Pier Row sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The pier is empty and yours. | `pier` (Control) |
| `week.planning` | A week is starting. Answer with `crowd.booked` now to book crowds for its days. | `days` (int), `week` (String), `quick` (bool), `weeks` (Array) |
| `crowd.booked` | Pier Row listens for this one, while it sends `week.planning`. On day `day`, `at` seconds into it, `count` more visitors come (up to 200), once, at any speed. `band` true brings a band that stops where the player chooses; its crowd buys `boost` (up to 0.5) likelier there. | `day` (int), `at` (float), `count` (int), `why` (String), `band` (bool), `boost` (float) |
| `day.morning` | A new morning: time to build. | `day` (int), `weather` (String) |
| `stall.built` | A stall was built or improved. `level` counts the stall and its improvements. | `stall` (String), `level` (int) |
| `day.opened` | The pier opened for the day and the first visitors are on their way. | `day` (int) |
| `crowd.arrived` | Pier Row listens for this one. Send it while the pier is open and `count` more visitors come, up to 200. `why`, if you send it, is shown as the day's note. | `count` (int), `why` (String) |
| `day.closed` | The last visitor left. | `day` (int), `takings` (int) |
| `week.ended` | The last day closed. | `coins` (int), `week` (String), `stars` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Pier Row Parade: on parade days (every third day of the Quick Week, and the days its own Grand Parade week names) a brass band marches the length of the pier and brings a crowd with it. |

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
