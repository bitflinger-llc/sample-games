# Lantern Ward

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A tower defence: light lanterns along the road so the gloom never reaches the gate. Ten wards, nine kinds of gloom, and a vigil without end.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Lantern Ward* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 2.0.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Extend the parent's script](https://docs.godot.bitflinger.net/guide/ways-to-extend/extend-the-parents-script.html) |
| Games built on it | [Lantern Ward Arc](../lantern-ward-arc) |

## What you can change when you extend it

Lantern Ward, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Lantern Ward sets:

| Rule | Type | What it does |
|---|---|---|
| `map` | Array | The quick ward, as rows of text. `S` is where gloom starts, `.` is road, `G` is the gate, `o` is a stone to build on, `O` a high stone that sees 0.7 squares further, `t` a tree, `~` water, and anything else is moor. A single road must be one unbroken line. With more than one `S`, each takes the shortest way to a gate. |
| `lanterns` | Dictionary | Each lantern by name: `cost`, `reach` in squares, `harm`, seconds between `beats`, `slow` (0 to 1, how much it slows what it hits), `splash` in squares and a hex `colour`. It may also have a `name`, an `about` line, `pierce` (true to go through shells), `brittle` (0.45 makes what it hits take 45% more harm), `boost` (what a beacon gives its neighbours), `quick` (false keeps it out of the quick ward), and `branches`: a list of two, each a `name`, an `about` and the numbers it changes, to choose from at the last brightening. With a `script` that extends `lantern.gd`, the lantern is made from that script. |
| `glooms` | Dictionary | Each kind of gloom by name: `name`, `about`, `health`, `speed` in squares a second, `bounty`, and `gap`, the seconds between two in a row. It may have `shell` (taken off every hit), `warm` (0 to 1, how much of a slowing it shrugs off), `mends` (health a second it gives those around it), `splits` and `splits_into` (what it bursts into, and how many), `sheds` and `every` (what comes loose from it, and how often), `takes` (lights it puts out at the gate) and `size`. |
| `waves` | Array | The quick ward's waves, each as `[count, health, speed, bounty]`, with a kind of gloom after it if you like, or a list of those. Or in words, as in `journeys`. |
| `journeys` | Array | The roads on the first page: a list, each a Dictionary with a `name` and its `wards`. A ward has an `id` nobody else uses, `name`, `about`, `map`, `lanterns` (names), `purse`, `lives`, `waves` ("8 mist, 3 husk@2 & 2 wisp": a comma follows on, & comes at the same time, @2 takes the second road), `tough` (times the health in `glooms`) and `grows` (how much tougher each wave is than the last). It may have `tips`, `losses` (lights you may lose for the second star), `goal` for the third (`most` lanterns lit, `without` one kind, or `coins` left) and `unpaid` (true when gloom pays nothing). Empty for only the quick ward. |
| `vigil` | Dictionary | The ward whose waves never end, written like a ward in `journeys` but with no `waves`. Give its map two roads. Empty for none. |
| `title` | String | What the game calls itself on its first page. |
| `purse.start` | int | Coins you begin the quick ward with. |
| `gate.lives` | int, 1 to 99 | Gloom the gate can take in the quick ward. |
| `brighten.most` | int, 1 to 9 | How many times a lantern can be brightened. |
| `colours` | Dictionary | Hex colours for `moor`, `road`, `stone`, `gloom`, `gate`, `ink` and `button`. |

Events Lantern Ward sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The first page is on screen. | `ward` (Control) |
| `lantern.built` | A lantern was built or brightened. | `lantern` (String), `level` (int) |
| `wave.sent` | A wave started down the road. | `wave` (int) |
| `wave.cleared` | A wave is over and more are to come. | `wave` (int) |
| `gloom.faded` | A gloom was put out. | `bounty` (int), `kind` (String) |
| `gate.reached` | A gloom got to the gate. | `lives` (int) |
| `ward.ended` | Every wave is done, or the gate fell. `ward` is its id, `quick` for the quick ward, and `stars` is 0 to 3. | `held` (bool), `lives` (int), `ward` (String), `stars` (int) |

Scripts a game built on it can load:

| Name | What it is |
|---|---|
| `lantern.gd` | The base every lantern extends. Override `aim(ward)` to choose what to shine at, or `strike(ward, gloom)` to change what happens when it does. The ward offers `glooms()`, `place(gloom)`, `hurt(gloom, amount)` (and `true` after the amount to go through a shell), `slow(gloom, by, seconds)`, `weaken(gloom, by, seconds)` and `flash(from, to, colour, splash)`. |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`beacon.gd`](beacon.gd) | The beacon: it never shines at the gloom. |
| [`lantern.gd`](lantern.gd) | The base every lantern extends. |
| [`layer.gd`](layer.gd) | Lantern Ward: a tower defence root. |
| [`panel.gd`](panel.gd) | The buttons and words beside the ward while it is played. |
| [`scene.gd`](scene.gd) | Draws the ward: the moor and the road once, and what moves each frame. |
| [`screens.gd`](screens.gd) | Everything around the ward: the panel with its words and buttons, and the pages of wards. |
| [`sounds.gd`](sounds.gd) | Small sounds made here from numbers, so there is no sound file: a bell for a lantern lit, a breath for gloom that fades, a low knock at the gate. |
| [`ward.gd`](ward.gd) | The ward itself: the roads, the lanterns, the gloom and the purse. |
| [`wards.gd`](wards.gd) | What the game is made of: the kinds of gloom, the lanterns, and the wards of the journey. |

## Making your own game from it

You don't change Lantern Ward. You build a new game on top of it, which is yours.

1. In the app, open Lantern Ward and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Lantern Ward and puts
   it in the catalogue.

To read Lantern Ward exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/lantern-ward.git
```

## Who can change what

- **Lantern Ward:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Lantern Ward can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
