# Looproom

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A music toy: tap squares to build loops of notes and drums, chain them into songs, and try 13 small projects.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Looproom* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.2.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Make a sound from numbers](https://docs.godot.bitflinger.net/guide/ways-to-extend/make-a-sound-from-numbers.html) |
| Games built on it | [Looproom Warble](../looproom-warble) |

## What you can change when you extend it

Looproom, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Looproom sets:

| Rule | Type | What it does |
|---|---|---|
| `steps` | int, 4 to 32 | Squares in a row. Four of them make a beat. |
| `bpm` | float, 40 to 220 | Beats a minute to start at. |
| `rows` | Array | Each row from the top: `name`, `voice` (a name in `voices`), `note` as a MIDI number for the tuned voices, and `colour`. |
| `pattern` | Array | The loop to start with, a line of text for each row: `x` is on, anything else is off. |
| `voices` | Dictionary | Each voice by name, as a function `(t: float, hertz: float) -> float`: the sound `t` seconds into a note of that pitch, from -1 to 1. Comes with `bell`, `pluck`, `kick` and `tick`. |
| `volume` | float, 0 to 1 | How loud. The player has a volume of their own on top. |
| `note.seconds` | float, 0.05 to 3 | The longest a note may ring. The next note on its row cuts it off. |
| `scale` | Array | The notes a row can be moved to, as semitones above C, from 0 to 11. |
| `dials` | Array | Rules the player can turn while playing, each {key, name, about, low, high, stops, voices}: `key` is the rule, `stops` its settings from least to most, and `voices` the ones it changes. Kept with each tune. |
| `projects` | Array | Small things to try, each {id, name, about, bpm, goals}, with `pattern` to begin from, or `start` true for the starting loop, or `echo` true for tunes that are heard and not seen. goals.gd lists the kinds of goal. |
| `title` | String | The name on the first page. |
| `title.line` | String | The line under the name. |
| `help` | Array | What How it works says, a paragraph each. |
| `colours` | Dictionary | Hex colours for `back`, `cell`, `beat`, `ink` and `button`. |

Events Looproom sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The desk is on screen. Nothing sounds until the player presses Play. | `desk` (Control) |
| `cell.toggled` | A square was tapped or painted. | `row` (int), `step` (int), `on` (bool) |
| `loop.turned` | The loop came round to its first step. | `turns` (int), `notes` (int) |
| `round.done` | A hidden rhythm or tune was copied. | `project` (String), `round` (int) |
| `project.done` | Every goal of a project was met. | `id` (String) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`band.gd`](band.gd) | The sound. |
| [`desk.gd`](desk.gd) | The desk: the squares, the buttons round them and the pages over them. |
| [`goals.gd`](goals.gd) | Whether a project's goal is met by the tune as it stands. |
| [`grid.gd`](grid.gd) | The squares, with a ruler above them and the rows' names beside them. |
| [`kit.gd`](kit.gd) | Sizes and plain controls that fit the screen they are on. |
| [`layer.gd`](layer.gd) | Looproom: a music toy root. |
| [`projects.gd`](projects.gd) | Looproom's projects: small things to try, each with goals that tick themselves. |
| [`tune.gd`](tune.gd) | A tune, kept as plain data so it can be saved, copied and undone whole. |

## Making your own game from it

You don't change Looproom. You build a new game on top of it, which is yours.

1. In the app, open Looproom and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Looproom and puts
   it in the catalogue.

To read Looproom exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/looproom.git
```

## Who can change what

- **Looproom:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Looproom can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
