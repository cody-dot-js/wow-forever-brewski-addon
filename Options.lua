-- The options panel: Options > AddOns > Brewski, or /brewski. It changes the
-- same settings as the /brewski commands, through Core.SetLine,
-- Core.SetRankName, and Core.SetWaterName.

local _, ns = ...
local Core = ns.Core

if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end

local panel = CreateFrame("Frame")
local refreshers = {}
local buttons = {}

--- Puts the settings in each control. The panel does this each time it opens,
--- so a change from a /brewski command shows.
local function Refresh()
  for _, refresh in ipairs(refreshers) do refresh(ns.Settings()) end
end
panel:SetScript("OnShow", Refresh)

local function Label(text, font, x, y)
  local label = panel:CreateFontString(nil, "ARTWORK", font)
  label:SetPoint("TOPLEFT", x, y)
  label:SetText(text)
  return label
end

local function Button(text, width, anchor)
  local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  table.insert(buttons, button)
  button:SetSize(width, 22)
  button:SetPoint("LEFT", anchor, "RIGHT", 8, 0)
  button:SetText(text)
  return button
end

--- A text box. Enter or a click away saves the text with `save(text)`, which
--- returns the text to show. Escape goes back to the saved text.
local function TextBox(x, y, width, read, save)
  local box = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
  box:SetSize(width, 20)
  box:SetPoint("TOPLEFT", x, y)
  box:SetAutoFocus(false)
  box:SetMaxLetters(60)
  local function Save()
    box:SetText(save(box:GetText()))
    box:ClearFocus()
  end
  box:SetScript("OnEnterPressed", Save)
  box:SetScript("OnEditFocusLost", function() box:SetText(save(box:GetText())) end)
  box:SetScript("OnEscapePressed", function()
    box:SetText(read(ns.Settings()))
    box:ClearFocus()
  end)
  table.insert(refreshers, function(db) box:SetText(read(db)) end)
  return box
end

Label("Brewski", "GameFontNormalLarge", 16, -16)
Label("Conjure Water becomes Conjure Beer.", "GameFontHighlight", 16, -40)

-- The line.
local speak = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
speak:SetPoint("TOPLEFT", 12, -70)
speak:SetScript("OnClick", function(self) ns.Settings().speak = self:GetChecked() end)
table.insert(refreshers, function(db) speak:SetChecked(db.speak) end)
Label("Show a line in a speech bubble when I conjure or drink beer. Only I see it.", "GameFontHighlight", 44, -77)

Label("Line", "GameFontNormal", 20, -110)
local line = TextBox(84, -106, 300, function(db) return db.line end,
  function(text) return Core.SetLine(ns.Settings(), text) end)
Button("Test", 80, line):SetScript("OnClick", function() ns.Speak(ns.Settings().line) end)

-- The names: for each rank, the spell and the water that it makes.
Label("Names", "GameFontNormal", 16, -150)
Label("Leave a name empty to use the beer name.", "GameFontHighlightSmall", 16, -168)
Label("Spell", "GameFontNormalSmall", 84, -186)
Label("Water it makes", "GameFontNormalSmall", 300, -186)
for rank, id in ipairs(Core.RANKS) do
  local water = Core.WATERS[rank]
  local y = -202 - (rank - 1) * 28
  Label("Rank " .. rank, "GameFontNormal", 20, y - 4)
  local spellBox = TextBox(84, y, 200, function(db) return Core.Beer("spell", id, db) end,
    function(text) return Core.SetRankName(ns.Settings(), rank, text) end)
  local waterBox = TextBox(300, y, 200, function(db) return Core.Beer("item", water, db) end,
    function(text) return Core.SetWaterName(ns.Settings(), rank, text) end)
  Button("Default", 80, waterBox):SetScript("OnClick", function()
    spellBox:SetText(Core.SetRankName(ns.Settings(), rank, ""))
    waterBox:SetText(Core.SetWaterName(ns.Settings(), rank, ""))
  end)
end

local category = Settings.RegisterCanvasLayoutCategory(panel, "Brewski")
Settings.RegisterAddOnCategory(category)

function ns.OpenOptions()
  Settings.OpenToCategory(category:GetID())
end
