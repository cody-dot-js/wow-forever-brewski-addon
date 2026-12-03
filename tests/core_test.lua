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
