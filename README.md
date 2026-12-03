# Brewski

A World of Warcraft add-on for the **WoW Forever** client. Conjure Water becomes Conjure Beer.

![The beer can icon](tools/beer.svg)

## What it does

The mage spell **Conjure Water** and the water that it makes get beer names and a beer can icon: a white light-beer can with a blue swash, a red band, and a gold crest.

| In the game | With Brewski |
| --- | --- |
| Conjure Water | Conjure Beer |
| Conjure Ocean Water | Conjure Ocean Beer |
| Conjured Water | Conjured Beer |
| Conjured Fresh Water | Conjured Fresh Beer |
| Conjured Purified Water | Conjured Purified Beer |
| Conjured Spring Water | Conjured Spring Beer |
| Conjured Mineral Water | Conjured Mineral Beer |
| Conjured Sparkling Water | Conjured Sparkling Beer |
| Conjured Crystal Water | Conjured Crystal Beer |
| Mountain Spring Water | Mountain Spring Beer |

Where you see the change:

- **Spellbook.** The name and the icon.
- **Action bars.** The icon of the spell and of the water.
- **Bags.** The icon of the water, in the game's bags, in Baganator, and in other bags that use the game's bag slot API.
- **Tooltips.** The name on the first line, for the spell and for the water.
- **Cast bar.** The name and the icon.
- **Chat.** "You create: [Conjured Sparkling Beer]." and "You have learned a new spell: [Conjure Beer]."

Only the display changes. The spell, the items, and their effects are the same. Water that you buy, such as Refreshing Spring Water, stays water.

## Options

Open **Options → AddOns → Brewski**, or type `/brewski`. The panel has:

- a check button to turn the line on or off,
- the line, with a **Test** button,
- for each rank of Conjure Water: a name for the spell and a name for the water it makes, with a **Default** button for both.

Press Enter or click somewhere else to save a text box. Press Escape to go back. The commands below change the same settings.

## The line

When you conjure beer or drink beer, a speech bubble above your character says a line: "It's beer time!" by default. Only you see it. Nothing goes to chat or to a channel. (The game does not let an add-on use /say outdoors.)

| Command | What it does |
| --- | --- |
| `/brewski` | Opens the options. |
| `/brewski on` / `/brewski off` | Turns the line on or off. |
| `/brewski say <text>` | Sets your own line, for example `/brewski say Cheers!`. With no text, goes back to the default. |
| `/brewski test` | Shows the bubble now. |

## Your own names

Each rank of Conjure Water can have its own name, and so can the water that it makes. A spell name shows in the spellbook, tooltips, the cast bar, and chat. A water name shows in tooltips (bags, action bars) and chat.

| Command | What it does |
| --- | --- |
| `/brewski rank` | Shows each rank, its spell name, and its water name. |
| `/brewski rank <n> <name>` | Renames the spell of rank `n`, for example `/brewski rank 8 Conjure Lager`. |
| `/brewski rank <n>` | Gives the spell of rank `n` the default name again. |
| `/brewski water <n> <name>` | Renames the water of rank `n`, for example `/brewski water 8 Can of Lager`. |
| `/brewski water <n>` | Gives the water of rank `n` the default name again. |

Rank 8 makes Mountain Spring Water. A new name shows the next time the game draws the spell: open the spellbook again.

The game keeps your settings (`BrewskiDB`) for each account.

## Install

The add-on folder must have the name `Brewski`.

### With the script (macOS, Linux)

```sh
curl -fsSL https://raw.githubusercontent.com/cody-dot-js/wow-forever-brewski-addon/main/install.sh | sh
```

If the game is not in `/Applications/World of Warcraft`, clone the repository and give the path:

```sh
./install.sh "/path/to/World of Warcraft"
```

Run the script again to update.

### With git

macOS:

```sh
git clone https://github.com/cody-dot-js/wow-forever-brewski-addon.git \
  "/Applications/World of Warcraft/_forever_/Interface/AddOns/Brewski"
```

Windows (PowerShell):

```powershell
git clone https://github.com/cody-dot-js/wow-forever-brewski-addon.git `
  "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\Brewski"
```

To update, run `git pull` in that folder.

### By hand

1. On GitHub, select **Code**, then **Download ZIP**.
2. Extract the ZIP.
3. Rename the folder from `wow-forever-brewski-addon-main` to `Brewski`.
4. Move it into `World of Warcraft/_forever_/Interface/AddOns/`.

### Then

1. Start the game again. A `/reload` does not find a new add-on.
2. In the add-on list, enable **Brewski**.
3. Open your spellbook and find Conjure Beer.

Coding agents: see [AGENTS.md](AGENTS.md).

## Your own icon

To use your own picture as the icon on your machine only:

```sh
tools/local_icon.sh ~/Downloads/my-can.png
```

The picture fits in 64 × 64. Git ignores the change, so you cannot commit it by mistake, and a `git pull` keeps it. Start the game again to see it. To go back to the default icon, run `tools/local_icon.sh --reset`.

If a `git pull` stops because `Media/beer.tga` changed, run `--reset`, pull, then run the script with your picture again.

## How it works

`Core.lua` has the spell IDs and the item IDs, from the client tables of build 1.60.1.71139, and the beer name of each.

**Icons.** The add-on hooks `SetTexture` on the method table that all textures share. When the game sets a texture to a water icon, the add-on finds what the texture shows from the frame that owns it:

- an action button (`button.action`, `GetActionInfo`),
- a bag slot (`button:GetBagID()`, `C_Container.GetContainerItemID`),
- the cast bar (`bar.unit`, `UnitCastingInfo`),
- a spellbook entry (`entry.spellBookItemInfo`).

If that is a beer spell or a beer item, the texture gets the beer icon. Many other items use the water icons (Full Moonshine has the icon of Conjured Sparkling Water), so the add-on goes by the ID, never by the icon. A texture set to any other file costs one table lookup.

**The line.** `UNIT_SPELLCAST_SUCCEEDED` for a Conjure Water spell shows the bubble. A drink is harder: bought drinks cast the same drink spells as the conjured water (Refreshing Spring Water casts the spell of Conjured Water). So the add-on shows the bubble only for a drink spell and a lower count of conjured water (`C_Item.GetItemCount`, `BAG_UPDATE_DELAYED`) within 2 seconds, in either order.

**Names.** A tooltip post-call (`TooltipDataProcessor`) writes the first line. A hook on `PlayerCastingBarFrame:HandleCastStart` writes the cast bar text. A chat filter on `CHAT_MSG_LOOT` and `CHAT_MSG_SYSTEM` writes the names in links. The spellbook name is written with the spellbook icon.

## Limits

- **Not in macros.** An action button with a macro keeps the water icon.
- **Not in each window.** The loot window, the trade window, and the merchant show water.
- **Bank away from the bank.** A bank view of Baganator away from the banker shows water.
- **Bubble position.** The bubble is a little above the centre of the screen, where the default camera shows your head. It does not follow your character.
- **English names.** The beer names are in English, also on a client in another language.
- **Client.** The frame fields are from build 1.60.1.71139. If a patch changes them, a place shows water again. It gives no error.

## Files

| File | Purpose |
| --- | --- |
| `Brewski.toc` | The add-on manifest. |
| `Core.lua` | The pure core: the IDs, the ranks and the water of each, the beer names and your own names, the chat link rewrite, the drink check, the settings, and the commands. It does not touch the game API. |
| `Brewski.lua` | The edges: the texture hook, the tooltip post-calls, the cast bar hook, the chat filters, the speech bubble, and `/brewski`. |
| `Options.lua` | The options panel in **Options → AddOns**. |
| `Media/beer.tga` | The icon, 64 × 64. |
| `tools/beer.svg` | The source of the icon. |
| `tools/build_icon.sh` | Builds `Media/beer.tga` from `tools/beer.svg`. Needs `rsvg-convert` and ImageMagick. |
| `tools/local_icon.sh` | Puts your own picture in `Media/beer.tga`, on this machine only. Needs ImageMagick. |
| `tools/package.sh` | Builds and validates the release zip. |
| `tests/` | The tests. Not part of the release zip. |

## Tests

```sh
luajit tests/run.lua
```

This needs [LuaJIT](https://luajit.org/) or Lua 5.1.

| File | What it proves |
| --- | --- |
| `tests/core_test.lua` | The IDs map to the correct names, and chat links get beer names. Other links do not change. A drink of beer is found in either order of events; bought water and late bag changes are not. The commands change the settings. |
| `tests/addon_test.lua` | The full add-on runs on a fake game API (`tests/fake_game.lua`). It checks the icons and names that a player sees on action bars, in bags, in the spellbook, on the cast bar, in tooltips, and in chat. Items with a water icon that are not water keep it. It checks the bubble for a conjure, a drink of beer, a drink of bought water, on and off, and saved settings. It drives each control of the options panel and checks the saved settings. |

The fake game API uses strict globals: a read or a write of an undefined global is an error.

The tests cannot prove that the frame fields are the same in the real client. A check in the game is still necessary.

CI runs the tests and builds the release zip for each push.

## Release

```sh
tools/package.sh
```

This writes `dist/Brewski-<version>.zip` from the last commit. To publish a release, set `## Version:` in `Brewski.toc`, commit, and push a tag `v<version>`.

## Design rules

- **Pure core, effects at the edges.** The names are in `Core.lua`. `Brewski.lua` calls them.
- **Go by the ID, not by the icon.** The water icons are also the icons of other items.
- **Keep the hot path lean.** The texture hook stops after one table lookup for each file that is not a water icon.
- **Validate at the boundary.** A frame with a wrong shape gives no change and no error. The client hides some values from add-ons ("secret" values, such as the icons of the damage meter in combat). Each hook stops at a secret value (`issecretvalue`), because a secret table key or string gives an error.
- **Write less code.** No libraries. Settings for the line and the spell names, one panel, and one slash command. The panel and the commands use the same setters in `Core.lua`.
- **Prove it works.** Tests check what a player sees, and each test can fail.

## Legal

The code and the icon have the MIT license. The icon is an original drawing. World of Warcraft and its data are the property of Blizzard Entertainment. This add-on is not affiliated with Blizzard Entertainment or with a brewer.
