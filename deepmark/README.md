# Deepmark

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A small cave to explore on Inkspire: find three relics, each a new move that opens another way, then light the beacon.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Deepmark* |
| Built on | [Inkspire](../inkspire) |
| What it adds | one connected cave, relics for the dash, the wall climb and a second jump, a lever shortcut, a map |
| Version here | 2.0.0, the version in the catalogue |
| Rating | All ages |

## What you can change when you extend it

Paper Run, the root of this game, opens `rules.*`, `zones`, `items`, `slots.*`.
A game built on this one can change those, except what's sealed.

Sealed, so no game built on this one can change it: `rules.world.gravity`, `rules.climber.dash_speed`, `rules.climber.dash_time`.

Events Deepmark sends:

| Event | When | What it carries |
|---|---|---|
| `relic.found` | The hero picked up a relic. | `power` (String) |
| `beacon.lit` | The beacon was reached. The cave is finished. |  |

Slots:

| Name | What it is |
|---|---|
| `backdrop` | A dark cave wall. |

Items:

| Name | What it is |
|---|---|
| `relic` | A relic. Its word (`dash`, `climb` or `lift`) is the move it gives. |
| `beacon` | The goal. It lights when touched and sends `beacon.lit`. |
| `lever` | A lever: stand by it and press down to open the doors with the same word. |
| `door` | A door that a lever with the same word opens. |

From [Inkspire](../inkspire):

Rules Inkspire sets:

| Rule | Type | What it does |
|---|---|---|
| `climber.dash` | bool | Whether the hero can dash. One dash in the air, refilled on the ground. |
| `climber.climb` | bool | Whether the hero slides down walls and can jump off them. |
| `climber.dash_speed` | float | Speed of a dash, in pixels a second. |
| `climber.dash_time` | float | How long a dash lasts, in seconds. |
| `climber.slide` | float, 0 to 600 | Fastest fall while sliding down a wall, in pixels a second. |

Events Inkspire sends:

| Event | When | What it carries |
|---|---|---|
| `hero.dashed` | The hero dashed. | `hero` (CharacterBody2D) |

Slots:

| Name | What it is |
|---|---|
| `hero` | The climber, which extends Paper Run's hero with a dash and wall jumps. |

Items:

| Name | What it is |
|---|---|
| `banner` | The same as `checkpoint`: a flag that saves your place. |

Scripts a game built on it can load:

| Name | What it is |
|---|---|
| `climber.gd` | Paper Run's hero with a dash and wall jumps. Extend it to keep those and change the rest. |

From [Paper Run](../paper-run):

Rules Paper Run sets:

| Rule | Type | What it does |
|---|---|---|
| `hero.speed` | float, 50 to 1200 | How fast the hero runs, in pixels a second. |
| `hero.jump` | float, 0 to 2000 | How fast the hero leaves the ground when it jumps, in pixels a second. |
| `hero.double_jump` | bool | Whether the hero can jump again in the air. |
| `hero.spawn` | Vector2 | Where the hero starts and comes back to. |
| `world.gravity` | float | How hard the hero falls, in pixels a second squared. Sealed. |
| `world.fall_limit` | float | How far down the hero can fall before it is put back, in pixels. |
| `camera.follow` | bool | True: the camera follows the hero. False: it stays at `camera.centre`. |
| `camera.centre` | Vector2 | Where the camera looks when it doesn't follow the hero. |
| `hero.coyote` | float, 0 to 0.3 | How long after running off an edge a jump still works, in seconds. |
| `hero.jump_buffer` | float, 0 to 0.3 | How early a jump pressed before landing still counts, in seconds. |
| `hero.short_hop` | float, 0 to 1 | How much of the rise is kept when jump is let go early: lower means shorter hops. |
| `camera.width` | float | How much of the world the camera shows across, at least, in pixels. |
| `camera.height` | float | How much of the world the camera shows up and down, at least, in pixels. |
| `camera.y` | float | Keeps the camera at this height instead of following the hero up and down. |
| `courses` | Array | The courses, each {id, name, rows, goal?, hint?, done?}: rows of text, one character a 50 px tile. See course.gd for the letters. |
| `course.legend` | Dictionary | Extra letters for course rows, each naming an item: {"r": "relic:dash"} builds a `relic` item with `dash`. |
| `course.colours` | Dictionary | The paper colours of a course: {ground, top, edge}. |
| `courses.open` | bool | True: every course is open from the start, not one after another. |
| `menu` | String | "courses" shows the course list, "single" plays one course, "none" leaves the screens to a game built on this one. |
| `title` | String | The game's name on its screens. |
| `ready.extra` | String | A line added to the ready card, such as how to use a new move. |
| `walker.bounce` | float | How fast the hero bounces up off a walker it stomps, in pixels a second. |
| `spring.jump` | float, 0 to 2400 | How fast the hero leaves a spring when it jumps from one, in pixels a second. |
| `pad.always` | bool | Shows the touch buttons on every screen, not only on phones and tablets. |

Events Paper Run sends:

| Event | When | What it carries |
|---|---|---|
| `start` | Sent by the runtime once every layer is loaded. Paper Run builds the course. |  |
| `world.ready` | The course is built. | `world` (Node2D), `hero` (CharacterBody2D), `pad` (CanvasLayer), `camera` (Camera2D) |
| `hero.physics` | Every physics step, before the hero moves. | `hero` (CharacterBody2D), `delta` (float), `jump_pressed` (bool), `jump_held` (bool) |
| `hero.jumped` | The hero jumped. | `hero` (CharacterBody2D) |
| `hero.sprung` | The hero jumped from a spring. | `hero` (CharacterBody2D) |
| `hero.hurt` | The hero touched something that hurts. | `hero` (CharacterBody2D) |
| `collected` | Something was picked up. | `item` (String) |
| `stomped` | The hero landed on a walker. |  |
| `course.done` | The hero reached the flag. | `course` (String), `seconds` (float), `stars` (int), `falls` (int) |
| `score.reset` | Send this to set the star count back to 0. |  |
| `hud.message` | Send this to show a line of text. | `text` (String) |
| `checkpoint.reached` | The hero reached a checkpoint. | `at` (Vector2), `index` (int) |
| `game.ready` | The screens are built, before the first card. | `game` (Node), `hud` (Control), `pad` (CanvasLayer) |
| `game.paused` | The game paused: the pause card is up. |  |
| `game.resumed` | The game carries on after a pause. |  |
| `game.restart` | The player chose to start again. A game with `menu` "none" resets itself. |  |
| `ui.open` | Send this to show a card of your own and pause. | `kind` (String), `title` (String), `body` (String), `choices` (Array of {id, text, enabled?}) |
| `ui.chose` | The player picked a choice on a card a game built on this one opened. | `id` (String) |
| `hud.status` | Send this to set the top bar. | `title` (String), `goal` (String), `stars` (String) |

Slots:

| Name | What it is |
|---|---|
| `hero` | The character you play: a CharacterBody2D. Extend `hero.gd` to keep how it runs and jumps. |
| `backdrop` | The picture behind the course: a Node2D, drawn on a layer that doesn't scroll. |

Items:

| Name | What it is |
|---|---|
| `star` | A star to collect. It sends `collected` with `{"item": "star"}`. |
| `spike` | A spike that hurts the hero and sends it back. |
| `walker` | An enemy that walks back and forth. Land on it to stomp it. |
| `flag` | The end of the course. Touching it finishes the course. |
| `checkpoint` | A flag partway along. The hero comes back here when it falls, and the game saves here. |
| `sign` | A sign that shows its words when the hero passes. In course rows, signs are the letters a to h. |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`cave.gd`](cave.gd) | The cave: one course, two levels, four rooms across. |
| [`layer.gd`](layer.gd) | Deepmark: a metroidvania three layers deep (Paper Run, Inkspire, this). |
| [`map.gd`](map.gd) | Deepmark's map and the relic strip, drawn in dp over the cave. |
| [`relic.gd`](relic.gd) | A relic that grants a power. |

## Making your own game from it

You don't change Deepmark. You build a new game on top of it, which is yours.

1. In the app, open Deepmark and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Deepmark and puts
   it in the catalogue.

To read Deepmark exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/deepmark.git
```

## Who can change what

- **Deepmark:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Deepmark can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
