-- Undermine crate buyer: at a vendor that sells Damaged Undermine Supply Crates (Pix Xizzix,
-- Stranglethorn Vale), a panel docked beside the vendor window shows how many you can buy with
-- your Tarnished Undermine Reals and bag space. Set a number (or Max) and press Buy: it buys
-- them one purchase at a time, waiting for each crate to land before the next, and accepts the
-- game's purchase confirmations while it runs.
-- The vendor's own price is read live, so the cost (5 Reals on Wowhead Forever, 2026-12) and
-- which of the crate's item IDs it sells (226405, 236414, 272151) don't matter.
-- Buying isn't protected: BuyMerchantItem runs from addon code, as CrateCost's receipts do.
local ADDON, ns = ...
local UI = ns.UI

local CRATE = "Damaged Undermine Supply Crate"
local STEP_TIMEOUT = 3 -- seconds to wait for a purchase to land before stopping

local MODULE = {
  key = "cratebuyer",
  category = "other",
  label = "Undermine crate buyer",
  tip = "At Pix Xizzix: a panel beside the vendor window to buy many Damaged Undermine Supply "
    .. "Crates at once, up to what your Reals and bag space allow.",
  options = { { key = "show", label = "Show the crate panel at the vendor", default = true } },
}
ns.AddModule(MODULE)

local function On()
  local db = ns.ModuleDB(MODULE)
  return db.enabled and db.show ~= false
end

local function Num(n) return BreakUpLargeNumbers and BreakUpLargeNumbers(n) or tostring(n) end
local function Crates(n) return Num(n) .. (n == 1 and " crate" or " crates") end

------------------------------------------------------------------------------------------------
-- Vendor reads

local function SlotName(i)
  if GetMerchantItemInfo then
    local ok, name = pcall(GetMerchantItemInfo, i)
    if ok and type(name) == "string" then return name end
  end
  if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
    local ok, info = pcall(C_MerchantFrame.GetItemInfo, i)
    if ok and type(info) == "table" then return info.name end
  end
end

local function SlotPrice(i)
  if GetMerchantItemInfo then
    local ok, _, _, price = pcall(GetMerchantItemInfo, i)
    if ok then return price or 0 end
  end
  if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
    local ok, info = pcall(C_MerchantFrame.GetItemInfo, i)
    if ok and type(info) == "table" then return info.price or 0 end
  end
  return 0
end

-- the vendor slot selling the crate, or nil
local function FindCrate()
  local n = (GetMerchantNumItems and GetMerchantNumItems()) or 0
  for i = 1, n do
    if SlotName(i) == CRATE then return i end
  end
end

-- how much of a cost currency or item you hold
local function Held(link)
  local cur = type(link) == "string" and tonumber(link:match("currency:(%d+)"))
  if cur then
    local ok, info = pcall(C_CurrencyInfo.GetCurrencyInfo, cur)
    return (ok and info and info.quantity) or 0
  end
  local item = type(link) == "string" and tonumber(link:match("item:(%d+)"))
  if item then
    local get = C_Item and C_Item.GetItemCount or GetItemCount
    return get and get(item) or 0
  end
  return 0
end

-- { { name, each, have }, ... } for slot i's costs, and gold each (copper)
local function Costs(i)
  local list = {}
  local k = (GetMerchantItemCostInfo and GetMerchantItemCostInfo(i)) or 0
  for j = 1, k do
    local _, value, link, name = GetMerchantItemCostItem(i, j)
    if value and value > 0 then
      list[#list + 1] = { name = name or "currency", each = value, have = Held(link) }
    end
  end
  return list, SlotPrice(i)
end

local function CrateID(i)
  return GetMerchantItemID and GetMerchantItemID(i)
end

local function InBags(id)
  local get = C_Item and C_Item.GetItemCount or GetItemCount
  return (id and get and get(id)) or 0
end

-- crates that fit in your bags: free slots times the stack size
local function BagRoom(id)
  local free = 0
  local C = C_Container
  for b = 0, (NUM_BAG_SLOTS or 4) do
    local n = C and C.GetContainerNumFreeSlots and C.GetContainerNumFreeSlots(b)
      or (GetContainerNumFreeSlots and GetContainerNumFreeSlots(b)) or 0
    free = free + (n or 0)
  end
  local stack = 1
  if id then
    local info = { (C_Item and C_Item.GetItemInfo or GetItemInfo)(id) }
    stack = info[8] or 1
  end
  local have = InBags(id)
  local partial = (stack > 1 and have % stack > 0) and (stack - have % stack) or 0
  return free * stack + partial
end

-- what you can buy: by cost, by bag space, and the smaller of the two
local function Afford(i)
  local costs, gold = Costs(i)
  local byCost = math.huge
  for _, c in ipairs(costs) do byCost = math.min(byCost, math.floor(c.have / c.each)) end
  if gold and gold > 0 then byCost = math.min(byCost, math.floor(GetMoney() / gold)) end
  if byCost == math.huge then byCost = 0 end
  local room = BagRoom(CrateID(i))
  return math.min(byCost, room), byCost, room, costs, gold
end

------------------------------------------------------------------------------------------------
-- The run: one purchase at a time, the next once the crate count goes up

local run -- { slot, id, target, bought, start, waitFrom, waited }
local panel
local Refresh

-- the fallback for Check when no bag event comes; shown (so running) only during a run
local tick = CreateFrame("Frame")
tick:Hide()

local function Stop(msg)
  if run and msg then ns.Print(msg) end
  run = nil
  tick:Hide()
  if panel then Refresh() end
end

local function Step()
  if not run then return end
  if not (MerchantFrame and MerchantFrame:IsShown()) then return Stop("crate buying stopped: vendor closed.") end
  if run.bought >= run.target then
    return Stop("bought " .. run.bought .. " " .. CRATE .. (run.bought == 1 and "." or "s."))
  end
  local i = FindCrate()
  if not i then return Stop("crate buying stopped: the vendor no longer lists the crate.") end
  local can = Afford(i)
  if can <= 0 then
    return Stop("crate buying stopped after " .. run.bought .. ": out of currency or bag space.")
  end
  local maxStack = math.max(1, GetMerchantItemMaxStack and GetMerchantItemMaxStack(i) or 1)
  local n = math.min(run.target - run.bought, maxStack, can)
  run.slot, run.waitFor, run.waitFrom, run.sent = i, n, InBags(run.id), GetTime()
  BuyMerchantItem(i, n)
  Refresh()
end

-- called on bag and currency changes, and on a timer as a fallback
local function Check()
  if not (run and run.sent) then return end
  local got = InBags(run.id) - run.waitFrom
  if got > 0 then
    run.bought = run.bought + got
    run.sent = nil
    C_Timer.After(0.15, Step)
  elseif GetTime() - run.sent > STEP_TIMEOUT then
    Stop("crate buying stopped after " .. run.bought .. ": the vendor didn't sell another (bags full, or a limit).")
  end
end

local function Start(target)
  local i = FindCrate()
  if not i or target <= 0 then return end
  run = { id = CrateID(i), target = target, bought = 0 }
  tick:Show()
  Step()
end

local elapsed = 0
tick:SetScript("OnUpdate", function(_, dt)
  elapsed = elapsed + dt
  if elapsed > 0.25 then elapsed = 0 Check() end
end)

-- The game's "are you sure" popups for currency and costly purchases: accepted while running.
local CONFIRM = {
  CONFIRM_PURCHASE_TOKEN_ITEM = true,
  CONFIRM_PURCHASE_NONREFUNDABLE_ITEM = true,
  CONFIRM_HIGH_COST_ITEM = true,
  CONFIRM_PURCHASE_ITEM_DELAYED = true,
}
if hooksecurefunc and StaticPopup_Show then
  hooksecurefunc("StaticPopup_Show", function(which)
    if not (run and CONFIRM[which]) then return end
    C_Timer.After(0, function()
      local d = StaticPopup_FindVisible and StaticPopup_FindVisible(which)
      if d and StaticPopup_OnClick then StaticPopup_OnClick(d, 1) end
    end)
  end)
end

------------------------------------------------------------------------------------------------
-- The panel, docked to the right of the vendor window

local want -- the number in the box; nil = as many as you can

-- what changes the numbers; registered only while the panel is open
local ev = CreateFrame("Frame")
local CHANGES = { "MERCHANT_UPDATE", "BAG_UPDATE_DELAYED", "CURRENCY_DISPLAY_UPDATE", "PLAYER_MONEY" }

local function Build()
  panel = UI.Window({ name = "TooltipExtrasCrateBuyer", title = "Supply crates", width = 270, height = 236 })
  local b = panel.body

  panel.icon = b:CreateTexture(nil, "ARTWORK")
  panel.icon:SetSize(28, 28)
  panel.icon:SetPoint("TOPLEFT", 0, 0)
  panel.name = UI.Text(b, CRATE, "GameFontNormal")
  panel.name:SetPoint("LEFT", panel.icon, "RIGHT", 8, 0)
  panel.name:SetPoint("RIGHT", 0, 0)

  panel.lines = {}
  for k = 1, 4 do
    local t = UI.Text(b, "", "GameFontHighlightSmall")
    t:SetPoint("TOPLEFT", 0, -36 - (k - 1) * 16)
    t:SetPoint("RIGHT", 0, 0)
    panel.lines[k] = t
  end

  local lbl = UI.Text(b, "Buy", "GameFontNormal")
  lbl:SetPoint("TOPLEFT", 0, -112)
  panel.box = UI.Edit(b, 44, true, function()
    local can = panel.can or 0 -- as of the last Refresh
    return math.min(want or can, can)
  end, function(v) want = math.max(0, v) end)
  panel.box:SetPoint("LEFT", lbl, "RIGHT", 12, 0)
  panel.of = UI.Text(b, "", "GameFontHighlightSmall")
  panel.of:SetPoint("LEFT", panel.box, "RIGHT", 6, 0)
  panel.max = UI.Button(b, "Max", 50, 20, function()
    want = nil
    panel.box:ClearFocus()
    Refresh()
  end)
  panel.max:SetPoint("LEFT", panel.of, "RIGHT", 8, 0)

  panel.go = UI.Button(b, "Buy crates", 120, 24, function()
    if run then return Stop("crate buying stopped.") end
    panel.box:ClearFocus()
    local i = FindCrate()
    if not i then return end
    local can = Afford(i)
    Start(math.min(want or can, can))
  end)
  panel.go:SetPoint("BOTTOMLEFT", 0, 0)
  panel.status = UI.Text(b, "", "GameFontHighlightSmall")
  panel.status:SetPoint("LEFT", panel.go, "RIGHT", 10, 0)
  panel.status:SetPoint("RIGHT", 0, 0)

  panel:HookScript("OnHide", function()
    for _, e in ipairs(CHANGES) do pcall(ev.UnregisterEvent, ev, e) end
    if run then Stop("crate buying stopped.") end
  end)
end

local GREY, GOLD, RED = "|cff9d9d9d", "|cffffd100", "|cffff6060"

function Refresh()
  if not panel or not panel:IsShown() then return end
  local i = FindCrate()
  if not i then panel:Hide() return end
  local can, byCost, room, costs, gold = Afford(i)
  panel.can = can
  local id = CrateID(i)
  local tex = GetMerchantItemInfo and select(2, GetMerchantItemInfo(i))
  panel.icon:SetTexture(tex or (id and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or 134400)

  local cost = {}
  for _, c in ipairs(costs) do cost[#cost + 1] = c.each .. " " .. c.name end
  if gold and gold > 0 then cost[#cost + 1] = ns.Money(gold) end
  panel.lines[1]:SetText(GREY .. "Each:|r " .. (#cost > 0 and table.concat(cost, ", ") or "free"))
  local have = {}
  for _, c in ipairs(costs) do have[#have + 1] = Num(c.have) .. " " .. c.name end
  panel.lines[2]:SetText(GREY .. "You have:|r " .. (#have > 0 and table.concat(have, ", ") or "-")
    .. GREY .. " (" .. Crates(byCost) .. ")|r")
  panel.lines[3]:SetText(GREY .. "Bag space:|r " .. (room < byCost and RED or "") .. Crates(room) .. "|r")
  panel.lines[4]:SetText(GREY .. "In bags:|r " .. Num(InBags(id)))

  panel.box:Refresh()
  panel.of:SetText(GREY .. "of " .. Num(can) .. "|r")
  panel.box:SetActive(not run)
  panel.max:SetEnabled(not run)
  panel.go:SetText(run and "Stop" or "Buy crates")
  panel.go:SetEnabled(run ~= nil or can > 0)
  if run then
    panel.status:SetText(GOLD .. "Bought " .. run.bought .. " of " .. run.target .. "|r")
  else
    panel.status:SetText(can > 0 and "" or (RED .. "Nothing to buy with|r"))
  end
end

local function ShowPanel()
  if not On() or not FindCrate() then
    if panel then panel:Hide() end
    return
  end
  if not panel then Build() end
  panel:ClearAllPoints()
  if MerchantFrame and MerchantFrame:IsShown() then
    panel:SetPoint("TOPLEFT", MerchantFrame, "TOPRIGHT", 8, 0)
  else
    panel:SetPoint("CENTER")
  end
  for _, e in ipairs(CHANGES) do pcall(ev.RegisterEvent, ev, e) end
  panel:Show()
  Refresh()
end

for _, e in ipairs({ "MERCHANT_SHOW", "MERCHANT_CLOSED" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, e)
  if e == "MERCHANT_SHOW" then
    want = nil
    C_Timer.After(0.2, ShowPanel)
  elseif e == "MERCHANT_CLOSED" then
    if run then Stop("crate buying stopped: vendor closed.") end
    if panel then panel:Hide() end
  else
    if run then Check() end
    if panel and panel:IsShown() then Refresh() end
  end
end)
