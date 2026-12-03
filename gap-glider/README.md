# Gap Glider

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

One button. Tap to climb, let go to sink, thread the gaps for as long as you can.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Gap Glider* |
| Built on | [Paper Run](../paper-run) |
| What it adds | flying on one button, endless gates, a dusk skyline |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |

## What you can change when you extend it

Paper Run, the root of this game, opens `rules.*`, `zones`, `items`, `slots.*`.
A game built on this one can change those, except what's sealed.

Sealed, so no game built on this one can change it: `rules.world.gravity`.

Rules Gap Glider sets:

| Rule | Type | What it does |
|---|---|---|
| `glider.pace` | float, 50 to 1000 | How fast the plane flies forward, in pixels a second. |
| `glider.flap` | float, 50 to 2000 | How fast a tap lifts the plane. |
| `glider.gap` | float, 60 to 600 | How tall the gap in each gate is, in pixels. |
| `glider.spacing` | float, 120 to 2000 | How far apart the gates are, in pixels. |

Events Gap Glider sends:

| Event | When | What it carries |
|---|---|---|
| `collected` | The plane went through a gate. | `item` (String) |

Slots:

| Name | What it is |
|---|---|
| `hero` | Replaced: the paper plane. |
| `backdrop` | Replaced: the dusk skyline. |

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

Events Paper Run sends:

| Event | When | What it carries |
|---|---|---|
| `start` | Sent by the runtime once every layer is loaded. Paper Run builds the course. |  |
| `world.ready` | The course is built. | `world` (Node2D), `hero` (CharacterBody2D), `pad` (CanvasLayer), `camera` (Camera2D) |
| `hero.physics` | Every physics step, before the hero moves. | `hero` (CharacterBody2D), `delta` (float), `jump_pressed` (bool), `jump_held` (bool) |
| `hero.jumped` | The hero jumped. | `hero` (CharacterBody2D) |
| `hero.hurt` | The hero touched something that hurts. | `hero` (CharacterBody2D) |
| `collected` | Something was picked up. | `item` (String) |
| `stomped` | The hero landed on a walker. |  |
| `course.done` | The hero reached the flag. |  |
| `score.reset` | Send this to set the star count back to 0. |  |
| `hud.message` | Send this to show a line of text. | `text` (String) |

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

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`dusk.gd`](dusk.gd) | Fills the backdrop slot: a dusk sky in bands, a moon, a far skyline and the sea the plane must not touch. |
| [`layer.gd`](layer.gd) | Gap Glider: a one-button game built on Paper Run. |
| [`plane.gd`](plane.gd) | The hero as a folded paper plane that tips with its climb. |

## Making your own game from it

You don't change Gap Glider. You build a new game on top of it, which is yours.

1. In the app, open Gap Glider and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Gap Glider and puts
   it in the catalogue.

To read Gap Glider exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/gap-glider.git
```

## Who can change what

- **Gap Glider:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Gap Glider can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
