# Crown Round

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A party board game for two to four players on one phone: spin, choose your path, and win stars in twelve quick minigames.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Crown Round* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.2.0, the version in the catalogue |
| Rating | All ages |
| Games built on it | [Crown Round: Steady Hands](../crown-extras) |

## What you can change when you extend it

Crown Round, the root of this game, opens `rules.*`, `items`.
A game built on this one can change those, except what's sealed.

Sealed, so no game built on this one can change it: `rules.players.most`.

Rules Crown Round sets:

| Rule | Type | What it does |
|---|---|---|
| `players.count` | int, 2 to 4 | How many players the setup screen starts with. |
| `players.most` | int | The most players the board has room for. |
| `players.colours` | Array | A hex colour for each player. |
| `rounds.count` | int, 1 to 20 | How many rounds a quick party plays before the crown is given. |
| `board.spaces` | Array | The ring a quick party plays on. Each space is `gain`, `lose`, `plain`, `swap`, `charm`, `duel`, `wheel`, `lantern`, `stall` or `throne`. |
| `stars.gain` | int | Stars for landing on a `gain` space. |
| `stars.lose` | int | Stars lost on a `lose` space. |
| `stars.minigame` | int | Stars for winning a minigame. Players who tie each get all of them. |
| `stars.runner_up` | int | Stars for coming second in a minigame, when nobody tied for first. |
| `stars.duel` | int | Stars the loser of a duel pays the winner. |
| `spin.most` | int, 2 to 12 | The highest number a spin can give. |
| `spin.nudge` | int, 0 to 20 | What it costs to move one further than the spin. 0 takes the choice away. |
| `festival.boards` | Array | The boards of a festival, in order. `boards.gd` says what each holds: a ring of spaces and side paths. |
| `festival.rounds` | Array | Rounds on each festival board for two, three and four players. |

Events Crown Round sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The board is on screen. | `board` (Control) |
| `turn.taken` | A player spun and moved. | `player` (int), `spin` (int), `space` (String) |
| `minigame.won` | A minigame finished. | `minigame` (String), `player` (int), `players` (Array) |
| `duel.won` | A duel finished with a winner. | `minigame` (String), `player` (int), `loser` (int), `stars` (int) |
| `game.over` | The last round ended. | `winner` (int), `stars` (int), `winners` (Array) |

Items:

| Name | What it is |
|---|---|
| `*` | Every item is a minigame: a function that returns a new node extending `minigame.gd`. Register one and it joins the rotation. A new deck starts with the ones later layers added, one in every two. |

Scripts a game built on it can load:

| Name | What it is |
|---|---|
| `minigame.gd` | The base every minigame extends. Set `title` and `how`, draw and take input, and call `finish(score)` when the player's go is over. The highest score wins. |
| `party_game.gd` | Builds on `minigame.gd`: difficulty that is the same for every seat, drawing that suits any screen, and buttons for fingers and arrow keys. Set the go up in `begin`. |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`board.gd`](board.gd) | What the party looks like and how it is touched. |
| [`boards.gd`](boards.gd) | The boards of a festival, as data, and what turns one into spaces and paths. |
| [`chime.gd`](chime.gd) | Small sounds, made from numbers so the game ships no files. |
| [`flurry.gd`](flurry.gd) | Tap as many times as you can before the bar runs out. |
| [`games/balance.gd`](games/balance.gd) | Keep the crown on the cushion. |
| [`games/catcher.gd`](games/catcher.gd) | Slide the basket under the gems and away from the thorns. |
| [`games/dive.gd`](games/dive.gd) | Go deeper for more, or come up with what you have. |
| [`games/echo.gd`](games/echo.gd) | Watch the gems light up, then tap them in the same order. |
| [`games/odd_one.gd`](games/odd_one.gd) | One gem in the grid is different. |
| [`games/pairs.gd`](games/pairs.gd) | Look at the cards, then find the pairs. |
| [`games/quick_draw.gd`](games/quick_draw.gd) | Wait for the lantern to light, then tap. |
| [`games/safe.gd`](games/safe.gd) | Work out the three gems that open the box. |
| [`games/star_count.gd`](games/star_count.gd) | Stars show for a moment. |
| [`games/tower.gd`](games/tower.gd) | Drop each block on the one below. |
| [`kept.gd`](kept.gd) | Reads a kept party. |
| [`layer.gd`](layer.gd) | Crown Round: a party board game played by passing one phone around. |
| [`minigame.gd`](minigame.gd) | The base every minigame extends. |
| [`needle.gd`](needle.gd) | Stop the needle as close to the mark as you can, three times. |
| [`party.gd`](party.gd) | The rules of the party: whose turn it is, what a space does, the contests and who wins them, and what is kept in the save. |
| [`party_game.gd`](party_game.gd) | A minigame that is fair to every seat. |
| [`pen.gd`](pen.gd) | Draws the party: cards, wrapped words, player faces, board icons and gems. |

## Making your own game from it

You don't change Crown Round. You build a new game on top of it, which is yours.

1. In the app, open Crown Round and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Crown Round and puts
   it in the catalogue.

To read Crown Round exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/crown-round.git
```

## Who can change what

- **Crown Round:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Crown Round can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
