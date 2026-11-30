-- Quest rewards on items:
--   * Books that start a quest (REWARDS below): the item the quest gives, as a second tooltip
--     beside the first. First set: the Dire Maul class books and their Royal Seals.
--   * Any item a quest in your log wants (hand-ins): "Turn in <quest> for:" with that quest's
--     item rewards and choices, read from the game's quest log. With a single item reward, it
--     also gets the second tooltip.
-- Book -> quest from Questie's Forever data (each book's startQuest); quest -> seal from
-- Wowhead's Forever pages (the seal's "reward from"), Paladin and Hunter by the seal's class.
local ADDON, ns = ...

-- starter itemID -> its quest's one reward itemID
local REWARDS = {
  [18356] = 18465, -- Garona: A Study on Stealth and Treachery (Rogue, quest 7498)
  [18357] = 18466, -- Codex of Defense (Warrior, 7499)
  [18358] = 18468, -- The Arcanist's Cookbook (Mage, 7500)
  [18359] = 18472, -- The Light and How to Swing It (Paladin, 7501)
  [18360] = 18467, -- Harnessing Shadows (Warlock, 7502)
  [18361] = 18473, -- The Greatest Race of Hunters (Hunter, 7503)
  [18362] = 18469, -- Holy Bologna: What the Light Won't Tell You (Priest, 7504)
  [18363] = 18471, -- Frost Shock and You (Shaman, 7505)
  [18364] = 18470, -- The Emerald Dream (Druid, 7506)
  [10454] = 10455, -- Essence of Eranikus -> Chained Essence of Eranikus (3373)
  -- Darkmoon decks -> their trinket. Forever has two IDs per deck (the original and one added
  -- in 1.60.1); both start the deck's quest.
  [19228] = 19288, [235278] = 19288, -- Beasts Deck -> Darkmoon Card: Blue Dragon
  [19267] = 19289, [235276] = 19289, -- Elementals Deck -> Darkmoon Card: Maelstrom
  [19257] = 19287, [235277] = 19287, -- Warlords Deck -> Darkmoon Card: Heroism
  [19277] = 19290, [235275] = 19290, -- Portals Deck -> Darkmoon Card: Twisting Nether
}

-- Trophies whose quest (or its follow-up) lets you choose one of several items.
-- Starter quest from Questie's Forever data, rewards from Wowhead's Forever quest pages
-- (checked 2026-11-29). Onyxia and Nefarian give theirs on the follow-up.
local CHOICES = {
  [18422] = { 18406, 18403, 18404 }, -- Head of Onyxia (Horde): 7490, then For All To See (7491)
  [18423] = { 18406, 18403, 18404 }, -- Head of Onyxia (Alliance): 7495, then Celebrating Good Times (7496)
  [19002] = { 19383, 19366, 19384 }, -- Head of Nefarian (Horde): 7783, then The Lord of Blackrock (7784)
  [19003] = { 19383, 19366, 19384 }, -- Head of Nefarian (Alliance): 7781, then The Lord of Blackrock (7782)
  [19802] = { 19948, 19950, 19949 }, -- Heart of Hakkar: The Heart of Hakkar (8183)
  [21220] = { 21504, 21507, 21505, 21506 }, -- Head of Ossirian: The Fall of Ossirian (8791)
  [21221] = { 21712, 21710, 21709 }, -- Eye of C'Thun: 8801, then The Savior of Kalimdor (8802)
}

local MODULE = {
  key = "questbooks",
  category = "quests",
  label = "Quest rewards",
  tip = "On an item that starts a quest, like the Dire Maul class books, Essence of Eranikus and "
    .. "raid boss trophies (Onyxia, Nefarian, Hakkar, Ossirian, C'Thun): what the quest gives you. "
    .. "A single reward also shows as a second tooltip beside it. On an item a quest in your log wants: what you get "
    .. "for turning that quest in, item rewards and the ones you choose from.",
  options = {
    { key = "show", label = "Quest starter items: what the quest gives", default = true },
    { key = "handin", label = "Hand-in items: what the quest gives", default = true },
  },
}
ns.AddModule(MODULE)

local companion -- the second tooltip
local hooked = {}

local function Companion()
  if not companion then
    companion = CreateFrame("GameTooltip", "TooltipExtrasRewardTooltip", UIParent, "GameTooltipTemplate")
    companion:SetFrameStrata("TOOLTIP")
  end
  return companion
end

local function HideFor(tooltip)
  if companion and companion.owner == tooltip then
    companion.owner = nil
    companion:Hide()
  end
end

-- right of the book's tooltip, or left when there's no room
local function Place(tooltip)
  local c = companion
  c:ClearAllPoints()
  -- sizes can be secret in combat, and comparing them errors there: default to the right
  local ok, flip = pcall(function()
    return (tooltip:GetRight() or 0) + (c:GetWidth() or 0) + 4 > (UIParent:GetRight() or GetScreenWidth())
  end)
  if ok and flip then
    c:SetPoint("TOPRIGHT", tooltip, "TOPLEFT", -2, 0)
  else
    c:SetPoint("TOPLEFT", tooltip, "TOPRIGHT", 2, 0)
  end
end

local GetInfo = C_Item and C_Item.GetItemInfo or GetItemInfo

local function Link(id)
  local _, link = GetInfo(id)
  if not link and C_Item and C_Item.RequestLoadItemDataByID then
    C_Item.RequestLoadItemDataByID(id) -- named on the next hover
  end
  return link or ("item " .. id)
end

-- Item rewards of a quest in your log: fixed { {id, count} }, choices { {id, count} }.
-- The old reward calls read the selected quest, so select it for the read and put it back.
local function LogRewards(q)
  local fixed, choices = {}, {}
  local C = C_QuestLog
  if not (C and C.GetSelectedQuest and C.SetSelectedQuest and GetNumQuestLogRewards) then
    return fixed, choices
  end
  local was = C.GetSelectedQuest()
  C.SetSelectedQuest(q)
  pcall(function()
    for i = 1, GetNumQuestLogRewards(q) or 0 do
      local _, _, n, _, _, itemID = GetQuestLogRewardInfo(i, q)
      if itemID then fixed[#fixed + 1] = { itemID, n or 1 } end
    end
    for i = 1, (GetNumQuestLogChoices and GetNumQuestLogChoices(q, true)) or 0 do
      local _, _, n, _, _, itemID = GetQuestLogChoiceInfo(i, q)
      if itemID then choices[#choices + 1] = { itemID, n or 1 } end
    end
  end)
  if was then C.SetSelectedQuest(was) end
  return fixed, choices
end

local function Show(tooltip, reward)
  -- the second tooltip only beside the mouseover and chat-link tooltips
  if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
  local c = Companion()
  c.owner = tooltip
  c:SetOwner(tooltip, "ANCHOR_NONE")
  c:SetItemByID(reward)
  c:Show()
  Place(tooltip)
  if not hooked[tooltip] then
    hooked[tooltip] = true
    tooltip:HookScript("OnHide", HideFor)
    -- a new item on the same tooltip: hidden until a module shows it again
    pcall(tooltip.HookScript, tooltip, "OnTooltipCleared", HideFor)
    -- the first tooltip grows after this runs (more lines): place again once it has
    tooltip:HookScript("OnSizeChanged", function(self)
      if companion and companion.owner == self and companion:IsShown() then Place(self) end
    end)
  end
end

ns.ShowCompanion = Show -- (tooltip, itemID): another item's tooltip beside this one

local function Count(e) return e[2] > 1 and (" x" .. e[2]) or "" end

MODULE.OnItem = function(tooltip, id, db)
  local single -- the one item to show beside, if there's exactly one
  local added = false

  local reward = db.show ~= false and REWARDS[id] or nil
  if reward then
    tooltip:AddLine("Quest reward: " .. Link(reward), 1, 0.82, 0)
    single, added = reward, true
  end
  local pick = db.show ~= false and CHOICES[id]
  if pick then
    tooltip:AddLine("Quest reward, choose one of:", 1, 0.82, 0)
    for _, r in ipairs(pick) do tooltip:AddLine("  " .. Link(r), 1, 1, 1) end
    added = true
  end

  if db.handin ~= false and ns.LogQuestsFor then
    local items = 0
    for _, q in ipairs(ns.LogQuestsFor(id)) do
      local fixed, choices = LogRewards(q)
      if #fixed + #choices > 0 then
        tooltip:AddLine("Turn in " .. (ns.QuestName and ns.QuestName(q) or ("quest " .. q)) .. " for:", 1, 0.82, 0)
        for _, e in ipairs(fixed) do
          tooltip:AddLine("  " .. Link(e[1]) .. Count(e), 1, 1, 1)
          items = items + 1
          if not reward then single = e[1] end
        end
        if #choices > 0 then
          tooltip:AddLine("  |cff808080choose one of:|r")
          for _, e in ipairs(choices) do tooltip:AddLine("    " .. Link(e[1]) .. Count(e), 1, 1, 1) end
          items = items + 2 -- a choice is never "the one item"
        end
        added = true
      end
    end
    if items ~= 1 and not reward then single = nil end
  end

  -- No HideFor otherwise: OnTooltipCleared already hid it, and another module (Darkmoon cards)
  -- may have shown it for this item.
  if single then Show(tooltip, single) end
  return added
end

----------------------------------------------------------------------------------------------
-- Seal of Ascension (the Upper Blackrock Spire key): on the Unadorned Seal and the three
-- gems, a checklist of what Seal of Ascension (4742) needs. Yours in green (bags and bank, this
-- character only), the rest with the Lower Blackrock Spire boss that drops it.
-- Items and bosses from Wowhead's Forever pages (drop chances about 1 in 3).
local SEAL_QUEST = 4742
local SEAL_PARTS = {
  { 12219, "Unadorned Seal of Ascension", "from the quest" },
  { 12336, "Gemstone of Spirestone", "Highlord Omokk" },
  { 12335, "Gemstone of Smolderthorn", "War Master Voone" },
  { 12337, "Gemstone of Bloodaxe", "Overlord Wyrmthalak" },
}
local IS_SEAL_PART = {}
for _, p in ipairs(SEAL_PARTS) do IS_SEAL_PART[p[1]] = true end

local SEAL = {
  key = "ubrskey",
  category = "quests",
  label = "Seal of Ascension",
  tip = "On the Unadorned Seal of Ascension and its three gems: which parts of the Upper Blackrock "
    .. "Spire key you have (bags and bank, green) and which Lower Blackrock Spire boss drops each "
    .. "one you still need.",
}
ns.AddModule(SEAL)

local SEAL_BOSSES = { [9196] = 12336, [9237] = 12335, [9568] = 12337 } -- npc -> its gem

-- the checklist; mark = the gem to point at (a boss's own), shown in yellow while still needed
local function SealChecklist(tooltip, mark)
  if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(SEAL_QUEST) then
    return false
  end
  local get = C_Item and C_Item.GetItemCount or GetItemCount
  tooltip:AddLine(" ")
  tooltip:AddLine("Seal of Ascension", 1, 0.82, 0)
  for _, p in ipairs(SEAL_PARTS) do
    local name = ns.ItemName(p[1]) or p[2]
    if get and (get(p[1], true) or 0) > 0 then
      tooltip:AddLine("  |TInterface\\RaidFrame\\ReadyCheck-Ready:0|t " .. name, 0.2, 1, 0.2)
    elseif p[1] == mark then
      tooltip:AddDoubleLine("  |TInterface\\RaidFrame\\ReadyCheck-NotReady:0|t " .. name, "drops here",
        1, 0.82, 0, 1, 0.82, 0)
    else
      tooltip:AddDoubleLine("  |TInterface\\RaidFrame\\ReadyCheck-NotReady:0|t " .. name, p[3],
        1, 1, 1, 0.6, 0.6, 0.6)
    end
  end
  return true
end

SEAL.OnItem = function(tooltip, id)
  if not IS_SEAL_PART[id] then return false end
  return SealChecklist(tooltip)
end

SEAL.OnUnit = function(tooltip, npcID)
  local gem = SEAL_BOSSES[npcID]
  if not gem then return false end
  return SealChecklist(tooltip, gem)
end
