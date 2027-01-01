# Reedmere Giants

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Four giants, one for each water. Find each one's lair, learn what it wants, and win a fight like no other.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Reedmere Giants* |
| Built on | [Reedmere](../reedmere) |
| What it adds | four giants with fights of their own, the outings that lead to them, two side orders, and every fish bigger, slower and worth twice the points |
| Version here | 2.0.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Build on the parent's numbers](https://docs.godot.bitflinger.net/guide/ways-to-extend/build-on-the-parents-numbers.html) |

## What you can change when you extend it

Reedmere, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

From [Reedmere](../reedmere):

Rules Reedmere sets:

| Rule | Type | What it does |
|---|---|---|
| `outing.seconds` | float, 20 to 600 | How long the quick outing lasts. The season's outings say their own. |
| `fish` | Array | Each kind of fish: `name`, `colour`, `depth` as `[from, to]` in parts of the water from 0 to 1, `speed`, `length` in pixels, `points` and `count`, which is how many swim in the quick outing. Optional: `cm` (centimetres to a pixel of length), `shape`, `taste` (how much it likes each bait, 0 to 1), `fight` (a name in `fights`), `nibbles`, `habit`, `about`. A kind of your own also swims in every season outing. |
| `snags` | int, 0 to 20 | Old boots drifting about. One on the hook is worth nothing and reels in slowly. |
| `line.speed` | float, 0.1 to 3 | Parts of the water the hook travels a second. |
| `boat.speed` | float, 50 to 2000 | Pixels a second the boat rows. |
| `colours` | Dictionary | Hex colours for `sky`, `water`, `deep`, `boat`, `line`, `ink` and `snag`. |
| `campaign` | Dictionary | The season: `id` (its save part), `game`, `title`, `start`, `chapters`, `tackle_after`, `ending` and `outings`. An outing has `id`, `name`, `water`, `hours`, `seconds`, `stock`, `wants`, `order`, `tip`, and may have `twists`, `boots`, `baits`, `choice`, `flow`, `weed`, `dark`, `silhouettes`, `suggest`, `extra`, `clue`, `after` (words for the result), `plain` (no bait), `fights` (by fish), and `side` with `opens`. |
| `waters` | Dictionary | Each water by name: `name`, `about`, `dress` (lilies, stones, reeds or cliffs) and the hex colours `water`, `deep`, `bed` and `far`. |
| `baits` | Dictionary | Each bait: `name`, `about`, and optionally `depth` as `[from, to]` where it works, and `moving` when it has to move. |
| `tackle` | Dictionary | Each piece of tackle: `name`, `about`, and what it changes: `notice`, `tension`, `reel` (times), `window` (seconds more), `nibbles` (more), `names`. |
| `moves` | Dictionary | What a hooked fish may do: `warn`, `now`, `good` and `bad` in words, `tell` and `lasts` in seconds, `answer` (give or hold), `arrow`, and where the pull goes while holding (`reel`) and letting go (`give`): over 1, the line parts. |
| `fights` | Dictionary | How a kind fights: `power`, `tires` (moves to answer before it comes in), `gap`, `moves` with weights, optional `phases`, or a `driver`: a script with `begin(sim, fight)` and `step(sim, fight, delta)` that runs the whole fight itself. |
| `twists` | Dictionary | What makes one outing unlike another, by name: each a script that extends `res://layers/reedmere/twist.gd`. |

Events Reedmere sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The lake is there, behind the first screen. | `water` (Control) |
| `fish.hooked` | Something took the hook. | `kind` (String) |
| `fish.landed` | The hook came up with something on it. | `kind` (String), `points` (int), `total` (int) |
| `fish.lost` | A hooked fish got away. | `kind` (String) |
| `outing.ended` | The light went, or the order was filled. | `points` (int), `landed` (int) |
| `order.ended` | A season outing was won or lost. | `outing` (String), `won` (bool), `extra` (bool) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`giant_fights.gd`](giant_fights.gd) | How each giant fights. |
| [`giant_signs.gd`](giant_signs.gd) | What happens in the giants' outings besides the fights: wakes to follow, posts to keep off, junk to lift, ledges to light. |
| [`giants.gd`](giants.gd) | The Four Giants: a campaign of its own for Reedmere's lake. |
| [`layer.gd`](layer.gd) | Reedmere Giants: every fish is a fifth longer, a little slower and worth twice the points. |

## Making your own game from it

You don't change Reedmere Giants. You build a new game on top of it, which is yours.

1. In the app, open Reedmere Giants and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Reedmere Giants and puts
   it in the catalogue.

To read Reedmere Giants exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/reedmere-giants.git
```

## Who can change what

- **Reedmere Giants:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Reedmere Giants can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
