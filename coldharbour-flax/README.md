# Coldharbour Flax

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Coldharbour with flax on the shore, and a basket made from it that doubles every berry you pick.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Coldharbour Flax* |
| Built on | [Coldharbour](../coldharbour) |
| What it adds | flax, a basket |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Add two things that fit together](https://docs.godot.bitflinger.net/guide/ways-to-extend/add-two-things-that-fit-together.html) |

## What you can change when you extend it

Coldharbour, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

From [Coldharbour](../coldharbour):

Rules Coldharbour sets:

| Rule | Type | What it does |
|---|---|---|
| `shore.size` | Array | Squares across and down. |
| `shore.things` | Dictionary | Each thing to gather by name: how `many` there are, what it `gives`, how many seconds it takes to `regrow` (0 for never) and a hex `colour`. `shape` is `peak`, `block`, `diamond` or `dot`; leave it out and the shore picks one. |
| `recipes` | Dictionary | Each recipe by name: what it `needs` as a dictionary of counts, and what it does: `warms` (a fire, in squares), `feeds`, `shelters` true, or `doubles` a thing you gather. |
| `day.seconds` | float | How long the daylight lasts. |
| `night.seconds` | float | How long the night lasts. Outlasting it wins. |
| `hunger.seconds` | float | How long a full belly lasts. |
| `cold.seconds` | float | How long you last in the night air without a fire or a shelter. |
| `seed` | int | 0 lays the shore out differently each time. |
| `colours` | Dictionary | Hex colours for `day`, `night`, `you`, `fire`, `shelter`, `ink` and `button`. |

Events Coldharbour sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | You are on the shore. | `shore` (Control) |
| `thing.gathered` | You picked something up. | `thing` (String), `held` (int) |
| `recipe.crafted` | You made something. | `recipe` (String) |
| `night.fell` | The light has gone. |  |
| `night.ended` | You lasted until dawn, or did not. | `survived` (bool) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Coldharbour Flax: two additions that only work together. |

## Making your own game from it

You don't change Coldharbour Flax. You build a new game on top of it, which is yours.

1. In the app, open Coldharbour Flax and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Coldharbour Flax and puts
   it in the catalogue.

To read Coldharbour Flax exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/coldharbour-flax.git
```

## Who can change what

- **Coldharbour Flax:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Coldharbour Flax can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
