-- Bag item totals: Alt+click (or the click set in the options, or the key binding) items in
-- your bags or bank to mark them, and a small window adds up what the
-- marked items are worth: all vendored, all auctioned, all disenchanted, and each sold its best
-- way (the same rule as the green highlight in Disenchant.lua). Alt+click a marked item again
-- to unmark it; hold the button after Alt+clicking and move over more items to mark (or unmark)
-- them all. Clear or closing the window unmarks everything.
--
-- Bag buttons: EllesmereUI Bags paints its slots through EUI_Bags.RegisterItemOverlayIcon,
-- which tells us each button's bag and slot whenever it redraws, so the marks follow the items.
-- Any other bag addon (Baganator, Blizzard's bags) works through the item tooltip: a slot button
-- is picked up the first time you hover it.
--
-- Marks are kept by bag and slot, with the item ID, and dropped when that slot's item changes.
-- Bank slots can only be read while the bank is open, so bank marks drop when it closes.
--
-- Saved views (your bank, an alt's bags or bank, looked at away from the bank) draw buttons with
-- no live bag or slot, just a saved item. Marks there are snapshots of that item and stack, kept
-- by button, and re-checked whenever the view repaints that button.
--   EllesmereUI: btn.str is the item string, the stack size is on btn.Count. Found the first
--     time one shows a tooltip, along with the others beside it; repaints call btn:Show().
--   Baganator: btn.BGR holds itemLink, itemCount and isBound. Every item button, live or saved,
--     comes through its skin listener when it's made; repaints call btn:SetItemDetails().
local ADDON, ns = ...
local UI = ns.UI
ns.Print = ns.Print or function(...) print("|cff33ff99TooltipExtras|r:", ...) end

local MODULE = {
  key = "selecttotals",
  category = "other",
  label = "Bag item totals",
  tip = "Alt+click items in your bags or bank to mark them, or Alt+click and drag over several "
    .. "(the click can be changed below, to another click or a key). "
    .. "A window adds up what they're worth: "
    .. "vendored, auctioned, disenchanted, and each sold its best way.",
  options = {
    { key = "select", label = "Click bag and bank items to total them", default = true },
    { key = "click", label = "Click", bind = true, action = "TOOLTIPEXTRAS_TOTALS", default = "ALT-LeftButton",
      migrate = function(db) return ns.BindFromOld(db.mod, db.button) end,
      tip = "Click the button, then click it again holding the modifiers you want (left or right "
        .. "click needs one, or it would also use the item), or press a key with them, to press "
        .. "over an item instead. Escape cancels." },
  },
}
ns.AddModule(MODULE)

local selected = {} -- "bag:slot" -> { bag, slot, itemID }
local count = 0
local buttons = setmetatable({}, { __mode = "k" }) -- button -> { bag, slot } (EllesmereUI), true, or "offline"
local offlineIDs = setmetatable({}, { __mode = "k" }) -- saved-view button -> number, for its key
local readers = setmetatable({}, { __mode = "k" }) -- saved-view button -> fn(btn) -> str, n, bound
local nextOffline = 0
local window, Update

local function Enabled()
  local db = ns.ModuleDB(MODULE)
  return db.enabled and db.select ~= false
end

-- The combo that marks items (the Click option): a mouse click, or a key (ns.ApplyKeyBind)
local function Bind() return ns.ModuleDB(MODULE).click or "ALT-LeftButton" end

-- the mouse button of a click combo, nil for a key
local function ClickButton()
  local isMouse, key = ns.BindIsMouse(Bind())
  return isMouse and key or nil
end

-- "Alt+click", "Ctrl+Shift+mouse 4", "Ctrl+R" (then "over")
local function ClickText()
  local v = Bind()
  return ns.BindText(v) .. (ns.BindIsMouse(v) and "" or " over")
end
ns.SelectClickText = ClickText

local function KeyOf(bag, slot) return bag .. ":" .. slot end

-- A button's bag and slot: what EllesmereUI last painted on it, else the button's own.
local function Where(btn)
  local s = buttons[btn]
  if type(s) == "table" then return s.bag, s.slot end
  if btn.GetBagID and btn.GetID then
    local ok, bag = pcall(btn.GetBagID, btn)
    if ok and type(bag) == "number" then return bag, btn:GetID() end
  end
end

local function ItemAt(bag, slot)
  local info = C_Container and C_Container.GetContainerItemInfo and C_Container.GetContainerItemInfo(bag, slot)
  return info and info.itemID and info or nil
end

local GetInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
local GetInfoInstant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant

-- The key a button's item is kept under, plus its live bag and slot or its saved item string.
local function SlotOf(btn)
  if buttons[btn] == "offline" then
    local str = readers[btn](btn)
    if type(str) ~= "string" or not offlineIDs[btn] then return end
    return "o:" .. offlineIDs[btn], nil, nil, str
  end
  local bag, slot = Where(btn)
  if bag then return KeyOf(bag, slot), bag, slot end
end

-- key, and what to keep if the button's item is marked (nil for an empty slot)
local function EntryOf(btn)
  local key, bag, slot, str = SlotOf(btn)
  if not key then return end
  if str then
    -- "item:123:..." or a full link; pet cages count as the cage item, as EllesmereUI does
    local kind, num = str:match("^(%a+):(%d+)")
    if not kind then kind, num = str:match("|H(%a+):(%d+)") end
    local id = kind == "battlepet" and 82800 or tonumber(num)
    if not id then return key end
    local _, n, bound = readers[btn](btn)
    return key, { offline = true, str = str, itemID = id, n = n or 1, bound = bound }
  end
  local info = ItemAt(bag, slot)
  return key, info and { bag = bag, slot = slot, itemID = info.itemID } or nil
end

local function IsMarked(btn)
  if count <= 0 then return false end
  local key, _, _, str = SlotOf(btn)
  local s = key and selected[key]
  return s ~= nil and (not s.offline or s.str == str)
end

----------------------------------------------------------------------------------------------
-- Marks on the buttons

local function Mark(btn, on)
  local m = btn.tteMark
  if not on then
    if m then m:Hide() end
    return
  end
  if not m then
    m = CreateFrame("Frame", nil, btn)
    m:SetAllPoints(btn)
    m:SetFrameLevel(btn:GetFrameLevel() + 5)
    m.shade = m:CreateTexture(nil, "OVERLAY")
    m.shade:SetAllPoints()
    m.tick = m:CreateTexture(nil, "OVERLAY", nil, 1)
    m.tick:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    m.tick:SetSize(16, 16)
    m.tick:SetPoint("TOPRIGHT", 2, 2)
    btn.tteMark = m
  end
  local r, g, b = 1, 0.82, 0
  if ns.AccentColor then r, g, b = ns.AccentColor() end
  m.shade:SetColorTexture(r, g, b, 0.3)
  m:Show()
end

local function Repaint()
  for btn in pairs(buttons) do
    Mark(btn, btn:IsVisible() and IsMarked(btn))
  end
end

----------------------------------------------------------------------------------------------
-- Selecting

local function Clear()
  wipe(selected)
  count = 0
  Repaint()
end

-- Marks (add = true, with the entry to keep) or unmarks one slot; true when that changed anything.
local function Set(key, add, entry)
  if add and not selected[key] then
    if not entry then return false end
    selected[key] = entry
    count = count + 1
    return true
  elseif not add and selected[key] then
    selected[key] = nil
    count = count - 1
    return true
  end
  return false
end

local function Changed() Update(true) end -- repaints the marks too

-- Alt + press on a slot marks it, or unmarks it if it was marked. Keep the button held and move
-- over other slots to do the same to each (the first slot decides mark or unmark). It works on
-- the press, so letting go doesn't toggle the first slot back. Moving with the button held
-- would pick the item up, so the cursor is cleared while painting.
local painting -- { add = bool, done = { key = true } } while the button is held
local painter = CreateFrame("Frame")
painter:Hide()

local function StopPainting()
  painting = nil
  painter:Hide()
  painter:UnregisterEvent("CURSOR_CHANGED")
end

local function MouseOver()
  if GetMouseFoci then return (GetMouseFoci())[1] end
  return GetMouseFocus and GetMouseFocus()
end

-- The tracked bag button under the cursor. While a mouse button is held the game can keep
-- reporting the pressed button as the mouse focus, so this also checks each shown button's
-- bounds.
local function ButtonUnderMouse()
  local f = MouseOver()
  if f and buttons[f] ~= nil and f:IsMouseOver() then return f end
  for btn in pairs(buttons) do
    if btn:IsVisible() and btn:IsMouseOver() then return btn end
  end
end

painter:SetScript("OnUpdate", function()
  local held = painting and ClickButton()
  if not held or not IsMouseButtonDown(held) then
    StopPainting()
    return
  end
  local btn = ButtonUnderMouse()
  if not btn then return end
  local key, entry = EntryOf(btn)
  if not key or painting.done[key] then return end
  painting.done[key] = true
  local changed = false
  if painting.add and selected[key] and not IsMarked(btn) then changed = Set(key, false) end
  if Set(key, painting.add, entry) or changed then Changed() end
end)

painter:SetScript("OnEvent", function()
  -- the press started a drag of the item: put it back
  if painting and GetCursorInfo() then ClearCursor() end
end)

local function OnMouseDown(btn, mouse)
  if not Enabled() or not ns.BindClickMatches(Bind(), mouse) then return end
  -- Auctionator's selling tab takes Alt+click on bag items while the auction house is open.
  if IsAltKeyDown() and AuctionHouseFrame and AuctionHouseFrame:IsShown() then return end
  local key, entry = EntryOf(btn)
  if not key then return end
  local add = not IsMarked(btn)
  painting = { add = add, done = { [key] = true } }
  painter:RegisterEvent("CURSOR_CHANGED")
  painter:Show()
  -- a saved-view button now showing another item: its old mark goes, the new item is added
  if add and selected[key] then Set(key, false) end
  if Set(key, add, entry) then Changed() end
end

-- Key binding: mark or unmark the bag item under the mouse.
function TooltipExtras_ToggleTotalsHovered()
  if not Enabled() then return end
  local btn = MouseOver()
  if not btn or buttons[btn] == nil then return end
  local key, entry = EntryOf(btn)
  if not key then return end
  local add = not IsMarked(btn)
  if add and selected[key] then Set(key, false) end
  if Set(key, add, entry) then Changed() end
end
BINDING_NAME_TOOLTIPEXTRAS_TOTALS = "Bag totals: add or remove hovered item"

local function Track(btn, where)
  if buttons[btn] == nil then btn:HookScript("OnMouseDown", OnMouseDown) end
  if where or buttons[btn] == nil then buttons[btn] = where or true end
end

local function Remark(btn) Mark(btn, btn:IsVisible() and IsMarked(btn)) end

-- repaint: the method the bag addon calls each time it puts an item on the button
local function TrackOffline(btn, reader, repaint)
  if buttons[btn] == "offline" then return end
  nextOffline = nextOffline + 1
  offlineIDs[btn] = nextOffline
  readers[btn] = reader
  Track(btn, "offline")
  hooksecurefunc(btn, repaint, Remark)
  Remark(btn)
end

local function ReadEllesmere(btn)
  return btn.str, tonumber(btn.Count and btn.Count.GetText and btn.Count:GetText() or "")
end

local function ReadBaganator(btn)
  local d = btn.BGR
  if type(d) ~= "table" then return end
  return d.itemLink, d.itemCount, d.isBound
end

local function IsOfflineSlot(f)
  return f and f.GetObjectType and f:GetObjectType() == "Button" and not f.GetBagID
    and type(f.str) == "string" and f.Count and f.icon and true or false
end

----------------------------------------------------------------------------------------------
-- Values

-- Copper for one stack: vendor, auction (after the cut), disenchant (after the cut).
local function Values(itemID, n, bound)
  local info = { (C_Item and C_Item.GetItemInfo or GetItemInfo)(itemID) }
  local sell = info[11]
  local vendor = (sell and sell > 0) and sell * n or nil
  local keep = ns.Keep()
  local ah = not bound and ns.Price(itemID)
  local auction = ah and ah * n * keep or nil
  local de = ns.DisenchantValue and ns.DisenchantValue(itemID)
  local disenchant = de and de * keep or nil
  return vendor, auction, disenchant
end

local function Totals()
  local t = { vendor = 0, auction = 0, disenchant = 0, best = 0, noAuction = 0, canDE = 0,
    bestBy = { vendor = 0, auction = 0, disenchant = 0 }, nothing = 0, items = 0, list = {} }
  for key, s in pairs(selected) do
    local info
    if s.offline then
      -- a saved item: no live slot, so its look and soulbound guess come from the item itself
      local i = { GetInfo(s.str) }
      info = { itemID = s.itemID, stackCount = s.n, hyperlink = i[2], quality = i[3],
        iconFileName = i[10] or (GetInfoInstant and select(5, GetInfoInstant(s.str))),
        isBound = s.bound == nil and (i[14] == 1 or i[14] == 4) or s.bound }
    else
      info = ItemAt(s.bag, s.slot)
    end
    if not info or info.itemID ~= s.itemID then
      selected[key] = nil -- moved, sold or used
      count = count - 1
    else
      t.items = t.items + 1
      local n = info.stackCount or 1
      local v, a, d = Values(s.itemID, n, info.isBound)
      t.vendor = t.vendor + (v or 0)
      if a then t.auction = t.auction + a else t.noAuction = t.noAuction + 1 end
      if d then t.disenchant = t.disenchant + d; t.canDE = t.canDE + 1 end
      local best, how = 0, nil
      for _, pair in ipairs({ { v, "vendor" }, { a, "auction" }, { d, "disenchant" } }) do
        if pair[1] and pair[1] > best then best, how = pair[1], pair[2] end
      end
      t.best = t.best + best
      if how then t.bestBy[how] = t.bestBy[how] + 1 else t.nothing = t.nothing + 1 end
      t.list[#t.list + 1] = { key = key, bag = s.bag, slot = s.slot, str = s.str, itemID = s.itemID, n = n,
        icon = info.iconFileName, quality = info.quality, link = info.hyperlink, bound = info.isBound,
        vendor = v, auction = a, disenchant = d, best = best, how = how }
    end
  end
  table.sort(t.list, function(a, b)
    if a.best ~= b.best then return a.best > b.best end
    return a.key < b.key
  end)
  return t
end

----------------------------------------------------------------------------------------------
-- The window: a list with an item column and Vendor / Auction / Disenchant columns, each row's
-- best value in green, and a Total row in the same columns.

local LIST_ROWS = 12
local ROW_H = 20
local COLS = { "vendor", "auction", "disenchant" }
local HEAD = { vendor = "Vendor", auction = "Auction", disenchant = "Disenchant" }
local COL_W, COL_GAP = 104, 8
local BEST = "|cff33ff33"
local DASH = "|cff666666-|r"

-- Right edge of column c (1 = Vendor) from the right edge of a list row.
local function ColX(c) return -6 - (#COLS - c) * (COL_W + COL_GAP) end

local function Cell(parent, font)
  local fs = parent:CreateFontString(nil, "ARTWORK", font or "GameFontHighlight")
  fs:SetWidth(COL_W)
  fs:SetJustifyH("RIGHT")
  fs:SetWordWrap(false)
  return fs
end

local function Amount(v, best)
  if not v then return DASH end
  local text = ns.Money(v)
  return best and (BEST .. text:gsub("|r", "|r" .. BEST) .. "|r") or text
end

local function RowEnter(row)
  local item = row.item
  if not item then return end
  GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
  if item.bag and GameTooltip.SetBagItem then
    GameTooltip:SetBagItem(item.bag, item.slot)
  elseif item.link or item.str then
    GameTooltip:SetHyperlink(item.link or item.str)
  end
  GameTooltip:Show()
end

local function RenderRow(row, item)
  if not row.tteCells then
    row.tteCells = {}
    for c, key in ipairs(COLS) do
      local fs = Cell(row)
      fs:SetPoint("RIGHT", row, "RIGHT", ColX(c), 0)
      row.tteCells[key] = fs
    end
    row.text:ClearAllPoints()
    row.text:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
    row.text:SetPoint("RIGHT", row.tteCells.vendor, "LEFT", -8, 0)
    row:SetScript("OnEnter", RowEnter)
    row:SetScript("OnLeave", GameTooltip_Hide)
  end
  local name = ns.ItemName(item.itemID) or ("item " .. item.itemID)
  local color = item.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[item.quality]
  if color and color.hex then name = color.hex .. name .. "|r" end
  local qty = item.n > 1 and (" |cff999999x" .. item.n .. "|r") or ""
  if item.stacks and item.stacks > 1 then qty = qty .. " |cff666666(" .. item.stacks .. " stacks)|r" end
  UI.RenderRow(row, name .. qty, item.icon)
  for _, key in ipairs(COLS) do
    local text = Amount(item[key], item.how == key)
    if key == "auction" and not item.auction and item.bound then text = "|cff666666bound|r" end
    row.tteCells[key]:SetText(text)
  end
end

local function Build()
  ns.db = ns.db or ns.GeneralDB()
  local f = UI.Window({ name = "TooltipExtrasSelection", title = "Selected items", width = 620, height = 530 })
  local body = f.body
  f.summary = UI.Text(body, "", "GameFontHighlight")
  f.summary:SetPoint("TOPLEFT", 0, 0)

  -- column headings, lined up with the row cells (rows end 10px inside the list)
  local head = CreateFrame("Frame", nil, body)
  head:SetHeight(ROW_H)
  head:SetPoint("TOPLEFT", 0, -22)
  head:SetPoint("RIGHT", body, "RIGHT", -10, 0)
  local itemHead = UI.Text(head, "Item", "GameFontNormal")
  itemHead:SetPoint("LEFT", 4, 0)
  for c, key in ipairs(COLS) do
    local fs = Cell(head, "GameFontNormal")
    fs:SetPoint("RIGHT", head, "RIGHT", ColX(c), 0)
    fs:SetText(HEAD[key])
  end

  f.list = UI.List(body, 580, ROW_H, LIST_ROWS, RenderRow, function(_, item, mouse)
    if mouse == "RightButton" then
      GameTooltip:Hide()
      local changed = false
      for _, key in ipairs(item.keys or { item.key }) do
        if Set(key, false) then changed = true end
      end
      if changed then Changed() end
    end
  end)
  f.list:SetPoint("TOPLEFT", 0, -22 - ROW_H)
  f.list:SetPoint("RIGHT", body, "RIGHT", 0, 0)

  -- Total row in the same columns
  local total = CreateFrame("Frame", nil, body)
  total:SetHeight(ROW_H)
  total:SetPoint("TOPLEFT", f.list, "BOTTOMLEFT", 0, -4)
  total:SetPoint("RIGHT", body, "RIGHT", -10, 0)
  local totalLabel = UI.Text(total, "Total", "GameFontNormal")
  totalLabel:SetPoint("LEFT", 4, 0)
  f.totals = {}
  for c, key in ipairs(COLS) do
    local fs = Cell(total)
    fs:SetPoint("RIGHT", total, "RIGHT", ColX(c), 0)
    f.totals[key] = fs
  end
  f.notes = UI.Text(body, "", "GameFontDisableSmall")
  f.notes:SetPoint("TOPLEFT", total, "BOTTOMLEFT", 4, -2)
  f.notes:SetPoint("RIGHT", body, "RIGHT", -10, 0)
  f.notes:SetWordWrap(true)

  f.best = UI.Text(body, "", "GameFontNormal")
  f.best:SetPoint("TOPLEFT", f.notes, "BOTTOMLEFT", 0, -10)
  f.bestValue = UI.Text(body, "", "GameFontNormal")
  f.bestValue:SetPoint("TOP", f.best, "TOP", 0, 0)
  f.bestValue:SetPoint("RIGHT", total, "RIGHT", ColX(#COLS), 0)
  f.bestValue:SetJustifyH("RIGHT")
  f.how = UI.Text(body, "", "GameFontDisableSmall")
  f.how:SetPoint("TOPLEFT", f.best, "BOTTOMLEFT", 0, -4)

  f.hint = UI.Text(body, "", "GameFontHighlightSmall")
  f:HookScript("OnShow", function()
    f.hint:SetText("|cffffd100" .. ClickText() .. "|r bag or bank items to add or remove them (hold and "
      .. "drag over more), |cffffd100right-click|r a row to remove it.")
  end)
  f.hint:SetPoint("BOTTOMLEFT", 0, 30)
  local combine = UI.Check(body, "Combine stacks of the same item",
    function() return ns.ModuleDB(MODULE).combine ~= false end,
    function(v)
      ns.ModuleDB(MODULE).combine = v
      Update()
    end)
  combine:SetPoint("BOTTOMLEFT", 0, -1)
  combine:Refresh()
  local clear = UI.Button(body, "Clear", 90, 22, function() f:Hide() end) -- OnHide clears
  clear:SetPoint("BOTTOMRIGHT", 0, 0)
  f:HookScript("OnHide", Clear)
  -- Prices and stacks change while it's open (selling, stacking, a fresh scan).
  f:RegisterEvent("BAG_UPDATE_DELAYED")
  -- bank slots change and become unreadable without a BAG_UPDATE_DELAYED
  for _, e in ipairs({ "PLAYERBANKSLOTS_CHANGED", "BANKFRAME_CLOSED" }) do pcall(f.RegisterEvent, f, e) end
  f:SetScript("OnEvent", function(_, event)
    if count <= 0 then return end
    if event == "BANKFRAME_CLOSED" then C_Timer.After(0, function() Update() end) else Update() end
  end)
  return f
end

-- One row per item (soulbound and not kept apart): stacks added up, each column summed, the
-- best way picked again from the sums. Same order as the list, best value first.
local function Combined(list)
  local rows, byItem = {}, {}
  for _, it in ipairs(list) do
    local id = it.itemID .. (it.bound and "b" or "")
    local row = byItem[id]
    if not row then
      row = { key = it.key, keys = {}, bag = it.bag, slot = it.slot, str = it.str, itemID = it.itemID,
        n = 0, stacks = 0, icon = it.icon, quality = it.quality, link = it.link, bound = it.bound }
      byItem[id] = row
      rows[#rows + 1] = row
    end
    row.keys[#row.keys + 1] = it.key
    row.n = row.n + it.n
    row.stacks = row.stacks + 1
    for _, col in ipairs(COLS) do
      if it[col] then row[col] = (row[col] or 0) + it[col] end
    end
  end
  for _, row in ipairs(rows) do
    row.best, row.how = 0, nil
    for _, col in ipairs({ "vendor", "auction", "disenchant" }) do
      if row[col] and row[col] > row.best then row.best, row.how = row[col], col end
    end
  end
  table.sort(rows, function(a, b)
    if a.best ~= b.best then return a.best > b.best end
    return a.key < b.key
  end)
  return rows
end

local function Plural(n, word) return n .. " " .. word .. (n == 1 and "" or "s") end

-- Nothing marked: close the window, which clears the marks. changed: marks need a repaint even
-- if it was closed already.
local function Close(changed)
  count = 0
  if window and window:IsShown() then window:Hide() elseif changed then Repaint() end
end

-- changed: the selection changed, so the marks are repainted even when nothing is left
function Update(changed)
  if count <= 0 then return Close(changed) end
  window = window or Build()
  local t = Totals()
  if count <= 0 then return Close(changed) end
  Repaint()
  window.summary:SetText(Plural(t.items, "item") .. " selected, best value first. "
    .. BEST .. "Green|r is each item's best way to sell.")
  window.list:SetData(ns.ModuleDB(MODULE).combine ~= false and Combined(t.list) or t.list)
  window.totals.vendor:SetText(Amount(t.vendor))
  window.totals.auction:SetText(Amount(t.auction))
  window.totals.disenchant:SetText(t.canDE > 0 and Amount(t.disenchant) or DASH)
  local notes = {}
  if ns.Keep() < 1 then notes[#notes + 1] = "Auction and disenchant are after the 5% auction house cut." end
  if t.noAuction > 0 then notes[#notes + 1] = t.noAuction .. " with no auction price or soulbound." end
  if t.canDE < t.items then notes[#notes + 1] = t.canDE .. " of " .. t.items .. " can be disenchanted." end
  window.notes:SetText(table.concat(notes, " "))
  window.best:SetText("Each sold its best way")
  window.bestValue:SetText(Amount(t.best))
  local parts = {}
  for _, how in ipairs({ "auction", "vendor", "disenchant" }) do
    local n = t.bestBy[how]
    if n > 0 then parts[#parts + 1] = n .. " " .. (how == "auction" and "auctioned" or how == "vendor" and "vendored" or "disenchanted") end
  end
  if t.nothing > 0 then parts[#parts + 1] = t.nothing .. " with no value" end
  window.how:SetText(table.concat(parts, ", "))
  if not window:IsShown() then window:Show() end
end

----------------------------------------------------------------------------------------------
-- Finding the bag buttons

-- EllesmereUI Bags: called for every slot it paints, with { bag, slot, info }.
local function Paint(btn, data)
  if type(data) ~= "table" or not data.bag or not data.slot then return end
  local where = buttons[btn]
  if type(where) == "table" then
    where.bag, where.slot = data.bag, data.slot
  else
    Track(btn, { bag = data.bag, slot = data.slot })
  end
  Mark(btn, count > 0 and selected[KeyOf(data.bag, data.slot)] ~= nil)
end

local hooker = CreateFrame("Frame")
hooker:RegisterEvent("PLAYER_LOGIN")
hooker:SetScript("OnEvent", function()
  ns.ApplyKeyBind("TOOLTIPEXTRAS_TOTALS", Bind())
  if EUI_Bags and EUI_Bags.RegisterItemOverlayIcon then
    pcall(EUI_Bags.RegisterItemOverlayIcon, "TooltipExtras_Select", Paint)
  end
  -- Baganator: every item button it makes passes through its skin listeners once. Live slots
  -- (bags, bank at the banker) have GetBagID; saved ones (bank away from it, alts) have BGR.
  -- Buttons are pooled and reused for other slots, so marks are redone on each SetItemDetails.
  if Baganator and Baganator.API and Baganator.API.Skins and Baganator.API.Skins.RegisterListener then
    local saved = {}
    for _, name in ipairs({ "BaganatorRetailCachedItemButtonMixin", "BaganatorClassicCachedItemButtonMixin" }) do
      local m = _G[name]
      if type(m) == "table" and m.SetItemDetails then saved[m.SetItemDetails] = true end
    end
    local function IsBaganatorSaved(btn)
      if saved[btn.SetItemDetails] then return true end
      -- no known mixin: a button that can't name a live bag is a saved one
      if not btn.GetBagID then return true end
      local ok, bag = pcall(btn.GetBagID, btn)
      return not (ok and type(bag) == "number")
    end
    local function OnFrame(d)
      local btn = type(d) == "table" and d.regionType == "ItemButton" and d.region
      if not btn or not btn.SetItemDetails or buttons[btn] ~= nil then return end
      for _, tag in ipairs(d.tags or {}) do
        if tag == "containerBag" then return end -- the bag slots themselves
      end
      -- Saved buttons can have GetBagID too (from the ItemButton base), so go by Baganator's own
      -- button type: Mixin copies its functions, so a saved button's SetItemDetails is the mixin's.
      if IsBaganatorSaved(btn) then
        TrackOffline(btn, ReadBaganator, "SetItemDetails")
      elseif btn.GetBagID then
        Track(btn)
        hooksecurefunc(btn, "SetItemDetails", Remark)
      end
    end
    pcall(Baganator.API.Skins.RegisterListener, OnFrame)
    local ok, all = pcall(Baganator.API.Skins.GetAllFrames)
    if ok and type(all) == "table" then
      for _, d in ipairs(all) do pcall(OnFrame, d) end
    end
  end
  -- Blizzard's bags: their slot buttons exist from the start, so they're known before any
  -- hover (a drag can't wait for tooltips, which don't show while a button is held).
  for i = 1, (NUM_CONTAINER_FRAMES or 13) do
    for j = 1, (MAX_CONTAINER_ITEMS or 36) do
      local b = _G["ContainerFrame" .. i .. "Item" .. j]
      if b and b.GetBagID and b.HookScript and buttons[b] == nil then Track(b) end
    end
  end
  -- Other bag addons: a container slot button is picked up when its tooltip shows.
  if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip)
      if tooltip ~= GameTooltip then return end
      local owner = tooltip:GetOwner()
      if IsOfflineSlot(owner) and buttons[owner] ~= "offline" then
        TrackOffline(owner, ReadEllesmere, "Show")
        -- and the rest of that view's slots, so a drag can start on them right away
        local parent = owner:GetParent()
        if parent then
          for _, f in ipairs({ parent:GetChildren() }) do
            if IsOfflineSlot(f) then TrackOffline(f, ReadEllesmere, "Show") end
          end
        end
        return
      end
      if owner and buttons[owner] == nil and owner.GetBagID and owner.HookScript then
        local ok, bag = pcall(owner.GetBagID, owner)
        if ok and type(bag) == "number" then Track(owner) end
      end
    end)
  end
end)
