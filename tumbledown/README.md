# Tumbledown

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A physics puzzle: take away the right props, in the right order, so each marble rolls, drops and settles in a cup.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Tumbledown* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 2.0.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Stack children that each add](https://docs.godot.bitflinger.net/guide/ways-to-extend/stack-children.html) |
| Games built on it | [Tumbledown Ramps](../tumbledown-ramps) |

## What you can change when you extend it

Tumbledown, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Tumbledown sets:

| Rule | Type | What it does |
|---|---|---|
| `campaigns` | Array | The campaigns to play. Each is `{id, name, about, levels}`; a level has `name`, `hint`, `par`, `balls`, `cups` and `parts` on a 1000 by 1000 board. See world.gd for the parts. |
| `campaign.first` | String | The id of the campaign a new player starts in. |
| `title` | String | The name on the title card. |
| `marble.bounce` | float, 0 to 0.9 | How springy the marbles are. |
| `marble.size` | float, 8 to 60 | The marbles' radius on the board. |
| `colours` | Dictionary | Hex colours for `wall`, `prop`, `plank`, `marble` and `cup`. |

Events Tumbledown sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The game is set up. | `game` (Node) |
| `level.started` | A puzzle began. | `campaign` (String), `level` (int) |
| `block.removed` | A pink part was tapped. | `taps` (int) |
| `level.solved` | Every marble settled in a cup. | `campaign` (String), `level` (int), `taps` (int) |
| `marble.lost` | A marble fell off the board; the game shows a card to try again. |  |
| `card.shown` | A card came up over the board. | `kind` (String) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`game.gd`](game.gd) | The Tumbledown screen: the board, the words and buttons around it, and cards for the title, the puzzle list and each result. |
| [`layer.gd`](layer.gd) | Tumbledown: a physics puzzle root. |
| [`levels.gd`](levels.gd) | Tumbledown's puzzles. |
| [`world.gd`](world.gd) | One Tumbledown board: the physics and the drawing, with no buttons or words. |

## Making your own game from it

You don't change Tumbledown. You build a new game on top of it, which is yours.

1. In the app, open Tumbledown and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Tumbledown and puts
   it in the catalogue.

To read Tumbledown exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/tumbledown.git
```

## Who can change what

- **Tumbledown:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Tumbledown can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
