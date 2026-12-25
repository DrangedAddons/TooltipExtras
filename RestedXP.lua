-- RestedXP: which RestedXP guide uses a quest, on quest item tooltips and in the quest log.
-- Reads RXPGuides' own tables (its addon table is the global RXP) and never writes to them.
-- RXP parses every guide in the background after login; each guide is indexed here once it has
-- its steps. For a quest, a guide is one of:
--   the current guide     from the step you're on: "Turn in, step 45", or passed
--   your route            guides its #next links lead to (later), or that lead to it (passed)
--   another guide         not on your route: its level range against your level
-- The answer is worked out on hover, so RXP's settings (group quests, dungeons) and your step
-- always count as they are now.
local ADDON, ns = ...

local GOLD, GREEN, BLUE = { 1, 0.82, 0 }, { 0.2, 1, 0.6 }, { 0.2, 0.8, 1 }
local GREY, ORANGE, WHITE = { 0.6, 0.6, 0.6 }, { 1, 0.6, 0.2 }, { 1, 1, 1 }

local MODULE = {
  key = "restedxp",
  category = "quests",
  label = "RestedXP guides",
  tip = "Whether a RestedXP guide uses a quest, and which one: still ahead of you, already passed, "
    .. "only in guides outside your route, or in no guide. Needs RestedXP Guides.",
  options = {
    { key = "items", label = "On quest items", default = true },
    { key = "log", label = "On quests in the quest log", default = true },
    { key = "marks", label = "Marks in the quest log list", default = true,
      tip = "RestedXP logo: still ahead in your guides. Grey logo: passed, or only in guides outside "
        .. "your route. Red cross: not in any guide." },
    { key = "others", label = "Also list guides outside your route", default = true },
  },
}
ns.AddModule(MODULE)

----------------------------------------------------------------------------------------------
-- The index

local byQuest = {} -- questID -> { [guide key] = { guide = guide, step, kind, step, kind, ... } }
local byItem = {}  -- itemID -> { [questID] = true }, from the guides' "collect these" lines
local seen = {}    -- RXP.guides index -> the guide table indexed
local version = 0  -- goes up when the index changes
local waiting = 0  -- guides RXP hasn't parsed yet

local KIND = { accept = "Accept", acceptmultiple = "Accept", acceptmap = "Accept", daily = "Accept",
  turnin = "Turn in", turninmultiple = "Turn in", dailyturnin = "Turn in", complete = "Do" }

local function Guides()
  local g = RXP and RXP.guides
  return type(g) == "table" and g or nil
end

local function Usable(guide)
  if type(guide) ~= "table" or guide.farm or guide.empty or not guide.key then return false end
  local ok, on = pcall(RXP.IsGuideActive, guide)
  return ok and on and true or false
end

-- fn(questID, kind) for every quest a step takes, does or hands in
local function StepQuests(step, guide, fn)
  for _, e in ipairs(step.elements or {}) do
    local kind = KIND[e.tag or ""]
    if kind then
      for _, q in ipairs(type(e.ids) == "table" and e.ids or { e.tag == "acceptmap" and e.id or e.questId }) do
        q = tonumber(q)
        if q then
          q = math.abs(q)
          fn(q, kind)
          -- quests RXP treats as the same one
          local mirror = guide.mirrorID and guide.mirrorID[q]
          for _, m in pairs(type(mirror) == "table" and mirror or {}) do
            if tonumber(m) and m ~= q then fn(tonumber(m), kind) end
          end
        end
      end
    end
  end
end

-- The guide an #include line names, as RXP looks it up. Third return: the range to include.
local function Included(include, from)
  if type(include) ~= "string" or include:sub(1, 1) == "*" then return nil end
  local group, name = include:match("(.-)%s*\\\\?%s*([^\\]+)")
  if not group then group, name = from.group, include end
  local base, first, last = name:match("(.-)@([^@%-]+)%-?([^@%-]*)$")
  name = base or name
  local padded = RXP.affix and name:gsub("^(%d)-(%d%d?)", RXP.affix) or name
  local alias = RXP.groupAlias and RXP.groupAlias[group]
  local guide
  for _, g in ipairs({ group, alias or group }) do
    for _, n in ipairs({ name, padded }) do
      guide = guide or RXP.GetGuideTable(g, n)
    end
  end
  if first == "" then first = nil end
  if last == "" then last = nil end
  return guide, first, last
end

-- Calls fn(step) for a guide's steps, included guides too. False when an included guide isn't
-- parsed yet.
local function Walk(guide, fn, first, last, inside)
  inside = inside or {}
  if inside[guide] then return true end
  if not guide.steps then return false end
  inside[guide] = true
  local whole = true
  local function Include(include)
    local g, a, b = Included(include, guide)
    if g and g ~= guide and not Walk(g, fn, a, b, inside) then whole = false end
  end
  if guide.include then Include(guide.include) end
  for _, step in ipairs(guide.steps) do
    local id = tostring(step.stepId)
    if first and (step.label == first or id == first) then first = nil end
    if not first then
      fn(step)
      if step.include then Include(step.include) end
      if last and (step.label == last or id == last) then break end
    end
  end
  inside[guide] = nil
  return whole
end

local function IndexGuide(guide)
  return Walk(guide, function(step)
    StepQuests(step, guide, function(q, kind)
      local t = byQuest[q]
      if not t then t = {}; byQuest[q] = t end
      local u = t[guide.key]
      if not u or u.guide ~= guide then u = { guide = guide }; t[guide.key] = u end
      u[#u + 1] = step
      u[#u + 1] = kind
    end)
    for _, e in ipairs(step.elements or {}) do
      local q = e.tag == "collect" and tonumber(e.questId)
      if q and q ~= 0 and tonumber(e.id) then
        local t = byItem[tonumber(e.id)]
        if not t then t = {}; byItem[tonumber(e.id)] = t end
        t[math.abs(q)] = true
      end
    end
  end)
end

local MarkRows -- the quest log list, below

-- Indexes guides parsed since the last look, a couple of milliseconds a frame.
local worker = CreateFrame("Frame")
worker:Hide()
local queue = {}
worker:SetScript("OnUpdate", function(self)
  local start = debugprofilestop()
  while #queue > 0 and debugprofilestop() - start < 2 do
    local index = table.remove(queue)
    local guide = Guides() and Guides()[index]
    if guide and guide.steps and seen[index] ~= guide then
      -- an include that isn't parsed yet: drop what was added and come back to it
      local ok, whole = pcall(IndexGuide, guide)
      if ok and not whole then
        for _, t in pairs(byQuest) do t[guide.key] = nil end
        waiting = waiting + 1
      else
        seen[index] = guide
      end
    end
  end
  if #queue == 0 then
    self:Hide()
    version = version + 1
    MarkRows()
  end
end)

local lastSync = -100
local function Sync()
  local guides = Guides()
  if not guides or worker:IsShown() or GetTime() - lastSync < 5 then return end
  lastSync = GetTime()
  -- an import swaps guides out: start over
  for index, guide in pairs(seen) do
    if guides[index] ~= guide then
      wipe(byQuest); wipe(byItem); wipe(seen)
      break
    end
  end
  waiting = 0
  for index, guide in pairs(guides) do
    if seen[index] ~= guide and Usable(guide) then
      if guide.steps then queue[#queue + 1] = index else waiting = waiting + 1 end
    end
  end
  if #queue > 0 then worker:Show() end
end

----------------------------------------------------------------------------------------------
-- Where a quest stands

local function CurrentGuide()
  local g = RXP and RXP.currentGuide
  return type(g) == "table" and g.steps and g.key and not g.empty and g or nil
end

local function CurrentStep()
  local ok, n = pcall(RXP.GetGuideProgress)
  return ok and tonumber(n) or 1
end

local function Next(guide)
  local links = guide.next
  if type(links) ~= "string" or links == "" then return nil end
  local ok, g = pcall(RXP.ResolveNextGuide, guide, links)
  return ok and type(g) == "table" and g or nil
end

-- The current guide's quests by step, and the guides after it. Kept while the guide is loaded.
local route = {}
local function Route()
  local cur = CurrentGuide()
  if route.guide ~= cur or route.version ~= version then
    route = { guide = cur, version = version, quests = {}, ahead = {}, behind = {} }
    if cur then
      for i, step in ipairs(cur.steps) do
        StepQuests(step, cur, function(q, kind)
          local t = route.quests[q]
          if not t then t = {}; route.quests[q] = t end
          t[#t + 1] = { i, kind }
        end)
      end
      local g, n = Next(cur), 0
      while g and g.key and g.key ~= cur.key and not route.ahead[g.key] and n < 200 do
        n = n + 1
        route.ahead[g.key] = n
        g = Next(g)
      end
    end
  end
  return route
end

-- whether guide's #next links lead to the current guide
local function Behind(r, guide)
  if not r.guide then return false end
  local known = r.behind[guide.key]
  if known ~= nil then return known end
  local g, been, found = guide, {}, false
  for _ = 1, 200 do
    if not g or not g.key or been[g.key] then break end
    been[g.key] = true
    g = Next(g)
    if g and g.key == r.guide.key then found = true break end
  end
  r.behind[guide.key] = found
  return found
end

local function Plain(s)
  return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

local function GuideName(guide)
  local ok, name = pcall(RXP.GetGuideName, guide)
  return Plain(ok and name or guide.displayname or guide.name)
end

-- "Speedrun Guide", "Dungeon Quests": which set of guides it belongs to
local function SetName(guide)
  local sub = Plain(guide.subgroup):gsub("%s*%d+%-%d+$", "")
  if sub ~= "" then return sub end
  return (Plain(guide.group):gsub("^%W+", ""):gsub("^RestedXP ", ""):gsub("^RXP ", ""):gsub("^Forever ", "")
    :gsub(" %([AH]%)$", ""))
end

local function Levels(guide)
  for _, s in ipairs({ GuideName(guide), Plain(guide.name), Plain(guide.subgroup) }) do
    local lo, hi = s:match("^(%d+)%-(%d+)")
    if not lo then lo, hi = s:match("(%d+)%-(%d+)$") end
    if lo then return tonumber(lo), tonumber(hi) end
  end
end

-- Whether the guide shows you this step. Group quests count either way (RXP marks them itself);
-- so do steps hidden because you've outlevelled them, which come back as the second value.
local function Shown(step, guide)
  local ok, on = pcall(RXP.IsStepShown, step, guide, "GroupCheck", "LevelCheck")
  if not ok or not on then return false end
  local ok2, inLevel = pcall(RXP.stepLogic.LevelCheck, step)
  return true, ok2 and not inLevel
end

-- What the guides say about a set of quest IDs (one quest: Questie can hold several IDs for it).
-- Returns { state, lines = { { left, right, colour } } }; state is "ahead", "skip" (ahead, but only
-- in guides below your level), "passed", "other", "none" or "loading".
local function Look(ids)
  local r = Route()
  local level = UnitLevel("player")
  local step = r.guide and CurrentStep() or 1
  local ahead, passed, others, foreign, had = {}, {}, {}, {}, {}
  local skipped = true -- every guide ahead is below your level

  if r.guide then
    local first, any
    for _, q in ipairs(ids) do
      for _, u in ipairs(r.quests[q] or {}) do
        any = true
        local taken = u[2] == "Accept" and ns.OnQuest(q)
        if u[1] >= step and not taken and (not first or u[1] < first[1]) then first = u end
      end
    end
    if any then
      had[r.guide.key] = true
      local name = GuideName(r.guide) .. " (current)"
      if first then
        skipped = false
        ahead[1] = { name, first[2] .. ", step " .. first[1], GREEN, 0 }
      else
        passed[1] = { name, "Passed", GREY, 0 }
      end
    end
  end

  for _, q in ipairs(ids) do
    for key, u in pairs(byQuest[q] or {}) do
      local guide = u.guide
      if not had[key] and Usable(guide) then
        local on, outlevelled = false, true
        for i = 1, #u, 2 do
          local s, over = Shown(u[i], guide)
          if s then on = true; outlevelled = outlevelled and over end
        end
        if on then
          had[key] = true
          local lo, hi = Levels(guide)
          local below = outlevelled or (hi and hi < level)
          local place = r.ahead[key]
          if guide.lowPrio and not place then
            -- meant for another race or class: only worth naming when nothing else has the quest
            foreign[#foreign + 1] = { GuideName(guide) .. " (" .. SetName(guide) .. ")",
              "For other characters", GREY, lo or 0 }
          elseif place then
            skipped = skipped and below
            ahead[#ahead + 1] = { GuideName(guide), below and "Later, below your level" or "Later",
              below and GOLD or GREEN, place }
          elseif Behind(r, guide) then
            passed[#passed + 1] = { GuideName(guide), "Passed", GREY, -(lo or 0) }
          else
            others[#others + 1] = { GuideName(guide) .. " (" .. SetName(guide) .. ")",
              below and "Below your level" or (lo and lo > level) and "Above your level" or "Your level",
              below and GREY or BLUE, lo or 0, below = below }
          end
        end
      end
    end
  end

  local function Order(a, b)
    if a[4] ~= b[4] then return a[4] < b[4] end
    return a[1] < b[1]
  end
  table.sort(ahead, Order)
  table.sort(passed, Order)
  table.sort(others, Order)
  table.sort(foreign, Order)

  local out = { lines = {} }
  local function Add(list)
    for _, l in ipairs(list) do out.lines[#out.lines + 1] = l end
  end
  local onRoute = #ahead > 0 or #passed > 0
  if #ahead > 0 then
    out.state = skipped and "skip" or "ahead"
    Add(ahead)
  elseif #passed > 0 then
    out.state = "passed"
    Add(passed)
  elseif #others > 0 then
    out.state = "other"
    Add(others)
  elseif #foreign > 0 then
    out.state = "other"
    Add(foreign)
  else
    out.state = (waiting > 0 or worker:IsShown() or version == 0) and "loading" or "none"
  end
  -- the same quest in other sets of guides, leaving out the ones you've outlevelled
  if onRoute and ns.ModuleDB(MODULE).others ~= false then
    for _, l in ipairs(others) do
      if not l.below then out.lines[#out.lines + 1] = l end
    end
  end
  return out
end

local VERDICT = {
  ahead = { "Still ahead", GREEN },
  skip = { "Ahead, may be skipped", GOLD },
  passed = { "Already passed", GREY },
  other = { "Not on your route", BLUE },
  none = { "Not in any guide", ORANGE },
  loading = { "Reading guides...", GREY },
}

local function Row(tooltip, left, right, lc, rc)
  tooltip:AddDoubleLine(left, right, lc[1], lc[2], lc[3], rc[1], rc[2], rc[3])
end

-- quests: { { name, ids = { questID, ... } }, ... }
local function Draw(tooltip, quests)
  local one = #quests == 1
  if not one then tooltip:AddLine("RestedXP", GOLD[1], GOLD[2], GOLD[3]) end
  for _, quest in ipairs(quests) do
    local v = VERDICT[quest.look.state]
    Row(tooltip, one and "RestedXP" or "  " .. quest.name, v[1], one and GOLD or WHITE, v[2])
    for _, l in ipairs(quest.look.lines) do
      Row(tooltip, (one and "  " or "    ") .. l[1], l[2], l[3] == GREY and GREY or WHITE, l[3])
    end
  end
end

----------------------------------------------------------------------------------------------
-- Items

MODULE.OnItem = function(tooltip, id, db)
  if db.items == false or not Guides() then return false end
  Sync()
  -- Quest items: every quest you could still do with it. Other items (cloth, murloc eyes): quests
  -- in your log, and what a guide still ahead of you has you collect it for.
  local open, questItem = ns.QuestsForItem(tooltip, id)
  local list, by = {}, {}
  local function Add(q, onlyAhead)
    local name = ns.QuestName(q)
    local e = by[name]
    if not e then
      e = { name = name, ids = {}, onlyAhead = true }
      by[name] = e
      list[#list + 1] = e
    end
    for _, have in ipairs(e.ids) do
      if have == q then return end
    end
    e.ids[#e.ids + 1] = q
    e.onlyAhead = e.onlyAhead and onlyAhead
  end
  for _, q in ipairs(open) do Add(q, false) end
  for q in pairs(byItem[id] or {}) do
    if ns.QuestOpen(q) then Add(q, not questItem) end
  end
  local quests = {}
  for _, e in ipairs(list) do
    e.look = Look(e.ids)
    if not e.onlyAhead or e.look.state == "ahead" or e.look.state == "skip" then quests[#quests + 1] = e end
  end
  if #quests == 0 then return false end
  table.sort(quests, function(a, b) return a.name < b.name end)
  Draw(tooltip, quests)
  return true
end

----------------------------------------------------------------------------------------------
-- The quest log

local function Readable(v)
  return type(v) == "number" and not (issecretvalue and issecretvalue(v))
end

local function OnLogEnter(_, _, questID)
  local db = ns.ModuleDB(MODULE)
  if not db.enabled or db.log == false or not Guides() or not Readable(questID) then return end
  Sync()
  GameTooltip:AddLine(" ")
  Draw(GameTooltip, { { ids = { questID }, look = Look({ questID }) } })
  GameTooltip:Show()
end

local LOGO = "Interface\\AddOns\\RXPGuides\\Textures\\rxp_logo-64"
local CROSS = "Interface\\RaidFrame\\ReadyCheck-NotReady"
local marks = setmetatable({}, { __mode = "k" }) -- quest log row -> its mark

local function Mark(row, state)
  local mark = marks[row]
  if not state or state == "loading" then
    if mark then mark:Hide() end
    return
  end
  if not mark then
    -- on the corner of the round quest icon left of the title; no mouse, so clicks and the
    -- row's own hover go through
    mark = CreateFrame("Frame", nil, row)
    mark:SetSize(13, 13)
    mark:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -15)
    mark:EnableMouse(false)
    mark.art = mark:CreateTexture(nil, "OVERLAY")
    mark.art:SetAllPoints()
    marks[row] = mark
  end
  mark:SetFrameLevel(row:GetFrameLevel() + 20)
  mark.art:SetTexture(state == "none" and CROSS or LOGO)
  local grey = state == "passed" or state == "other"
  mark.art:SetDesaturated(grey)
  mark.art:SetAlpha(grey and 0.7 or 1)
  mark:Show()
end

function MarkRows()
  local pool = QuestScrollFrame and QuestScrollFrame.titleFramePool
  if not pool or not Guides() or not QuestScrollFrame:IsVisible() then return end
  local db = ns.ModuleDB(MODULE)
  local on = db.enabled and db.marks ~= false
  for row in pool:EnumerateActive() do
    local q = row.questID
    Mark(row, on and Readable(q) and Look({ q }).state or nil)
  end
end

local hooked
local function HookLog()
  if hooked or not QuestLogQuests_Update or not EventRegistry then return end
  hooked = true
  EventRegistry:RegisterCallback("QuestMapLogTitleButton.OnEnter", OnLogEnter, MODULE)
  hooksecurefunc("QuestLogQuests_Update", function()
    if not Guides() then return end
    Sync()
    local ok, err = pcall(MarkRows)
    if not ok and not MODULE.failed then
      MODULE.failed = true
      print("|cff33ff99TooltipExtras|r: quest log marks failed: " .. tostring(err))
    end
  end)
end

-- /tte rxp [questID]: what's indexed, and what it says about a quest
ns.slash = ns.slash or {}
ns.slash.rxp = function(arg)
  local p = "|cff33ff99TooltipExtras|r RestedXP: "
  if not Guides() then print(p .. "RestedXP Guides isn't loaded") return end
  Sync()
  local n, quests = 0, 0
  for _ in pairs(seen) do n = n + 1 end
  for _ in pairs(byQuest) do quests = quests + 1 end
  local cur = CurrentGuide()
  print(p .. n .. " guides read, " .. waiting .. " waiting, " .. quests .. " quests; current: "
    .. (cur and (GuideName(cur) .. " step " .. CurrentStep()) or "none"))
  local q = tonumber(arg or "")
  if q then
    local look = Look({ q })
    print(p .. ns.QuestName(q) .. ": " .. VERDICT[look.state][1])
    for _, l in ipairs(look.lines) do print("  " .. l[1] .. ": " .. l[2]) end
  end
end

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", function()
  HookLog()
  if not RXP then return end
  -- RXP parses a guide or a few at a time; look in until they're all here, 10 minutes at most.
  -- Hovers and quest log updates look too, so nothing is missed after that.
  local looks = 0
  local function Look5()
    looks = looks + 1
    Sync()
    if looks < 120 and (waiting > 0 or worker:IsShown() or version == 0) then C_Timer.After(5, Look5) end
  end
  C_Timer.After(10, Look5)
end)
