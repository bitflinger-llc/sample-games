# Wrenfield

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A school on a cold coast to walk through: the first day's rooms, and behind them the grounds with twenty-seven more, from a glasshouse to a clock tower.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Wrenfield* |
| Built on | [Kinesis Kit](../kinesis-kit) |
| What it adds | thirty-eight places for the Kinesis Kit: the courtyard, atrium, east corridor, boathouse, engine house and drill hall, a classroom with three flasks to hold, a dining hall with kitchen arms, a quiet map room, and a boiler house with valves, steam and a pump, then the grounds and everything round them: a trials course, glasshouse, lab, library, chapel, coal cellar, infirmary, steam tunnels, machine hall, great hall, bell tower and more |
| Version here | 0.7.0, the version in the catalogue |
| Rating | Ages 13 and up |
| Games built on it | [Kinesis](../kinesis) |

## What you can change when you extend it

Kinesis Kit, the root of this game, opens `rules.*`, `zones`.
A game built on this one can change those, except what's sealed.

Rules Wrenfield sets:

| Rule | Type | What it does |
|---|---|---|
| `wrenfield.after_drill` | String | Where the drill hall's far door leads. "" leaves it to a game on top. |
| `wrenfield.after_class` | String | Where the classroom door leads. "" leaves it to a game on top. |
| `wrenfield.after_dining` | String | Where the dining hall's door leads. "" leaves it to a game on top. |
| `wrenfield.after_boilers` | String | Where the boiler house's far door leads. "" leaves it to a game on top. |
| `wrenfield.after_maproom` | String | Where the map room's far door leads. "" leaves it to a game on top. |
| `wrenfield.west_open` | bool | Whether the atrium's west door, to the drill hall, may open once the floor is dry. |
| `wrenfield.pump_needs_spark` | bool | Whether the number two pump starts only for a Spark. Otherwise warming it will do. |
| `wrenfield.after_place` | String | Where a room made with a Plan leads when someone leaves it. "" leaves it to a game on top. |
| `wrenfield.grounds_open` | bool | Whether the way from the front yard round to the grounds is open. |
| `wrenfield.season` | String | How the grounds are drawn: autumn, winter, spring or summer. |
| `wrenfield.doors` | Dictionary | The rooms that can be gone into from the grounds, {place: prompt}. |
| `wrenfield.marks` | Dictionary | Which of those doors are marked, {place: main or side}. |
| `wrenfield.nooks` | Dictionary | Whose corner of the grounds has something in it, {student: prompt}. |
| `wrenfield.talk` | bool | Whether a game on top answers place.sat with place.talked. |

Events Wrenfield sends:

| Event | When | What it carries |
|---|---|---|
| `atrium.dried` | A puddle in the atrium is gone. | `left` (int) |
| `atrium.iced` | A puddle in the atrium froze. | `left` (int) |
| `atrium.refilled` | The leak put a puddle back. | `left` (int) |
| `atrium.opened` | The atrium floor is dry and its doors are open. |  |
| `enginehouse.dried` | A wet place in the engine house is gone. | `left` (int) |
| `enginehouse.iced` | A wet place in the engine house froze. | `left` (int) |
| `enginehouse.refilled` | A dripping joint put a wet place back. | `left` (int) |
| `enginehouse.opened` | The engine house floor is dry and its upper door is open. |  |
| `door.sealed` | The player tried a sealed door. | `room` (String), `why` (String) |
| `drillhall.gate` | A gate in the drill hall opened or closed. | `bay` (int), `open` (bool) |
| `drillhall.cleared` | The warden and the chaser are both down. |  |
| `drillhall.bout` | The student stepped into the ring. |  |
| `drillhall.done` | The bout was won and the far door opened. |  |
| `drillhall.left` | The student went out by the far door. |  |
| `classroom.flasks` | How many of the classroom's flasks are in their bands changed. | `held` (int) |
| `classroom.slipped` | A flask left its band while all three were being held. | `flask` (int), `why` (String) |
| `classroom.done` | All three flasks were held for ten seconds and the classroom door is open. |  |
| `classroom.left` | The player left the classroom. |  |
| `dining.tidied` | A kitchen arm put its trolley back. | `arm` (int) |
| `dining.seized` | A kitchen arm's elbow froze and it stopped. | `arm` (int) |
| `dining.served` | The flask was filled at the kitchen hatch. |  |
| `dining.left` | The player left the dining hall. |  |
| `boiler.valve` | One of the boiler house's three valves opened or shut. | `way` (int), `open` (bool) |
| `boiler.routed` | Steam is going to the pump and nowhere else. |  |
| `boiler.blew` | Every valve was shut for too long and the relief valve put them back. |  |
| `boiler.dry` | Someone tried to start the pump with no steam reaching it. |  |
| `boiler.pumping` | The number two pump is running and the boiler house door is open. |  |
| `boiler.left` | The player left the boiler house. |  |
| `maproom.left` | The player left the map room. |  |
| `boathouse.warmed` | The boathouse stove was warmed. |  |
| `door.shut` | The player tried a door that the game keeps shut for now. | `room` (String), `door` (String) |
| `boiler.nospark` | Someone tried to start the pump without a Spark. |  |
| `drillhall.bay` | The student reached a bay of the drill hall for the first time. | `bay` (int) |
| `drillhall.locked` | The student came to a gate that is waiting for something. | `bay` (int), `waiting` (Array) |
| `place.step` | A step in a room made with a Plan was done for the first time. | `room` (String), `step` (String) |
| `place.done` | The last step in a room was done. | `room` (String) |
| `place.left` | Someone went out of a room, by the spot named. | `room` (String), `by` (String) |
| `place.sat` | Someone used a spot that is for talking at. | `room` (String), `spot` (String) |
| `place.talked` | Heard: the talk begun by place.sat is over. | `spot` (String) |
| `place.settled` | One of a row of gauges was fixed for good. | `room` (String), `at` (int) |
| `place.walked` | The student was walked back to somewhere safe. | `room` (String) |
| `place.heard` | A board creaked and the student was heard. | `room` (String) |
| `place.early` | Something was moved before the lamp was green, and goes back. | `room` (String) |
| `place.uneven` | The two wrists drifted too far apart and gripped. | `room` (String) |
| `place.lost` | The student took a wrong turn. | `room` (String) |
| `place.wet` | The student went in the water. | `room` (String) |
| `place.wrong` | The wrong thing was shown for a question. | `room` (String), `step` (String), `with` (String) |

From [Kinesis Kit](../kinesis-kit):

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
| [`boathouse.gd`](boathouse.gd) | The boathouse at the bottom of the lawn: cedar, one stove, eight bunks and the harbour behind two big doors. |
| [`boilers.gd`](boilers.gd) | The boiler house, where first years do evening duty. |
| [`dining.gd`](dining.gd) | The dining hall: long tables under a roof like an upturned boat, and at the far end the kitchen hatch, behind two walls of tray racks. |
| [`drill.gd`](drill.gd) | The drill hall: the old gymnasium, where first years are taught what Excite and Draw turn into. |
| [`drill_story.gd`](drill_story.gd) | The drill hall as a storybook miniature: the same hall, bay for bay and step for step, built of hand-cut stone, fat timbers and brass. |
| [`floors.gd`](floors.gd) | What an Usher keeps count of: the wet places on a floor. |
| [`grounds.gd`](grounds.gd) | The grounds behind the main house: a lawn with paths, eight ways into the school round the edge of it, and eight corners where somebody in particular tends to be. |
| [`layer.gd`](layer.gd) | Wrenfield: the campus. |
| [`lessons.gd`](lessons.gd) | Where first years are taught: Dr. |
| [`plan.gd`](plan.gd) | How the later rooms are put together. |
| [`rooms.gd`](rooms.gd) | The rooms of arrival day: the courtyard, the atrium and the east corridor. |
| [`spring.gd`](spring.gd) | Rooms for the spring, and for the night of the fourteenth of June: the gallery, the Dean's office, the board room, the culvert, the great hall, the terrace, the fog in the yard, the bell tower and the |
| [`trials.gd`](trials.gd) | Rooms for the autumn: the Winter Trials course, the greenhouse and the lab. |
| [`winter.gd`](winter.gd) | Rooms for the winter: the library and what is behind it, the coal cellar, the chapel, and then the ice storm: the lawn, the infirmary, the tunnels under the school and the hall where the machine is. |
| [`works.gd`](works.gd) | The engine house under the school: three boilers, two steam engines that never stop, belts to the shafts overhead, a gallery, and Ushers keeping all of it running. |

## Making your own game from it

You don't change Wrenfield. You build a new game on top of it, which is yours.

1. In the app, open Wrenfield and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Wrenfield and puts
   it in the catalogue.

To read Wrenfield exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger/wrenfield.git
```

## Who can change what

- **Wrenfield:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Wrenfield can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
