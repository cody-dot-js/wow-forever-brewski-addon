-- Runs the full add-on on a fake game API and checks what a player sees.

local H = dofile("tests/helpers.lua")
local Fake = dofile("tests/fake_game.lua")
local eq = H.eq

local function Case(name, body)
  Fake.Install()
  H.Load(H.TocFiles())
  local ok, message = pcall(body)
  Fake.Uninstall()
  if not ok then error(name .. ": " .. tostring(message), 0) end
end

local BEER = "Interface\\AddOns\\Brewski\\Media\\beer"

Case("action bars", function()
  eq(Fake.ActionButton(1, "spell", 5504).icon.file, BEER, "Conjure Water rank 1")
  eq(Fake.ActionButton(2, "spell", 10140).icon.file, BEER, "Conjure Water rank 7")
  eq(Fake.ActionButton(3, "item", 8078).icon.file, BEER, "Conjured Sparkling Water")
  eq(Fake.ActionButton(4, "item", 159).icon.file, 132794, "Refreshing Spring Water has the icon of Conjured Fresh Water")
  eq(Fake.ActionButton(5, "spell", 116).icon.file, 135846, "Frostbolt")
end)

Case("bags", function()
  eq(Fake.BagButton(0, 1, 8078).icon.file, BEER, "Conjured Sparkling Water")
  eq(Fake.BagButton(0, 2, 2288).icon.file, BEER, "Conjured Fresh Water")
  eq(Fake.BagButton(0, 3, 1072).icon.file, 132798, "Full Moonshine has the icon of Conjured Sparkling Water")
  eq(Fake.BagButton(0, 4, 159).icon.file, 132794, "Refreshing Spring Water")
end)

Case("spellbook", function()
  local water = Fake.SpellbookEntry(10140)
  eq(water.Name.text, "Conjure Beer", "the name")
  eq(water.Button.Icon.file, BEER, "the icon")
  local frostbolt = Fake.SpellbookEntry(116)
  eq(frostbolt.Name.text, "Frostbolt", "another spell keeps its name")
  eq(frostbolt.Button.Icon.file, 135846, "another spell keeps its icon")
end)

Case("cast bar", function()
  Fake.Cast(10140)
  eq(Fake.castBar.Text.text, "Conjure Beer", "the text")
  eq(Fake.castBar.Icon.file, BEER, "the icon")
  Fake.Cast(116)
  eq(Fake.castBar.Text.text, "Frostbolt", "another spell")
end)

Case("tooltips", function()
  eq(Fake.Tooltip("spell", 5504, "Conjure Water"), "Conjure Beer", "the spell")
  eq(Fake.Tooltip("item", 8078, "Conjured Sparkling Water"), "Conjured Sparkling Beer", "the water")
  eq(Fake.Tooltip("item", 159, "Refreshing Spring Water"), "Refreshing Spring Water", "bought water")
  eq(Fake.Tooltip("spell", 116, "Frostbolt"), "Frostbolt", "another spell")
end)

Case("chat", function()
  eq(Fake.Chat("CHAT_MSG_LOOT", "You create: |Hitem:8078::::|h[Conjured Sparkling Water]|h."),
    "You create: |Hitem:8078::::|h[Conjured Sparkling Beer]|h.", "a created item")
  eq(Fake.Chat("CHAT_MSG_SYSTEM", "You have learned a new spell: |Hspell:10140:0|h[Conjure Water]|h."),
    "You have learned a new spell: |Hspell:10140:0|h[Conjure Beer]|h.", "a learned spell")
  eq(Fake.Chat("CHAT_MSG_LOOT", "You receive loot: |Hitem:159::::|h[Refreshing Spring Water]|h."),
    "You receive loot: |Hitem:159::::|h[Refreshing Spring Water]|h.", "other loot")
end)

Case("textures that are not water", function()
  local orphan = Fake.New("Texture", nil)
  orphan:SetTexture(132798)
  eq(orphan.file, 132798, "a water icon with no owner")
  local odd = Fake.New("Frame", nil, { action = "not a slot" })
  odd.icon = odd:CreateTexture()
  rawset(_G, "GetActionInfo", function() error("the game does not know this slot") end)
  odd.icon:SetTexture(132798)
  eq(odd.icon.file, 132798, "an owner that the game API rejects")
end)

Case("the line when you conjure", function()
  Fake.Login(nil)
  eq(Fake.Bubble(), nil, "no bubble at login")
  Fake.CastDone(10140)
  eq(Fake.Bubble(), "It's beer time!", "Conjure Water rank 7")
  Fake.Wait(3)
  eq(Fake.Bubble(), "It's beer time!", "the bubble stays for some seconds")
  Fake.Wait(2)
  eq(Fake.Bubble(), nil, "then it goes")
  Fake.CastDone(116)
  eq(Fake.Bubble(), nil, "Frostbolt says nothing")
end)

Case("the line when you drink beer", function()
  Fake.counts[8078] = 5
  Fake.Login(nil)
  Fake.CastDone(1137)
  eq(Fake.Bubble(), nil, "the drink spell alone")
  Fake.SetCount(8078, 4)
  eq(Fake.Bubble(), "It's beer time!", "and one Conjured Sparkling Water is gone")
end)

Case("no line when you drink bought water", function()
  Fake.counts[8078] = 5
  Fake.Login(nil)
  Fake.CastDone(430)
  Fake.SetCount(159, 3)
  eq(Fake.Bubble(), nil, "Refreshing Spring Water casts a beer drink spell")
end)

Case("off, on, and your own line", function()
  Fake.Login(nil)
  Fake.Slash("off")
  eq(BrewskiDB.speak, false, "off is saved")
  Fake.CastDone(5504)
  eq(Fake.Bubble(), nil, "off: no bubble when you conjure")
  Fake.SetCount(8078, 5)
  Fake.CastDone(1137)
  Fake.SetCount(8078, 4)
  eq(Fake.Bubble(), nil, "off: no bubble when you drink beer")
  Fake.Slash("on")
  Fake.Slash("say Cheers, mage!")
  eq(BrewskiDB.line, "Cheers, mage!", "the line is saved")
  eq(Fake.printed[#Fake.printed], 'Brewski: the line is "Cheers, mage!".', "the reply in chat, only for you")
  eq(Fake.Bubble(), "Cheers, mage!", "say shows the new line")
end)

Case("saved settings", function()
  Fake.Login({ speak = false, line = "Cheers, mage!" })
  Fake.CastDone(5504)
  eq(Fake.Bubble(), nil, "a saved off")
  Fake.Slash("test")
  eq(Fake.Bubble(), "Cheers, mage!", "a saved line")
end)
