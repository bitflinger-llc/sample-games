# Breachline Last Light

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A vivid night robot arcade with numbered station routes, light glyph matching, glow stations and quick matches.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Breachline Last Light* |
| Built on | [Breachline](../breachline) |
| What it adds | twilight-to-night lighting, renamed tour courses, changed objective order, night wayfinding |
| Version here | 1.2.0, the version in the catalogue |
| Rating | Ages 10 and up |
| What it teaches | [Rules that change while playing](https://docs.godot.bitflinger.net/guide/ways-to-extend/rules-that-change-while-playing.html) |

## What you can change when you extend it

Breachline, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Breachline Last Light sets:

| Rule | Type | What it does |
|---|---|---|
| `nightfall.hours` | Array | The hour each round starts at. Past the end of the list, the last one. |
| `nightfall.reactions` | Array | The bots' reaction time each round, in seconds. Smaller is sharper. |

From [Breachline](../breachline):

Rules Breachline sets:

| Rule | Type | What it does |
|---|---|---|
| `map` | Array | Rows of text. `#` is a wall, `P` is where you start, `B` is a post a bot may start on, anything else is floor. |
| `sky.hour` | float, 0 to 24 | The hour the shared jewel sky shows. It can change during a match and the sky follows. |
| `rounds.to_win` | int, 1 to 9 | Rounds either side needs to take the match. |
| `bots.count` | int, 1 to 12 | Bots in a round. There must be at least this many posts. |
| `bots.health` | int | What a bot can take. |
| `bots.reaction` | float, 0 to 5 | Seconds between a bot seeing you and its first shot. |
| `bots.pace` | float, 0.1 to 5 | Seconds between a bot's shots. |
| `bots.aim` | float, 0 to 1 | Chance a bot's shot lands at close range. It falls away with distance. |
| `bots.harm` | int | What a bot's shot takes from you. |
| `bots.speed` | float | How fast a bot walks, in metres a second. |
| `player.health` | int | What you can take in a round. |
| `player.speed` | float | How fast you walk, in metres a second. |
| `weapon.harm` | int | What your shot takes from a bot. |
| `weapon.magazine` | int, 1 to 99 | Shots before you must reload. |
| `weapon.reload` | float | Seconds a reload takes. |
| `colours` | Dictionary | Hex colours for `sky`, `floor`, `wall`, `bot` and `tracer`. |
| `tour.night` | bool | Night-themed challenge goals and names. |
| `tour.seed` | int | Seed for fixed tour station locations and glyphs; robot retries vary by attempt. |

Events Breachline sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The compound is built. | `compound` (Node3D) |
| `round.began` | A round started. | `round` (int) |
| `shot.fired` | You fired. | `hit` (bool) |
| `bot.down` | A bot was put down. | `left` (int) |
| `round.ended` | A round was won or lost. | `won` (bool), `you` (int), `bots` (int) |
| `match.ended` | One side took enough rounds. | `won` (bool) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Breachline Last Light: each round starts later in the day, and the bots get sharper as the light goes. |

## Making your own game from it

You don't change Breachline Last Light. You build a new game on top of it, which is yours.

1. In the app, open Breachline Last Light and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Breachline Last Light and puts
   it in the catalogue.

To read Breachline Last Light exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/breachline-last-light.git
```

## Who can change what

- **Breachline Last Light:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Breachline Last Light can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
