# Agent guide

Brewski is a World of Warcraft add-on for the WoW Forever client (`_forever_`, interface 16001). [README.md](README.md) describes the features and the files.

## Install it for a user

1. Find the game folder. Defaults:
   - macOS: `/Applications/World of Warcraft`
   - Windows: `C:\Program Files (x86)\World of Warcraft`
   If it is not there, ask the user for the path. Do not search the full disk.
2. Make sure that `<game>/_forever_` exists. If it does not, stop and tell the user: this add-on is only for WoW Forever.
3. Look at `<game>/_forever_/Interface/AddOns/Brewski`.
   - It does not exist: `git clone --depth 1 https://github.com/cody-dot-js/wow-forever-brewski-addon.git "<game>/_forever_/Interface/AddOns/Brewski"`
   - It is a git clone of this repository: `git -C "<that folder>" pull --ff-only`
   - It is something else: stop and ask the user. Do not delete it.
4. Make sure that `<game>/_forever_/Interface/AddOns/Brewski/Brewski.toc` exists. The folder name must be `Brewski`.
5. Tell the user to start the game again and to enable **Brewski** in the add-on list. A `/reload` does not find a new add-on. You cannot do this step.

On macOS and Linux, `./install.sh ["<game>"]` does steps 2 to 4.

Do not change other add-ons, the `WTF` folder, or game files.

## Change the code

Read [README.md](README.md) first: **How it works** and **Design rules**.

- Put IDs, names, and text logic in `Core.lua`, and add their cases to `tests/core_test.lua`. `Brewski.lua` only reads the game API and hooks it.
- A change that a player sees gets a check in `tests/addon_test.lua`, through the fake game API. If the add-on calls a new game API, add it to `tests/fake_game.lua`.
- Run `luajit tests/run.lua` after each change. Each file must print `ok`.
- A new test must be able to fail: break the code, see the test fail, then restore the code.
- Find a spell or an item by its ID, never by its icon: many other items use the water icons.
- Check `issecretvalue` before you use a value from the game as a table key or in a string function. The texture hook sees each texture in the UI, also the secret icons of the damage meter in combat.
- Keep the texture hook cheap: it runs for each texture in the UI. Return after one table lookup for a file that is not a water icon.
- IDs come from the client tables on wago.tools (`SpellName`, `SpellEffect` with effect 24, `ItemSparse`) for build 1.60.1.71139.
- The source of the game UI for a client build is on wago.tools. Read it before you hook a new frame.
- To change the icon, edit `tools/beer.svg` and run `tools/build_icon.sh`. The icon stays an original drawing: no brand logos or trademarks in the repository.
- A user who wants their own picture runs `tools/local_icon.sh <picture>`. Do not commit that picture.
- A new add-on file goes in `Brewski.toc` and in the file list in `tools/package.sh`. A new file that is not for the game goes in `.gitattributes`.
- Run `tools/package.sh` after a commit that adds or removes a file.
- You cannot run the game. Tell the user which behaviour is not tested in the game.
- Do not copy code or data from other add-ons.
- Do not push a tag or publish a release unless the user tells you to.
