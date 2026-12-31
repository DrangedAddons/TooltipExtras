-- "Quest accepted: <name>" in chat: the name becomes a link. Click it to open the quest log on
-- that quest, hover it for the quest's tooltip, shift-click to put the quest's link in chat.
--
-- The line is rewritten by a chat filter with an addon link, which the game hands back on a
-- click (EventRegistry's SetItemRef) and does nothing else with:
--   |Haddon:TooltipExtras:quest:<questID or 0>:<name in hex>|h[name]|h
-- The name rides along so a link still works when the ID wasn't known yet, and after /reload.
--
-- Opening the log the way Questie does on Forever: select the quest, then have the game open
-- the map on the quest's zone. QuestMapFrame_OpenToQuestDetails from addon code leaves the map
-- tainted there (pins blocked in combat later), so it's only the fallback on clients without
-- C_Map.OpenWorldMap. The game opens no map for an addon in combat.
local ADDON, ns = ...

local MODULE = {
  key = "questchat",
  category = "quests",
  label = "Quest accepted line",
  tip = "The quest name on the \"Quest accepted\" chat line becomes a link. Click: open the quest "
    .. "log on that quest. Hover: the quest's tooltip with your progress. Shift-click: link the "
    .. "quest in chat.",
  options = {
    { key = "link", label = "Click the quest name to open the quest log", default = true },
    { key = "hover", label = "Quest tooltip on hover", default = true },
    { key = "flash", label = "Flash the quest in the quest log list", default = true },
  },
}
ns.AddModule(MODULE)

local function Say(text) print("|cff33ff99TooltipExtras|r: " .. text) end

local function Secret(v) return issecretvalue and issecretvalue(v) or false end

-- "Quest accepted: %s" -> what comes before and after the name
local FORMAT = type(ERR_QUEST_ACCEPTED_S) == "string" and ERR_QUEST_ACCEPTED_S or "Quest accepted: %s"
local BEFORE, AFTER = FORMAT:match("^(.-)%%s(.*)$")
if not BEFORE then BEFORE, AFTER = "Quest accepted: ", "" end

local function Hex(text)
  return (text:gsub(".", function(c) return string.format("%02x", c:byte()) end))
end
local function Unhex(hex)
  return (hex:gsub("%x%x", function(h) return string.char(tonumber(h, 16)) end))
end

----------------------------------------------------------------------------------------------
-- Which quest a name means

local recent = {} -- quests just accepted: { id, time }, newest last

local function TitleOf(id)
  local f = C_QuestLog and C_QuestLog.GetTitleForQuestID
  local ok, title = pcall(f or error, id)
  return ok and type(title) == "string" and title or nil
end

local function OnQuest(id)
  if ns.OnQuest then
    local ok, on = pcall(ns.OnQuest, id)
    return ok and on and true or false
  end
  return false
end

-- the quest ID for a name: one accepted in the last few seconds first (two quests can share a
-- name), then the quest log. 0 when it can't be told.
local function FindID(title)
  local now = GetTime()
  for i = #recent, 1, -1 do
    local r = recent[i]
    if now - r[2] > 15 then break end
    if TitleOf(r[1]) == title then return r[1] end
  end
  local C = C_QuestLog
  if C and C.GetNumQuestLogEntries and C.GetInfo then
    for i = 1, C.GetNumQuestLogEntries() do
      local info = C.GetInfo(i)
      if info and not info.isHeader and info.title == title and info.questID and info.questID > 0 then
        return info.questID
      end
    end
  end
  return 0
end

local function Level(id)
  local C = C_QuestLog
  if C and C.GetQuestDifficultyLevel then
    local ok, level = pcall(C.GetQuestDifficultyLevel, id)
    if ok and type(level) == "number" and level > 0 then return level end
  end
  return -1 -- follows your level
end

local function ChatLink(id, title)
  return "|Haddon:" .. ADDON .. ":quest:" .. id .. ":" .. Hex(title) .. "|h|cffffff00[" .. title .. "]|r|h"
end

-- "addon:TooltipExtras:quest:123:<hex>" -> id (0 = find it by name), name
local function Parse(link)
  if type(link) ~= "string" or Secret(link) then return nil end
  local id, hex = link:match("^addon:" .. ADDON .. ":quest:(%d+):(%x*)")
  if not id then return nil end
  id = tonumber(id)
  local title = Unhex(hex)
  if id == 0 then id = FindID(title) end
  return id, title
end

----------------------------------------------------------------------------------------------
-- The chat line

local function Filter(_, _, msg, ...)
  if Secret(msg) or type(msg) ~= "string" then return false end
  local db = ns.ModuleDB(MODULE)
  if not db.enabled or (db.link == false and db.hover == false) then return false end
  if msg:sub(1, #BEFORE) ~= BEFORE or (AFTER ~= "" and msg:sub(-#AFTER) ~= AFTER) then return false end
  local title = msg:sub(#BEFORE + 1, #msg - #AFTER)
  if title == "" or title:find("|", 1, true) then return false end -- already a link
  return false, BEFORE .. ChatLink(FindID(title), title) .. AFTER, ...
end

local add = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
if add then pcall(add, "CHAT_MSG_SYSTEM", Filter) end

local events = CreateFrame("Frame")
pcall(events.RegisterEvent, events, "QUEST_ACCEPTED")
events:SetScript("OnEvent", function(_, _, a, b)
  local id = b or a -- (questID), or (log index, questID) on the older clients
  if type(id) ~= "number" or Secret(id) then return end
  recent[#recent + 1] = { id, GetTime() }
  if #recent > 20 then table.remove(recent, 1) end
end)

----------------------------------------------------------------------------------------------
-- Hover: called by ChatHover.lua's chat frame hooks for this addon's links

function ns.AddonLinkEnter(frame, link)
  local id, title = Parse(link)
  if not id then return false end
  local db = ns.ModuleDB(MODULE)
  if not db.enabled or db.hover == false then return true end
  GameTooltip:SetOwner(frame, "ANCHOR_CURSOR")
  local shown = id > 0 and pcall(GameTooltip.SetHyperlink, GameTooltip, "quest:" .. id .. ":" .. Level(id))
  if not shown or (GameTooltip:NumLines() or 0) == 0 then
    GameTooltip:ClearLines()
    GameTooltip:AddLine(title, 1, 0.82, 0)
  end
  local on = id > 0 and OnQuest(id)
  if on then
    local C = C_QuestLog
    local ok, objs = pcall(C.GetQuestObjectives, id)
    local any = false
    for _, o in ipairs(ok and type(objs) == "table" and objs or {}) do
      if type(o.text) == "string" and o.text ~= "" then
        if not any then
          any = true
          GameTooltip:AddLine(" ")
          GameTooltip:AddLine("Your progress", 1, 0.82, 0)
        end
        if o.finished then
          GameTooltip:AddLine("  " .. o.text, 0.2, 1, 0.6)
        else
          GameTooltip:AddLine("  " .. o.text, 1, 1, 1)
        end
      end
    end
    if db.link ~= false then
      GameTooltip:AddLine(" ")
      GameTooltip:AddLine("Click to open in quest log.", 0.6, 0.6, 0.6)
    end
  else
    local done = id > 0 and C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted
      and C_QuestLog.IsQuestFlaggedCompleted(id)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(done and "Completed." or "Not in your quest log.", 0.6, 0.6, 0.6)
  end
  GameTooltip:Show()
  return true
end

----------------------------------------------------------------------------------------------
-- Click

-- a gold flash on the quest's row in the quest log list, so it's easy to spot
local flash
local function Flash(id)
  local pool = QuestScrollFrame and QuestScrollFrame.titleFramePool
  if not (pool and pool.EnumerateActive) then return end
  for row in pool:EnumerateActive() do
    if row.questID == id and row:IsVisible() then
      if not flash then
        flash = CreateFrame("Frame")
        flash:EnableMouse(false)
        flash.art = flash:CreateTexture(nil, "OVERLAY")
        flash.art:SetAllPoints()
        flash.art:SetColorTexture(1, 0.82, 0, 0.35)
        flash.pulse = flash:CreateAnimationGroup()
        local a = flash.pulse:CreateAnimation("Alpha")
        a:SetFromAlpha(1)
        a:SetToAlpha(0.15)
        a:SetDuration(0.5)
        flash.pulse:SetLooping("BOUNCE")
      end
      flash:SetParent(row)
      flash:ClearAllPoints()
      flash:SetAllPoints(row)
      flash:SetFrameLevel(row:GetFrameLevel() + 10)
      flash:Show()
      flash.pulse:Play()
      flash.stamp = GetTime()
      local stamp = flash.stamp
      C_Timer.After(4, function()
        if flash.stamp == stamp then
          flash.pulse:Stop()
          flash:Hide()
        end
      end)
      return
    end
  end
end

local omq -- OneMoreQuest's public interface, once it's loaded

local function Open(id, title)
  if not (id and id > 0 and OnQuest(id)) then
    Say((title or "That quest") .. " isn't in your quest log.")
    return false
  end
  -- OneMoreQuest replaces the quest log: open its own
  if not omq and OneMoreQuestAPI and OneMoreQuestAPI.GetInterface then
    local ok, api = pcall(OneMoreQuestAPI.GetInterface, 1, ADDON)
    omq = ok and api or nil
  end
  if omq and omq.OpenQuest then
    local ok, opened = pcall(omq.OpenQuest, id)
    if ok and opened then return true end
  end
  -- (opening it from addon code in controller mode taints the gamepad bindings on Forever)
  if InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled() then
    Say("Can't open the quest log from an addon in controller mode. Open it with your controller.")
    return false
  end
  if InCombatLockdown() then
    Say("The game doesn't let an addon open the quest log in combat. Click again after the fight.")
    return false
  end
  local C = C_QuestLog
  if C_Map and C_Map.OpenWorldMap and C and C.SetSelectedQuest then
    pcall(C.SetSelectedQuest, id)
    local map = GetQuestUiMapID and GetQuestUiMapID(id)
    if (not map or map == 0) and C.GetNextWaypoint then map = C.GetNextWaypoint(id) end
    if not map or map == 0 then map = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") end
    if not map or map == 0 then return false end
    if not pcall(C_Map.OpenWorldMap, map) then return false end
  elseif QuestMapFrame_OpenToQuestDetails then
    if not pcall(QuestMapFrame_OpenToQuestDetails, id) then return false end
  else
    return false
  end
  if ns.ModuleDB(MODULE).flash ~= false then
    C_Timer.After(0.2, function() pcall(Flash, id) end) -- once the list has been drawn
  end
  return true
end

local function OnLink(link)
  local id, title = Parse(link)
  if not id then return end
  local db = ns.ModuleDB(MODULE)
  if IsModifiedClick and IsModifiedClick("CHATLINK") then
    -- like shift-clicking a quest in the log: its link into the chat box
    if id == 0 then return end
    local quest = (GetQuestLink and GetQuestLink(id))
      or ("|cffffff00|Hquest:" .. id .. ":" .. Level(id) .. "|h[" .. title .. "]|h|r")
    local insert = (ChatFrameUtil and ChatFrameUtil.InsertLink) or ChatEdit_InsertLink
    if insert then insert(quest) end
    return
  end
  if db.enabled and db.link ~= false then Open(id, title) end
end

if EventRegistry and EventRegistry.RegisterCallback then
  EventRegistry:RegisterCallback("SetItemRef", function(_, link) OnLink(link) end)
elseif hooksecurefunc and SetItemRef then
  hooksecurefunc("SetItemRef", OnLink)
end

----------------------------------------------------------------------------------------------
-- /tte questlink [questID]: prints a sample "Quest accepted" line to try the link on, for that
-- quest or the first one in your log

ns.slash = ns.slash or {}
ns.slash.questlink = function(arg)
  local id = tonumber(arg or "")
  local C = C_QuestLog
  if not id and C and C.GetNumQuestLogEntries and C.GetInfo then
    for i = 1, C.GetNumQuestLogEntries() do
      local info = C.GetInfo(i)
      if info and not info.isHeader and info.questID and info.questID > 0 then
        id = info.questID
        break
      end
    end
  end
  local title = id and TitleOf(id)
  if not title then return Say("no quest found. Type /tte questlink and a quest ID from your log.") end
  DEFAULT_CHAT_FRAME:AddMessage(BEFORE .. ChatLink(id, title) .. AFTER, 1, 1, 0)
end
