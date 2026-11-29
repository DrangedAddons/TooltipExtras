-- Argent Dawn: hover Duke Nicholas Zverenhoff (Light's Hope Chapel) to see how many
-- scourgestones it takes to reach each standing above yours.
-- WoW Forever quests (Wowhead's Forever pages), all repeatable for 25 rep and a Valor Token:
--   Minion's Scourgestones (5510): 20 Minion's Scourgestone
--   Invader's Scourgestones (5509): 10 Invader's Scourgestone
--   Corruptor's Scourgestones (5508): 1 Corruptor's Scourgestone
-- Minion's and Invader's stop giving rep at Honored (as in the original game; Wowhead's Forever
-- pages don't list a cap); Corruptor's goes to Exalted. Scourgestones are soulbound, so this
-- counts stones, not gold. Rep bonuses: ns.RepMultiplier (Diplomat, rep buffs).
local ADDON, ns = ...

local DUKE = 11039
local FACTION = 529
local REP_PER_TURNIN = 25

local MINION, INVADER, CORRUPTOR = 12840, 12841, 12843
local STONES = { -- per turn-in; capped = no rep from Honored
  { id = MINION, count = 20, name = "Minion's Scourgestone", capped = true },
  { id = INVADER, count = 10, name = "Invader's Scourgestone", capped = true },
  { id = CORRUPTOR, count = 1, name = "Corruptor's Scourgestone" },
}

local HONORED = 9000
-- Reputation needed to reach each standing, counted from the bottom of Neutral.
local STANDINGS = {
  { "Friendly", 3000 },
  { "Honored", HONORED },
  { "Revered", 21000 },
  { "Exalted", 42000 },
}

local function Rep()
  if C_Reputation and C_Reputation.GetFactionDataByID then
    local ok, d = pcall(C_Reputation.GetFactionDataByID, FACTION)
    if ok and type(d) == "table" and d.name then return d.name, d.currentStanding end
  end
  if GetFactionInfoByID then
    local name, _, _, _, _, value = GetFactionInfoByID(FACTION)
    if name then return name, value end
  end
end

local function Commas(n)
  if BreakUpLargeNumbers then return BreakUpLargeNumbers(n) end
  local s = tostring(n)
  while true do
    local k
    s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2")
    if k == 0 then return s end
  end
end

local function HandIns(n) return Commas(n) .. (n == 1 and " hand-in" or " hand-ins") end

-- "1 Corruptor's Scourgestone", "464 Corruptor's Scourgestones"
local function Stones(n, st)
  local name = ns.ItemName(st.id) or st.name
  return Commas(n) .. " " .. name .. (n == 1 and "" or "s")
end

-- in bags and bank together (all can be handed in after a bank trip), and the bank's share
local function Owned(id)
  local get = C_Item and C_Item.GetItemCount or GetItemCount
  if not get then return 0, 0 end
  local bags, all = get(id) or 0, get(id, true) or 0
  return all, math.max(0, all - bags)
end

local function BankNote(bank) return bank > 0 and (" (" .. Commas(bank) .. " in bank)") or "" end

local GREY = "|cff808080"

local MODULE = {
  key = "argentdawn",
  category = "reputation",
  label = "Argent Dawn scourgestones",
  tip = "Hover Duke Nicholas Zverenhoff at Light's Hope Chapel: how many scourgestones it takes "
    .. "to reach each Argent Dawn standing above yours, and how far the ones in your bags get you. "
    .. "20 Minion's, 10 Invader's or 1 Corruptor's per hand-in, 25 rep each; Diplomat in the Legacy Tree (+2% a rank) and rep buffs count. "
    .. "Minion's and Invader's stop giving rep at Honored.",
  options = {
    { key = "standings", label = "Scourgestones to each standing", default = true },
    { key = "onstone", label = "On a scourgestone: what it takes to the next standing", default = true },
    { key = "autobind", label = "Loot scourgestones without the bind prompt", default = true,
      tip = "Looting a scourgestone in a group asks you to confirm it will bind to you. "
        .. "This confirms it for you, for the three scourgestones only." },
  },
  OnUnit = function(tooltip, npcID, db)
    if npcID ~= DUKE or db.standings == false then return false end
    local name, rep = Rep()
    if not (name and rep) then return false end

    local mult = ns.RepMultiplier()
    local per = REP_PER_TURNIN * mult

    tooltip:AddLine(" ")
    if rep >= STANDINGS[#STANDINGS][2] then
      tooltip:AddLine(name .. ": Exalted", 0.2, 1, 0.6)
      return true
    end

    tooltip:AddLine(name .. " reputation", 1, 0.82, 0)
    local divider = false
    for _, s in ipairs(STANDINGS) do
      if s[2] > rep then
        local n = math.ceil((s[2] - rep) / per)
        if s[2] <= HONORED then
          -- any stone works up to Honored
          tooltip:AddLine("To " .. s[1] .. ": " .. HandIns(n) .. ". Stones, any one kind:", 1, 1, 1)
          for _, st in ipairs(STONES) do
            tooltip:AddLine("    " .. Stones(n * st.count, st) .. GREY .. " (" .. st.count .. " per hand-in)|r", 1, 1, 1)
          end
        else
          -- past Honored only Corruptor's count; from Honored when you're below it
          if not divider and rep < HONORED then
            ns.Divider(tooltip, 8)
            divider = true
          end
          local from = math.max(rep, HONORED)
          local m = math.ceil((s[2] - from) / per)
          tooltip:AddLine("To " .. s[1] .. ": " .. Stones(m, STONES[3]) .. GREY .. " (" .. HandIns(m)
            .. ", 1 each" .. (rep < HONORED and ", counted from Honored)|r" or ")|r"), 1, 1, 1)
        end
      end
    end
    if rep >= HONORED then
      tooltip:AddLine(GREY .. "Minion's and Invader's give no rep from Honored|r")
    end

    -- what the stones in your bags are worth
    local turnins, gained, parts = 0, 0, {}
    local room = math.max(0, HONORED - rep) -- rep the capped stones can still give
    for _, st in ipairs(STONES) do
      local have = Owned(st.id)
      local t = math.floor(have / st.count)
      if have > 0 then parts[#parts + 1] = Commas(have) .. " " .. (st.id == MINION and "Minion's"
        or st.id == INVADER and "Invader's" or "Corruptor's") end
      if t > 0 then
        local r = t * per
        if st.capped then
          r = math.min(r, room)
          room = room - r
        end
        turnins = turnins + t
        gained = gained + r
      end
    end
    if #parts > 0 then
      tooltip:AddLine(GREY .. "You have " .. table.concat(parts, ", ") .. " (bags and bank): "
        .. HandIns(turnins) .. ", " .. Commas(math.floor(gained)) .. " rep|r")
    end
    return true
  end,
}
ns.AddModule(MODULE)

-- On a scourgestone: your Argent Dawn standing, how many of that stone reach the next one, and
-- how far the ones you have get you.
local STONE_BY_ID = {}
for _, st in ipairs(STONES) do STONE_BY_ID[st.id] = st end

MODULE.OnItem = function(tooltip, id, db)
  local st = STONE_BY_ID[id]
  if not st or db.onstone == false then return false end
  local name, rep = Rep()
  if not (name and rep) then return false end
  local mult = ns.RepMultiplier()
  local per = REP_PER_TURNIN * mult

  tooltip:AddLine(" ")
  local nextS, current = nil, "Neutral"
  for _, s in ipairs(STANDINGS) do
    if s[2] > rep then nextS = s break end
    current = s[1]
  end
  if not nextS then
    tooltip:AddLine(name .. ": Exalted", 0.2, 1, 0.6)
    return true
  end
  local floor = 0
  for _, s in ipairs(STANDINGS) do if s[2] <= rep then floor = s[2] end end
  tooltip:AddLine(name .. ": " .. current .. " " .. GREY .. Commas(math.floor(rep - floor)) .. " / "
    .. Commas(nextS[2] - floor) .. "|r", 1, 0.82, 0)

  if st.capped and rep >= HONORED then
    tooltip:AddLine("Gives no rep from Honored on: use Corruptor's", 1, 0.6, 0.2)
    return true
  end

  local n = math.ceil((nextS[2] - rep) / per)
  local need = n * st.count
  local have, bank = Owned(id)
  local short = math.max(0, need - have)
  tooltip:AddLine("To " .. nextS[1] .. ": " .. Stones(need, st) .. GREY .. " (" .. HandIns(n) .. ", "
    .. st.count .. " each)|r", 1, 1, 1)
  local t = math.floor(have / st.count)
  local gain = t * per
  if st.capped then gain = math.min(gain, math.max(0, HONORED - rep)) end
  tooltip:AddLine("You have " .. Stones(have, st) .. BankNote(bank) .. ": " .. HandIns(t) .. ", "
    .. Commas(math.floor(gain)) .. " rep", 1, 1, 1)
  if short > 0 then
    tooltip:AddLine(GREY .. Stones(short, st) .. " more to " .. nextS[1] .. "|r")
  else
    tooltip:AddLine("Enough to reach " .. nextS[1], 0.2, 1, 0.2)
  end
  return true
end

-- Bind prompts for scourgestones (soulbound anyway, only good for these hand-ins): say yes and
-- close the popup. Two prompts can come up:
--   LOOT_BIND_CONFIRM (slot): looting a bind-on-pickup item, popup "LOOT_BIND"
--   CONFIRM_LOOT_ROLL (rollID, rollType): Need/Greed on one in a group roll, popup
--     "CONFIRM_LOOT_ROLL"
-- The popup can open after our handler runs (Blizzard's or a loot addon's frame gets the event
-- later), so it's closed again a frame later. /tte debug prints what fired.
local IS_STONE = { [MINION] = true, [INVADER] = true, [CORRUPTOR] = true }
local STONE_NAME = {}
for _, st in ipairs(STONES) do STONE_NAME[st.name] = true end

local function IsStone(link, name)
  local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
  if id then return IS_STONE[id] == true end
  return name ~= nil and STONE_NAME[name] == true
end

local function Hide(which)
  if not StaticPopup_Hide then return end
  StaticPopup_Hide(which)
  C_Timer.After(0, function() StaticPopup_Hide(which) end)
end

local loot = CreateFrame("Frame")
loot:RegisterEvent("LOOT_BIND_CONFIRM")
loot:RegisterEvent("CONFIRM_LOOT_ROLL")
loot:SetScript("OnEvent", function(_, event, a, b)
  local db = ns.ModuleDB(MODULE)
  if not db.enabled or db.autobind == false or not a then return end
  if event == "LOOT_BIND_CONFIRM" then
    local link = GetLootSlotLink and GetLootSlotLink(a)
    local name = GetLootSlotInfo and select(2, GetLootSlotInfo(a))
    ns.Debug(event, a, link or name)
    if not IsStone(link, name) then return end
    ConfirmLootSlot(a)
    Hide("LOOT_BIND")
  else
    local link = GetLootRollItemLink and GetLootRollItemLink(a)
    ns.Debug(event, a, b, link)
    if not IsStone(link) then return end
    ConfirmLootRoll(a, b)
    Hide("CONFIRM_LOOT_ROLL")
  end
end)
