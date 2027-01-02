# Coldharbour

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A survival crafting game: gather, make fire and shelter, and find a way home over eight chapters, or just last one night.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Coldharbour* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 2.0.1, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Add two things that fit together](https://docs.godot.bitflinger.net/guide/ways-to-extend/add-two-things-that-fit-together.html) |
| Games built on it | [Coldharbour Flax](../coldharbour-flax) |

## What you can change when you extend it

Coldharbour, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Coldharbour sets:

| Rule | Type | What it does |
|---|---|---|
| `shore.size` | Array | Squares across and down. |
| `shore.things` | Dictionary | Each thing to gather by name: how `many` there are, what it `gives`, how many seconds it takes to `regrow` (0 for never) and a hex `colour`. `look` draws it as a `tree`, `rock`, `bush`, `reeds`, `flower`, `mussels`, `herb` or `shell`; or give a plain `shape`: `peak`, `block`, `diamond` or `dot`. Leave both out and the shore picks a shape. In the journey, `zone` lists the map letters it grows on (grass if left out), and everything grows back. |
| `recipes` | Dictionary | Each recipe by name: what it `needs` as a dictionary of counts, and what it does: `warms` (a fire, in squares), `feeds`, `shelters` true, `doubles` a thing you gather (or a list of them), `slows_cold` (0.6 is 40% slower), `carries` (how many more of each thing), `sails` (how much faster the boat goes), `lights` (a torch, in seconds), or `gives` other things. `by_fire` true needs a fire near by. `chapters` lists the only chapters that offer it. |
| `chapters` | Array | The journey, in order, each a Dictionary; the layer's `chapters.gd` says what goes in one. Empty for a game that is only one night. |
| `journey.things` | Dictionary | Things that grow only in the chapters that name them, in the same form as `shore.things`. |
| `journey.recipes` | Dictionary | Recipes only for the chapters that name them, in the same form as `recipes`. |
| `journey.hunger_seconds` | float | How long a full belly lasts in the journey. |
| `journey.cold_seconds` | float | How long you last in the journey's night air. |
| `journey.fire_seconds` | float | How long a new fire burns in the journey before it needs wood. |
| `journey.pack` | int | How many of each thing you can carry in the journey. |
| `day.seconds` | float | How long one night's daylight lasts. |
| `night.seconds` | float | How long the night lasts. Outlasting it wins. |
| `hunger.seconds` | float | How long a full belly lasts. |
| `cold.seconds` | float | How long you last in the night air without a fire or a shelter. |
| `seed` | int | 0 lays the shore out differently each time. |
| `colours` | Dictionary | Hex colours for `day` (the grass), `night`, `you`, `fire`, `shelter`, `ink`, `button`, `sand` and `sea`. |

Events Coldharbour sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | You are on the shore. | `shore` (Control) |
| `thing.gathered` | You picked something up. | `thing` (String), `held` (int) |
| `recipe.crafted` | You made something. | `recipe` (String) |
| `night.fell` | The light has gone. |  |
| `night.ended` | A night is over: you lasted until dawn, or did not. | `survived` (bool) |
| `chapter.began` | A chapter was started from its beginning. | `id` (String) |
| `goal.reached` | One of a chapter's goals is done. `goal` counts from 1. | `chapter` (String), `goal` (int) |
| `place.finished` | Something was built, brought in, or someone was helped. | `chapter` (String), `place` (String) |
| `chapter.ended` | A chapter's last goal is done. | `id` (String), `nights` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`art.gd`](art.gd) | Everything on the shore, drawn with a few flat shapes. |
| [`chapters.gd`](chapters.gd) | The journey: eight chapters as data. |
| [`hud.gd`](hud.gd) | Everything flat on the screen. |
| [`layer.gd`](layer.gd) | Coldharbour: a survival crafting root. |
| [`shore.gd`](shore.gd) | The shore: walking, gathering, making, hunger, cold, tides, weather and the night, for both ways to play. |

## Making your own game from it

You don't change Coldharbour. You build a new game on top of it, which is yours.

1. In the app, open Coldharbour and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Coldharbour and puts
   it in the catalogue.

To read Coldharbour exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/coldharbour.git
```

## Who can change what

- **Coldharbour:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Coldharbour can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
