# The Night Ferry

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A visual novel in six night crossings, a month apart: a stranger with a locked case, the Mate's secret, a stopped clock, and six ways it can end.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *The Night Ferry* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 2.1.0, the version in the catalogue |
| Rating | All ages |

## What you can change when you extend it

The Night Ferry, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules The Night Ferry sets:

| Rule | Type | What it does |
|---|---|---|
| `story.start` | String | The name of the first scene. |
| `story.scenes` | Dictionary | Each scene by name: the `place`, `who` speaks (empty for the teller), `says`, then `next`, `choices` (`[words, scene]` pairs or `{text, go, if, set, add, clue}`), `branch` (`[[condition, scene], ...]`), `end_chapter` or an `ending` title with an `ending_id`. Also `lines`, `set`, `add`, `clue`, `chapter`, `people` and `props`: see ferry.gd. |
| `story.places` | Dictionary | Each place by name: hex colours for its `sky`, `horizon` and `ground` (the sea), its `kind` (`deck`, `quay`, `saloon`, `wheelhouse`, `engine`, `workshop`), `light` (`night`, `dawn`, `spring`) and `weather` (`snow`, `rain`, `fog`). A `workshop` may also set its `wall` and `floor` colours. |
| `story.people` | Dictionary | Each speaker by name: a hex `colour`, the `side` they stand on (`left` or `right`), the `name` shown, and a `look` (`cap`, `hair`, `scarf`, `pack`, `stick`). |
| `colours` | Dictionary | Hex colours for `box`, `ink`, `choice` and `teller`. |
| `story.chapters` | Array | The chapters, each `{n, title, start}`. |
| `story.clues` | Dictionary | What can be found out, by id: the words the log shows. |
| `story.endings` | Array | Every ending, `{id, title, hint}`, in the order the endings list shows them. |
| `story.title` | String | The story's name on the title card. |

Events The Night Ferry sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The stage is up. | `stage` (Control) |
| `scene.shown` | A scene came up. | `scene` (String) |
| `choice.made` | The reader chose. | `scene` (String), `choice` (String) |
| `story.ended` | An ending was reached. | `ending` (String), `found` (int) |
| `chapter.started` | A chapter began. | `chapter` (int), `title` (String) |
| `card.shown` | A card came up: title, chapter, ending, endings, chapters, log, menu or confirm. | `kind` (String) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`art.gd`](art.gd) | The picture behind the words: sky, sea and far shore, the boat around you, the weather and the light, and the people of the scene. |
| [`ferry.gd`](ferry.gd) | The story's rules, without any screen: where the reader is, what they have found, and what each scene says and offers. |
| [`layer.gd`](layer.gd) | The Night Ferry: a visual novel root. |
| [`stage.gd`](stage.gd) | The screen: the picture, a box of words that write themselves out, the choices as buttons, and cards for the title, chapters, endings, the log and the menu. |
| [`story.gd`](story.gd) | The Night Ferry's story: six crossings, a month apart, and the first crossing as it was. |

## Making your own game from it

You don't change The Night Ferry. You build a new game on top of it, which is yours.

1. In the app, open The Night Ferry and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over The Night Ferry and puts
   it in the catalogue.

To read The Night Ferry exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/the-night-ferry.git
```

## Who can change what

- **The Night Ferry:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on The Night Ferry can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
