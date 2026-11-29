-- Quest books: on an item that starts a quest, the item the quest gives you, as a second tooltip
-- beside the first. First set: the Dire Maul class books, each turned in to Shen'dralar for a
-- class's Royal Seal of Eldre'Thalas trinket.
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
  label = "Quest book rewards",
  tip = "On a book that starts a quest, like the Dire Maul class books: what the quest gives you, "
    .. "shown as a second tooltip beside it (for the Dire Maul books, that class's Royal Seal of "
    .. "Eldre'Thalas trinket).",
  options = { { key = "show", label = "Show the reward beside the book", default = true } },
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

MODULE.OnItem = function(tooltip, id, db)
  local reward = REWARDS[id]
  if not reward or db.show == false then
    HideFor(tooltip)
    return false
  end
  local link = select(2, (C_Item and C_Item.GetItemInfo or GetItemInfo)(reward))
  tooltip:AddLine("Quest reward: " .. (link or "Royal Seal of Eldre'Thalas"), 1, 0.82, 0)

  -- the second tooltip only beside the mouseover and chat-link tooltips
  if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return true end
  local c = Companion()
  c.owner = tooltip
  c:SetOwner(tooltip, "ANCHOR_NONE")
  c:SetItemByID(reward)
  c:Show()
  Place(tooltip)
  if not hooked[tooltip] then
    hooked[tooltip] = true
    tooltip:HookScript("OnHide", HideFor)
    -- the book's tooltip grows after this runs (more lines): place again once it has
    tooltip:HookScript("OnSizeChanged", function(self)
      if companion and companion.owner == self and companion:IsShown() then Place(self) end
    end)
  end
  return true
end
