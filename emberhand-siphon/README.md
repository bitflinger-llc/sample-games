# Emberhand Siphon

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Three distinct deck-building journeys with Siphon healing actual harm, elite drafts and noncombat routes. Complete the Chronicle, or play a short warm-up.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Emberhand Siphon* |
| Built on | [Emberhand](../emberhand) |
| What it adds | a Siphon card with an effect Emberhand doesn't know, done by the child |
| Version here | 1.3.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [A new kind of card](https://docs.godot.bitflinger.net/guide/ways-to-extend/a-new-kind-of-card.html) |

## What you can change when you extend it

Emberhand, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Emberhand Siphon sets:

| Rule | Type | What it does |
|---|---|---|
| `siphon.share` | float, 0 to 3 | How much of the harm that gets through comes back as health. 1 is all of it. |

From [Emberhand](../emberhand):

Rules Emberhand sets:

| Rule | Type | What it does |
|---|---|---|
| `cards` | Dictionary | Each card by name: `cost` in sparks, and any of `harm`, `guard`, `draw`, `mend`, `sparks` and `weaken`, with a hex `colour`. A card can also name an `effect` of its own, with an `amount` and the `words` shown on the card. `reward` false keeps it out of the rewards. Expedition adds pierce, break_guard, ember, focus, and carry effects. |
| `deck.start` | Array | The names of the cards you begin with. |
| `foes` | Array | Each foe as `name`, `health`, a hex `colour` and a `plan`: a list of `[what, amount]` it repeats, where what is `strike` or `guard`. |
| `hero.health` | int | Your health for the whole run. |
| `turn.sparks` | int, 1 to 9 | Sparks to spend each turn. |
| `turn.draw` | int, 1 to 8 | Cards drawn each turn. |
| `rewards.offered` | int, 0 to 4 | Cards to choose from after a fight. 0 skips the choice. |
| `colours` | Dictionary | Hex colours for `back`, `card`, `ink`, `guard` and `button`. |
| `expedition.routes` | Array | Expedition encounters by act, place, story and choices; a choice is a foe with a plan, art, clue and optional phase, or a noncombat kind rest/forge/shrine. Replacing the authored route leaves the child route intact. |
| `display.title` | String | Optional title text for a child to distinguish its own presentation. |
| `expedition.profiles` | Dictionary | Chronicle archetypes by balanced/ember/ward: name, subtitle, story, colour and rare card names. The authored profiles use different starter build and opening effects. |

Events Emberhand sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The first fight is set. | `table` (Control) |
| `card.played` | A card was played. | `card` (String) |
| `card.effect` | A card with an effect was played. The supplied harm(amount) returns actual foe health removed past guard; mend(amount) returns actual hero health restored. | `card` (String), `effect` (String), `amount` (int), `harm` (Callable), `guard` (Callable), `mend` (Callable), `draw` (Callable), `say` (Callable) |
| `turn.ended` | The foe has acted. | `health` (int) |
| `foe.beaten` | A foe fell. | `foe` (String) |
| `card.taken` | A reward was added to the deck. | `card` (String) |
| `run.ended` | Every foe fell, or you did. | `won` (bool), `fights` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Emberhand Siphon: a new kind of card. |

## Making your own game from it

You don't change Emberhand Siphon. You build a new game on top of it, which is yours.

1. In the app, open Emberhand Siphon and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Emberhand Siphon and puts
   it in the catalogue.

To read Emberhand Siphon exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/emberhand-siphon.git
```

## Who can change what

- **Emberhand Siphon:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Emberhand Siphon can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
