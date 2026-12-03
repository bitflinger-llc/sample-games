# The Keeper's Vault

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

An adventure across the night islands: talk to the Keeper, find the key, open the vault.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *The Keeper's Vault* |
| Built on | [Sky Islands at Night](../sky-islands-at-night) |
| What it adds | someone to talk to, an inventory, a key, a locked vault, an ending |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |

## What you can change when you extend it

Starter World, the root of this game, opens `rules.*`, `zones`, `items`, `slots.*`.
A game built on this one can change those, except what's sealed.

Sealed, so no game built on this one can change it: `rules.world.gravity`, `rules.player.glide*`.

Rules The Keeper's Vault sets:

| Rule | Type | What it does |
|---|---|---|
| `vault.key_at` | Vector3 | Where the lost key lies. |
| `keeper.lines` | Dictionary | What the Keeper says: `first` the first time you talk, `again` until you find the key, `key` once you have it, `open` once the door is open, `done` once you have the relic. |

Events The Keeper's Vault sends:

| Event | When | What it carries |
|---|---|---|
| `picked_up` | Something went into the bag. | `item` (String) |
| `quest.done` | The relic was found. | `quest` (String) |

Items:

| Name | What it is |
|---|---|
| `key` | The vault key. Touching it puts it in the bag and sends `picked_up`. |
| `relic` | The relic inside the vault. Touching it ends the story. |

From [Sky Islands at Night](../sky-islands-at-night):

Rules Sky Islands at Night sets:

| Rule | Type | What it does |
|---|---|---|
| `lanterns.places` | Array | Where each lantern stands, as Vector3. Light them all to finish the quest. |

Events Sky Islands at Night sends:

| Event | When | What it carries |
|---|---|---|
| `lantern.lit` | A lantern was lit. |  |
| `quest.done` | Every lantern is lit. | `quest` (String) |

Items:

| Name | What it is |
|---|---|
| `lantern` | A lantern post that lights when touched and sends `lantern.lit`. |

From [Sky Islands](../sky-islands):

Rules Sky Islands sets:

| Rule | Type | What it does |
|---|---|---|
| `player.glide` | bool | Whether holding jump while falling glides. Sealed. |
| `player.glide_fall` | float | How fast a glide falls, in metres a second. Sealed. |
| `islands` | Array | Each floating island as `[radius, middle of its top]`, in metres. Not sealed. |

From [Starter World](../starter-world):

Rules Starter World sets:

| Rule | Type | What it does |
|---|---|---|
| `player.speed` | float, 1 to 30 | How fast the character walks, in metres a second. |
| `player.jump_height` | float, 0 to 12 | How high a jump goes, in metres. 0 turns jumping off. |
| `player.double_jump` | bool | Whether the character can jump again in the air. |
| `world.gravity` | float | How hard things fall, in metres a second squared. Sealed: no game built on Starter World can change it. |
| `world.fall_limit` | float | The height below which the character is put back at the start. |
| `sky.time` | float, 0 to 24 | The hour of the day, from 0 to 24. The sky and the light follow it. |

Events Starter World sends:

| Event | When | What it carries |
|---|---|---|
| `start` | Sent by the runtime once every layer is loaded. Starter World builds the world. |  |
| `world.ready` | The world is built. | `world` (Node3D), `player` (Node3D) |
| `player.physics` | Every physics step, before the player moves. Change the player's velocity here. | `player` (CharacterBody3D), `delta` (float), `jump_held` (bool) |
| `player.jumped` | The player jumped. | `player` (CharacterBody3D), `count` (int) |
| `player.fell` | The player fell below `world.fall_limit` and was put back. | `player` (CharacterBody3D) |
| `collected` | Something was picked up. Starter World counts coins. | `item` (String) |
| `hud.message` | Send this to show a line of text for four seconds. | `text` (String) |

Slots:

| Name | What it is |
|---|---|
| `player` | The character you play: a Node3D. Starter World gives it a lamp and a HUD. |

Items:

| Name | What it is |
|---|---|
| `coin` | A coin that joins the group `coin` and sends `collected` with `{"item": "coin"}` when touched. Register your own `coin` and every coin in the game is yours. |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | The Keeper's Vault: an adventure, four layers deep. |

## Making your own game from it

You don't change The Keeper's Vault. You build a new game on top of it, which is yours.

1. In the app, open The Keeper's Vault and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over The Keeper's Vault and puts
   it in the catalogue.

To read The Keeper's Vault exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/the-keeper-s-vault.git
```

## Who can change what

- **The Keeper's Vault:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on The Keeper's Vault can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
