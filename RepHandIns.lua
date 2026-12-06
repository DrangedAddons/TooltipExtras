-- Repeatable rep hand-ins: hover one of the items to see the faction's rep bar (filled to where
-- you are, paler to where the ones you own get you), then for each hand-in item how many you
-- have and how many more it takes to reach each standing above yours, with the hand-ins in
-- grey. Items that can be traded get a second row: what the rest would cost to buy.
-- WoW Forever values from Wowhead's Forever quest pages (rep per hand-in):
--   Timbermaw Hold (576)
--     Feathers for Grazle / Nafien (8466, 8467): 5 Deadwood Headdress Feather, 50
--     Beads for Salfa (8469): 5 Winterfall Spirit Beads, 50
--     Legashi Horns (86747, Ekkal, Azshara): 5 Severed Legashi Horn, 100
--     Blackmaw Pouches (96246, Ekkal): 5 Blackmaw Pouch, 100. Pouches trade, the rest bind.
--   Barkskin Burrow (2747)
--     Beads for Brerufa (93925): 8 Deadwood Tribal Beads, 150
--     Ceremonial Mastic (269025): "permanently increases" Barkskin rep, 150 a use from client
--       data (bald.gg's guide; Wowhead doesn't list the amount). Unused ones count as rep you
--       already have, like the Argent Dawn Valor Token.
--   Magram (93) / Gelkis (92) Clan Centaur
--     Economic Warfare (92811 Gorhak / 92812 Molkar): 5 Carved Centaur Totem, 750, repeatable
--       to Exalted (Wowhead comment). Totems trade. Both clans take the same totem, so a totem
--       shows the clan you stand higher with (both when level).
--   Kirin Tor (2740)
--     More Unstable Magic (96602, Dalaran): 5 Mote of Unstable Magic, 150 and 65 silver. Only
--       offered below Honored (Wowhead comments), so the last hand-in can carry you a little
--       past 9,000 and nothing counts beyond it. Motes trade.
-- The others list no rep cap for Forever and are counted to Exalted.
-- Rep bonuses: ns.RepMultiplier (Diplomat, rep buffs).
local ADDON, ns = ...

-- id, count per hand-in, rep per hand-in, short row name, tradable (priced)
local FACTIONS = {
  {
    key = "timbermaw", faction = 576, name = "Timbermaw Hold",
    items = {
      { id = 21377, count = 5, rep = 50, short = "Feathers" },
      { id = 21383, count = 5, rep = 50, short = "Spirit Beads" },
      { id = 235256, count = 5, rep = 100, short = "Legashi Horns" },
      { id = 273050, count = 5, rep = 100, short = "Blackmaw Pouches", buy = true },
    },
  },
  {
    key = "barkskin", faction = 2747, name = "Barkskin Burrow",
    items = {
      { id = 263439, count = 8, rep = 150, short = "Tribal Beads" },
    },
    uses = { { id = 269025, rep = 150, name = "Ceremonial Mastic" } },
  },
  {
    key = "centaur", faction = 93, name = "Magram Clan Centaur",
    items = { { id = 254432, count = 5, rep = 750, short = "Centaur Totems", buy = true } },
  },
  {
    key = "centaur", faction = 92, name = "Gelkis Clan Centaur",
    items = { { id = 254432, count = 5, rep = 750, short = "Centaur Totems", buy = true } },
  },
  {
    key = "kirintor", faction = 2740, name = "Kirin Tor",
    cap = 9000, capName = "Honored", -- the quest is offered only below this
    items = { { id = 274964, count = 5, rep = 150, short = "Motes", buy = true } },
  },
}

local MODULE = {
  key = "rephandins",
  category = "reputation",
  label = "Rep hand-in items",
  tip = "Hover a repeatable rep hand-in item (Timbermaw, Barkskin Burrow, the centaur clans, Kirin Tor up to Honored): the faction's rep bar, how many you have, and how "
    .. "many more of each hand-in item it takes to reach each standing above yours (hand-ins in "
    .. "grey). Items you can trade also show what the rest would cost on the auction house. "
    .. "Diplomat in the Legacy Tree (+2% a rank) and rep buffs count.",
  options = {
    { key = "timbermaw", label = "Timbermaw Hold: feathers, beads, Legashi horns, Blackmaw pouches", default = true },
    { key = "barkskin", label = "Barkskin Burrow: Deadwood Tribal Beads, Ceremonial Mastic", default = true },
    { key = "centaur", label = "Magram and Gelkis: Carved Centaur Totems", default = true },
    { key = "kirintor", label = "Kirin Tor: Mote of Unstable Magic (up to Honored)", default = true },
  },
}
ns.AddModule(MODULE)

-- itemID -> { faction, ... }
local BY_ITEM = {}
for _, f in ipairs(FACTIONS) do
  local function add(id)
    BY_ITEM[id] = BY_ITEM[id] or {}
    table.insert(BY_ITEM[id], f)
  end
  for _, it in ipairs(f.items) do add(it.id) end
  for _, u in ipairs(f.uses or {}) do add(u.id) end
end

local function Rep(faction)
  if C_Reputation and C_Reputation.GetFactionDataByID then
    local ok, d = pcall(C_Reputation.GetFactionDataByID, faction)
    if ok and type(d) == "table" and d.name and d.name ~= "" then return d.name, d.currentStanding end
  end
  if GetFactionInfoByID then
    local name, _, _, _, _, value = GetFactionInfoByID(faction)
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

-- bags and bank together: all of it can be handed in after a bank trip
local function Owned(id)
  local get = C_Item and C_Item.GetItemCount or GetItemCount
  return get and get(id, true) or 0
end

local GREY = "|cff808080"

-- rep with unused rep items counted, and their rep
local function WithUses(f, rep, mult)
  local extra = 0
  for _, u in ipairs(f.uses or {}) do extra = extra + Owned(u.id) * u.rep * mult end
  return rep + extra, extra
end

-- rep after handing in every item you own; with a cap, hand-ins stop once you reach it
local function Project(f, at, mult)
  local r = at
  for _, it in ipairs(f.items) do
    local n = math.floor(Owned(it.id) / it.count)
    local per = it.rep * mult
    if f.cap then
      n = r < f.cap and math.min(n, math.ceil((f.cap - r) / per)) or 0
    end
    r = r + n * per
  end
  return r
end

-- The standings above rep, at most four: the next three and the last (Exalted, or the cap).
local function Targets(rep, cap)
  local list = {}
  for _, s in ipairs(ns.STANDING_STEPS) do
    if s[2] > rep and (not cap or s[2] <= cap) then list[#list + 1] = s end
  end
  while #list > 4 do table.remove(list, #list - 1) end
  return list
end

-- "%d (%d)": items, grey hand-ins
local function Cell(items, handins)
  return Commas(items) .. GREY .. " (" .. Commas(handins) .. ")|r"
end

local function Draw(tooltip, f, mult, hovered)
  local name, rep = Rep(f.faction)
  if not (name and rep) then return false end
  local at, extra = WithUses(f, rep, mult)
  local proj = Project(f, at, mult)

  tooltip:AddLine(" ")
  if not ns.RepHeader(tooltip, name, rep, proj) then return true end
  if extra > 0 then
    for _, u in ipairs(f.uses) do
      local n = Owned(u.id)
      if n > 0 then
        tooltip:AddLine(GREY .. Commas(n) .. " unused " .. (ns.ItemName(u.id) or u.name) .. ": "
          .. Commas(math.floor(n * u.rep * mult)) .. " rep|r")
      end
    end
  end

  if f.cap and at >= f.cap then
    tooltip:AddLine(GREY .. "No more hand-ins: the quest stops at " .. f.capName .. ".|r")
    return true
  end

  local cols = Targets(rep, f.cap)
  local heads = { "Have" }
  for _, s in ipairs(cols) do heads[#heads + 1] = s[1] end

  -- rows: { label, texts, colors, labelColor }
  local rows = {}
  local white, green, gold = { 1, 1, 1 }, { 0.2, 1, 0.2 }, { 1, 0.82, 0 }
  for _, it in ipairs(f.items) do
    local have = Owned(it.id)
    local texts, colors = { Commas(have) }, { white }
    local cost, costColors = { "" }, { white }
    local each = it.buy and ns.BuyPrice(it.id)
    local per = it.rep * mult
    for _, s in ipairs(cols) do
      if proj >= s[2] then
        texts[#texts + 1], colors[#colors + 1] = "done", green
        cost[#cost + 1], costColors[#costColors + 1] = "", white
      else
        -- hand-ins past yours; the few left over from yours go towards the first of them
        local n = math.ceil((s[2] - proj) / per)
        local need = math.max(0, n * it.count - have % it.count)
        texts[#texts + 1], colors[#colors + 1] = Cell(need, n), white
        cost[#cost + 1] = each and ns.Money(each * need) or ""
        costColors[#costColors + 1] = white
      end
    end
    local label = it.short
    rows[#rows + 1] = { label, texts, colors, it.id == hovered and gold or white }
    if it.buy then
      if each then
        rows[#rows + 1] = { "  " .. GREY .. "to buy|r", cost, costColors, white }
      else
        rows[#rows + 1] = { "  " .. GREY .. "to buy: no AH price|r", {}, {}, white }
      end
    end
  end

  -- column widths from every value in them, so the numbers line up
  local samples = {}
  for c = 1, #heads do
    samples[c] = { heads[c] }
    for _, r in ipairs(rows) do samples[c][#samples[c] + 1] = r[2][c] or "" end
  end
  local grey = {}
  for c = 1, #heads do grey[c] = { 0.6, 0.6, 0.6 } end
  ns.TextLine(tooltip, GREY .. "items (hand-ins)|r", heads, samples, 1, 1, 1, grey)
  for _, r in ipairs(rows) do
    ns.TextLine(tooltip, r[1], r[2], samples, r[4][1], r[4][2], r[4][3], r[3])
  end

  -- what one hand-in is: "5 for 50 rep"; items sharing it are listed together
  local groups, order = {}, {}
  for _, it in ipairs(f.items) do
    local k = it.count .. ":" .. it.rep
    if not groups[k] then
      groups[k] = { count = it.count, rep = it.rep, names = {} }
      order[#order + 1] = k
    end
    table.insert(groups[k].names, it.short)
  end
  local parts = {}
  for _, k in ipairs(order) do
    local g = groups[k]
    local rep1 = (string.format("%.1f", g.rep * mult):gsub("%.0$", ""))
    parts[#parts + 1] = table.concat(g.names, ", ") .. ": " .. g.count .. " for " .. rep1 .. " rep"
  end
  for _, p in ipairs(parts) do tooltip:AddLine(GREY .. "Per hand-in: " .. p .. "|r") end
  if f.cap then tooltip:AddLine(GREY .. "Offered until " .. f.capName .. ".|r") end
  return true
end

MODULE.OnItem = function(tooltip, id, db)
  local list = BY_ITEM[id]
  if not list then return false end
  local mult = ns.RepMultiplier()
  -- shared items (the centaur totem): the faction you stand higher with, both when level
  local shown, best = {}, nil
  for _, f in ipairs(list) do
    if db[f.key] ~= false then
      local _, rep = Rep(f.faction)
      if rep then
        if not best or rep > best then best, shown = rep, { f }
        elseif rep == best then shown[#shown + 1] = f end
      end
    end
  end
  local added = false
  for _, f in ipairs(shown) do
    if Draw(tooltip, f, mult, id) then added = true end
  end
  return added
end
