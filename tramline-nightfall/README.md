# Tramline Nightfall

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Tramline Dash from sunset into the night: the sky darkens and the moon comes up as you run.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Tramline Nightfall* |
| Built on | [Tramline Dash](../tramline-dash) |
| What it adds | nightfall |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Use the shared jewel look in 3D](https://docs.godot.bitflinger.net/guide/ways-to-extend/the-jewel-look-in-3d.html) |

## What you can change when you extend it

Tramline Dash, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Tramline Nightfall sets:

| Rule | Type | What it does |
|---|---|---|
| `nightfall.from` | float, 0 to 24 | The hour the run starts. |
| `nightfall.to` | float, 0 to 24 | The hour the sky stops changing. Earlier than `nightfall.from` makes a sunrise. |
| `nightfall.minutes` | float, 0.1 to 30 | How long the sky takes to get there, in minutes. |

From [Tramline Dash](../tramline-dash):

Rules Tramline Dash sets:

| Rule | Type | What it does |
|---|---|---|
| `run.speed` | float, 4 to 60 | Metres a second at the start. |
| `run.quicken` | float, 0 to 5 | Metres a second gained every second. |
| `run.fastest` | float | The speed the run tops out at. |
| `rows.gap` | float, 6 to 60 | Metres between rows of barriers at the start. The gap grows with speed. |
| `rows.kinds` | Array | What a lane in a row may hold: `low` (hop it), `high` (duck it), `full` (leave the lane), `token` and `clear`. Listing one more than once makes it commoner. |
| `hop.height` | float, 0.8 to 4 | How high a hop goes. |
| `sky.hour` | float, 0 to 24 | The hour the shared jewel sky shows when the run starts. 14 is the long amethyst dusk, 22 and later is night. |
| `seed` | int | 0 lays the track differently each run. Any other number lays it the same way. |
| `colours` | Dictionary | Hex colours for `sky`, `track`, `rail`, `runner`, `low`, `high`, `full` and `token`. |

Events Tramline Dash sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The track is laid. The sky material and the two lights come with it, so a game built on this one can change the hour with `Jewel.set_sky_hour` and `Jewel.light`. | `track` (Node3D), `environment` (Environment), `sky` (ShaderMaterial), `sun` (DirectionalLight3D), `fill` (DirectionalLight3D) |
| `token.taken` | The runner picked up a token. | `tokens` (int) |
| `run.ended` | The runner hit something. | `metres` (int), `tokens` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Tramline Nightfall: the run starts at sunset and night falls as you go. |

## Making your own game from it

You don't change Tramline Nightfall. You build a new game on top of it, which is yours.

1. In the app, open Tramline Nightfall and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Tramline Nightfall and puts
   it in the catalogue.

To read Tramline Nightfall exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/tramline-nightfall.git
```

## Who can change what

- **Tramline Nightfall:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Tramline Nightfall can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
