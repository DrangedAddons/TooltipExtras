-- Drag into trade: with the trade window open, Alt+click a bag item (or the click or key set in
-- the options) to put it in the next free trade slot. Hold the button and move over more items
-- to put each of them in too.
--
-- It works on bag buttons SelectTotals.lua already knows (ns.BagSlotOf: EllesmereUI Bags,
-- Baganator, or any slot once its tooltip has shown); SelectTotals hands the press here first
-- (ns.TradeDragDown), so while trading the same click trades instead of marking.
-- Each item goes in as a player would: pick it up, click the free trade slot. Soulbound and
-- locked items (already in the trade) are skipped, and so is everything once the six slots are
-- full. Bags only: the bank can't trade.
local ADDON, ns = ...

local MODULE = {
  key = "tradedrag",
  category = "other",
  label = "Drag into trade",
  tip = "With the trade window open, Alt+click a bag item to put it in the trade, or Alt+click "
    .. "and drag over several to put them all in (the click can be changed below, to another "
    .. "click or a key). Soulbound items are skipped.",
  options = {
    { key = "drag", label = "Click bag items to put them in the trade window", default = true },
    { key = "click", label = "Click", bind = true, action = "TOOLTIPEXTRAS_TRADE", default = "ALT-LeftButton",
      tip = "Click the button, then click it again holding the modifiers you want (left or right "
        .. "click needs one, or it would also use the item), or press a key with them, to press "
        .. "over an item instead. Escape cancels." },
  },
}
-- Switched off in 0.60.3: after it put one item in, nothing else could go into the trade,
-- by hand either, until a reload. Most likely the addon calling PickupContainerItem and
-- ClickTradeButton taints the trade. Not registered, so no settings, no click, no key.
local DISABLED = true
if not DISABLED then ns.AddModule(MODULE) end

local function Bind() return ns.ModuleDB(MODULE).click or "ALT-LeftButton" end

local function Active()
  if DISABLED then return false end
  local db = ns.ModuleDB(MODULE)
  return db.enabled and db.drag ~= false and TradeFrame and TradeFrame:IsShown()
end

local LAST_BAG = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
local TRADE_SLOTS = MAX_TRADABLE_ITEMS or 6

local function FreeSlot()
  for i = 1, TRADE_SLOTS do
    if not GetTradePlayerItemLink(i) then return i end
  end
end

local Pickup = (C_Container and C_Container.PickupContainerItem) or PickupContainerItem
local warnedFull

-- Puts the item in bag, slot into the next free trade slot; true when it did.
local function Put(bag, slot)
  if not bag or bag < 0 or bag > LAST_BAG then return false end
  local info = C_Container and C_Container.GetContainerItemInfo and C_Container.GetContainerItemInfo(bag, slot)
  if not info or not info.itemID or info.isLocked or info.isBound then return false end
  local free = FreeSlot()
  if not free then
    if not warnedFull then
      warnedFull = true
      ns.Print("the trade window is full.")
    end
    return false
  end
  if GetCursorInfo() then ClearCursor() end
  Pickup(bag, slot)
  ClickTradeButton(free)
  if GetCursorInfo() then ClearCursor() end -- it didn't take: put it back
  return true
end

-- Holding the button down: each new item the mouse moves over goes in. The button under the
-- mouse is found by its bounds (ns.BagButtonUnderMouse), since the held press keeps the mouse
-- focus on the first one.
local dragging -- { button = "LeftButton", done = { ["bag:slot"] = true } }
local drag = CreateFrame("Frame")
drag:Hide()

local function Stop()
  dragging = nil
  drag:Hide()
  drag:UnregisterEvent("CURSOR_CHANGED")
end

-- /tte debug: says once each time the drag's state changes (why it stopped, what it's over)
local lastState
local function State(text, ...)
  if text ~= lastState then
    lastState = text
    ns.Debug("trade drag:", text, ...)
  end
end

local function Step()
  if not dragging then return Stop() end
  if not IsMouseButtonDown(dragging.button) then
    State("stopped, " .. dragging.button .. " let go")
    return Stop()
  end
  if not Active() then
    State("stopped, trade window closed")
    return Stop()
  end
  local btn = ns.BagButtonUnderMouse and ns.BagButtonUnderMouse()
  if not btn then return State("over no known bag slot") end
  local bag, slot = ns.BagSlotOf(btn)
  if not bag then return State("over a slot with no bag and slot", btn:GetName() or tostring(btn)) end
  local key = bag .. ":" .. slot
  if dragging.done[key] then return State("over " .. key .. ", already done") end
  dragging.done[key] = true
  State("over " .. key)
  ns.Debug("trade drag over", key, Put(bag, slot))
end

local failed
drag:SetScript("OnUpdate", function()
  local ok, err = pcall(Step)
  if not ok then
    Stop()
    if not failed then
      failed = true
      ns.Print("drag into trade failed: " .. tostring(err))
    end
  end
end)

drag:SetScript("OnEvent", function()
  -- moving with the button held picked the first item up: put it back
  if dragging and GetCursorInfo() then ClearCursor() end
end)

-- Called by SelectTotals.lua on every press on a bag button; true when this took it.
function ns.TradeDragDown(btn, mouse)
  if not Active() or not ns.BindClickMatches(Bind(), mouse) then return false end
  local bag, slot = ns.BagSlotOf(btn)
  if not bag then return false end
  warnedFull = false
  ns.Debug("trade press", bag, slot, Put(bag, slot))
  dragging = { button = mouse, done = { [bag .. ":" .. slot] = true } }
  lastState = nil
  drag:RegisterEvent("CURSOR_CHANGED")
  drag:Show()
  return true
end

-- Key binding: put the hovered bag item in the trade.
function TooltipExtras_TradeHovered()
  if not Active() then return end
  local btn = ns.MouseOver and ns.MouseOver()
  local bag, slot = btn and ns.BagSlotOf and ns.BagSlotOf(btn)
  if bag then
    warnedFull = false
    Put(bag, slot)
  end
end
BINDING_NAME_TOOLTIPEXTRAS_TRADE = "Trade: put hovered bag item in the trade window"

local loader = CreateFrame("Frame")
if not DISABLED then loader:RegisterEvent("PLAYER_LOGIN") end
loader:SetScript("OnEvent", function() ns.ApplyKeyBind("TOOLTIPEXTRAS_TRADE", Bind()) end)
