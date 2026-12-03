-- Pure logic: which spells and items are beer, and their beer names. No game
-- API here, so tests/core_test.lua can run it outside the game.

local _, ns = ...
local Core = {}
ns.Core = Core

--- The beer can icon (Media/beer.tga). tools/build_icon.sh makes it.
Core.ICON = "Interface\\AddOns\\Brewski\\Media\\beer"

--- Conjure Water, each rank, and the trainer spells that teach it
--- (spell ID -> beer name). IDs from the SpellName and SpellEffect tables of
--- client build 1.60.1.71139.
Core.SPELLS = {
  [5504] = "Conjure Beer",
  [5505] = "Conjure Beer",
  [5506] = "Conjure Beer",
  [6127] = "Conjure Beer",
  [10138] = "Conjure Beer",
  [10139] = "Conjure Beer",
  [10140] = "Conjure Beer",
  [10141] = "Conjure Beer",
  [10142] = "Conjure Beer",
  [10143] = "Conjure Beer",
  [468766] = "Conjure Beer",
  [443634] = "Conjure Ocean Beer",
  [443635] = "Conjure Ocean Beer",
}

--- The water that those spells make (item ID -> beer name).
Core.ITEMS = {
  [5350] = "Conjured Beer",
  [2288] = "Conjured Fresh Beer",
  [2136] = "Conjured Purified Beer",
  [3772] = "Conjured Spring Beer",
  [8077] = "Conjured Mineral Beer",
  [8078] = "Conjured Sparkling Beer",
  [8079] = "Conjured Crystal Beer",
  [231778] = "Mountain Spring Beer",
}

local TABLES = { spell = Core.SPELLS, item = Core.ITEMS }

--- The beer name of a spell or an item, or nil if it is not beer.
--- `kind` is "spell" or "item", as GetActionInfo and link types give it.
function Core.Beer(kind, id)
  local names = TABLES[kind]
  return names and names[tonumber(id)] or nil
end

--- Gives each spell or item link in a chat message its beer name:
--- `|Hitem:8078:...|h[Conjured Sparkling Water]|h` gets
--- `[Conjured Sparkling Beer]`. Other text and links do not change.
function Core.RewriteLinks(message)
  return (message:gsub("(|H(%a+):(%d+)([^|]*)|h)%[([^%]]*)%]|h", function(head, kind, id, _, name)
    return head .. "[" .. (Core.Beer(kind, id) or name) .. "]|h"
  end))
end
