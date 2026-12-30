-- Un'Goro Crater's crystal pylons. On a power crystal: every hand-in that uses it, the other
-- crystal it takes and which pylon it's at. On what the pylons make (Crystal Force...): both
-- crystals and the pylon. Quests, crystals, pylons and coordinates from Questie's Forever data;
-- 10 of each from Wowhead's Forever quest pages (2026-12-30).
local ADDON, ns = ...

local MODULE = {
  key = "pylons",
  category = "quests",
  label = "Un'Goro power crystals",
  tip = "On a power crystal: what each crystal pylon makes with it, the other crystal it needs "
    .. "(how many are in your bags) and where the pylon is. On Crystal Force, Ward, Yield, Charge, "
    .. "Spire and Restore: the two crystals and the pylon.",
}
ns.AddModule(MODULE)

local EACH = 10
local UNLOCK = 4321 -- Making Sense of It: the pylons take crystals once it's done

local BLUE, GREEN, RED, YELLOW = 11184, 11185, 11186, 11188
local CRYSTALS = {
  [BLUE] = "|cff66aaffBlue|r", [GREEN] = "|cff40e040Green|r",
  [RED] = "|cffff6060Red|r", [YELLOW] = "|cffffe040Yellow|r",
}
local NORTH = { "Northern pylon", "57, 13" }
local WEST = { "Western pylon", "24, 59" }
local EAST = { "Eastern pylon", "77, 50" }

-- item made, its name, quest, the two crystals, pylon
local MAKES = {
  { 11566, "Crystal Charge", 4385, RED, YELLOW, NORTH },
  { 11562, "Crystal Restore", 4381, YELLOW, GREEN, NORTH },
  { 11563, "Crystal Force", 4382, GREEN, BLUE, EAST },
  { 11567, "Crystal Spire", 4386, BLUE, YELLOW, EAST },
  { 11564, "Crystal Ward", 4383, RED, GREEN, WEST },
  { 11565, "Crystal Yield", 4384, RED, BLUE, WEST },
}
local MADE, QUESTS = {}, {}
for _, m in ipairs(MAKES) do MADE[m[1]] = m; QUESTS[m[3]] = true end

-- QuestItems.lua leaves out its own "Hand in:" lines for these while the module is on
function ns.PylonQuest(q)
  return QUESTS[q] and ns.ModuleDB(MODULE).enabled or false
end

-- "Blue 4/10", the count green once there's enough. Bags only: that's what the pylon takes.
local function Have(crystal)
  local get = C_Item and C_Item.GetItemCount or GetItemCount
  local n = get and get(crystal) or 0
  return string.format("%s |cff%s%d/%d|r", CRYSTALS[crystal], n >= EACH and "33ff99" or "cccccc", n, EACH)
end

local function Pylon(p) return p[1] .. " |cff999999(" .. p[2] .. ")|r" end

local function Unlock(tooltip)
  local done = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted
  if done and not done(UNLOCK) then
    tooltip:AddLine("  Pylons unlock after Making Sense of It (J.D. Collie, Marshal's Refuge)", 1, 0.55, 0.2)
  end
end

MODULE.OnItem = function(tooltip, id)
  local made = MADE[id]
  if made then
    tooltip:AddLine(" ")
    tooltip:AddDoubleLine("Made in Un'Goro Crater", Pylon(made[6]), 1, 0.82, 0, 1, 1, 1)
    tooltip:AddLine("  " .. Have(made[4]) .. "  +  " .. Have(made[5]), 1, 1, 1)
    Unlock(tooltip)
    return true
  end
  if not CRYSTALS[id] then return false end
  tooltip:AddLine(" ")
  tooltip:AddDoubleLine("Un'Goro crystal pylons", Have(id), 1, 0.82, 0, 1, 1, 1)
  for _, m in ipairs(MAKES) do
    if m[4] == id or m[5] == id then
      local other = m[4] == id and m[5] or m[4]
      tooltip:AddDoubleLine("  " .. (ns.ItemName(m[1]) or m[2]) .. "  +  " .. Have(other), Pylon(m[6]),
        1, 1, 1, 1, 1, 1)
    end
  end
  Unlock(tooltip)
  return true
end
