-- The edges: game hooks that put the beer names and icon where a player sees
-- the spell or the water. The logic is in Core.lua.

local _, ns = ...
local Core = ns.Core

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
  if not waterIcons[file] then return end
  local ok, kind, id, entry = pcall(Shows, texture)
  local name = ok and Core.Beer(kind, id)
  if not name then return end
  texture:SetTexture(Core.ICON)
  -- The spellbook writes the name just before the icon.
  if entry and entry.Name then entry.Name:SetText(name) end
end
hooksecurefunc(getmetatable(CreateFrame("Frame"):CreateTexture()).__index, "SetTexture", OnSetTexture)

-- Tooltips: the first line is the name.
local function RenameTooltip(kind)
  return function(tooltip, data)
    local name = data and Core.Beer(kind, data.id)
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
    local name = bar.Text and Core.Beer("spell", select(9, UnitCastingInfo(bar.unit)))
    if name then bar.Text:SetText(name) end
  end)
end

-- Chat: "You create: [Conjured Sparkling Beer]." and "You have learned a new
-- spell: [Conjure Beer]."
local function ChatFilter(_, _, message, ...)
  local beer = Core.RewriteLinks(message)
  if beer ~= message then return false, beer, ... end
end
local AddFilter = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
if AddFilter then
  AddFilter("CHAT_MSG_LOOT", ChatFilter)
  AddFilter("CHAT_MSG_SYSTEM", ChatFilter)
end
