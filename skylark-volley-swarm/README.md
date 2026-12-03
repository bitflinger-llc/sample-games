# Skylark Volley Swarm

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Skylark Volley with a hornet swarm every twenty seconds, bigger each time.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Skylark Volley Swarm* |
| Built on | [Skylark Volley](../skylark-volley) |
| What it adds | hornet swarms |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Timed events](https://docs.godot.bitflinger.net/guide/ways-to-extend/timed-events.html) |

## What you can change when you extend it

Skylark Volley, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Skylark Volley Swarm sets:

| Rule | Type | What it does |
|---|---|---|
| `swarm.every` | int, 1 to 300 | Seconds between hornet swarms. |
| `swarm.first` | int, 1 to 60 | Hornets in the first swarm. |
| `swarm.more` | int, 0 to 20 | How many more hornets join each swarm after that. |
| `swarm.sides` | Array | Where each swarm comes in, from 0 (left) to 1 (right), taking turns. |

From [Skylark Volley](../skylark-volley):

Rules Skylark Volley sets:

| Rule | Type | What it does |
|---|---|---|
| `raiders` | Dictionary | Each raider by name: `health`, `speed` down the screen, `sway` side to side, seconds between its `shots` (0 for none), `points`, `size` and a hex `colour`. |
| `flights` | Array | The timetable. Each flight is `[second, raider, how many, x from 0 to 1]`. The game is won when the last flight is gone. |
| `kite.lives` | int, 1 to 9 | Hits the kite can take. |
| `kite.pace` | float, 0.05 to 2 | Seconds between the kite's shots. |
| `kite.harm` | int | What each of the kite's shots does. |
| `charm.every` | int | A charm drops from every so many raiders. Each charm adds a line of fire, up to five. |
| `colours` | Dictionary | Hex colours for `sky`, `star`, `kite`, `shot`, `their_shot`, `charm` and `ink`. |

Events Skylark Volley sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The sky is ready. | `sky` (Control) |
| `raider.downed` | A raider was shot down. | `raider` (String), `points` (int) |
| `charm.caught` | The kite caught a charm. | `lines` (int) |
| `kite.hit` | The kite was hit. | `lives` (int) |
| `clock.tick` | Once a second while the game runs. `send_flight` calls in raiders: a name from `raiders`, how many (up to 30) and where across the sky from 0 to 1. `note` shows a line of text for three seconds. | `seconds` (int), `send_flight` (Callable), `note` (Callable) |
| `game.ended` | The timetable ran out, or the kite's lives did. | `won` (bool), `points` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Skylark Volley Swarm: every twenty seconds a swarm of hornets dives in from a different side, on top of Skylark Volley's own timetable. |

## Making your own game from it

You don't change Skylark Volley Swarm. You build a new game on top of it, which is yours.

1. In the app, open Skylark Volley Swarm and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Skylark Volley Swarm and puts
   it in the catalogue.

To read Skylark Volley Swarm exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/skylark-volley-swarm.git
```

## Who can change what

- **Skylark Volley Swarm:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Skylark Volley Swarm can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
