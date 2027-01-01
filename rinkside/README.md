# Rinkside

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Table hockey: quick matches first to five, eight drills, and four cups of rivals who each have a habit to find out.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Rinkside* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.2.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Add a control](https://docs.godot.bitflinger.net/guide/ways-to-extend/add-a-control.html) |
| Games built on it | [Rinkside Slapshot](../rinkside-slapshot) |

## What you can change when you extend it

Rinkside, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Rinkside sets:

| Rule | Type | What it does |
|---|---|---|
| `goals.to_win` | int, 1 to 21 | Goals that win a quick match. A cup rival says its own. |
| `goal.width` | float, 80 to 500 | How wide each goal is, unless a rival's rink says its own. The rink is 1280 by 720. |
| `puck.fastest` | float, 300 to 3000 | The puck's top speed, in rink units a second. |
| `puck.slide` | float, 0 to 1 | How much speed the puck keeps each second. 1 never slows. |
| `bot.speed` | float, 100 to 2000 | How fast the bot's striker moves in a normal quick match. The other strengths and every rival are slower or faster in proportion. |
| `shot.clock` | float, 0 to 60 | Seconds a puck may stay in one half before the other side serves. 0 for ever. |
| `cups` | Array | The cups in order, each a Dictionary: `id`, `name`, `about`, `rivals`, and `open` set to true if it needn't wait for the cup before it. A rival is a Dictionary: `id`, `name`, `about`, `tip`, `to` (goals to win), `plays` (its habit and how good it is: see `rival.gd`), `also` (what wins the second star), and if you like `second` (another striker) and `rink` (the court: see `content.gd`). Empty for none. |
| `drills` | Array | The drills in order, each a Dictionary: `id`, `name`, `say`, `kind` (`score`, `save` or `clear`), `pucks`, `medals` (how many earn bronze, silver and gold), `spots`, and if you like `rink`. See `content.gd`. Empty for none. |
| `lesson.next` | String | The `id` of a drill to offer straight after the first lesson. Empty for none. |
| `colours` | Dictionary | Hex colours for `ice`, `line`, `puck`, `you`, `bot` and `ink`. |

Events Rinkside sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The rink is on screen, at its first page. | `rink` (Control) |
| `player.input` | Sent with every touch and key during play, before the rink uses it. Set `handled` to true to take it for yourself. `striker` and `puck` are where they are and `at` is where the touch is, in rink units of 1280 by 720 with your goal on the left, whichever way the screen is held. `dragging` is true while a finger already moves the striker. `push` is a function that sends the puck off at a speed if your striker can reach it. Give it a second number over 1 and the puck knocks back a rival who blocks it. | `event` (InputEvent), `handled` (bool), `striker` (Vector2), `puck` (Vector2), `push` (Callable), `at` (Vector2), `dragging` (bool) |
| `match.step` | Sent every frame of play, before anything moves. `keys` is which way the movement keys point, `can_reach` is whether `push` would work, and setting `still` to true keeps your striker where it is for this frame. | `delta` (float), `striker` (Vector2), `puck` (Vector2), `puck_speed` (Vector2), `can_reach` (bool), `push` (Callable), `keys` (Vector2), `still` (bool) |
| `rink.say` | Send this to put a few words on the ice for a moment. | `text` (String) |
| `play.stopped` | Play has stopped: a pause, a goal, or the end. Let go of anything you were in the middle of. |  |
| `rink.drawn` | The rink is being drawn. Draw on `canvas` in rink units: it goes on the ice, under the strikers. | `canvas` (CanvasItem), `striker` (Vector2), `puck` (Vector2) |
| `goal.scored` | A goal in a match. | `by_you` (bool), `you` (int), `bot` (int) |
| `match.ended` | One side reached the goals to win. | `won` (bool) |
| `drill.ended` | A drill is over. `medal` is 0 for none, up to 3 for gold. | `id` (String), `good` (int), `medal` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`content.gd`](content.gd) | The cups, the rivals and the drills, as data. |
| [`court.gd`](court.gd) | Everything on the ice that moves: pucks, strikers, posts, sparks, and the words over them. |
| [`drill.gd`](drill.gd) | One drill: a row of pucks to shoot, stop or dig out, one at a time, with no rival. |
| [`hud.gd`](hud.gd) | The score, the names and the pause button, around the rink: above and below it on a phone held upright, at its sides on a wide one, above it otherwise. |
| [`ice.gd`](ice.gd) | The parts of the rink that don't move: the ice, the lines, the boards, the goals and the crowd. |
| [`layer.gd`](layer.gd) | Rinkside: a sports root for one player against a bot: quick matches, drills and four cups of rivals. |
| [`match.gd`](match.gd) | One match on the rink, with no pictures and no input: the puck, the strikers, the boards and the score. |
| [`pages.gd`](pages.gd) | The pages between matches: a title, some words and buttons. |
| [`rink.gd`](rink.gd) | Rinkside itself: the match on the ice, the pages around it, what the finger and the keys do, and what is kept in the save. |
| [`rival.gd`](rival.gd) | How a rival plays. |
| [`sounds.gd`](sounds.gd) | The rink's sounds, made here rather than loaded: a knock, a board, a goal, a whistle. |

## Making your own game from it

You don't change Rinkside. You build a new game on top of it, which is yours.

1. In the app, open Rinkside and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Rinkside and puts
   it in the catalogue.

To read Rinkside exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/rinkside.git
```

## Who can change what

- **Rinkside:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Rinkside can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
