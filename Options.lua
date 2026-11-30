-- Options > AddOns > TooltipExtras: shared settings at the top, then the modules grouped under
-- category headings (Professions on the left; Events, Quests, Reputation on the right). Each
-- module row has a tick box to turn it all on or off and a +/- to show its features, each with
-- its own tick box. Which rows are open is remembered.
local ADDON, ns = ...

-- `page` is what the game shows under Options > AddOns. The settings are drawn on `panel`, a
-- scrolling area inside it: there are more of them than the page is tall, and nothing may be
-- drawn past the page's edge. Layout tells the area how tall the settings are.
local CONTENT_W = 660
local page = CreateFrame("Frame")
page.name = "TooltipExtras"
local scroll, panel = ns.UI.ScrollArea(page, CONTENT_W)
local category
local checks = {}

local choiceRows
local catCounts = {} -- { text = FontString, list = { module, ... } } per category heading
local function Refresh()
  for _, c in ipairs(catCounts) do
    local off = 0
    for _, m in ipairs(c.list) do
      if not ns.ModuleDB(m).enabled then off = off + 1 end
    end
    c.text:SetText(#c.list .. (#c.list == 1 and " module" or " modules") .. (off > 0 and (", " .. off .. " off") or ""))
  end
  for _, f in ipairs(choiceRows or {}) do
    local on = not f.enabledIf or f.enabledIf()
    f.dd:Refresh()
    f.dd:SetActive(on)
    local c = on and 1 or 0.5
    f.label:SetTextColor(c, c, c)
  end
  for _, cb in ipairs(checks) do
    cb:SetChecked(cb.get() and true or false)
    local on = not cb.enabledIf or cb.enabledIf()
    cb:SetEnabled(on)
    local c = on and 1 or 0.5
    if cb.isHeader then cb.label:SetTextColor(c, 0.82 * c, 0) else cb.label:SetTextColor(c, c, c) end
  end
end

-- get() -> bool, set(bool); enabledIf() -> bool greys the box out when false. Placed by Layout.
local function Check(label, tip, get, set, isHeader, enabledIf)
  local cb = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
  cb:SetSize(26, 26)
  cb.get, cb.enabledIf, cb.isHeader = get, enabledIf, isHeader
  cb.label = cb:CreateFontString(nil, "OVERLAY", isHeader and "GameFontNormal" or "GameFontHighlight")
  cb.label:SetPoint("LEFT", cb, "RIGHT", 4, 0)
  cb.label:SetText(label)
  cb:SetScript("OnClick", function(self)
    set(self:GetChecked() and true or false)
    Refresh()
  end)
  if tip then
    cb:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(label)
      GameTooltip:AddLine(tip, 1, 1, 1, true)
      GameTooltip:Show()
    end)
    cb:SetScript("OnLeave", GameTooltip_Hide)
  end
  checks[#checks + 1] = cb
  return cb
end

-- A module option with a list of values (o.choices = { { value, label }, ... }): its label,
-- then a dropdown. Placed by Layout like a tick box; greyed out with its module.
choiceRows = {}
local function Choice(label, tip, choices, get, set, enabledIf)
  local f = CreateFrame("Frame", nil, panel)
  f:SetSize(280, 24)
  f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  f.label:SetPoint("LEFT", 4, 0)
  f.label:SetText(label)
  local items = {}
  for _, c in ipairs(choices) do items[#items + 1] = { value = c[1], label = c[2] } end
  f.dd = ns.UI.Dropdown(f, 150, function() return items end, get, function(v)
    set(v)
    f.dd:Refresh()
  end)
  f.dd:SetPoint("LEFT", f.label, "RIGHT", 8, 0)
  f.enabledIf = enabledIf
  if tip then
    f:EnableMouse(true)
    f:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(label)
      GameTooltip:AddLine(tip, 1, 1, 1, true)
      GameTooltip:Show()
    end)
    f:SetScript("OnLeave", GameTooltip_Hide)
  end
  choiceRows[#choiceRows + 1] = f
  return f
end

-- A bind option (o.bind): its label, then a button showing the combo, like the game's key
-- binding buttons. Click it, then click it again with modifiers held, or press a key with them.
-- A plain left or right click is refused: it would also use or pick up the item. Escape cancels.
-- Shares choiceRows' Refresh (dd = the button).
local MODIFIER_KEYS = { LSHIFT = 1, RSHIFT = 1, LCTRL = 1, RCTRL = 1, LALT = 1, RALT = 1, LMETA = 1, RMETA = 1 }
local capturing -- the bind button waiting for a press

local function Mods()
  return (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "")
    .. (IsShiftKeyDown() and "SHIFT-" or "")
end

local function Bind(label, tip, get, set, enabledIf)
  local f = CreateFrame("Frame", nil, panel)
  f:SetSize(280, 26)
  f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  f.label:SetPoint("LEFT", 4, 0)
  f.label:SetText(label)
  local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  b:SetSize(170, 22)
  b:SetPoint("LEFT", f.label, "RIGHT", 8, 0)
  b:RegisterForClicks()      -- presses go to OnMouseDown
  local function Stop()
    if capturing == b then capturing = nil end
    b:EnableKeyboard(false)
    b:Refresh()
  end
  local function Take(value)
    set(value)
    Stop()
  end
  function b:Refresh() self:SetText(ns.BindText(get())) end
  function b:SetActive(on)
    self:SetEnabled(on)
    if not on and capturing == self then Stop() end
  end
  b:SetScript("OnMouseDown", function(self, button)
    if not self:IsEnabled() then return end
    if capturing ~= self then
      if capturing then capturing:EnableKeyboard(false); capturing:Refresh() end
      capturing = self
      self:SetText("|cffffd100Click or press...|r")
      self:EnableKeyboard(true)
      if self.SetPropagateKeyboardInput then pcall(self.SetPropagateKeyboardInput, self, false) end
      return
    end
    local mods = Mods()
    if mods == "" and (button == "LeftButton" or button == "RightButton") then
      ns.Print("hold Alt, Ctrl or Shift with a left or right click, or use another button or a key")
      return
    end
    Take(mods .. button)
  end)
  b:SetScript("OnKeyDown", function(self, key)
    if capturing ~= self then return end
    if key == "ESCAPE" then Stop() return end
    if MODIFIER_KEYS[key] then return end
    Take(Mods() .. key)
  end)
  b:SetScript("OnHide", function(self) if capturing == self then Stop() end end)
  b:EnableKeyboard(false)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(label)
    GameTooltip:AddLine(tip or "Click, then click again holding the modifiers you want, or press a key with them. Escape cancels.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", GameTooltip_Hide)
  f.dd = b
  f.enabledIf = enabledIf
  choiceRows[#choiceRows + 1] = f
  return f
end

local COLUMN_W = 300 -- notes wrap at this width so they stay inside their column

-- small = a sub-heading inside a category (smaller font, less space above).
local function Heading(text, note, small)
  local h = panel:CreateFontString(nil, "OVERLAY", small and "GameFontNormal" or "GameFontNormalLarge")
  h:SetText(text)
  if note then
    h.note = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    h.note:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -4)
    h.note:SetWidth(COLUMN_W)
    h.note:SetJustifyH("LEFT")
    h.note:SetWordWrap(true)
    h.note:SetText(note)
  end
  return h
end

-- Which categories are open (GeneralDB().openCats[key] = true). Closed by default, so the page
-- starts as a short list of headings.
local function OpenCats()
  local g = ns.GeneralDB()
  g.openCats = type(g.openCats) == "table" and g.openCats or {}
  return g.openCats
end

local function Expanded()
  local g = ns.GeneralDB()
  g.expanded = type(g.expanded) == "table" and g.expanded or {}
  return g.expanded
end

-- { key, heading, note, column }
local CATEGORIES = {
  { "professions", "Professions", "Crafting profit, recipe costs and where to fish.", 1 },
  { "events", "Events", "Darkmoon Faire turn-ins, ticket vendor and Sayge.", 2 },
  { "quests", "Quests", "Item turn-in quest costs.", 2 },
  { "reputation", "Reputation", "Cloth turn-ins to each standing.", 2 },
  { "classes", "Classes", "Class-only items.", 2 },
  { "other", "Other", nil, 2 },
}
local COLUMN_X = { 16, 340 }
local EXPAND_W = 18 -- room for the +/- left of a module's tick box
local INDENT = 10   -- extra indent for everything inside an open category's box

-- Per column, the rows in order: { kind = "heading" | "module" | "option", widget, module }
local columns = { {}, {} }
local columnTop

local function Layout()
  local open, cats = Expanded(), OpenCats()
  local lowest = columnTop or 0
  for c, rows in ipairs(columns) do
    local x, y = COLUMN_X[c], columnTop
    -- an open category sits in a box from its heading to its last row
    local box, boxTop
    local function CloseBox()
      if not box then return end
      box:ClearAllPoints()
      box:SetPoint("TOPLEFT", panel, "TOPLEFT", x - 6, boxTop)
      box:SetPoint("BOTTOMRIGHT", panel, "TOPLEFT", x + COLUMN_W - 6, y - 2)
      box:Show()
      box = nil
      y = y - 6
    end
    -- text stops here, inside the box's right edge
    local right = x + COLUMN_W - 12
    -- a tick box at left, its label wrapped to end by `right`, centred in a row at least minH
    -- tall; other widgets (dropdown and bind rows) just placed. Returns the row's height.
    local function Place(w, left, minH)
      local h = minH
      if w.label and w.GetChecked then
        w.label:SetWidth(right - (left + 30))
        w.label:SetWordWrap(true)
        w.label:SetJustifyH("LEFT")
        h = math.max(minH, math.ceil(w.label:GetStringHeight()) + 12)
      end
      w:ClearAllPoints()
      w:SetPoint("TOPLEFT", left, y - math.floor((h - minH) / 2))
      return h
    end
    for _, row in ipairs(rows) do
      local w = row.widget
      if row.cat and not cats[row.cat] then
        -- inside a closed category: hidden
        w:Hide()
        if w.note then w.note:Hide() end
        if row.expander then row.expander:Hide() end
      elseif row.toggle then -- a category heading: +/- then the name and its module count
        CloseBox()
        local isOpen = cats[row.toggle.key]
        if row.gap then y = y - (isOpen and 8 or 4) end
        if isOpen then box, boxTop = row.box, y + 4 else row.box:Hide() end
        row.toggle:ClearAllPoints()
        row.toggle:SetPoint("TOPLEFT", x, y - 4)
        row.toggle:SetNormalTexture(isOpen and "Interface\\Buttons\\UI-MinusButton-Up"
          or "Interface\\Buttons\\UI-PlusButton-Up")
        w:ClearAllPoints()
        w:SetPoint("TOPLEFT", x + EXPAND_W, y)
        local h = w:GetStringHeight() + 10
        if w.note then
          w.note:SetWidth(right - (x + EXPAND_W))
          w.note:SetShown(isOpen and true or false)
          if isOpen then h = h + 4 + w.note:GetStringHeight() end
        end
        y = y - math.ceil(h)
      elseif row.kind == "heading" then
        w:Show()
        if row.gap then y = y - (row.small and 6 or 12) end
        w:ClearAllPoints()
        w:SetPoint("TOPLEFT", x + EXPAND_W + INDENT, y)
        -- measured, so a note that wraps to two lines pushes the rows down
        local h = w:GetStringHeight() + (row.small and 6 or 10)
        if w.note then
          w.note:SetWidth(right - (x + EXPAND_W + INDENT))
          w.note:Show()
          h = h + 4 + w.note:GetStringHeight()
        end
        y = y - math.ceil(h)
      elseif row.kind == "module" then
        w:Show()
        if row.expander then row.expander:Show() end
        local isOpen = open[row.module.key]
        local h = Place(w, x + EXPAND_W + INDENT, 28)
        if row.expander then
          row.expander:ClearAllPoints()
          row.expander:SetPoint("RIGHT", w, "LEFT", -2, 0)
          row.expander:SetNormalTexture(isOpen and "Interface\\Buttons\\UI-MinusButton-Up"
            or "Interface\\Buttons\\UI-PlusButton-Up")
        end
        y = y - h
      else -- option
        if open[row.module.key] then
          local h = Place(w, x + EXPAND_W + INDENT + 24, 26)
          w:Show()
          y = y - h
        else
          w:Hide()
        end
      end
    end
    CloseBox()
    if y < lowest then lowest = y end
  end
  -- as tall as the longer column, so the area scrolls just far enough to show its last row
  scroll:SetContentHeight(-lowest + 16)
end

local built = false
local function Build()
  if built then return end
  built = true
  local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
  title:SetPoint("TOPLEFT", 16, -16)
  title:SetText("TooltipExtras |cff999999v" .. ((C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata)(ADDON, "Version") or "") .. "|r")
  local sub = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
  sub:SetText("Profit lines on item tooltips, priced by Auctionator. Click a heading to open it; hover anything for what it does.")

  -- beside the title: the minimap button (on by default)
  local mini = Check("Show minimap button",
    "A button on the minimap that opens these settings. Launchpad and other minimap collectors list TooltipExtras by it.",
    function() return not ns.MinimapDB().hide end,
    function(v)
      if ns.UI and ns.UI.SetLauncherShown then ns.UI.SetLauncherShown(ns.MinimapDB(), v) else ns.MinimapDB().hide = not v end
    end)
  mini:SetPoint("TOPLEFT", COLUMN_X[2], -12)

  local prices = Heading("Prices")
  prices:SetPoint("TOPLEFT", 16, -72)
  local cut = Check("Take off the 5% auction house cut",
    "Profit counts the 5% the auction house keeps when you sell.",
    function() return ns.GeneralDB().ahCut end,
    function(v) ns.GeneralDB().ahCut = v end)
  cut:SetPoint("TOPLEFT", 16, -100)

  -- the keep list (KeepList.lua) is a list, not a tick box: it gets its own window
  local keepHead = Heading("Items to keep", "Their tooltip says so, and Quest items never "
    .. "calls them leftovers.")
  keepHead:SetPoint("TOPLEFT", COLUMN_X[2], -72)
  local keep = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  keep:SetSize(150, 22)
  keep:SetText("Edit keep list...")
  keep:SetPoint("TOPLEFT", keepHead.note, "BOTTOMLEFT", 0, -6)
  keep:SetScript("OnClick", function() if ns.OpenKeepList then ns.OpenKeepList() end end)
  columnTop = -170

  for _, cat in ipairs(CATEGORIES) do
    local list = {}
    for _, m in ipairs(ns.modules) do
      if (m.category or "other") == cat[1] then list[#list + 1] = m end
    end
    if #list > 0 then
      -- Modules without a sub-group first, then each sub-group (m.subcategory) under its own
      -- small heading; alphabetical within each.
      table.sort(list, function(a, b)
        local sa, sb = a.subcategory or "", b.subcategory or ""
        if sa ~= sb then return sa < sb end
        return a.label < b.label
      end)
      local rows = columns[cat[4]]
      -- the heading opens and closes the category: +/- on its left, the whole line clickable
      local head = Heading(cat[2], cat[3])
      local count = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
      count:SetPoint("BOTTOMLEFT", head, "BOTTOMRIGHT", 8, 2)
      catCounts[#catCounts + 1] = { text = count, list = list }
      local key = cat[1]
      local function Toggle()
        local cats = OpenCats()
        cats[key] = not cats[key] or nil
        Layout()
      end
      local toggle = CreateFrame("Button", nil, panel)
      toggle:SetSize(14, 14)
      toggle:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
      toggle:SetScript("OnClick", Toggle)
      toggle.key = key
      local hit = CreateFrame("Button", nil, panel)
      hit:SetPoint("TOPLEFT", head, "TOPLEFT", 0, 2)
      hit:SetPoint("BOTTOMRIGHT", count, "BOTTOMRIGHT", 0, -2)
      hit:SetScript("OnClick", Toggle)
      local box = CreateFrame("Frame", nil, panel, BackdropTemplateMixin and "BackdropTemplate" or nil)
      box:SetFrameLevel(panel:GetFrameLevel())
      if box.SetBackdrop then
        box:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        box:SetBackdropColor(1, 1, 1, 0.04)
        box:SetBackdropBorderColor(0.35, 0.35, 0.38, 0.9)
      end
      box:Hide()
      rows[#rows + 1] = { kind = "heading", widget = head, gap = #rows > 0, toggle = toggle, box = box }
      local group
      for _, m in ipairs(list) do
        if m.subcategory and m.subcategory ~= group then
          group = m.subcategory
          rows[#rows + 1] = { kind = "heading", small = true, gap = true, cat = cat[1],
            widget = Heading(group, m.subnote, true) }
        end
        local row = { kind = "module", module = m, cat = cat[1] }
        row.widget = Check(m.label, m.tip,
          function() return ns.ModuleDB(m).enabled end,
          function(v) ns.ModuleDB(m).enabled = v end, true)
        if m.options and #m.options > 0 then
          local b = CreateFrame("Button", nil, panel)
          b:SetSize(14, 14)
          b:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
          b:SetScript("OnClick", function()
            local open = Expanded()
            open[m.key] = not open[m.key] or nil
            Layout()
          end)
          row.expander = b
        end
        rows[#rows + 1] = row
        for _, o in ipairs(m.options or {}) do
          local widget
          if o.bind then
            widget = Bind(o.label, o.tip,
              function() return ns.ModuleDB(m)[o.key] or o.default end,
              function(v)
                ns.ModuleDB(m)[o.key] = v
                if o.action then ns.ApplyKeyBind(o.action, v) end
              end,
              function() return ns.ModuleDB(m).enabled end)
          elseif o.choices then
            widget = Choice(o.label, o.tip, o.choices,
              function() return ns.ModuleDB(m)[o.key] end,
              function(v) ns.ModuleDB(m)[o.key] = v end,
              function() return ns.ModuleDB(m).enabled end)
          else
            widget = Check(o.label, o.tip,
              function() return ns.ModuleDB(m)[o.key] end,
              function(v) ns.ModuleDB(m)[o.key] = v end, false,
              function() return ns.ModuleDB(m).enabled end)
          end
          rows[#rows + 1] = { kind = "option", module = m, widget = widget, cat = cat[1] }
        end
      end
    end
  end
  Layout()
end

page:SetScript("OnShow", function()
  Build()
  Refresh()
end)

if Settings and Settings.RegisterCanvasLayoutCategory then
  category = Settings.RegisterCanvasLayoutCategory(page, "TooltipExtras")
  Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
  InterfaceOptions_AddCategory(page)
end

function ns.OpenOptions()
  if category and Settings and Settings.OpenToCategory then
    Settings.OpenToCategory(category:GetID())
  elseif InterfaceOptionsFrame_OpenToCategory then
    InterfaceOptionsFrame_OpenToCategory(page)
    InterfaceOptionsFrame_OpenToCategory(page)
  end
end
