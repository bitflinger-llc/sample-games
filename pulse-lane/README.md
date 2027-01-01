# Pulse Lane

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A rhythm runner: hop the blocks and duck the bars on the beat, through three lanes of charts made in code.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Pulse Lane* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 2.0.0, the version in the catalogue |
| Rating | All ages |

## What you can change when you extend it

Pulse Lane, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Pulse Lane sets:

| Rule | Type | What it does |
|---|---|---|
| `title` | String | The name on the chart list. |
| `charts` | Array | The charts, in order. Each: `id`, `name`, `lane`, `bpm`, `about`, and `steps`: a letter a half beat, `h` a block, `d` a bar, `.` nothing (spaces are ignored). See charts.gd. |
| `lanes` | Array | The lanes charts belong to: `id`, `name`, a hex `colour`, the music's `root` (a MIDI note) and `scale` (semitones). |
| `charts.open` | bool | Every chart can be played at once, without a medal on the one before. |
| `song.bpm` | float, 60 to 200 | Beats a minute of the Classic chart. |
| `song.track` | Array | The Classic chart, one entry a beat: 0 is open track, 1 a block to hop, 2 a bar to duck. |
| `song.notes` | Array | The Classic chart's tune, one note a beat as a MIDI number, 0 for a rest. It repeats. |
| `song.volume` | float, 0 to 1 | How loud the music is, 0 to 1. Players can also switch sound off in Settings. |

Events Pulse Lane sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The lane is on screen and the chart list is up. | `lane` (Control) |
| `song.started` | A chart starts its count-in. | `chart` (String), `practice` (bool) |
| `beat` | A beat of the chart arrived (from 0, after the count-in). | `index` (int) |
| `obstacle.passed` | A note was judged: `judgement` is perfect, good, early, late or miss; `clean` is perfect or good. | `index` (int), `clean` (bool), `streak` (int), `judgement` (String), `offset_ms` (int) |
| `song.done` | The chart ended (not in practice). | `clean` (int), `of` (int), `best_streak` (int), `accuracy` (float), `medal` (String), `chart` (String) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`charts.gd`](charts.gd) | The charts Pulse Lane offers, lane by lane. |
| [`judge.gd`](judge.gd) | Judges taps against a chart's notes by time alone. |
| [`lane.gd`](lane.gd) | Pulse Lane: hop the blocks and duck the bars, on the beat. |
| [`layer.gd`](layer.gd) | Pulse Lane: a rhythm runner root. |
| [`stage.gd`](stage.gd) | The lane as drawn: the notes coming in from the right to the line where they are played, the runner on the line, the count-in and the judgements. |
| [`synth.gd`](synth.gd) | Makes a chart's music, one sample at a time, in code: a game can't ship a sound file, and made this way the music can never drift from the chart. |

## Making your own game from it

You don't change Pulse Lane. You build a new game on top of it, which is yours.

1. In the app, open Pulse Lane and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Pulse Lane and puts
   it in the catalogue.

To read Pulse Lane exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/pulse-lane.git
```

## Who can change what

- **Pulse Lane:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Pulse Lane can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
