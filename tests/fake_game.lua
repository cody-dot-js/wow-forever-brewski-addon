-- A small fake of the WoW API, enough to run the add-on outside the game.
-- It is the edge of the test. A test does what the game would do (put a
-- spell on an action bar, fill a bag slot, cast, show a tooltip, print a
-- chat line) and reads what a player would see: icons and names.
--
-- Strict globals are on while the add-on runs: a read or a write of a global
-- that the fake does not define is an error. A widget method that the fake
-- does not know fails too.

local Fake = {}
Fake.realPrint = print

-- Icon file IDs of client build 1.60.1.71139. Each water icon is also the
-- icon of something that is not water.
Fake.SPELL_ICONS = { [5504] = 132793, [10140] = 132805, [468766] = 132830, [116] = 135846 }
Fake.ITEM_ICONS = { [8078] = 132798, [2288] = 132794, [159] = 132794, [1072] = 132798 }
Fake.SPELL_NAMES = { [5504] = "Conjure Water", [10140] = "Conjure Water", [468766] = "Conjure Water", [116] = "Frostbolt" }

-- One method table per widget type, shared by each widget of that type, as
-- in the game: the add-on hooks the method table of textures. A field that a
-- widget does not have reads as nil, as in the game; a call of a method that
-- the fake does not know fails on the nil.
local Methods = { Frame = {}, Texture = {}, FontString = {} }
local metatables = {}
for kind, methods in pairs(Methods) do
  metatables[kind] = { __index = methods }
end

for _, methods in pairs(Methods) do
  function methods:GetParent() return self.parent end
end
function Methods.Frame:CreateTexture() return Fake.New("Texture", self) end
function Methods.Frame:CreateFontString() return Fake.New("FontString", self, { text = "" }) end
function Methods.Frame:GetName() return self.name end
function Methods.Frame:RegisterEvent(event) self.events[event] = true end
function Methods.Frame:RegisterUnitEvent(event, unit)
  assert(unit == "player")
  self.events[event] = true
end
function Methods.Frame:SetScript(what, fn) self.scripts[what] = fn end
function Methods.Frame:SetSize(width, height) self.width, self.height = width, height end
function Methods.Frame:Show() self.shown = true end
function Methods.Frame:Hide() self.shown = false end
function Methods.Frame:SetBackdrop(backdrop) self.backdrop = backdrop end
-- Buttons, check buttons, and text boxes.
function Methods.Frame:SetText(text) self.text = text end
function Methods.Frame:GetText() return self.text end
function Methods.Frame:SetChecked(checked) self.checked = checked and true or false end
function Methods.Frame:GetChecked() return self.checked end
function Methods.Frame:ClearFocus() self.focus = false end
for _, name in ipairs({ "SetAutoFocus", "SetMaxLetters" }) do
  Methods.Frame[name] = function() end
end
-- Style calls have no result that a test reads.
for _, name in ipairs({ "SetBackdropColor", "SetFrameStrata", "SetPoint" }) do
  Methods.Frame[name] = function() end
end
Methods.FontString.SetPoint = function() end
-- A character is 7 wide, a line 14 high.
function Methods.FontString:GetStringWidth() return 7 * #self.text end
function Methods.FontString:GetStringHeight() return 14 end
function Methods.Texture:SetTexture(file) self.file = file end
function Methods.FontString:SetText(text) self.text = text end

function Fake.New(kind, parent, fields)
  local widget = fields or {}
  widget.parent = parent
  if kind == "Frame" then
    widget.events, widget.scripts = {}, {}
    Fake.frames[#Fake.frames + 1] = widget
  end
  return setmetatable(widget, metatables[kind])
end

--- Installs the fake API as globals.
function Fake.Install()
  Fake.frames = {}       -- each frame, to send events to
  Fake.counts = {}       -- item ID -> count in the bags
  Fake.now = 100         -- GetTime()
  Fake.timers = {}       -- { at, fn } from C_Timer.After
  Fake.printed = {}      -- lines that the add-on printed
  Fake.secrets = {}      -- values that the client hides from add-ons
  Fake.actions = {}      -- action slot -> { kind, id }
  Fake.bags = {}         -- bag -> slot -> item ID
  Fake.casting = nil     -- the spell ID that the player casts
  Fake.postCalls = {}    -- tooltip data type -> post-call functions
  Fake.filters = {}      -- chat event -> filter functions

  Fake.tooltip = Fake.New("Frame", nil, { name = "GameTooltip" })
  Fake.tooltipLine = Fake.New("FontString", Fake.tooltip)

  local bar = Fake.New("Frame", nil, { unit = "player" })
  bar.Text, bar.Icon = bar:CreateFontString(), bar:CreateTexture()
  rawset(bar, "HandleCastStart", function(self)
    self.Text:SetText(Fake.SPELL_NAMES[Fake.casting])
    self.Icon:SetTexture(Fake.SPELL_ICONS[Fake.casting])
  end)
  Fake.castBar = bar

  local globals = {
    CreateFrame = function(kind, _, parent, template)
      return Fake.New("Frame", parent, { type = kind, template = template, text = "" })
    end,
    Settings = {
      RegisterCanvasLayoutCategory = function(frame, name)
        Fake.panel = frame
        return { name = name, GetID = function() return "Brewski-category" end }
      end,
      RegisterAddOnCategory = function(category) Fake.category = category end,
      OpenToCategory = function(id)
        assert(id == "Brewski-category", "opened a category that the add-on did not register")
        Fake.panel.shown = true
        Fake.panel.scripts.OnShow(Fake.panel)
      end,
    },
    hooksecurefunc = function(object, method, hook)
      local original = assert(rawget(object, method), "no method to hook: " .. method)
      rawset(object, method, function(...)
        original(...)
        hook(...)
      end)
    end,
    GetActionInfo = function(slot)
      local action = Fake.actions[slot]
      if action then return action[1], action[2], "spell" end
    end,
    C_Container = {
      GetContainerItemID = function(bag, slot) return Fake.bags[bag] and Fake.bags[bag][slot] end,
    },
    C_Spell = { GetSpellTexture = function(id) return Fake.SPELL_ICONS[id] end },
    C_Item = {
      GetItemCount = function(id) return Fake.counts[id] or 0 end,
      GetItemInfoInstant = function(id)
        if Fake.ITEM_ICONS[id] then return id, "Consumable", "Food & Drink", "", Fake.ITEM_ICONS[id] end
      end,
    },
    UnitCastingInfo = function(unit)
      assert(unit == "player")
      if Fake.casting then
        local name = Fake.SPELL_NAMES[Fake.casting]
        return name, name, Fake.SPELL_ICONS[Fake.casting], 0, 3000, false, 1, false, Fake.casting
      end
    end,
    Enum = { TooltipDataType = { Item = 0, Spell = 1 } },
    TooltipDataProcessor = {
      AddTooltipPostCall = function(kind, fn)
        Fake.postCalls[kind] = Fake.postCalls[kind] or {}
        table.insert(Fake.postCalls[kind], fn)
      end,
    },
    ChatFrameUtil = {
      AddMessageEventFilter = function(event, fn)
        Fake.filters[event] = Fake.filters[event] or {}
        table.insert(Fake.filters[event], fn)
      end,
    },
    PlayerCastingBarFrame = bar,
    UIParent = Fake.New("Frame", nil),
    GetTime = function() return Fake.now end,
    issecretvalue = function(value) return Fake.secrets[value] == true end,
    C_Timer = { After = function(seconds, fn) table.insert(Fake.timers, { Fake.now + seconds, fn }) end },
    SlashCmdList = {},
    print = function(text) table.insert(Fake.printed, text) end,
    GameTooltipTextLeft1 = Fake.tooltipLine,
  }
  for key, value in pairs(globals) do
    rawset(_G, key, value)
  end
  Fake.globals = globals
  -- The add-on owns these globals: the saved settings and the slash command.
  local own = { BrewskiDB = true, SLASH_BREWSKI1 = true }
  setmetatable(_G, {
    __index = function(_, key)
      if own[key] then return nil end
      error("read of an undefined global: " .. tostring(key), 2)
    end,
    __newindex = function(_, key, value)
      if not own[key] then error("write of an unexpected global: " .. tostring(key), 2) end
      rawset(_G, key, value)
    end,
  })
end

--- Removes the strict mode, the globals, and the texture hook, for the next test.
function Fake.Uninstall()
  setmetatable(_G, nil)
  for key in pairs(Fake.globals) do
    rawset(_G, key, nil)
  end
  rawset(_G, "BrewskiDB", nil)
  rawset(_G, "SLASH_BREWSKI1", nil)
  print = Fake.realPrint
  Methods.Texture.SetTexture = function(self, file) self.file = file end
end

-- What the game does.

--- An action button that shows slot `slot`, as the game draws it.
function Fake.ActionButton(slot, kind, id)
  Fake.actions[slot] = kind and { kind, id } or nil
  local button = Fake.New("Frame", nil, { action = slot })
  button.icon = button:CreateTexture()
  local icon = kind == "spell" and Fake.SPELL_ICONS[id] or Fake.ITEM_ICONS[id]
  if icon then button.icon:SetTexture(icon) end
  return button
end

--- A bag slot button (the game's bags or Baganator) with item `id`.
function Fake.BagButton(bag, slot, id)
  Fake.bags[bag] = Fake.bags[bag] or {}
  Fake.bags[bag][slot] = id
  local button = Fake.New("Frame", nil)
  rawset(button, "GetBagID", function() return bag end)
  rawset(button, "GetID", function() return slot end)
  button.icon = button:CreateTexture()
  button.icon:SetTexture(Fake.ITEM_ICONS[id])
  return button
end

--- A spellbook entry for spell `id`, as SpellBookItemMixin:UpdateVisuals
--- draws it: the name, then the icon.
function Fake.SpellbookEntry(id)
  local entry = Fake.New("Frame", nil, { spellBookItemInfo = { spellID = id, name = Fake.SPELL_NAMES[id] } })
  entry.Name = entry:CreateFontString()
  entry.Button = Fake.New("Frame", entry)
  entry.Button.Icon = entry.Button:CreateTexture()
  entry.Name:SetText(Fake.SPELL_NAMES[id])
  entry.Button.Icon:SetTexture(Fake.SPELL_ICONS[id])
  return entry
end

--- The player starts to cast spell `id`.
function Fake.Cast(id)
  Fake.casting = id
  Fake.castBar:HandleCastStart("UNIT_SPELLCAST_START")
end

--- The game shows the tooltip of a spell or an item. Returns its first line.
function Fake.Tooltip(kind, id, name)
  Fake.tooltipLine:SetText(name)
  local dataType = kind == "spell" and 1 or 0
  for _, fn in ipairs(Fake.postCalls[dataType] or {}) do
    fn(Fake.tooltip, { id = id, type = dataType })
  end
  return Fake.tooltipLine.text
end

--- The game prints a chat line. Returns the text that the chat frame shows.
function Fake.Chat(event, message)
  for _, fn in ipairs(Fake.filters[event] or {}) do
    local hide, changed = fn(nil, event, message, "sender")
    if hide then return nil end
    message = changed or message
  end
  return message
end

--- Sends a game event to each frame that registered it.
function Fake.Event(event, ...)
  for _, frame in ipairs(Fake.frames) do
    if frame.events[event] and frame.scripts.OnEvent then frame.scripts.OnEvent(frame, event, ...) end
  end
end

--- The game loads the saved settings `saved` (nil for none), then logs in.
function Fake.Login(saved)
  rawset(_G, "BrewskiDB", saved)
  Fake.Event("ADDON_LOADED", "Brewski")
  Fake.Event("PLAYER_ENTERING_WORLD")
end

--- Time goes by: runs the C_Timer callbacks that are due.
function Fake.Wait(seconds)
  Fake.now = Fake.now + seconds
  local due = {}
  for i = #Fake.timers, 1, -1 do
    if Fake.timers[i][1] <= Fake.now then table.insert(due, 1, table.remove(Fake.timers, i)) end
  end
  for _, timer in ipairs(due) do timer[2]() end
end

--- The player casts spell `id` to the end.
function Fake.CastDone(id)
  Fake.Event("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-guid", id)
end

--- The bags change: item `id` has `count` now.
function Fake.SetCount(id, count)
  Fake.counts[id] = count
  Fake.Event("BAG_UPDATE_DELAYED")
end

--- The player types /brewski with `input`.
function Fake.Slash(input)
  SlashCmdList.BREWSKI(input)
end

--- The text of the speech bubble that a player sees, or nil.
function Fake.Bubble()
  for _, frame in ipairs(Fake.frames) do
    if frame.backdrop and frame.shown ~= false then return frame.text.text end
  end
end

--- The controls of the options panel, top to bottom: the check button, then
--- each text box, then each button.
function Fake.Controls()
  local controls = { boxes = {}, buttons = {} }
  for _, frame in ipairs(Fake.frames) do
    if frame.parent == Fake.panel then
      if frame.type == "CheckButton" then controls.check = frame
      elseif frame.type == "EditBox" then table.insert(controls.boxes, frame)
      elseif frame.type == "Button" then table.insert(controls.buttons, frame) end
    end
  end
  return controls
end

--- The player clicks a button or a check button.
function Fake.Click(control)
  if control.type == "CheckButton" then control:SetChecked(not control:GetChecked()) end
  control.scripts.OnClick(control, "LeftButton")
end

--- The player types `text` in a text box, then presses `key`: "Enter",
--- "Escape", or "away" (clicks somewhere else).
function Fake.Type(box, text, key)
  box:SetText(text)
  local script = ({ Enter = "OnEnterPressed", Escape = "OnEscapePressed", away = "OnEditFocusLost" })[key]
  box.scripts[script](box)
end

return Fake
