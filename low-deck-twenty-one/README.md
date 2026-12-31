# Low Deck Twenty-One

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Dealer's Table with no face cards, a target of 18 and a eight-chapter card logic journey.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Low Deck Twenty-One* |
| Built on | [Dealer's Table](../dealers-table) |
| What it adds | A shorter deck and lower target with the inherited card logic journey and responsive illustrated table. |
| Version here | 1.2.0, the version in the catalogue |
| Rating | Ages 13 and up |
| What it teaches | [A slot that returns data](https://docs.godot.bitflinger.net/guide/ways-to-extend/a-slot-that-returns-data.html) |

## What you can change when you extend it

Dealer's Table, the root of this game, opens `rules.*`, `slots.deck`.
A game built on this one can change those, except what's sealed.

Rules Low Deck Twenty-One sets:

| Rule | Type | What it does |
|---|---|---|
| `deck.ranks` | int, 1 to 13 | How many ranks of each suit stay in the deck, from the ace up. 10 keeps the ace to the ten. |

Slots:

| Name | What it is |
|---|---|
| `deck` | Filled: the low deck. Fill it again with a function that returns card numbers from 0 to 51. |

From [Dealer's Table](../dealers-table):

Rules Dealer's Table sets:

| Rule | Type | What it does |
|---|---|---|
| `table.title` | String | Presentation title for the table. |
| `hands` | int, 1 to 50 | Hands in a sitting. |
| `chips.start` | int | Chips to begin with. They are only a score. |
| `stake` | int | Chips staked on each hand. |
| `target` | int, 11 to 41 | The total to get close to without passing. |
| `dealer.stands` | int | The dealer draws until reaching this total. |
| `colours` | Dictionary | Hex colours for `felt`, `card`, `red`, `black`, `ink` and `button`. |

Events Dealer's Table sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The first hand is dealt. | `table` (Control) |
| `hand.settled` | A hand was won, lost or tied. | `result` (String), `chips` (int) |
| `sitting.ended` | The last hand was played. | `chips` (int) |

Slots:

| Name | What it is |
|---|---|
| `deck` | A function that returns the deck as an Array of card numbers from 0 to 51: the rank is the number modulo 13 (0 is the ace, 12 the king) and the suit the number divided by 13. It is called each time the pack runs out. Dealer's Table's own is one of each card. |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Low Deck Twenty-One: Dealer's Table with no picture cards. |

## Making your own game from it

You don't change Low Deck Twenty-One. You build a new game on top of it, which is yours.

1. In the app, open Low Deck Twenty-One and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Low Deck Twenty-One and puts
   it in the catalogue.

To read Low Deck Twenty-One exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/low-deck-twenty-one.git
```

## Who can change what

- **Low Deck Twenty-One:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Low Deck Twenty-One can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
