-- Quest rewards on items:
--   * Books that start a quest (REWARDS below): the item the quest gives, as a second tooltip
--     beside the first. First set: the Dire Maul class books and their Royal Seals.
--   * Any item a quest in your log wants (hand-ins): "Turn in <quest> for:" with that quest's
--     item rewards and choices, read from the game's quest log. With a single item reward, it
--     also gets the second tooltip.
-- Book -> quest from Questie's Forever data (each book's startQuest); quest -> seal from
-- Wowhead's Forever pages (the seal's "reward from"), Paladin and Hunter by the seal's class.
local ADDON, ns = ...

-- book itemID -> reward itemID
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
}

local MODULE = {
  key = "questbooks",
  category = "quests",
  label = "Quest rewards",
  tip = "On a book that starts a quest, like the Dire Maul class books: what the quest gives you, "
    .. "shown as a second tooltip beside it. On an item a quest in your log wants: what you get "
    .. "for turning that quest in, item rewards and the ones you choose from.",
  options = {
    { key = "show", label = "Quest books: show the reward beside the book", default = true },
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
  local right = tooltip:GetRight() or 0
  local width = c:GetWidth() or 0
  local screen = UIParent:GetRight() or GetScreenWidth()
  if right + width + 4 > screen then
    c:SetPoint("TOPRIGHT", tooltip, "TOPLEFT", -2, 0)
  else
    c:SetPoint("TOPLEFT", tooltip, "TOPRIGHT", 2, 0)
  end
end

local GetInfo = C_Item and C_Item.GetItemInfo or GetItemInfo

local function Link(id)
  local _, link = GetInfo(id)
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
    -- the first tooltip grows after this runs (more lines): place again once it has
    tooltip:HookScript("OnSizeChanged", function(self)
      if companion and companion.owner == self and companion:IsShown() then Place(self) end
    end)
  end
end

local function Count(e) return e[2] > 1 and (" x" .. e[2]) or "" end

MODULE.OnItem = function(tooltip, id, db)
  local single -- the one item to show beside, if there's exactly one
  local added = false

  local reward = db.show ~= false and REWARDS[id] or nil
  if reward then
    tooltip:AddLine("Quest reward: " .. Link(reward), 1, 0.82, 0)
    single, added = reward, true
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

  if single then Show(tooltip, single) else HideFor(tooltip) end
  return added
end
