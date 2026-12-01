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

-- Dire Maul librams: Lorekeeper Lydros (Dire Maul North) takes the libram (with its quest's
-- reagents) for an arcanum, a head or leg enchant. Voracity lets you pick the stat. Items and
-- effects from Forever's own tables (ItemSparse, ItemEffect, Spell; build 1.60.1.71139).
local LIBRAMS = {
  [11732] = { { 11622, "+150 mana" } },                  -- Libram of Rumination
  [11733] = { { 11642, "+100 health" } },                -- Libram of Constitution
  [11734] = { { 11643, "+125 armor" } },                 -- Libram of Tenacity
  [11736] = { { 11644, "+20 fire resistance" } },        -- Libram of Resilience
  [11737] = {                                            -- Libram of Voracity: choose one
    { 11645, "+8 Strength" }, { 11647, "+8 Agility" }, { 11646, "+8 Stamina" },
    { 11648, "+8 Intellect" }, { 11649, "+8 Spirit" },
  },
  [18332] = { { 18329, "+1% haste" } },                  -- Libram of Rapidity
  [18333] = { { 18330, "+8 spell damage and healing" } }, -- Libram of Focus
  [18334] = { { 18331, "+1% dodge" } },                  -- Libram of Protection
}

local MODULE = {
  key = "questbooks",
  category = "quests",
  label = "Quest rewards",
  tip = "On an item that starts a quest, like the Dire Maul class books, Essence of Eranikus and "
    .. "raid boss trophies (Onyxia, Nefarian, Hakkar, Ossirian, C'Thun): what the quest gives you. "
    .. "On a Dire Maul libram: the arcanum (head or leg enchant) Lorekeeper Lydros gives for it. "
    .. "A single reward also shows as a second tooltip beside it. On an item a quest in your log wants: what you get "
    .. "for turning that quest in, item rewards and the ones you choose from. Linking the reward "
    .. "in chat is set under Chat links.",
  options = {
    { key = "show", label = "Quest starter items: what the quest gives", default = true },
    { key = "handin", label = "Hand-in items: what the quest gives", default = true },
  },
}
ns.AddModule(MODULE)

----------------------------------------------------------------------------------------------
-- Linking rewards in chat. Each module that shows a reward on an item tooltip adds it with
-- ns.AddLinkTargets(tooltip, ids); the list is cleared with the tooltip. The click is caught
-- with GLOBAL_MOUSE_DOWN, so it works wherever the item is (bags, bank, loot, chat links).
local targets = setmetatable({}, { __mode = "k" }) -- tooltip -> { itemID, ... }

function ns.AddLinkTargets(tooltip, ids)
  local t = targets[tooltip] or {}
  targets[tooltip] = t
  for _, id in ipairs(ids) do
    local dup = false
    for _, have in ipairs(t) do dup = dup or have == id end
    if not dup then t[#t + 1] = id end
  end
end

for _, tip in ipairs({ GameTooltip, ItemRefTooltip }) do
  if tip then
    pcall(tip.HookScript, tip, "OnTooltipCleared", function(self) targets[self] = nil end)
  end
end

-- the link options live under Chat links (ChatHover.lua)
local function LinkOn()
  local db = ns.ModuleDB(ns.ChatLinksModule)
  return db.enabled and db.link ~= false, db
end

local function LinkClickText()
  local db = ns.ModuleDB(ns.ChatLinksModule)
  local v = db.linkclick or "SHIFT-RightButton"
  return ns.BindText(v) .. (ns.BindIsMouse(v) and "" or " over it")
end

-- Everything an item can become (several rewards, deciphered scrolls...): the link click puts all
-- of them in chat. hint: also say so on the tooltip.
function ns.LinkAll(tooltip, ids, hint)
  if #ids == 0 or (tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip) then return end
  ns.AddLinkTargets(tooltip, ids)
  if hint and LinkOn() then tooltip:AddLine(LinkClickText() .. " to link all of these in chat", 0.6, 0.6, 0.6) end
end


local companion -- the second tooltip
local hooked = {}

local function Companion()
  if not companion then
    companion = CreateFrame("GameTooltip", "TooltipExtrasRewardTooltip", UIParent, "GameTooltipTemplate")
    companion:SetFrameStrata("TOOLTIP")
    -- the link hint, in a small strip on top of the second tooltip
    local h = CreateFrame("Frame", nil, companion, BackdropTemplateMixin and "BackdropTemplate" or nil)
    h:SetPoint("BOTTOMLEFT", companion, "TOPLEFT", 0, -1)
    h:SetPoint("BOTTOMRIGHT", companion, "TOPRIGHT", 0, -1)
    h:SetHeight(18)
    if h.SetBackdrop then
      h:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
      h:SetBackdropColor(0.06, 0.06, 0.07, 0.9)
      h:SetBackdropBorderColor(0.25, 0.25, 0.28, 1)
    end
    h.text = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    h.text:SetPoint("LEFT", 6, 0)
    h.text:SetPoint("RIGHT", -6, 0)
    h.text:SetJustifyH("LEFT")
    companion.hint = h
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
-- the tooltip whose rewards a click or key means: a chat link's tooltip under the mouse, else
-- the mouseover tooltip
local function HoveredTooltip()
  if ItemRefTooltip and ItemRefTooltip:IsShown() and targets[ItemRefTooltip] then
    local ok, over = pcall(ItemRefTooltip.IsMouseOver, ItemRefTooltip)
    if ok and over then return ItemRefTooltip end
  end
  if GameTooltip:IsShown() and targets[GameTooltip] then return GameTooltip end
end

-- A chat message holds 255 characters and an item link takes about 70, so only three or so fit.
-- A click puts in as many as fit; the next click on the same item (after sending) goes on from
-- there (within a minute), and back to the first once all have gone.
local MAX_CHAT = 255
local carry -- { key = the item's ids, next = index of the first link not yet put in }

-- the rewards' links into the open chat box, or a new one; never sent
local function LinkRewards(tooltip)
  local ids = tooltip and targets[tooltip]
  if not ids then return end
  local links = {}
  for _, id in ipairs(ids) do
    local _, link = GetInfo(id)
    if link then
      links[#links + 1] = link
    elseif C_Item and C_Item.RequestLoadItemDataByID then
      C_Item.RequestLoadItemDataByID(id)
    end
  end
  if #links == 0 then return end
  local key = table.concat(ids, ",")
  local fresh = carry and carry.key == key and carry.next <= #links and GetTime() - carry.at < 60
  local first = fresh and carry.next or 1
  local box = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
  local used = 0
  if box and box.GetText then used = #(box:GetText() or "") end
  local parts, last, len = {}, first - 1, used
  for i = first, #links do
    local add = #links[i] + (#parts > 0 and 1 or 0)
    if len + add > MAX_CHAT then break end
    parts[#parts + 1] = links[i]
    len, last = len + add, i
  end
  if #parts == 0 then
    -- the open message is already too full for even one
    print("|cffffd100TooltipExtras:|r no room left in this chat message; send it, then click again.")
    return
  end
  local text = table.concat(parts, " ")
  if not (ChatEdit_InsertLink and ChatEdit_InsertLink(text)) and ChatFrame_OpenChat then
    ChatFrame_OpenChat(text)
  end
  if last < #links then
    carry = { key = key, next = last + 1, at = GetTime() }
    print(string.format("|cffffd100TooltipExtras:|r %d of %d links fit in one message; send it, then click again for the next.",
      last, #links))
  else
    carry = nil
  end
end

local clicks = CreateFrame("Frame")
pcall(clicks.RegisterEvent, clicks, "GLOBAL_MOUSE_DOWN")
clicks:SetScript("OnEvent", function(_, _, button)
  local on, db = LinkOn()
  if not on or not ns.BindClickMatches(db.linkclick or "SHIFT-RightButton", button) then
    return
  end
  LinkRewards(HoveredTooltip())
end)

-- Key binding: link the hovered item's reward
function TooltipExtras_LinkReward()
  if LinkOn() then LinkRewards(HoveredTooltip()) end
end
BINDING_NAME_TOOLTIPEXTRAS_LINKREWARD = "Link the hovered item's reward in chat"

local keyInit = CreateFrame("Frame")
keyInit:RegisterEvent("PLAYER_LOGIN")
keyInit:SetScript("OnEvent", function()
  ns.ApplyKeyBind("TOOLTIPEXTRAS_LINKREWARD", ns.ModuleDB(ns.ChatLinksModule).linkclick)
end)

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
  ns.AddLinkTargets(tooltip, { reward })
  if LinkOn() then
    c.hint.text:SetText("|cffffd100" .. LinkClickText() .. "|r |cffccccccto link in chat|r")
    c.hint:Show()
  else
    c.hint:Hide()
  end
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
  local linkable = {} -- every reward shown, for the link click
  local libram = db.show ~= false and LIBRAMS[id]
  if libram then
    tooltip:AddLine(#libram > 1 and "Lorekeeper Lydros (Dire Maul) gives, choose one:"
      or "Lorekeeper Lydros (Dire Maul) gives:", 1, 0.82, 0)
    for _, r in ipairs(libram) do
      tooltip:AddDoubleLine("  " .. Link(r[1]), r[2] .. " (head or legs)", 1, 1, 1, 0.6, 0.8, 1)
      linkable[#linkable + 1] = r[1]
    end
    if #libram == 1 then single = libram[1][1] end
    added = true
  end
  local pick = db.show ~= false and CHOICES[id]
  if pick then
    tooltip:AddLine("Quest reward, choose one of:", 1, 0.82, 0)
    for _, r in ipairs(pick) do
      tooltip:AddLine("  " .. Link(r), 1, 1, 1)
      linkable[#linkable + 1] = r
    end
    added = true
  end

  -- (a libram's own turn-in would only repeat the lines above)
  if db.handin ~= false and ns.LogQuestsFor and not libram then
    local items = 0
    for _, q in ipairs(ns.LogQuestsFor(id)) do
      local fixed, choices = LogRewards(q)
      if #fixed + #choices > 0 then
        tooltip:AddLine("Turn in " .. (ns.QuestName and ns.QuestName(q) or ("quest " .. q)) .. " for:", 1, 0.82, 0)
        for _, e in ipairs(fixed) do
          tooltip:AddLine("  " .. Link(e[1]) .. Count(e), 1, 1, 1)
          linkable[#linkable + 1] = e[1]
          items = items + 1
          if not reward then single = e[1] end
        end
        if #choices > 0 then
          tooltip:AddLine("  |cff808080choose one of:|r")
          for _, e in ipairs(choices) do
            tooltip:AddLine("    " .. Link(e[1]) .. Count(e), 1, 1, 1)
            linkable[#linkable + 1] = e[1]
          end
          items = items + 2 -- a choice is never "the one item"
        end
        added = true
      end
    end
    if items ~= 1 and not reward then single = nil end
  end

  -- No HideFor otherwise: OnTooltipCleared already hid it, and another module (Darkmoon cards)
  -- may have shown it for this item.
  if single then
    Show(tooltip, single) -- the hint sits on top of it
  elseif #linkable > 0 then
    ns.LinkAll(tooltip, linkable, true)
  end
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
