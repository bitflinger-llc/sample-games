# Skylark Volley

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Fly a magic kite up ten skies: weave through the raiders' shots, keep the lanterns lit, and beat five guardians.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Skylark Volley* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 2.0.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Timed events](https://docs.godot.bitflinger.net/guide/ways-to-extend/timed-events.html) |
| Games built on it | [Skylark Volley Swarm](../skylark-volley-swarm) |

## What you can change when you extend it

Skylark Volley, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Skylark Volley sets:

| Rule | Type | What it does |
|---|---|---|
| `raiders` | Dictionary | Each raider by name: `health`, `speed` down the screen, `sway` side to side, seconds between its `shots` (0 for none), `points`, `size` and a hex `colour`. Optional: `art` (a shape's name), `one` (as in "a gnat"), and `fire` for the journey's skies. |
| `flights` | Array | The classic level's timetable. Each flight is `[second, raider, how many, x from 0 to 1]`, and may add how they fly together and which way they come. The level is won when the last flight is gone. |
| `kite.lives` | int, 1 to 9 | Hits the kite can take in the classic level. In the journey, every one over 3 is a heart more. |
| `kite.pace` | float, 0.05 to 2 | Seconds between the kite's shots. |
| `kite.harm` | int | What each of the kite's shots does. |
| `charm.every` | int | A charm drops from every so many raiders. Each charm adds a line of fire, up to five. |
| `colours` | Dictionary | Hex colours for `sky`, `star`, `kite`, `shot`, `their_shot`, `charm` and `ink`. |
| `journey` | Dictionary | The skies: `id` (its save part), `game`, `title`, `start`, `regions`, `picks` (after how many skies a tail is offered), `second` (when two tails fit), `wear` (what its tails are called), `ending` and `skies`. A sky has `id`, `name`, `goal`, `tip`, `aims`, `flights`, and may have `guardian`, `balloon`, `need`, `guard`, `dark`, `mirror`, `opening`, and `swarms` or anything else of your own. The top of journey.gd lists what a line of `flights` can say. |
| `raiders.more` | Dictionary | The journey's own raiders, and what it adds to `raiders`: a kind in both takes its numbers from `raiders`. |
| `guardians` | Dictionary | Captains and guardians: `name`, `size`, `colour`, `art`, `points`, `y`, `roam`, `rate`, `say`, `last`, and `phases`, each with `health`, `rest`, `attacks`, and if you like `dip` (how far it swoops) and `armour` (`kind`, `many`, `reach`, `spin`: raiders that circle it and have to go first). An attack has `do` (fan, ring, spiral, curtain, rise, beam, charge, walls, bolts, gust, clouds, call, send), `tell` in seconds, and its numbers, or a `run`: a Callable `(flight, guardian, attack, seconds)` that gives back true when it is over. |
| `kites` | Dictionary | Each kite: `name`, `short`, `about`, `hearts`, `speed`, `harm`, `body` (how near a shot may come) and `after` how many skies it opens. |
| `tails` | Dictionary | What a kite can wear: `name`, `short`, `about`, and one of `side`, `needle`, `spark`, `shield`, `ribbon` or `act` with `wait` and `button`. `act` is "bell", or a Callable given the flight. |
| `shapes` | Dictionary | Shapes of your own for `send_flight`: each a Callable `(flight, raider, how many, x)` that calls the flight's `warn`, `arrow` and `spawn`. |
| `art` | Dictionary | Shapes to draw raiders with, by name: a list of facets, `[tone, [x, y, ...], mirrored]`, about one unit across. See art.gd. |

Events Skylark Volley sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The sky is ready. | `sky` (Control) |
| `raider.downed` | A raider was shot down. | `raider` (String), `points` (int) |
| `charm.caught` | The kite caught a charm. | `lines` (int) |
| `kite.hit` | The kite was hit. | `lives` (int) |
| `clock.tick` | Once a second while a flight runs; the clock waits while a captain or guardian is in the sky. `send_flight` calls in raiders: a name from `raiders`, how many (up to 30) and where across the sky from 0 to 1, and if you like how they fly together: file, row, vee, stair, pair, rain, or a name from `shapes`. `note` shows a line of text for three seconds. `sky` is the sky being flown, as the `journey` rule has it. | `seconds` (int), `send_flight` (Callable), `note` (Callable), `sky` (Dictionary) |
| `game.ended` | A flight was won or lost. | `won` (bool), `points` (int) |
| `sky.ended` | A sky of the journey was won or lost. | `sky` (String), `won` (bool), `stars` (int) |
| `sky.checkpoint` | A sky can be taken up again from here. | `sky` (String) |
| `guardian.arrived` | A captain or guardian came in. | `guardian` (String) |
| `guardian.downed` | A captain or guardian was beaten. | `guardian` (String) |
| `lantern.out` | A raider got past and a lantern went out. | `lit` (int) |
| `seed.caught` | The kite caught a star seed. | `seeds` (int) |
| `gate.passed` | The kite went through a gate. | `gates` (int) |
| `balloon.hit` | A hooked raider tore the balloon. | `hearts` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`art.gd`](art.gd) | Every shape in the sky, cut like a jewel: a few flat facets of one colour with a thin pale edge. |
| [`attacks.gd`](attacks.gd) | What captains and guardians do. |
| [`dark.gdshader`](dark.gdshader) | A night with holes in it: each light is a place on the screen and a reach. |
| [`flight.gd`](flight.gd) | One flight, from the first raider to the last: everything that moves, and nothing that is drawn. |
| [`hud.gd`](hud.gd) | What is said over a flight: hearts, lines of fire, points, how far along it is, a guardian's health, and the two buttons. |
| [`journey.gd`](journey.gd) | The Skylark's Journey as data: ten skies, who flies in them, who guards them, and what a kite can wear. |
| [`keep.gd`](keep.gd) | What is kept between sittings: skies flown and their stars, tails and kites, the best classic flight, the last checkpoint and the settings. |
| [`layer.gd`](layer.gd) | Skylark Volley: a shoot-'em-up root. |
| [`pages.gd`](pages.gd) | The words and buttons of every screen, as blocks for ui.gd to lay out. |
| [`sky.gd`](sky.gd) | The game around a flight: which screen is up, what a press does, and what a flight leaves behind. |
| [`sounds.gd`](sounds.gd) | Every sound in Skylark Volley, worked out from numbers: see the guide page on making a sound from numbers. |
| [`ui.gd`](ui.gd) | Words, buttons and little pictures laid out for any screen, and the rules for pressing them. |
| [`veil.gdshader`](veil.gdshader) | Clouds, thin where the kite is. |
| [`view.gd`](view.gd) | Draws a flight. |

## Making your own game from it

You don't change Skylark Volley. You build a new game on top of it, which is yours.

1. In the app, open Skylark Volley and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Skylark Volley and puts
   it in the catalogue.

To read Skylark Volley exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/skylark-volley.git
```

## Who can change what

- **Skylark Volley:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Skylark Volley can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
