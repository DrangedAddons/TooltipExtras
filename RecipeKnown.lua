-- Who can use a recipe: on a recipe item, each of your characters with its profession: knows it,
-- can learn it now, or what is still missing (skill, specialization, character level).
--
-- The game only answers for the character you're on, so each one is written down when it logs in,
-- in TooltipExtrasDB.characters[GUID] (account-wide: the point is to see the others):
--   { name, class, lines = { [skill line] = { rank, cap } }, known = { [spell] = skill line },
--     specs = { [spell] = true }, level }
-- Known recipes come from the spellbook check (IsPlayerSpell, no window needed), from your own
-- profession window when it's open, and from the game's "learned a recipe" event.
-- RecipeItems.lua has each recipe item's spell and requirements.
local ADDON, ns = ...

local MODULE = {
  key = "recipeknown",
  category = "professions",
  subcategory = "All professions",
  label = "Recipes: your characters",
  tip = "On a recipe: which of your characters know it, which can learn it now, and which have the "
    .. "profession but need more skill. Log in to each character once so it's listed.",
  options = {
    { key = "known", label = "Characters who know it", default = true },
    { key = "can", label = "Characters who can learn it", default = true },
    { key = "low", label = "Characters who can't learn it yet", default = true,
      tip = "They have the profession but need more skill, a specialization or a higher level." },
    { key = "none", label = "Say when nobody has the profession", default = true },
  },
}
ns.AddModule(MODULE)

-- Forever has its own copy of each profession's skill line; both mean the same profession
local PARENT = { [2937] = 171, [2938] = 164, [2939] = 185, [2940] = 333, [2941] = 202, [2942] = 129,
  [2943] = 356, [2944] = 182, [2945] = 165, [2946] = 186, [2947] = 393, [2948] = 197 }
local NAMES = { [129] = "First Aid", [164] = "Blacksmithing", [165] = "Leatherworking", [171] = "Alchemy",
  [182] = "Herbalism", [185] = "Cooking", [186] = "Mining", [197] = "Tailoring", [202] = "Engineering",
  [333] = "Enchanting", [356] = "Fishing", [393] = "Skinning" }

-- item -> { line, spell, skill, spec, level, cap }; spell -> line. Built on first use.
local items, spells
local function Load()
  if items then return end
  items, spells = {}, {}
  for line, rows in pairs(ns.RecipeItems) do
    for _, row in ipairs(rows) do
      for entry in row:gmatch("%S+") do
        local f = {}
        for v in (entry .. ":"):gmatch("([^:]*):") do f[#f + 1] = tonumber(v) or 0 end
        items[f[1]] = { line = line, spell = f[2], skill = f[3] or 0, spec = f[4] or 0,
          level = f[5] or 0, cap = f[6] or 0 }
        if f[2] > 0 then spells[f[2]] = line end
      end
    end
  end
end

----------------------------------------------------------------------------------------------
-- Writing down the character you're on

local function Characters()
  TooltipExtrasDB = TooltipExtrasDB or {}
  if type(TooltipExtrasDB.characters) ~= "table" then TooltipExtrasDB.characters = {} end
  return TooltipExtrasDB.characters
end

local function Me()
  local guid = UnitGUID("player")
  if type(guid) ~= "string" then return nil end
  local all = Characters()
  local c = all[guid]
  if type(c) ~= "table" then
    c = { lines = {}, known = {}, specs = {} }
    all[guid] = c
  end
  return c, guid
end

local function Knows(spell)
  if not IsPlayerSpell then return false end
  local ok, yes = pcall(IsPlayerSpell, spell)
  return ok and yes == true
end

local function ReadLines()
  local lines, any = {}, false
  if not (GetProfessions and GetProfessionInfo) then return lines, any end
  local list = { GetProfessions() }
  for i = 1, 6 do -- (empty slots are nil)
    if list[i] then
      local _, _, rank, cap, _, _, line = GetProfessionInfo(list[i])
      line = PARENT[line] or line
      if line and NAMES[line] then
        lines[line] = { rank or 0, cap or 0 }
        any = true
      end
    end
  end
  return lines, any
end

-- settled: long enough after login that "no professions" is the real answer
local settled = false
local function Scan()
  local c = Me()
  if not c then return end
  Load()
  local name, surname = UnitName("player")
  c.name = (surname and surname ~= "") and (name .. " " .. surname) or name
  c.class = select(2, UnitClass("player"))
  c.level = UnitLevel("player")
  local lines, any = ReadLines()
  if not (any or settled) then return end
  c.lines = lines
  if settled then -- (a list read too early can be missing a profession)
    for spell, line in pairs(c.known) do
      if not lines[line] then c.known[spell] = nil end -- dropped the profession
    end
  end
  for spell, line in pairs(spells) do
    if lines[line] and not c.known[spell] and Knows(spell) then c.known[spell] = line end
  end
  c.specs = {}
  for spec in pairs(ns.RecipeSpecs) do
    if Knows(spec) then c.specs[spec] = true end
  end
end

-- your own open profession window, not a linked or guild one
local function ScanWindow()
  local T = C_TradeSkillUI
  if not (T and T.GetAllRecipeIDs and T.GetRecipeInfo) then return end
  for _, other in ipairs({ "IsTradeSkillLinked", "IsTradeSkillGuild", "IsTradeSkillGuildMember", "IsNPCCrafting" }) do
    if T[other] and T[other]() then return end
  end
  local c = Me()
  if not c then return end
  Load()
  for _, spell in ipairs(T.GetAllRecipeIDs() or {}) do
    if spells[spell] and not c.known[spell] then
      local info = T.GetRecipeInfo(spell)
      if info and info.learned then c.known[spell] = spells[spell] end
    end
  end
end

-- one pass a second at most, however many events come in
local queued, window = false, false
local function Queue(withWindow)
  window = window or withWindow
  if queued then return end
  queued = true
  C_Timer.After(1, function()
    queued = false
    pcall(Scan)
    if window then
      window = false
      pcall(ScanWindow)
    end
  end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
for _, e in ipairs({ "SKILL_LINES_CHANGED", "TRADE_SKILL_LIST_UPDATE", "NEW_RECIPE_LEARNED", "PLAYER_LEVEL_UP",
  "LEARNED_SPELL_IN_TAB", "LEARNED_SPELL_IN_SKILL_LINE" }) do
  pcall(events.RegisterEvent, events, e)
end
events:SetScript("OnEvent", function(_, event, spell)
  if event == "PLAYER_LOGIN" then
    C_Timer.After(15, function() settled = true; Queue() end)
  elseif event == "NEW_RECIPE_LEARNED" then
    Load()
    local c = spells[spell] and Me()
    if c then c.known[spell] = spells[spell] end
  end
  Queue(event == "TRADE_SKILL_LIST_UPDATE")
end)

----------------------------------------------------------------------------------------------
-- The lines

local function SpecName(spec)
  local ok, name = pcall(function() return C_Spell.GetSpellName(spec) end)
  return ok and name or ns.RecipeSpecs[spec]
end

-- order in the list, text, colour
local function State(c, r)
  local line = c.lines[r.line]
  if not line then return nil end
  if (r.spell > 0 and c.known[r.spell]) or (r.cap > 0 and line[2] >= r.cap) then
    return "known", "Knows it", 0.2, 1, 0.6
  end
  local need = {}
  if line[1] < r.skill then need[#need + 1] = "skill " .. r.skill .. " (has " .. line[1] .. ")" end
  if r.spec > 0 and not c.specs[r.spec] then need[#need + 1] = SpecName(r.spec) end
  if (c.level or 0) < r.level then need[#need + 1] = "level " .. r.level .. " (is " .. (c.level or 0) .. ")" end
  if #need > 0 then return "low", "Needs " .. table.concat(need, ", "), 1, 0.55, 0.2 end
  return "can", "Can learn now (skill " .. line[1] .. ")", 1, 0.82, 0
end

local ORDER = { can = 1, low = 2, known = 3 }

MODULE.OnItem = function(tooltip, id, db)
  Load()
  local r = items[id]
  if not r then return false end
  local me = UnitGUID("player")
  local rows, have = {}, false
  for guid, c in pairs(Characters()) do
    local kind, text, red, green, blue = State(c, r)
    if kind then
      have = true
      if db[kind] ~= false then
        rows[#rows + 1] = { name = c.name or "?", class = c.class, me = guid == me, order = ORDER[kind],
          rank = c.lines[r.line][1], text = text, r = red, g = green, b = blue }
      end
    end
  end
  if #rows == 0 and (have or db.none == false) then return false end
  local need = NAMES[r.line] .. (r.skill > 1 and (" " .. r.skill) or "")
  tooltip:AddLine(" ")
  if #rows == 0 then
    tooltip:AddDoubleLine("Your characters", "None with " .. NAMES[r.line], 1, 0.82, 0, 0.6, 0.6, 0.6)
    return true
  end
  table.sort(rows, function(a, b)
    if a.order ~= b.order then return a.order < b.order end
    if a.rank ~= b.rank then return a.rank > b.rank end
    return a.name < b.name
  end)
  tooltip:AddDoubleLine("Your characters", need, 1, 0.82, 0, 0.6, 0.6, 0.6)
  for _, row in ipairs(rows) do
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[row.class]
    tooltip:AddDoubleLine("  " .. row.name .. (row.me and " |cff999999(you)|r" or ""), row.text,
      c and c.r or 1, c and c.g or 1, c and c.b or 1, row.r, row.g, row.b)
  end
  return true
end

----------------------------------------------------------------------------------------------
-- /tte chars: who is written down. /tte forget <name>: drop one (deleted or renamed).

local function Say(text) print("|cff33ff99TooltipExtras|r: " .. text) end

ns.slash = ns.slash or {}
ns.slash.chars = function()
  pcall(Scan)
  local list = {}
  for _, c in pairs(Characters()) do
    local parts, n = {}, 0
    for line, v in pairs(c.lines) do parts[#parts + 1] = NAMES[line] .. " " .. v[1] end
    for _ in pairs(c.known) do n = n + 1 end
    table.sort(parts)
    list[#list + 1] = (c.name or "?") .. ": " .. (#parts > 0 and table.concat(parts, ", ") or "no professions")
      .. ". " .. n .. " recipes from items known."
  end
  table.sort(list)
  Say(#list == 0 and "no characters yet." or (#list .. " characters:"))
  for _, text in ipairs(list) do print("  " .. text) end
end
ns.slash.forget = function(arg)
  local want = (arg or ""):lower()
  if want == "" then return Say("type /tte forget and the character's name.") end
  local gone
  for guid, c in pairs(Characters()) do
    if (c.name or ""):lower() == want then
      Characters()[guid] = nil
      gone = c.name
    end
  end
  Say(gone and (gone .. " forgotten.") or ("no character called " .. arg .. ". /tte chars lists them."))
end
