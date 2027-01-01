# Mirrorbloom

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A drawing toy: every stroke is mirrored round the middle into a kaleidoscope pattern. Seven brushes, a gallery and 12 small projects.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Mirrorbloom* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.2.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [A brush with its own shader](https://docs.godot.bitflinger.net/guide/ways-to-extend/a-brush-with-its-own-shader.html) |
| Games built on it | [Mirrorbloom Glitter](../mirrorbloom-glitter) |

## What you can change when you extend it

Mirrorbloom, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Mirrorbloom sets:

| Rule | Type | What it does |
|---|---|---|
| `palette` | Array | The hex colours you can paint with at first. |
| `palettes` | Array | More sets of colours, each {name, colours}. |
| `papers` | Array | Hex colours the paper can have, besides `back`. |
| `mirrors` | Array | The numbers of wedges the Mirrors button steps through. The first is where it starts. |
| `flip` | bool | Whether each wedge also holds its own reflection. |
| `brushes` | Array | The brushes, the first the plainest. Each has a `name`, and may have a `material`, such as a ShaderMaterial, that each of its strokes is drawn with, and any of `about`, `taper` (0 to 1, thin at the ends), `soft` (0 to 1), `alpha`, `stamp` (`dot` or `leaf`, one every `gap` widths), `fill` (true to fill the shape drawn) and `paper` (true to paint with the paper's colour). |
| `brush.first` | String | The name of the brush in hand at the start. |
| `brush.width` | float, 1 to 60 | How wide a middling stroke is, in pixels of a page 720 high. The player can halve it or double it. |
| `points.most` | int, 100 to 50000 | The most points one picture can hold. Past it the page is full, and says so. A finished stroke keeps only the points its curve needs. |
| `dials` | Array | Rules the player can turn while painting, each {key, name, about, low, high, stops}: `key` is the rule and `stops` its settings from least to most. Kept with each picture. |
| `motion.calm` | bool | True when the player asked for less movement. Set by the game; a brush's shader can listen for it. |
| `projects` | Array | Ways of working to try, each {id, name, about, mirrors, brush, goals}. goals.gd lists the kinds of goal. |
| `title` | String | The name on the first page. |
| `title.line` | String | The line under the name. |
| `help` | Array | What How it works says, a paragraph each. |
| `colours` | Dictionary | Hex colours for `back`, `guide`, `ink` and `button`. |

Events Mirrorbloom sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The page is on screen. | `page` (Control) |
| `stroke.drawn` | A finger lifted. | `points` (int), `strokes` (int) |
| `page.cleared` | The page was wiped. |  |
| `project.done` | Every goal of a project was met. | `id` (String) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`goals.gd`](goals.gd) | Whether a project's goal is met by the picture as it stands. |
| [`kit.gd`](kit.gd) | Sizes and plain controls that fit the screen they are on. |
| [`layer.gd`](layer.gd) | Mirrorbloom: a drawing toy root. |
| [`page.gd`](page.gd) | The page: the paper, the buttons round it and the sheets of choices over it. |
| [`picture.gd`](picture.gd) | A picture, kept as plain data: {name, paper, dials, strokes}. |
| [`projects.gd`](projects.gd) | Mirrorbloom's projects: ways of working to try, each with goals that tick themselves. |
| [`ribbon.gd`](ribbon.gd) | Turns a stroke's points into one mesh, and holds that mesh once for every mirror. |
| [`sheet.gd`](sheet.gd) | The square of paper. |

## Making your own game from it

You don't change Mirrorbloom. You build a new game on top of it, which is yours.

1. In the app, open Mirrorbloom and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Mirrorbloom and puts
   it in the catalogue.

To read Mirrorbloom exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/mirrorbloom.git
```

## Who can change what

- **Mirrorbloom:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Mirrorbloom can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
