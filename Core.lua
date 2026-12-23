-- TooltipExtras: extra lines on item tooltips. Each feature is a module, one per profession:
--   ns.AddModule{ key, label = profession name, tip, options = { {key, label, tip, default}... },
--     OnItem(tooltip, itemID, db), OnUnit(tooltip, npcID, db),
--     category = "professions" | "events" | "quests" | "reputation" | "classes" (settings heading),
--     subcategory, subnote (optional: a small sub-heading inside the category) }
-- OnItem / OnUnit are both optional; each returns true when it added lines.
-- Core keeps the settings, hooks the item tooltip once and hands every item to each ticked module.
local ADDON, ns = ...

ns.modules = {}

function ns.AddModule(m)
  ns.modules[#ns.modules + 1] = m
end

-- Settings: TooltipExtrasDB[moduleKey] = { enabled = bool, <option> = bool }. Account-wide.
-- Every tooltip asks for these, so the defaults are filled once per table, not on each call.
local filled = {} -- module -> the table its defaults were filled in
local function ModuleDB(m)
  TooltipExtrasDB = TooltipExtrasDB or {}
  local db = TooltipExtrasDB[m.key]
  if db and filled[m] == db then return db end
  if type(db) ~= "table" then
    db = {}
    TooltipExtrasDB[m.key] = db
  end
  if db.enabled == nil then db.enabled = m.default ~= false end
  for _, o in ipairs(m.options or {}) do
    if db[o.key] == nil then
      -- tick boxes are true/false; a choice (o.choices) keeps its default value
      -- a bind can come from older settings first (o.migrate(db))
      if o.bind then db[o.key] = (o.migrate and o.migrate(db)) or o.default
      elseif o.choices then db[o.key] = o.default else db[o.key] = o.default and true or false end
    end
  end
  filled[m] = db
  return db
end
ns.ModuleDB = ModuleDB

-- Settings shared by every module: TooltipExtrasDB.general. Account-wide.
function ns.GeneralDB()
  TooltipExtrasDB = TooltipExtrasDB or {}
  local g = TooltipExtrasDB.general
  if type(g) ~= "table" then
    g = {}
    TooltipExtrasDB.general = g
  end
  if g.ahCut == nil then
    -- 0.1.x kept this on the essences module
    local ess = TooltipExtrasDB.essences
    g.ahCut = not (type(ess) == "table" and ess.ahCut == false)
    if type(ess) == "table" then ess.ahCut = nil end
  end
  return g
end

----------------------------------------------------------------------------------------------
-- Shared helpers

-- "12g 50s 3c" with coin icons; negative amounts get a minus sign.
function ns.Money(copper)
  copper = math.floor((copper or 0) + 0.5)
  local sign = copper < 0 and "-" or ""
  copper = math.abs(copper)
  local text
  if GetMoneyString then
    text = GetMoneyString(copper, true)
  elseif C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString then
    text = C_CurrencyInfo.GetCoinTextureString(copper)
  else
    text = copper .. "c"
  end
  return sign .. text
end

----------------------------------------------------------------------------------------------
-- Reputation bonus, for every rep module. In Forever the old Human racial is Diplomat in the
-- Legacy Tree: +2% rep a rank, any race (spell 1225485, the same read Questie does). Outside
-- Forever (no Legacy Tree) Humans keep their 10%. Buffs that add 10%: WHEE! (Darkmoon Faire),
-- Unburdened and Grim Visage (Hallow's End). Auras can be secret in combat or instances, so
-- buffs are only read outside them.
local DIPLOMAT_SPELL, LEGACY_SYSTEM = 1225485, 45
local REP_BUFFS = { [46668] = "WHEE!", [95987] = "Unburdened", [24705] = "Grim Visage" }

local diplomat -- cached ranks; nil = read again
local function DiplomatRanks()
  if diplomat ~= nil then return diplomat end
  local T = C_Traits
  local ranks
  if T and T.GetConfigIDBySystemID then
    local ok, configID = pcall(T.GetConfigIDBySystemID, LEGACY_SYSTEM)
    local info = ok and configID and T.GetConfigInfo(configID)
    if info and info.treeIDs then
      ranks = 0
      for _, treeID in ipairs(info.treeIDs) do
        for _, nodeID in ipairs(T.GetTreeNodes(treeID) or {}) do
          local node = T.GetNodeInfo(configID, nodeID)
          for _, entryID in ipairs(node and node.entryIDs or {}) do
            local entry = T.GetEntryInfo(configID, entryID)
            local def = entry and entry.definitionID and T.GetDefinitionInfo(entry.definitionID)
            if def and def.spellID == DIPLOMAT_SPELL then
              diplomat = node.currentRank or node.ranksPurchased or 0
              return diplomat
            end
          end
        end
      end
    end
  end
  diplomat = ranks or false -- false: no Legacy Tree here
  return diplomat
end

local traits = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "TRAIT_CONFIG_UPDATED", "TRAIT_NODE_CHANGED",
  "TRAIT_TREE_CHANGED" }) do
  pcall(traits.RegisterEvent, traits, e)
end
traits:SetScript("OnEvent", function() diplomat = nil end)

local function HasBuff(spellID)
  if C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
    local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, spellID)
    return ok and aura ~= nil
  end
  return false
end

-- Multiplier on rep rewards (1.06 = +6%), and a short list of where it comes from
function ns.RepMultiplier()
  local mult, parts = 1, {}
  local ok, ranks = pcall(DiplomatRanks)
  if ok and ranks then
    if ranks > 0 then
      mult = mult + ranks * 0.02
      parts[#parts + 1] = "Diplomat " .. ranks
    end
  elseif select(2, UnitRace("player")) == "Human" then
    mult = mult + 0.1
    parts[#parts + 1] = "Human"
  end
  if not (InCombatLockdown() or IsInInstance()) then
    for id, label in pairs(REP_BUFFS) do
      if HasBuff(id) then
        mult = mult + 0.1
        parts[#parts + 1] = label
      end
    end
  end
  return mult, parts
end

-- Standing bar for every rep module: the faction name, then a bar like the game's rep bar for
-- the standing you're in, filled to rep and paler to proj (where your items get you), with
-- "Honored 445 / 12,000 > 1,445" (or "> Revered" when proj passes it) on it. rep and proj are
-- counted from the bottom of Neutral. Returns false at Exalted, after saying so.
local STANDING_STEPS = {
  { "Hated", -42000 }, { "Hostile", -6000 }, { "Unfriendly", -3000 }, { "Neutral", 0 },
  { "Friendly", 3000 }, { "Honored", 9000 }, { "Revered", 21000 }, { "Exalted", 42000 },
}
ns.STANDING_STEPS = STANDING_STEPS
local REACTION = { Hated = 1, Hostile = 2, Unfriendly = 3, Neutral = 4, Friendly = 5, Honored = 6,
  Revered = 7, Exalted = 8 }

-- 12345 -> "12,345"
local function Thousands(n)
  if BreakUpLargeNumbers then return BreakUpLargeNumbers(n) end
  local s = tostring(n)
  while true do
    local k
    s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2")
    if k == 0 then return s end
  end
end
ns.Commas = Thousands

-- how many of an item you have, bags and bank together, and the bank's share
function ns.Owned(id)
  local get = C_Item and C_Item.GetItemCount or GetItemCount
  if not get then return 0, 0 end
  local bags, all = get(id) or 0, get(id, true) or 0
  return all, math.max(0, all - bags)
end

function ns.RepHeader(tooltip, name, rep, proj)
  local cur, nxt = STANDING_STEPS[1], STANDING_STEPS[2]
  for i, s in ipairs(STANDING_STEPS) do
    if rep >= s[2] then cur, nxt = s, STANDING_STEPS[i + 1] end
  end
  if not nxt then
    tooltip:AddLine(name .. ": Exalted", 0.2, 1, 0.6)
    return false
  end
  local floor = cur[2]
  local span = nxt[2] - floor
  proj = math.max(rep, proj or rep)
  local text = cur[1] .. " " .. Thousands(math.floor(rep - floor)) .. " / " .. Thousands(span)
  if proj >= nxt[2] then
    local reach = cur
    for _, s in ipairs(STANDING_STEPS) do if proj >= s[2] then reach = s end end
    text = text .. "  >  " .. reach[1]
  elseif proj > rep then
    text = text .. "  >  " .. Thousands(math.floor(proj - floor))
  end
  local c = FACTION_BAR_COLORS and FACTION_BAR_COLORS[REACTION[cur[1]] or 4]
  tooltip:AddLine(name, 1, 0.82, 0)
  if ns.RepBar then
    ns.RepBar(tooltip, (rep - floor) / span, (proj - floor) / span, text,
      c and c.r or 0, c and c.g or 0.6, c and c.b or 0.1)
  else
    tooltip:AddLine(text, 1, 1, 1)
  end
  return true
end

function ns.ItemName(id)
  local name = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id))
    or (GetItemInfo and GetItemInfo(id))
  return name
end

-- Bind options (o.bind): a combo set with a bind button in the settings, stored as the game
-- writes bindings: modifiers in the order ALT-CTRL-SHIFT-, then a mouse button (LeftButton,
-- RightButton, MiddleButton, Button4, Button5) or a key ("SHIFT-RightButton", "CTRL-R").
-- A mouse combo is a click on the item; a key combo is bound with SetOverrideBinding to the
-- action's Bindings.xml entry (ns.ApplyKeyBind).
local MOUSE = { LeftButton = "click", RightButton = "right-click", MiddleButton = "middle-click",
  Button4 = "mouse 4", Button5 = "mouse 5" }
local MOD_NAMES = { ALT = "Alt", CTRL = "Ctrl", SHIFT = "Shift" }

-- "ALT-SHIFT-R" -> { ALT = true, SHIFT = true }, "R". Handles the minus key ("CTRL--").
function ns.SplitBind(value)
  local mods, rest = {}, value or ""
  while true do
    local m, tail = rest:match("^(%u+)%-(.+)$")
    if m and MOD_NAMES[m] then mods[m], rest = true, tail else break end
  end
  return mods, rest
end

function ns.BindIsMouse(value)
  local _, key = ns.SplitBind(value)
  return MOUSE[key] ~= nil, key
end

-- whether exactly the combo's modifiers are down now
function ns.BindModsDown(value)
  local mods = ns.SplitBind(value)
  return (IsAltKeyDown() and true or false) == (mods.ALT or false)
    and (IsControlKeyDown() and true or false) == (mods.CTRL or false)
    and (IsShiftKeyDown() and true or false) == (mods.SHIFT or false)
end

-- a mouse press `button` matches the combo
function ns.BindClickMatches(value, button)
  local isMouse, key = ns.BindIsMouse(value)
  return isMouse and key == button and ns.BindModsDown(value)
end

-- "Shift+right-click", "Ctrl+R", "Middle-click"
function ns.BindText(value)
  local mods, key = ns.SplitBind(value)
  local parts = {}
  for _, m in ipairs({ "ALT", "CTRL", "SHIFT" }) do
    if mods[m] then parts[#parts + 1] = MOD_NAMES[m] end
  end
  local k = MOUSE[key] or (GetBindingText and GetBindingText(key)) or key
  if #parts == 0 then return MOUSE[key] and (k:gsub("^%l", string.upper)) or k end
  return table.concat(parts, "+") .. "+" .. k
end

-- Old Hold + click options (mod "ALT-CTRL" / "NONE", button) as a bind value.
function ns.BindFromOld(mod, button)
  if not (mod or button) then return nil end
  mod = (mod and mod ~= "NONE") and (mod .. "-") or ""
  return mod .. (button or "LeftButton")
end

-- A key combo bound to binding `action` while it's set; a mouse combo clears it. Out of combat
-- only: in combat it waits for combat to end.
local keyOwners, pending = {}, {}
local regen = CreateFrame("Frame")
regen:SetScript("OnEvent", function(self)
  self:UnregisterEvent("PLAYER_REGEN_ENABLED")
  for action, value in pairs(pending) do
    pending[action] = nil
    ns.ApplyKeyBind(action, value)
  end
end)
function ns.ApplyKeyBind(action, value)
  if InCombatLockdown() then
    pending[action] = value or false
    regen:RegisterEvent("PLAYER_REGEN_ENABLED")
    return
  end
  local owner = keyOwners[action]
  if not owner then
    owner = CreateFrame("Frame")
    keyOwners[action] = owner
  end
  ClearOverrideBindings(owner)
  if value and not ns.BindIsMouse(value) then SetOverrideBinding(owner, false, value, action) end
end

-- Auctionator prices, callerID "TooltipExtras". nil when Auctionator is missing or has no price.
local CALLER = "TooltipExtras"
local function API()
  return Auctionator and Auctionator.API and Auctionator.API.v1
end

function ns.Price(id)
  local api = API()
  if not api or not api.GetAuctionPriceByItemID then return nil end
  local ok, price = pcall(api.GetAuctionPriceByItemID, CALLER, id)
  return ok and price or nil
end

-- What it costs to buy one: the cheaper of the auction price and the vendor price Auctionator
-- saw at a merchant (thread, dye, flux). nil when neither is known.
function ns.BuyPrice(id)
  local ah = ns.Price(id)
  local api = API()
  local vendor
  if api and api.GetVendorPriceByItemID then
    local ok, p = pcall(api.GetVendorPriceByItemID, CALLER, id)
    if ok and type(p) == "number" and p > 0 then vendor = p end
  end
  if ah and vendor then return math.min(ah, vendor) end
  return ah or vendor
end

-- " (3d old)" for the first of the given items whose price wasn't seen today, else "".
-- Auctionator gives up counting past 21 days.
function ns.Age(...)
  local api = API()
  if not api or not api.GetAuctionAgeByItemID then return "" end
  for i = 1, select("#", ...) do
    local ok, days = pcall(api.GetAuctionAgeByItemID, CALLER, (select(i, ...)))
    if ok then
      if days == nil then return " |cff808080(old)|r" end
      if days >= 1 then return string.format(" |cff808080(%dd old)|r", days) end
    end
  end
  return ""
end

-- Share of a sale you keep: 0.95 with the AH cut option on, else 1.
function ns.Keep()
  return ns.GeneralDB().ahCut and 0.95 or 1
end

-- "Blacksmithing: " in light blue, to put in front of a conversion line's label.
function ns.ProfessionTag(name)
  return "|cff66ccff" .. name .. ":|r "
end

-- One "Label   +1g 2s 3c" line, green for profit, red for loss. Label in tooltip gold.
function ns.ProfitLine(tooltip, label, profit)
  if not profit then
    tooltip:AddDoubleLine(label, "no price", 1, 0.82, 0, 0.5, 0.5, 0.5)
    return
  end
  local r, g, b = 0.2, 1, 0.6
  if profit < 0 then r, g, b = 1, 0.33, 0.33 end
  tooltip:AddDoubleLine(label, (profit >= 0 and "+" or "") .. ns.Money(profit), 1, 0.82, 0, r, g, b)
end

----------------------------------------------------------------------------------------------
-- The tooltip hook: once per item tooltip, after Auctionator's own lines.

local function ItemIDOf(tooltip, data)
  if data and data.id then return data.id end
  if tooltip.GetItem then
    local _, link = tooltip:GetItem()
    local id = link and tonumber(link:match("item:(%d+)"))
    if id then return id end
  end
end

-- The modules with handler `which`, in load order. Handlers are all set while the files load.
local handlers = {}
local function Handlers(which)
  local list = handlers[which]
  if not list then
    list = {}
    for _, m in ipairs(ns.modules) do if m[which] then list[#list + 1] = m end end
    handlers[which] = list
  end
  return list
end

-- Hands id to every ticked module that has handler `which` ("OnItem" / "OnUnit").
local function RunModules(tooltip, which, id)
  local added = false
  for _, m in ipairs(Handlers(which)) do
    local db = ModuleDB(m)
    if db.enabled then
      local ok, err = pcall(m[which], tooltip, id, db)
      if ok and err then added = true end
      if not ok and not m.failed then
        m.failed = true
        print("|cff33ff99TooltipExtras|r: " .. m.label .. " failed: " .. tostring(err))
      end
    end
  end
  if added then tooltip:Show() end -- resize to fit the new lines
end

local function OnItem(tooltip, data)
  if not tooltip or (tooltip.IsForbidden and tooltip:IsForbidden()) then return end
  if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip and tooltip ~= ShoppingTooltip1
    and tooltip ~= ShoppingTooltip2 then
    return
  end
  local id = ItemIDOf(tooltip, data)
  if id then RunModules(tooltip, "OnItem", id) end
end

-- NPC ID from a creature GUID ("Creature-0-xxx-xxx-xxx-14829-xxx"); nil for players and pets.
local function NpcIDOf(tooltip, data)
  local guid = data and data.guid
  if not guid and tooltip.GetUnit then
    local _, unit = tooltip:GetUnit()
    guid = unit and UnitGUID(unit)
  end
  if type(guid) ~= "string" then return nil end
  local kind, _, _, _, _, npc = strsplit("-", guid)
  if kind ~= "Creature" then return nil end
  return tonumber(npc)
end

local function OnUnit(tooltip, data)
  if tooltip ~= GameTooltip or (tooltip.IsForbidden and tooltip:IsForbidden()) then return end
  local ok, id = pcall(NpcIDOf, tooltip, data)
  if ok and id then RunModules(tooltip, "OnUnit", id) end
end

-- The minimap button's saved table (LibDBIcon keeps its place and whether it's hidden there).
-- Account-wide: it's a display preference.
function ns.MinimapDB()
  TooltipExtrasDB = TooltipExtrasDB or {}
  local m = TooltipExtrasDB.minimap
  if type(m) ~= "table" then
    m = { hide = false }
    TooltipExtrasDB.minimap = m
  end
  return m
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function()
  for _, m in ipairs(ns.modules) do ModuleDB(m) end
  ns.GeneralDB()
  -- a minimap button that opens the settings; minimap collectors (Launchpad) list the addon by it
  if ns.UI and ns.UI.Launcher then
    ns.UI.Launcher({
      icon = "Interface\\AddOns\\TooltipExtras\\icon",
      db = ns.MinimapDB(),
      onLeft = function() if ns.OpenOptions then ns.OpenOptions() end end,
    })
  end
  if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnItem)
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, OnUnit)
  else
    for _, tip in ipairs({ GameTooltip, ItemRefTooltip }) do
      tip:HookScript("OnTooltipSetItem", function(self) OnItem(self) end)
    end
    GameTooltip:HookScript("OnTooltipSetUnit", function(self) OnUnit(self) end)
  end
end)

----------------------------------------------------------------------------------------------
-- Slash command and the addon list button

SLASH_TOOLTIPEXTRAS1 = "/tooltipextras"
SLASH_TOOLTIPEXTRAS2 = "/tte"
-- /tte debug toggles chat output from ns.Debug (session only).
function ns.Debug(...)
  if ns.debug then print("|cff33ff99TTE debug|r", ...) end
end

SlashCmdList.TOOLTIPEXTRAS = function(msg)
  if (msg or ""):lower():match("^%s*debug") then
    ns.debug = not ns.debug
    print("|cff33ff99TooltipExtras|r debug " .. (ns.debug and "on" or "off")
      .. ". Line hook API: " .. tostring(TooltipDataProcessor and TooltipDataProcessor.AddLinePreCall ~= nil))
    return
  end
  local sub, rest = (msg or ""):match("^%s*(%S+)%s*(.-)%s*$")
  if sub and ns.slash and ns.slash[sub:lower()] then
    ns.slash[sub:lower()](rest)
    return
  end
  ns.OpenOptions()
end

function TooltipExtras_OnCompartmentClick() ns.OpenOptions() end
