# Burrowmate

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A cosy eight-chapter pet care journey with little games, keepsakes and 40 untimed activity-book puzzles. Includes a classic 150-second day.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Burrowmate* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.2.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Put your own buttons and windows over a game](https://docs.godot.bitflinger.net/guide/ways-to-extend/your-own-buttons-and-windows.html) |
| Games built on it | [Burrowmate Name Tag](../burrowmate-name-tag) |

## What you can change when you extend it

Burrowmate, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Burrowmate sets:

| Rule | Type | What it does |
|---|---|---|
| `day.seconds` | float, 30 to 900 | How long the day lasts. |
| `needs` | Dictionary | Each need by name: `falls` is how much of it goes each second, `asks` is what the creature says when it runs low. |
| `care` | Dictionary | Each thing you can do by name: `seconds` it takes, and `gives`, how much each need changes. |
| `asks.below` | float, 0 to 1 | A need below this makes the creature ask. |
| `colours` | Dictionary | Hex colours for `back`, `floor`, `fur`, `belly`, `ink`, `bar`, `low` and `button`. |

Events Burrowmate sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The creature is awake. | `den` (Control) |
| `pet.asked` | A need ran low. | `need` (String) |
| `pet.cared` | You did something for it. | `care` (String) |
| `day.ended` | The day is over. | `wellbeing` (float) |
| `pet.care.completed` | A care action has finished. | `care` (String) |
| `den.modal` | An overlay asks the den to pause and block its input until closed. Each overlay uses its own owner string. | `owner` (String), `open` (bool) |
| `den.checkpoint` | An overlay requests a coordinated checkpoint. | `label` (String) |
| `den.save.blocked` | An overlay found a newer incompatible save; prevent overwriting it. |  |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`club.gd`](club.gd) | A separate, untimed activity book. |
| [`den.gd`](den.gd) | The den uses ordinary input and a safe per-layer save part. |
| [`journey.gd`](journey.gd) | A chapter is a short care session plus a distinct, untimed workshop. |
| [`layer.gd`](layer.gd) | Burrowmate: needs and care remain open data rules for variations. |

## Making your own game from it

You don't change Burrowmate. You build a new game on top of it, which is yours.

1. In the app, open Burrowmate and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Burrowmate and puts
   it in the catalogue.

To read Burrowmate exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/burrowmate.git
```

## Who can change what

- **Burrowmate:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Burrowmate can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
