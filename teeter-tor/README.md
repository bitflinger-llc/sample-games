# Teeter Tor

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A wobbly physics platformer: twenty short climbs of crates, tipping boards, logs, gusts, swinging weights and lifts, up to the summit beacon.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Teeter Tor* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 2.0.0, the version in the catalogue |
| Rating | All ages |

## What you can change when you extend it

Teeter Tor, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Teeter Tor sets:

| Rule | Type | What it does |
|---|---|---|
| `climbs` | Array | The climbs in order. Each is {id, name, chapter, about, par, hour, start, beacon, parts}; the parts are listed at the top of world.gd. Append climbs of your own, or replace these. |
| `classic` | Dictionary | The first climb from Teeter Tor 1, offered on the title. An empty Dictionary hides it. |
| `title` | String | The name on the title card. |
| `about` | String | The words under the title. |
| `finale` | String | What the last climb's card says when it's done. |
| `hero.push` | float, 1 to 80 | How hard the climber pushes along the ground. |
| `hero.speed` | float, 1 to 10 | How fast the climber walks, in metres a second. |
| `hero.hop` | float, 1 to 12 | How fast a hop leaves the ground, in metres a second. |
| `hero.steady` | float, 1 to 80 | How strongly the climber rights itself. Lower is wobblier. |
| `hero.weight` | float, 0.2 to 3 | How much gravity pulls on the climber. 1 is normal. |
| `crate.mass` | float, 0.1 to 10 | How heavy the crates are to shove. |
| `plank.count` | int, 1 to 4 | Loose planks across the gap in the first climb, as it was. |
| `controls.always` | bool | Show the thumb buttons on every screen, not only on phones. |
| `colours` | Dictionary | Hex colours for `rock`, `hero`, `crate`, `plank` and `beacon`. |

Events Teeter Tor sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | A climb is built. | `tor` (Node3D), `hero` (RigidBody3D) |
| `climb.started` | A climb began. | `climb` (int), `name` (String), `classic` (bool) |
| `hero.fell` | The climber fell off, or went back to the flag, and was set back. | `falls` (int) |
| `ledge.reached` | The climber reached a flag. Falls now set it, and everything loose, back to here. | `flag` (int) |
| `beacon.reached` | The climber stood on the beacon. | `seconds` (float), `falls` (int), `climb` (int) |
| `climb.done` | A climb's result, with its medals (0 to 2). | `climb` (int), `seconds` (float), `falls` (int), `medals` (int) |
| `card.shown` | A card came up: title, list, intro, pause or done. | `kind` (String) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`climbs.gd`](climbs.gd) | The climbs of Teeter Tor, in order. |
| [`game.gd`](game.gd) | The Teeter Tor screen: the climbs in order, a camera that shows where you land, the clock and falls, thumb buttons on a phone, and cards for the title, the climbs, a climb's start, a pause and the bea |
| [`layer.gd`](layer.gd) | Teeter Tor: a physics platformer root. |
| [`world.gd`](world.gd) | One climb of Teeter Tor, built from a description in `climbs.gd`. |

## Making your own game from it

You don't change Teeter Tor. You build a new game on top of it, which is yours.

1. In the app, open Teeter Tor and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Teeter Tor and puts
   it in the catalogue.

To read Teeter Tor exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/teeter-tor.git
```

## Who can change what

- **Teeter Tor:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Teeter Tor can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
