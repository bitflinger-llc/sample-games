# Quickwit in French

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Quickwit with every question, answer and word on screen in French.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Quickwit in French* |
| Built on | [Quickwit](../quickwit) |
| What it adds | the whole game in French, from two rules |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Replace every word of a game](https://docs.godot.bitflinger.net/guide/ways-to-extend/replace-every-word.html) |

## What you can change when you extend it

Quickwit, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

From [Quickwit](../quickwit):

Rules Quickwit sets:

| Rule | Type | What it does |
|---|---|---|
| `questions` | Array | Each question as `[what is asked, the right answer, wrong, wrong, wrong]`. The answers are shuffled when shown. |
| `strings` | Dictionary | Every other word the game shows: `question`, `points`, `streak`, `result` and `again`. Each keeps its `%d` marks, which the game fills with numbers. |
| `round.questions` | int, 1 to 50 | Questions in a round, drawn at random. |
| `answer.seconds` | float, 2 to 60 | Seconds to answer each. |
| `colours` | Dictionary | Hex colours for `back`, `card`, `ink`, `right`, `wrong` and `clock`. |

Events Quickwit sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The first question is up. | `quiz` (Control) |
| `question.answered` | An answer was given, or the clock ran out. | `right` (bool), `streak` (int), `points` (int) |
| `round.ended` | The last question was answered. | `points` (int), `right` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Quickwit in French: every word Quickwit shows lives in two rules, `questions` and `strings`, so translating the game means setting those two rules and nothing else. |

## Making your own game from it

You don't change Quickwit in French. You build a new game on top of it, which is yours.

1. In the app, open Quickwit in French and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Quickwit in French and puts
   it in the catalogue.

To read Quickwit in French exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/quickwit-in-french.git
```

## Who can change what

- **Quickwit in French:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Quickwit in French can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
