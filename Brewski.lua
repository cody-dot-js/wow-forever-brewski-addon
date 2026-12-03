-- The edges: game hooks that put the beer names and icon where a player sees
-- the spell or the water, and the speech bubble. The logic is in Core.lua.

local _, ns = ...
local Core = ns.Core

-- The settings: defaults until the game loads the saved ones.
local db = Core.Settings(nil)

--- The beer name of a spell or an item, with your own spell names.
-- The client hides some values from add-ons, such as icons and spells in
-- combat data ("secret" values). An add-on that uses one as a table key or
-- in a string function gets an error. Each hook stops at a secret value.
local IsSecret = issecretvalue or function() return false end

--- The beer name of a spell or an item, with your own names. Nil for a
--- secret value.
local function Beer(kind, id)
  if IsSecret(kind) or IsSecret(id) then return nil end
  return Core.Beer(kind, id, db)
end

-- File IDs of the water icons, from the game. A texture set to one of them
-- may show beer; a texture set to any other file is skipped at once.
local waterIcons = {}
for id in pairs(Core.SPELLS) do
  local icon = C_Spell.GetSpellTexture(id)
  if icon then waterIcons[icon] = true end
end
for id in pairs(Core.ITEMS) do
  local icon = select(5, C_Item.GetItemInfoInstant(id))
  if icon then waterIcons[icon] = true end
end

--- What a texture shows, from the frame that owns it: "spell" or "item",
--- the ID, and the spellbook entry if it is in the spellbook.
local function Shows(texture)
  local owner = texture:GetParent()
  if not owner then return end
  -- An action button.
  if owner.action and owner.icon == texture then
    local kind, id = GetActionInfo(owner.action)
    return kind, id
  end
  -- A bag slot: the game's bags, Baganator, and other bags with the same API.
  if owner.GetBagID and owner.icon == texture then
    return "item", C_Container.GetContainerItemID(owner:GetBagID(), owner:GetID())
  end
  -- The player's cast bar.
  if owner.unit and owner.Icon == texture then
    return "spell", select(9, UnitCastingInfo(owner.unit))
  end
  -- A spellbook entry: its button owns the icon.
  local entry = owner:GetParent()
  if entry and entry.Button == owner and entry.spellBookItemInfo then
    return "spell", entry.spellBookItemInfo.spellID, entry
  end
end

-- Each texture in the UI: a water icon that shows beer gets the beer icon.
-- One hook covers each place that draws the icon, also frames that other
-- add-ons make.
local function OnSetTexture(texture, file)
  if IsSecret(file) or not waterIcons[file] then return end
  local ok, kind, id, entry = pcall(Shows, texture)
  local name = ok and Beer(kind, id)
  if not name then return end
  texture:SetTexture(Core.ICON)
  -- The spellbook writes the name just before the icon.
  if entry and entry.Name then entry.Name:SetText(name) end
end
hooksecurefunc(getmetatable(CreateFrame("Frame"):CreateTexture()).__index, "SetTexture", OnSetTexture)

-- Tooltips: the first line is the name.
local function RenameTooltip(kind)
  return function(tooltip, data)
    local name = data and Beer(kind, data.id)
    local tooltipName = name and tooltip.GetName and tooltip:GetName()
    local line = tooltipName and _G[tooltipName .. "TextLeft1"]
    if line then line:SetText(name) end
  end
end
if TooltipDataProcessor then
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Spell, RenameTooltip("spell"))
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, RenameTooltip("item"))
end

-- The cast bar text.
if PlayerCastingBarFrame and PlayerCastingBarFrame.HandleCastStart then
  hooksecurefunc(PlayerCastingBarFrame, "HandleCastStart", function(bar)
    local name = bar.Text and Beer("spell", select(9, UnitCastingInfo(bar.unit)))
    if name then bar.Text:SetText(name) end
  end)
end

-- Chat: "You create: [Conjured Sparkling Beer]." and "You have learned a new
-- spell: [Conjure Beer]."
local function ChatFilter(_, _, message, ...)
  if IsSecret(message) then return end
  local beer = Core.RewriteLinks(message, db)
  if beer ~= message then return false, beer, ... end
end
local AddFilter = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
if AddFilter then
  AddFilter("CHAT_MSG_LOOT", ChatFilter)
  AddFilter("CHAT_MSG_SYSTEM", ChatFilter)
end

-- The speech bubble: the line above the character when you conjure or drink
-- beer. Only you see it. The game does not let an add-on /say outdoors.
local bubble, shownAt

local function Speak(line)
  if not bubble then
    bubble = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    bubble:SetBackdrop({
      bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      edgeSize = 16,
      insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    bubble:SetBackdropColor(0, 0, 0, 0.8)
    bubble:SetFrameStrata("HIGH")
    bubble:SetPoint("BOTTOM", UIParent, "CENTER", 0, 80)
    bubble.text = bubble:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    bubble.text:SetPoint("CENTER")
  end
  bubble.text:SetText(line)
  bubble:SetSize(bubble.text:GetStringWidth() + 32, bubble.text:GetStringHeight() + 20)
  bubble:Show()
  local at = GetTime()
  shownAt = at
  C_Timer.After(4, function()
    if shownAt == at then bubble:Hide() end
  end)
end

local function BeerCount()
  local total = 0
  for id in pairs(Core.ITEMS) do
    total = total + (C_Item.GetItemCount(id) or 0)
  end
  return total
end

local watch
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
events:SetScript("OnEvent", function(_, event, arg1, _, spellID)
  if event == "ADDON_LOADED" and arg1 == "Brewski" then
    BrewskiDB = Core.Settings(BrewskiDB)
    db = BrewskiDB
  elseif event == "PLAYER_ENTERING_WORLD" then
    watch = Core.NewDrinkWatch(BeerCount())
  elseif not watch then
    return
  elseif event == "BAG_UPDATE_DELAYED" then
    if watch.Count(BeerCount(), GetTime()) and db.speak then Speak(db.line) end
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
    if IsSecret(spellID) then return end
    local beer = Core.SPELLS[spellID] or (Core.DRINKS[spellID] and watch.Drink(GetTime()))
    if beer and db.speak then Speak(db.line) end
  end
end)

-- For Options.lua: the settings now, and the bubble.
function ns.Settings() return db end
ns.Speak = Speak

SLASH_BREWSKI1 = "/brewski"
SlashCmdList.BREWSKI = function(input)
  if (input or ""):match("^%s*$") and ns.OpenOptions then
    ns.OpenOptions()
    return
  end
  local message, speakNow = Core.Command(db, input)
  if message then print(message) end
  if speakNow then Speak(db.line) end
end
