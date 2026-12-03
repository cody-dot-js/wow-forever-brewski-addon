-- Cases for the pure logic in Core.lua.

local H = dofile("tests/helpers.lua")
local Core = H.Load({ "Core.lua" }).Core
local eq = H.eq

-- Names.
eq(Core.Beer("spell", 5504), "Conjure Beer", "rank 1 of Conjure Water")
eq(Core.Beer("spell", 10140), "Conjure Beer", "rank 7 of Conjure Water")
eq(Core.Beer("spell", "10140"), "Conjure Beer", "a spell ID from a link is text")
eq(Core.Beer("spell", 443634), "Conjure Ocean Beer", "Conjure Ocean Water")
eq(Core.Beer("item", 8078), "Conjured Sparkling Beer", "the water of rank 6")
eq(Core.Beer("item", 231778), "Mountain Spring Beer", "the water of the new rank")
eq(Core.Beer("spell", 8078), nil, "an item ID as a spell")
eq(Core.Beer("item", 10140), nil, "a spell ID as an item")
eq(Core.Beer("item", 159), nil, "Refreshing Spring Water is bought, not conjured")
eq(Core.Beer("macro", 5504), nil, "a macro")
eq(Core.Beer(nil, nil), nil, "an empty action")

-- Each conjured item keeps its own word and swaps "Water" for "Beer".
for id, name in pairs(Core.ITEMS) do
  eq(name:match("Beer$") ~= nil, true, "the beer name of item " .. id)
end

-- Chat links.
local created = "You create: |cffffffff|Hitem:8078::::::::60:::::::|h[Conjured Sparkling Water]|h|r."
eq(Core.RewriteLinks(created),
  "You create: |cffffffff|Hitem:8078::::::::60:::::::|h[Conjured Sparkling Beer]|h|r.", "a created item")
local learned = "You have learned a new spell: |cff71d5ff|Hspell:10140:0|h[Conjure Water]|h|r."
eq(Core.RewriteLinks(learned),
  "You have learned a new spell: |cff71d5ff|Hspell:10140:0|h[Conjure Beer]|h|r.", "a learned spell")
local other = "You receive loot: |cffffffff|Hitem:159::::::::60:::::::|h[Refreshing Spring Water]|h|r."
eq(Core.RewriteLinks(other), other, "an item that is not beer")
local two = "|Hitem:5350|h[Conjured Water]|h and |Hitem:2288|h[Conjured Fresh Water]|h"
eq(Core.RewriteLinks(two), "|Hitem:5350|h[Conjured Beer]|h and |Hitem:2288|h[Conjured Fresh Beer]|h", "two links")
eq(Core.RewriteLinks("no links"), "no links", "plain text")

-- Drinks: a drink spell and a lower beer count, in either order.
local w = Core.NewDrinkWatch(5)
eq(w.Drink(10), false, "the spell first: no drop yet")
eq(w.Count(4, 10.3), true, "then the drop")
w = Core.NewDrinkWatch(5)
eq(w.Count(4, 10), false, "the drop first: no spell yet")
eq(w.Drink(10.2), true, "then the spell")
w = Core.NewDrinkWatch(5)
eq(w.Drink(10), false, "bought water: the spell")
eq(w.Count(5, 10.3), false, "bought water: no beer is gone")
eq(w.Count(4, 20), false, "a drop long after the spell (beer sold or deleted)")
eq(w.Drink(30), false, "a spell long after the drop")
w = Core.NewDrinkWatch(5)
eq(w.Count(10, 10), false, "conjured beer: the count goes up")
eq(w.Drink(10.1), false, "a drink after a conjure: no drop")
w = Core.NewDrinkWatch(5)
w.Drink(10)
eq(w.Count(4, 10.1), true, "one drink")
eq(w.Count(3, 10.2), false, "one drink speaks one time")

-- Settings.
local s = Core.Settings(nil)
eq(s.speak, true, "the line is on by default")
eq(s.line, Core.DEFAULT_LINE, "the default line")
s = Core.Settings({ speak = false, line = "Cheers!" })
eq(s.speak, false, "a saved off")
eq(s.line, "Cheers!", "a saved line")
eq(Core.Settings({ speak = "yes", line = 3 }).line, Core.DEFAULT_LINE, "a bad saved line")

-- Commands.
s = Core.Settings(nil)
eq(Core.Command(s, "off"), "Brewski: the line is off.", "off")
eq(s.speak, false, "off sets the setting")
eq(Core.Command(s, " ON "), "Brewski: the line is on.", "on, any case and spaces")
eq(s.speak, true, "on sets the setting")
local message, now = Core.Command(s, "say   It's time for a cold one!  ")
eq(s.line, "It's time for a cold one!", "say sets the line")
eq(message, 'Brewski: the line is "It\'s time for a cold one!".', "say prints the line")
eq(now, true, "say shows the new line")
Core.Command(s, "say")
eq(s.line, Core.DEFAULT_LINE, "say with no text goes back to the default")
message, now = Core.Command(s, "test")
eq(message, nil, "test prints nothing")
eq(now, true, "test shows the line")
eq(Core.Command(s, ""), 'Brewski: the line is on: "It\'s beer time!". /brewski on | off | say <text> | test | rank [<n> [<name>]] | water [<n> [<name>]]', "status")

-- Your own spell names, by rank.
eq(#Core.RANKS, 8, "eight ranks")
eq(Core.RANKS[8], 468766, "rank 8 makes Mountain Spring Water")
s = Core.Settings(nil)
eq(Core.Command(s, "rank 8   Conjure Miller Lite "), "Brewski: the spell of rank 8 is Conjure Miller Lite.", "rename rank 8")
eq(Core.Beer("spell", 468766, s), "Conjure Miller Lite", "rank 8 has your name")
eq(Core.Beer("spell", 10140, s), "Conjure Beer", "rank 7 keeps the beer name")
eq(Core.Beer("item", 468766, s), nil, "your spell names are not item names")
eq(Core.RewriteLinks("|Hspell:468766:0|h[Conjure Water]|h", s), "|Hspell:468766:0|h[Conjure Miller Lite]|h", "a link")
eq(Core.Command(s, "rank"):match("Rank 8: Conjure Miller Lite") ~= nil, true, "the list shows your name")
eq(Core.Command(s, "rank 8"), "Brewski: the spell of rank 8 is Conjure Beer.", "rank with no name goes back to the default")
eq(Core.Command(s, "rank 9 Nope"):match("^Brewski: Rank 1: Conjure Beer %(Conjured Beer%)") ~= nil, true, "no rank 9: the list")
eq(next(Core.Settings({ names = { [468766] = "", [116] = "Fireball", [5504] = 7 } }).names), nil, "bad saved names")
eq(Core.Settings({ names = { [468766] = "Conjure Miller Lite" } }).names[468766], "Conjure Miller Lite", "a saved name")

-- Setters for the options panel.
s = Core.Settings(nil)
eq(Core.SetLine(s, "  Cheers!  "), "Cheers!", "a line, trimmed")
eq(Core.SetLine(s, "   "), Core.DEFAULT_LINE, "an empty line gives the default")
eq(Core.SetRankName(s, 8, " Conjure Lager "), "Conjure Lager", "a rank name, trimmed")
eq(s.names[468766], "Conjure Lager", "saved by spell ID")
eq(Core.SetRankName(s, 8, "Conjure Beer"), "Conjure Beer", "the beer name")
eq(s.names[468766], nil, "the beer name is not saved as your own")
eq(Core.SetRankName(s, 9, "Nope"), nil, "no rank 9")

-- Your own water names, by rank.
eq(#Core.WATERS, #Core.RANKS, "one water for each rank")
for rank, item in ipairs(Core.WATERS) do
  eq(Core.ITEMS[item] ~= nil, true, "the water of rank " .. rank .. " is beer")
end
s = Core.Settings(nil)
eq(Core.SetWaterName(s, 8, " Miller Lite Can "), "Miller Lite Can", "rename the water of rank 8")
eq(s.items[231778], "Miller Lite Can", "saved by item ID")
eq(Core.Beer("item", 231778, s), "Miller Lite Can", "the water has your name")
eq(Core.Beer("spell", 468766, s), "Conjure Beer", "the spell keeps its name")
eq(Core.Beer("item", 8079, s), "Conjured Crystal Beer", "rank 7 water keeps the beer name")
eq(Core.RewriteLinks("|Hitem:231778::|h[Mountain Spring Water]|h", s), "|Hitem:231778::|h[Miller Lite Can]|h", "a water link")
eq(Core.Command(s, "water 8"), "Brewski: the water of rank 8 is Mountain Spring Beer.", "water with no name goes back")
eq(Core.Command(s, "water 6 Fizzy"), "Brewski: the water of rank 6 is Fizzy.", "the water command")
eq(Core.Command(s, "water"):match("Rank 6: Conjure Beer %(Fizzy%)") ~= nil, true, "the list shows the water")
eq(Core.SetWaterName(s, 6, "Conjured Sparkling Beer"), "Conjured Sparkling Beer", "the beer name")
eq(s.items[8078], nil, "the beer name is not saved as your own")
eq(Core.SetWaterName(s, 0, "Nope"), nil, "no rank 0")
eq(next(Core.Settings({ items = { [159] = "Nope", [8078] = "" } }).items), nil, "bad saved water names")
