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

--- The spell ID of each rank of Conjure Water, rank 1 first (Spell table,
--- NameSubtext "Rank n").
Core.RANKS = { 5504, 5505, 5506, 6127, 10138, 10139, 10140, 468766 }

--- The item ID of the water that each rank makes, rank 1 first.
Core.WATERS = { 5350, 2288, 2136, 3772, 8077, 8078, 8079, 231778 }

local TABLES = { spell = Core.SPELLS, item = Core.ITEMS }

--- The beer name of a spell or an item, or nil if it is not beer.
--- `kind` is "spell" or "item", as GetActionInfo and link types give it.
--- `db` (optional) is the settings, with your own names: `db.names` for
--- spells, `db.items` for water (ID -> name).
function Core.Beer(kind, id, db)
  id = tonumber(id)
  local own = db and (kind == "spell" and db.names or kind == "item" and db.items)
  if own and own[id] then return own[id] end
  local names = TABLES[kind]
  return names and names[id] or nil
end

--- Gives each spell or item link in a chat message its beer name:
--- `|Hitem:8078:...|h[Conjured Sparkling Water]|h` gets
--- `[Conjured Sparkling Beer]`. Other text and links do not change.
function Core.RewriteLinks(message, db)
  return (message:gsub("(|H(%a+):(%d+)([^|]*)|h)%[([^%]]*)%]|h", function(head, kind, id, _, name)
    return head .. "[" .. (Core.Beer(kind, id, db) or name) .. "]|h"
  end))
end

--- The drink spell of each beer item (spell ID -> true), from the ItemEffect
--- table. Bought drinks use the same spells: Refreshing Spring Water casts
--- 430 too. So a drink spell alone does not prove beer; see NewDrinkWatch.
Core.DRINKS = {
  [430] = true, [431] = true, [432] = true, [1133] = true,
  [1135] = true, [1137] = true, [22734] = true, [468767] = true,
}

--- Seconds between the drink spell and the bag change that make one drink.
Core.DRINK_WINDOW = 2

--- Tells when the player drinks beer: a drink spell and a lower beer count
--- within DRINK_WINDOW seconds, in either order (the game does not promise
--- an order). `count` is the beer count now. Drink(now) and Count(count, now)
--- return true for a drink of beer.
function Core.NewDrinkWatch(count)
  local watch = { count = count }
  local drankAt, droppedAt
  function watch.Drink(now)
    if droppedAt and now - droppedAt <= Core.DRINK_WINDOW then
      droppedAt = nil
      return true
    end
    drankAt = now
    return false
  end
  function watch.Count(newCount, now)
    local dropped = newCount < watch.count
    watch.count = newCount
    if not dropped then return false end
    if drankAt and now - drankAt <= Core.DRINK_WINDOW then
      drankAt = nil
      return true
    end
    droppedAt = now
    return false
  end
  return watch
end

--- The line that the character says. Set your own with /brewski say <text>.
Core.DEFAULT_LINE = "It's beer time!"

--- Fills the saved settings with defaults. Returns the same table.
function Core.Settings(db)
  db = type(db) == "table" and db or {}
  if type(db.speak) ~= "boolean" then db.speak = true end
  if type(db.line) ~= "string" or db.line == "" then db.line = Core.DEFAULT_LINE end
  for key, known in pairs({ names = Core.SPELLS, items = Core.ITEMS }) do
    if type(db[key]) ~= "table" then db[key] = {} end
    for id, name in pairs(db[key]) do
      if not known[id] or type(name) ~= "string" or name == "" then db[key][id] = nil end
    end
  end
  return db
end

local function Trim(text)
  return (text or ""):match("^%s*(.-)%s*$")
end

--- Sets the line. Empty text gives the default line. Returns the line.
function Core.SetLine(db, text)
  text = Trim(text)
  db.line = text ~= "" and text or Core.DEFAULT_LINE
  return db.line
end

-- Sets your own name for the spell or the water of a rank. Empty text or the
-- beer name gives the beer name. Returns the name now, or nil for no rank.
local function SetName(db, kind, rank, name)
  local ids = kind == "spell" and Core.RANKS or Core.WATERS
  local id = ids[tonumber(rank)]
  if not id then return nil end
  local own = kind == "spell" and db.names or db.items
  name = Trim(name)
  own[id] = (name ~= "" and name ~= TABLES[kind][id]) and name or nil
  return Core.Beer(kind, id, db)
end

--- Sets your own name for the spell of a rank. See SetName.
function Core.SetRankName(db, rank, name) return SetName(db, "spell", rank, name) end

--- Sets your own name for the water that a rank makes. See SetName.
function Core.SetWaterName(db, rank, name) return SetName(db, "item", rank, name) end

local HELP = "/brewski on | off | say <text> | test | rank [<n> [<name>]] | water [<n> [<name>]]"

--- The text of /brewski rank and /brewski water: each rank, its spell, and
--- its water.
local function RankList(db)
  local lines = {}
  for rank, id in ipairs(Core.RANKS) do
    lines[#lines + 1] = string.format("Rank %d: %s (%s)", rank,
      Core.Beer("spell", id, db), Core.Beer("item", Core.WATERS[rank], db))
  end
  return "Brewski: " .. table.concat(lines, ", ")
    .. ". /brewski rank <n> <name> renames a spell, /brewski water <n> <name> its water."
end

--- Runs a /brewski command on the settings. Returns the text to print, and
--- true if the add-on must show the line now.
function Core.Command(db, input)
  local word, rest = (input or ""):match("^%s*(%S*)%s*(.-)%s*$")
  word = word:lower()
  if word == "on" or word == "off" then
    db.speak = word == "on"
    return "Brewski: the line is " .. word .. "."
  elseif word == "say" then
    return 'Brewski: the line is "' .. Core.SetLine(db, rest) .. '".', true
  elseif word == "test" then
    return nil, true
  elseif word == "rank" or word == "water" then
    local rank, name = rest:match("^(%d+)%s*(.-)$")
    local now = rank and SetName(db, word == "rank" and "spell" or "item", rank, name)
    if not now then return RankList(db) end
    return "Brewski: the " .. (word == "rank" and "spell" or "water") .. " of rank " .. rank .. " is " .. now .. "."
  end
  return string.format('Brewski: the line is %s: "%s". %s', db.speak and "on" or "off", db.line, HELP)
end
