# Rinkside Slapshot

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Rinkside with a slapshot: tap with a second finger, or press space, to fire the puck at the goal.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Rinkside Slapshot* |
| Built on | [Rinkside](../rinkside) |
| What it adds | a slapshot |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Add a control](https://docs.godot.bitflinger.net/guide/ways-to-extend/add-a-control.html) |

## What you can change when you extend it

Rinkside, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Rinkside Slapshot sets:

| Rule | Type | What it does |
|---|---|---|
| `slapshot.speed` | float, 100 to 5000 | How fast a slapshot sends the puck, in rink units a second. The rink's `puck.fastest` still caps it. |

Events Rinkside Slapshot sends:

| Event | When | What it carries |
|---|---|---|
| `slapshot.fired` | You fired a slapshot. | `puck` (Vector2) |

From [Rinkside](../rinkside):

Rules Rinkside sets:

| Rule | Type | What it does |
|---|---|---|
| `goals.to_win` | int, 1 to 21 | Goals that win the match. |
| `goal.width` | float, 80 to 500 | How wide each goal is. The rink is 1280 by 720. |
| `puck.fastest` | float, 300 to 3000 | The puck's top speed, in rink units a second. |
| `puck.slide` | float, 0 to 1 | How much speed the puck keeps each second. 1 never slows. |
| `bot.speed` | float, 100 to 2000 | How fast the bot's striker moves. |
| `colours` | Dictionary | Hex colours for `ice`, `line`, `puck`, `you`, `bot` and `ink`. |

Events Rinkside sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The puck is on the spot. | `rink` (Control) |
| `player.input` | Sent with every touch and key before the rink uses it. Set `handled` to true to take it for yourself. `striker` and `puck` are where they are, in rink units of 1280 by 720, and `push` is a function that sends the puck off at a speed if your striker can reach it. | `event` (InputEvent), `handled` (bool), `striker` (Vector2), `puck` (Vector2), `push` (Callable) |
| `goal.scored` | A goal. | `by_you` (bool), `you` (int), `bot` (int) |
| `match.ended` | One side reached the goals to win. | `won` (bool) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Rinkside Slapshot: a new control. |

## Making your own game from it

You don't change Rinkside Slapshot. You build a new game on top of it, which is yours.

1. In the app, open Rinkside Slapshot and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Rinkside Slapshot and puts
   it in the catalogue.

To read Rinkside Slapshot exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/rinkside-slapshot.git
```

## Who can change what

- **Rinkside Slapshot:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Rinkside Slapshot can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
