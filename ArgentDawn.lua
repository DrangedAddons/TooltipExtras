-- Argent Dawn: hover Duke Nicholas Zverenhoff (Light's Hope Chapel), or a scourgestone, to see
-- how many scourgestones it takes to reach each standing above yours.
-- WoW Forever quests (Wowhead's Forever pages), all repeatable for 25 rep and a Valor Token:
--   Minion's Scourgestones (5510): 20 Minion's Scourgestone
--   Invader's Scourgestones (5509): 10 Invader's Scourgestone
--   Corruptor's Scourgestones (5508): 1 Corruptor's Scourgestone
-- The Argent Dawn Valor Token (12844) is "Use: Increase your reputation permanently with the
-- Argent Dawn", 25 rep (Wowhead's comments), so a hand-in is worth 50 once the token is used.
-- Minion's and Invader's hand-ins stop giving rep at Honored (as in the original game;
-- Wowhead's Forever pages don't list a cap), but their tokens still do, so from Honored they're
-- worth 25. No cap is listed for the token; it's counted to Exalted. Unused tokens in your bags
-- and bank count as rep you already have. Scourgestones are soulbound, so this counts stones,
-- not gold. Rep bonuses: ns.RepMultiplier (Diplomat, rep buffs), on both hand-in and token.
local ADDON, ns = ...

local DUKE = 11039
local FACTION = 529
local REP_PER_TURNIN = 25 -- the hand-in, and again the token
local TOKEN = 12844

local MINION, INVADER, CORRUPTOR = 12840, 12841, 12843
local STONES = { -- per turn-in; capped = no rep from Honored
  { id = MINION, count = 20, name = "Minion's Scourgestone", short = "Minion's", capped = true },
  { id = INVADER, count = 10, name = "Invader's Scourgestone", short = "Invader's", capped = true },
  { id = CORRUPTOR, count = 1, name = "Corruptor's Scourgestone", short = "Corruptor's" },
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

-- in bags and bank together (all can be handed in after a bank trip), and the bank's share
local function Owned(id)
  local get = C_Item and C_Item.GetItemCount or GetItemCount
  if not get then return 0, 0 end
  local bags, all = get(id) or 0, get(id, true) or 0
  return all, math.max(0, all - bags)
end

-- rep per hand-in: "25", "26.5"
local function RepEach(per) return (string.format("%.1f", per):gsub("%.0$", "")) end

local GREY = "|cff808080"

-- rep one hand-in of st is worth at rep r (hand-in plus its token)
local function Worth(st, r, per)
  if st.capped and r >= HONORED then return per end
  return 2 * per
end

-- hand-ins of st to go from rep a to rep b; capped stones drop to the token's rep at Honored
local function HandInsFor(st, a, b, per)
  if b <= a then return 0 end
  if not st.capped or b <= HONORED or a >= HONORED then
    return math.ceil((b - a) / Worth(st, a, per))
  end
  local n1 = math.ceil((HONORED - a) / (2 * per))
  local reached = a + n1 * 2 * per
  return n1 + math.max(0, math.ceil((b - reached) / per))
end

-- rep with your unused tokens counted, and the token count
local function WithTokens(rep, per)
  local tokens = (function()
    local get = C_Item and C_Item.GetItemCount or GetItemCount
    return get and get(TOKEN, true) or 0
  end)()
  return rep + tokens * per, tokens
end

local MODULE = {
  key = "argentdawn",
  category = "reputation",
  label = "Argent Dawn scourgestones",
  tip = "Hover Duke Nicholas Zverenhoff at Light's Hope Chapel: how many scourgestones it takes "
    .. "to reach each Argent Dawn standing above yours, and how far the ones in your bags get you. "
    .. "20 Minion's, 10 Invader's or 1 Corruptor's per hand-in: 25 rep, and 25 more when you use "
    .. "the Valor Token it gives. Minion's and Invader's hand-ins stop giving rep at Honored, "
    .. "their tokens don't. Unused tokens count. Diplomat in the Legacy Tree (+2% a rank) and "
    .. "rep buffs count.",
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
    tooltip:AddLine(GREY .. RepEach(2 * per) .. " rep per hand-in, with its Valor Token|r")
    local at, tokens = WithTokens(rep, per)
    if tokens > 0 then
      tooltip:AddLine(GREY .. Commas(tokens) .. " unused Valor Tokens: " .. Commas(math.floor(tokens * per)) .. " rep|r")
    end
    for _, s in ipairs(STANDINGS) do
      if s[2] > at then
        local same = s[2] <= HONORED -- every stone gives the same up to Honored
        if same then
          tooltip:AddLine("To " .. s[1] .. ": " .. HandIns(HandInsFor(STONES[3], at, s[2], per)), 1, 1, 1)
        else
          tooltip:AddLine("To " .. s[1] .. ":", 1, 1, 1)
        end
        for _, st in ipairs(STONES) do
          local need = HandInsFor(st, at, s[2], per) * st.count
          tooltip:AddLine("    " .. st.short .. " " .. Commas((Owned(st.id))) .. " / " .. Commas(need), 1, 1, 1)
        end
      end
    end
    if at < STANDINGS[#STANDINGS][2] and STANDINGS[#STANDINGS][2] > HONORED then
      tooltip:AddLine(GREY .. "Minion's and Invader's: from Honored, only the token gives rep|r")
    end
    return true
  end,
}
ns.AddModule(MODULE)

-- On any scourgestone: a rep bar filled to where you are and, paler, to where all your stones
-- and tokens get you; then each stone you have (Corruptor's, Invader's, Minion's) and how many
-- more of it would reach the first standing your stones don't.
local STONE_BY_ID = {}
for _, st in ipairs(STONES) do STONE_BY_ID[st.id] = st end
local STONES_DESC = { STONES[3], STONES[2], STONES[1] } -- Corruptor's, Invader's, Minion's

-- rep after handing in every stone you have (bags and bank) and using every token, from at
-- (which already counts unused tokens). Corruptor's first: they're never capped.
local function Project(at, per)
  local r = at
  for _, st in ipairs(STONES_DESC) do
    for _ = 1, math.floor((Owned(st.id)) / st.count) do r = r + Worth(st, r, per) end
  end
  return r
end

-- reaction index of each standing for FACTION_BAR_COLORS
local REACTION = { Neutral = 4, Friendly = 5, Honored = 6, Revered = 7, Exalted = 8 }

MODULE.OnItem = function(tooltip, id, db)
  if not STONE_BY_ID[id] or db.onstone == false then return false end
  local name, rep = Rep()
  if not (name and rep) then return false end
  local per = REP_PER_TURNIN * ns.RepMultiplier()

  tooltip:AddLine(" ")
  local nextS, current, floor = nil, "Neutral", 0
  for _, s in ipairs(STANDINGS) do
    if s[2] > rep then nextS = s break end
    current, floor = s[1], s[2]
  end
  if not nextS then
    tooltip:AddLine(name .. ": Exalted", 0.2, 1, 0.6)
    return true
  end

  -- the bar: this standing, filled to now, paler to where your stones and tokens get you
  local at = WithTokens(rep, per)
  local proj = Project(at, per)
  local span = nextS[2] - floor
  local text = current .. " " .. Commas(math.floor(rep - floor)) .. " / " .. Commas(span)
  if proj >= nextS[2] then
    text = text .. "  >  " .. nextS[1]
  elseif proj > rep then
    text = text .. "  >  " .. Commas(math.floor(proj - floor))
  end
  local c = FACTION_BAR_COLORS and FACTION_BAR_COLORS[REACTION[current] or 6]
  tooltip:AddLine(name, 1, 0.82, 0)
  ns.RepBar(tooltip, (rep - floor) / span, (proj - floor) / span, text,
    c and c.r or 0, c and c.g or 0.6, c and c.b or 0.1)

  -- what's left after all your stones, toward the first standing they don't reach
  local goal
  for _, s in ipairs(STANDINGS) do
    if s[2] > proj then goal = s break end
  end
  for _, st in ipairs(STONES_DESC) do
    local have = (Owned(st.id))
    local right
    if goal then
      right = GREY .. "+" .. Commas(HandInsFor(st, proj, goal[2], per) * st.count) .. " for " .. goal[1] .. "|r"
    else
      right = "|cff33ff33enough for Exalted|r"
    end
    tooltip:AddDoubleLine(st.short .. " " .. Commas(have), right, 1, 1, 1, 1, 1, 1)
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
