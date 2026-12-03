# Kettleworks

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

An idle clicker: tap to brew, buy machines that brew for you, and watch the numbers run away.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Kettleworks* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.1.0, the version in the catalogue |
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
| `price` | Callable | A function `(cost: float, owned: int) -> float` that says what the next machine costs, from its first `cost` and how many you own. Kettleworks' own grows by `price.growth` each time. |
| `tap.cups` | float | Cups a tap brews. |
| `tap.share` | float, 0 to 1 | A tap also brews this share of what the machines brew in a second. |
| `goal` | float | Cups to brew. Reaching it ends the sitting and shows your time. Nothing is saved. |
| `colours` | Dictionary | Hex colours for `back`, `kettle`, `steam`, `card`, `ink` and `dim`. |

Events Kettleworks sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The kettle is on. | `works` (Control) |
| `machine.bought` | A machine was bought. | `machine` (String), `owned` (int) |
| `goal.reached` | The goal was brewed. | `seconds` (float), `taps` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Kettleworks: an idle clicker root, cut down to one sitting. |
| [`works.gd`](works.gd) | The kettle on the left, the machines on the right. |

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
