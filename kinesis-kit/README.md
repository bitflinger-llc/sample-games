# Kinesis Kit

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

The rules of Kinesis and a practice hall: warm things, chill things, learn routines, mind your Strain. Build a story on it.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Kinesis Kit* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 0.7.0, the version in the catalogue |
| Rating | Ages 13 and up |
| Games built on it | [Wrenfield](../wrenfield) |

## What you can change when you extend it

Kinesis Kit, the root of this game, opens `rules.*`, `zones`.
A game built on this one can change those, except what's sealed.

Rules Kinesis Kit sets:

| Rule | Type | What it does |
|---|---|---|
| `player.speed` | float, 1 to 12 | How fast a student walks, in metres a second. |
| `player.jump` | float, 2 to 14 | How fast a student leaves the ground when they jump, in metres a second. |
| `world.gravity` | float, 5 to 60 | How hard everything falls, in metres a second squared. |
| `kinesis.reach` | float, 0.5 to 2 | Multiplies how far every student can reach. 1 is about ten metres for a sharp-eyed student. |
| `kinesis.strain` | float, 0.25 to 4 | Multiplies how fast casting fills the Strain bar. |
| `kinesis.recovery` | float, 0.25 to 4 | Multiplies how fast Strain drains when you rest. |
| `usher.patience` | float, 1 to 60 | Seconds a frozen pipe or a seized Usher stays that way. |
| `kinesis.start` | String | The room a new game starts in: the name of a zone. |
| `kinesis.cast` | Array | The students, a list of Dictionaries. Empty means one newcomer. |
| `kinesis.tasks` | Array | The Planner's lines in order, each {id, text}. |
| `kinesis.pod` | Array | The Pod tab's lines, each {title, about}. |
| `kinesis.title` | Dictionary | The words on the title screen: {title, line, foot}. |
| `kinesis.skills` | Dictionary | Spells a game adds or changes, by id: {name, about, strain}. |
| `kinesis.spells` | Array | The ids of spells already taught when a new game starts. |
| `kinesis.places` | Dictionary | What each room is called on screen, by zone id. |
| `kinesis.revisit` | String | The room a finished story opens in, to look round in. Empty is the room it ended in. |
| `kinesis.day` | String | The day it is in the story, shown with the place on the title screen and in the menu. |
| `kinesis.orders` | Array | The ids of orders a game asks a question about when they are Reworded. Any other order is settled at once. |
| `kinesis.continues` | Array | Finish labels of older versions that have more after them now. A save finished with one carries on. |

Events Kinesis Kit sends:

| Event | When | What it carries |
|---|---|---|
| `start` | Sent by the runtime once every layer is loaded. The kit shows its title screen. |  |
| `say` | Heard: start a conversation. The room stops until it ends. A line can ask with choices and then. | `lines` (Array), `tag` (String) |
| `said` | A conversation ended. | `tag` (String), `picked` (int), `picks` (Array) |
| `go` | Heard: move to another room through a fade. | `room` (String) |
| `note` | Heard: add a line to the Notes tab. | `text` (String) |
| `give` | Heard: put something in the Satchel. | `id` (String), `name` (String), `about` (String), `shed` (float) |
| `task.finish` | Heard: tick a line on the Planner. | `id` (String) |
| `task.done` | A line on the Planner was ticked. | `id` (String) |
| `toast` | Heard: show a short message. | `text` (String), `seconds` (float) |
| `usher.say` | Heard: the Usher or droid nearest the student says this. | `text` (String), `seconds` (float) |
| `title` | Heard: go back to the title screen. |  |
| `student.chosen` | The player picked who to play. | `id` (String), `resumed` (bool) |
| `room.entered` | A room was built and the student put at its door. | `room` (String), `node` (Node3D), `first` (bool) |
| `spot.used` | The player used a spot in the room. | `room` (String), `spot` (String) |
| `student.winded` | Strain reached the top. The room is set back. |  |
| `target.changed` | Something warm or cold crossed a threshold. | `name` (String), `state` (String) |
| `usher.seized` | An Usher froze up. | `usher` (Node3D), `porter` (bool) |
| `usher.bumped` | An Usher pushed the student back. | `usher` (Node3D) |
| `rival.begin` | Heard: every rival in the room starts their bout. |  |
| `become` | Heard: the player becomes that student where they stand. | `id` (String) |
| `learn` | Heard: teaches everyone a spell. | `id` (String) |
| `equip` | Heard: puts a spell or an item in slot 0 or 1 of a student. | `student` (String), `slot` (int), `id` (String) |
| `spell.learned` | A spell was taught for the first time. | `id` (String) |
| `slot.changed` | What is in one of a student's two slots changed. | `student` (String), `slot` (int), `id` (String) |
| `item.used` | Something from the Satchel was used. | `id` (String), `student` (String) |
| `skill.used` | A student cast a spell. | `id` (String), `student` (String), `target` (Node3D), `hit` (bool) |
| `ward.spent` | A Ward took a knock and is gone. | `student` (String) |
| `thing.moved` | A Block was pushed or pulled a step. | `name` (String), `node` (Node3D), `to` (Vector3) |
| `thing.held` | Shatter landed on a pane that was not frozen. | `name` (String), `node` (Node3D) |
| `thing.broken` | A frozen pane was shattered. | `name` (String), `node` (Node3D) |
| `plate.changed` | Weight came onto a floor plate or left it. | `name` (String), `node` (Node3D), `down` (bool) |
| `panel.written` | A keypad's code was written. | `name` (String), `node` (Node3D) |
| `droid.hurt` | A droid lost pips. | `droid` (Node3D), `name` (String), `left` (int), `how` (String) |
| `droid.down` | A droid shut down. | `droid` (Node3D), `name` (String), `size` (String) |
| `droid.reached` | A droid got to the student. | `droid` (Node3D), `name` (String), `intent` (String) |
| `rival.hurt` | A Push or Pull landed on a rival. | `rival` (Node3D), `name` (String), `left` (int) |
| `rival.pushed` | A rival's Push landed on the student. | `rival` (Node3D), `name` (String) |
| `rival.down` | A rival sat down. The bout is over. | `rival` (Node3D), `name` (String) |
| `thing.steadied` | A Steady took hold of a thing, or let go of it. | `name` (String), `node` (Node3D), `heat` (float), `held` (bool) |
| `vessel.changed` | A flask came into its band or left it. | `name` (String), `node` (Node3D), `held` (bool) |
| `valve.changed` | A valve opened or shut. | `name` (String), `node` (Node3D), `open` (bool) |
| `checkpoint` | Heard: take a checkpoint now. |  |
| `checkpoint.taken` | A checkpoint was just copied. A layer with a save part of its own copies it now. |  |
| `checkpoint.saved` | The last checkpoint has been written. | `label` (String) |
| `finish` | Heard: the story has been played to its end. The title shows it as finished. | `label` (String) |
| `unfinish` | Heard: a finished story goes on, and Continue comes back. |  |
| `room.state` | Heard: sets what a room's restore will be given. | `room` (String), `state` (Dictionary) |
| `rival.blocked` | A rival's Push was stopped by something solid. | `rival` (Node3D), `name` (String) |
| `join` | Heard: puts another student from the cast in this room. | `id` (String), `at` (Vector3), `yaw` (float) |
| `leave` | Heard: takes that student out of the player's hands. | `id` (String) |
| `student.swapped` | The player became another student in the room. | `id` (String), `from` (String) |
| `plan` | Heard: write the Planner's lines afresh, each {id, text, done, side, now}. A line with side set is optional, and now puts it at the top of the screen while it is being done. | `tasks` (Array) |
| `gather` | Heard: bring everyone else in the room to the student's side. |  |
| `room.forget` | Heard: forget what was solved in a room, so it can be done again. | `room` (String) |
| `order.asked` | Someone Reworded an order. | `id` (String), `node` (Node3D) |
| `order.set` | Heard: the order is settled. | `id` (String) |
| `thing.anchored` | An Anchor left something warming or cooling by itself. way is 1 or -1. | `name` (String), `node` (Node3D), `way` (float) |
| `gap.bridged` | A Jury-rig bridged a break. | `name` (String), `node` (Node3D) |
| `lever.freed` | A stuck lever was warmed loose. | `name` (String), `node` (Node3D) |
| `lever.thrown` | A lever was thrown. | `name` (String), `node` (Node3D) |
| `lever.early` | Someone tried a lever before its time. | `name` (String), `node` (Node3D) |
| `lever.stuck` | Someone tried a lever that is rusted. | `name` (String), `node` (Node3D) |
| `seam.shut` | A damp gap was frozen shut. | `name` (String), `node` (Node3D) |
| `floe.laid` | Ice was laid on a tile of water. | `name` (String), `node` (Node3D) |
| `floe.tore` | Ice tore, because nothing was under it. | `name` (String), `node` (Node3D) |
| `floe.melted` | A tile of ice melted. | `name` (String), `node` (Node3D) |
| `gauge.changed` | A gauge came into its band or left it. | `name` (String), `node` (Node3D), `held` (bool) |
| `lure.changed` | A warm bench or rack became warm enough to draw machines, or stopped. | `name` (String), `node` (Node3D), `warm` (bool) |
| `ram.held` | A Lean is holding a ram door. | `node` (Node3D) |
| `ram.shut` | A ram door closed, and is opening again. | `node` (Node3D) |
| `panel.missed` | Someone wrote to a changing panel while its lamps were dim. | `name` (String), `node` (Node3D) |
| `cue.called` | A cue lamp changed: wait, and or now. | `node` (Node3D), `word` (String) |
| `steward.down` | A heat steward's knee froze and it knelt. | `node` (Node3D) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`body.gd`](body.gd) | Gathers every plane of one figure into a single mesh that bends on a skeleton. |
| [`build.gd`](build.gd) | Building blocks for rooms: a shell to stand in, air and light, windows, doors and people. |
| [`controls.gd`](controls.gd) | One set of controls for touch, a controller and the keyboard. |
| [`figure.gd`](figure.gd) | A person: one mesh of flat planes that bends on a skeleton, built in code, so none of it adds to the size of the layer. |
| [`foes.gd`](foes.gd) | What fights back: droids of three sizes and four temperaments, and other students. |
| [`gear.gd`](gear.gd) | More things that react to heat: what the eight signature routines are for, and the fittings later rooms are made from. |
| [`hall.gd`](hall.gd) | The practice hall: one room with a puddle, a leaking pipe, an Usher, a crate, a small droid, and a board that teaches a spell each time it is read, for trying everything with nothing at stake. |
| [`hud.gd`](hud.gd) | What is on screen while playing: Strain, who you are, what is in the two slots, the next thing on the Planner, a prompt when something can be used, and passing remarks. |
| [`layer.gd`](layer.gd) | Kinesis Kit: the rules and machinery of Kinesis, with no story in it. |
| [`look.gd`](look.gd) | How Kinesis is drawn. |
| [`menu.gd`](menu.gd) | The pause screen: tabs, walked with a stick, the arrow keys or a finger, each a list that wraps its lines and scrolls, and two buttons under it that never move. |
| [`player.gd`](player.gd) | The student the player walks around as, and the camera behind them. |
| [`robots.gd`](robots.gd) | The drill droids as they look in a storybook room: a round-bellied warden, a small teapot of a chaser and a big slow kettle of a hauler. |
| [`room.gd`](room.gd) | One room: its bounds, where the student comes in, and the spots that can be used. |
| [`sculpted.gd`](sculpted.gd) | Real miniature meshes authored in Blender, imported as ordinary Godot assets. |
| [`skills.gd`](skills.gd) | Spells: what Excite and Draw become once a student has been taught to put them together. |
| [`storybook.gd`](storybook.gd) | The storybook miniature look: a room built from chunky shapes with soft corners, no two of them quite alike, as if cut and painted by hand for a model. |
| [`storybook_assets/chaser.glb`](storybook_assets/chaser.glb) |  |
| [`storybook_assets/chaser_low.glb`](storybook_assets/chaser_low.glb) |  |
| [`storybook_assets/crate.glb`](storybook_assets/crate.glb) |  |
| [`storybook_assets/hair_braid.glb`](storybook_assets/hair_braid.glb) |  |
| [`storybook_assets/hair_crop.glb`](storybook_assets/hair_crop.glb) |  |
| [`storybook_assets/hair_flop.glb`](storybook_assets/hair_flop.glb) |  |
| [`storybook_assets/hair_long.glb`](storybook_assets/hair_long.glb) |  |
| [`storybook_assets/hair_part.glb`](storybook_assets/hair_part.glb) |  |
| [`storybook_assets/hair_puffs.glb`](storybook_assets/hair_puffs.glb) |  |
| [`storybook_assets/hair_tail.glb`](storybook_assets/hair_tail.glb) |  |
| [`storybook_assets/hauler.glb`](storybook_assets/hauler.glb) |  |
| [`storybook_assets/hauler_low.glb`](storybook_assets/hauler_low.glb) |  |
| [`storybook_assets/stones.glb`](storybook_assets/stones.glb) |  |
| [`storybook_assets/student_angular.glb`](storybook_assets/student_angular.glb) |  |
| [`storybook_assets/student_components.glb`](storybook_assets/student_components.glb) |  |
| [`storybook_assets/student_tall.glb`](storybook_assets/student_tall.glb) |  |
| [`storybook_assets/vik_hair.glb`](storybook_assets/vik_hair.glb) |  |
| [`storybook_assets/vik_outfit.glb`](storybook_assets/vik_outfit.glb) |  |
| [`storybook_assets/warden.glb`](storybook_assets/warden.glb) |  |
| [`storybook_assets/warden_low.glb`](storybook_assets/warden_low.glb) |  |
| [`students.gd`](students.gd) | What a student's scores mean in play. |
| [`surfaces/brick.webp`](surfaces/brick.webp) |  |
| [`surfaces/cloth.webp`](surfaces/cloth.webp) |  |
| [`surfaces/flags.webp`](surfaces/flags.webp) |  |
| [`surfaces/iron.webp`](surfaces/iron.webp) |  |
| [`surfaces/planks.webp`](surfaces/planks.webp) |  |
| [`surfaces/plaster.webp`](surfaces/plaster.webp) |  |
| [`surfaces/stone.webp`](surfaces/stone.webp) |  |
| [`surfaces/timber.webp`](surfaces/timber.webp) |  |
| [`talk.gd`](talk.gd) | A conversation: one line at a time along the bottom of the screen. |
| [`thermal.gd`](thermal.gd) | Something a student can warm or chill. |
| [`things.gd`](things.gd) | The things in a room that react to heat, and the Ushers. |
| [`title.gd`](title.gd) | The title screen: the name, a way back to where you were, and who to start a new day as. |
| [`ui.gd`](ui.gd) | What every screen in the kit draws with: text that grows on a small screen, wraps, and is measured before anything is laid out round it. |

## Making your own game from it

You don't change Kinesis Kit. You build a new game on top of it, which is yours.

1. In the app, open Kinesis Kit and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Kinesis Kit and puts
   it in the catalogue.

To read Kinesis Kit exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger/kinesis-kit.git
```

## Who can change what

- **Kinesis Kit:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Kinesis Kit can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
