# Thornkeep

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A top-down action adventure: nine keeps of keys, levers, brambles, wisps and brutes, down to the Thorn Warden.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Thornkeep* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 2.0.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Add a letter to a map's legend](https://docs.godot.bitflinger.net/guide/ways-to-extend/add-to-the-legend.html) |
| Games built on it | [Thornkeep Spikes](../thornkeep-spikes) |

## What you can change when you extend it

Thornkeep, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Thornkeep sets:

| Rule | Type | What it does |
|---|---|---|
| `campaigns` | Array | Routes of keeps: each {id, name, about, keeps}, and each keep {name, about, floors}, each floor {about, rows}. Append a route of your own to keep Thornkeep's. |
| `campaign.first` | String | The id of the route the title offers first. |
| `classic.rows` | Array | The first keep as it was, one string a row, ending at the treasure `$`. Offered on the title. |
| `map.rows` | Array | A keep of your own in the old style (ends at the treasure `$`), shown as the first keep on the title in place of `classic.rows`. |
| `title` | String | The name on the title card. |
| `tiles` | Dictionary | Marks of your own for the maps, each a one-letter key with `colour`, and any of `solid` (true blocks the way), `hurts` (hearts lost on stepping in), `slows` (1 is full speed) and `cycle` ([seconds a turn, seconds up, offset]: it only hurts while up). |
| `hero.hearts` | int, 1 to 12 | Hearts the hero starts each keep with. Gentle mode doubles them. |
| `hero.speed` | float, 60 to 500 | How fast the hero walks, in pixels a second. |
| `blade.reach` | float, 30 to 160 | How far the blade reaches, in pixels. |
| `creature.hp` | int | Blows an imp takes. |
| `creature.speed` | float | How fast an imp chases, in pixels a second. |
| `brute.hp` | int | Blows a brute takes while stunned (each does 2). |
| `colours` | Dictionary | Hex colours for `floor`, `wall`, `hero`, `blade`, `creature`, `brute` and `door`. |
| `controls.always` | bool | true shows the thumb stick and Swing button on every screen, not only phones. |

Events Thornkeep sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The game is on screen. | `game` (Node) |
| `keep.started` | A keep or floor began. | `campaign` (String), `keep` (int), `floor` (int), `classic` (bool) |
| `floor.cleared` | The stairs took the hero down to the keep's next floor. | `campaign` (String), `keep` (int), `floor` (int), `time` (float), `hearts` (int) |
| `keep.cleared` | A keep's last stairs were reached. | `campaign` (String), `keep` (int), `gems` (int), `time` (float) |
| `hero.fell` | The hero lost every heart. | `campaign` (String), `keep` (int) |
| `card.shown` | A title, list, pause or result card came up. | `kind` (String) |
| `treasure.found` | A route's last keep, or the first keep's treasure, was reached. |  |
| `blade.swung` | The hero swung the blade. |  |
| `blade.turned` | The blade glanced off a brute or the Warden that wasn't stunned. | `kind` (String) |
| `creature.felled` | A creature was beaten. | `brute` (bool), `kind` (String) |
| `hero.hurt` | The hero lost a heart. | `hearts` (int) |
| `door.opened` | A key was used on a door. |  |
| `lever.pulled` | A lever flipped the gates. |  |
| `bramble.cut` | A bramble was cut. |  |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`game.gd`](game.gd) | The Thornkeep screen: a camera that follows the hero, the hearts and keys, thumb controls on a phone, and cards for the title, the keeps, a fall, a cleared keep and a pause. |
| [`keeps.gd`](keeps.gd) | Thornkeep's keeps, one map each, top to bottom (the marks are listed in world.gd). |
| [`layer.gd`](layer.gd) | Thornkeep: a real-time, top-down action adventure root. |
| [`world.gd`](world.gd) | One keep, played: the map, the hero, the creatures, and their drawing, in the keep's own coordinates (48 to a tile). |

## Making your own game from it

You don't change Thornkeep. You build a new game on top of it, which is yours.

1. In the app, open Thornkeep and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Thornkeep and puts
   it in the catalogue.

To read Thornkeep exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/thornkeep.git
```

## Who can change what

- **Thornkeep:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Thornkeep can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
