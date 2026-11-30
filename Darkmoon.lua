-- Darkmoon Faire: hover a ticket turn-in NPC to see its hand-ins ranked by what a ticket costs.
-- Each hand-in costs the AH price of the items, or, when this character knows the recipe and
-- crafting is cheaper, the cost of the materials (AH or vendor price). Craftable rows are tagged.
-- Cheapest is green with "<< best". Buying, so no AH cut.
-- Hand-ins are classic's (Forever matches): count of item -> tickets.
local ADDON, ns = ...

-- Recipes for the craftable hand-ins (Forever's, from CraftRoute's data).
-- itemID -> { spell = recipe spell ID, makes = items per craft, { {reagentID, count}, ... } }
local RECIPES = {
  [3240] = { spell = 3116, { 2836, 1 } },                                     -- Coarse Weightstone
  [3486] = { spell = 3337, { 2838, 3 } },                                     -- Heavy Grinding Stone
  [3835] = { spell = 3501, { 3575, 6 }, { 2605, 1 } },                        -- Green Iron Bracers
  [7945] = { spell = 10001, { 3860, 16 }, { 7971, 1 }, { 1210, 4 }, { 7966, 1 }, { 4304, 2 } }, -- Big Black Mace
  [12644] = { spell = 16639, { 12365, 4 } },                                  -- Dense Grinding Stone
  [4363] = { spell = 3926, { 4359, 2 }, { 2840, 1 }, { 2589, 2 } },           -- Copper Modulator
  [4375] = { spell = 3942, { 2841, 2 }, { 2592, 1 } },                        -- Whirring Bronze Gizmo
  [9313] = { spell = 23068, makes = 3, { 4377, 1 }, { 4234, 1 } },            -- Green Firework
  [11590] = { spell = 15255, { 3860, 1 }, { 4338, 1 }, { 10505, 1 } },        -- Mechanical Repair Kit
  [15994] = { spell = 19791, { 12359, 3 }, { 14047, 1 } },                    -- Thorium Widget
  [2309] = { spell = 2161, { 2318, 8 }, { 2320, 5 } },                        -- Embossed Leather Boots
  [2314] = { spell = 2166, { 2319, 10 }, { 4231, 2 }, { 2321, 2 } },          -- Toughened Leather Armor
  [5739] = { spell = 6661, { 4234, 14 }, { 2321, 2 }, { 7071, 1 } },          -- Barbaric Harness
  [8185] = { spell = 10556, { 4304, 14 }, { 8167, 28 }, { 8343, 1 } },        -- Turtle Scale Leggings
  [15564] = { spell = 19058, { 8170, 5 } },                                   -- Rugged Armor Kit
}

-- npcID -> { { itemID, count, tickets, name until the item name loads }, ... }
local NPCS = {
  [14829] = { -- Yebb Neblegear: beast parts
    { 5134, 5, 1, "Small Furry Paw" },
    { 11407, 5, 4, "Torn Bear Pelt" },
    { 4582, 5, 8, "Soft Bushy Tail" },
    { 5117, 5, 12, "Vibrant Plume" },
    { 11404, 10, 20, "Evil Bat Eye" },
    { 19933, 10, 20, "Glowing Scorpid Blood" },
  },
  [14832] = { -- Kerri Hicks: Blacksmithing
    { 3240, 10, 1, "Coarse Weightstone" },
    { 3486, 7, 4, "Heavy Grinding Stone" },
    { 3835, 3, 8, "Green Iron Bracers" },
    { 7945, 3, 12, "Big Black Mace" },
    { 12644, 8, 20, "Dense Grinding Stone" },
  },
  [14841] = { -- Rinling: Engineering
    { 4363, 3, 1, "Copper Modulator" },
    { 4375, 7, 4, "Whirring Bronze Gizmo" },
    { 9313, 36, 8, "Green Firework" },
    { 11590, 6, 12, "Mechanical Repair Kit" },
    { 15994, 6, 20, "Thorium Widget" },
  },
  [14833] = { -- Chronos: Leatherworking
    { 2309, 3, 1, "Embossed Leather Boots" },
    { 2314, 3, 4, "Toughened Leather Armor" },
    { 5739, 3, 8, "Barbaric Harness" },
    { 8185, 1, 12, "Turtle Scale Leggings" },
    { 15564, 8, 20, "Rugged Armor Kit" },
  },
}

----------------------------------------------------------------------------------------------
-- Which of these recipes this character knows. Saved per character from the profession window,
-- since recipes can't be asked about while it's closed.

local spellToItem = {}
for itemID, r in pairs(RECIPES) do spellToItem[r.spell] = itemID end

local function Known()
  TooltipExtrasCharDB = TooltipExtrasCharDB or {}
  TooltipExtrasCharDB.knownRecipes = TooltipExtrasCharDB.knownRecipes or {}
  return TooltipExtrasCharDB.knownRecipes
end

local function KnowsRecipe(spell)
  if Known()[spell] then return true end
  if IsPlayerSpell then
    local ok, yes = pcall(IsPlayerSpell, spell)
    if ok and yes then return true end
  end
  return false
end

local function ScanTradeSkill()
  local known = Known()
  if C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs and C_TradeSkillUI.GetRecipeInfo then
    for _, recipeID in ipairs(C_TradeSkillUI.GetAllRecipeIDs() or {}) do
      if spellToItem[recipeID] then
        local ok, info = pcall(C_TradeSkillUI.GetRecipeInfo, recipeID)
        if ok and info and info.learned ~= nil then known[recipeID] = info.learned or nil end
      end
    end
  elseif GetNumTradeSkills and GetTradeSkillRecipeLink then
    for i = 1, GetNumTradeSkills() do
      local link = GetTradeSkillRecipeLink(i)
      local spell = link and tonumber(link:match("enchant:(%d+)"))
      if spell and spellToItem[spell] then known[spell] = true end
    end
  end
end

local scanner = CreateFrame("Frame")
for _, ev in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "NEW_RECIPE_LEARNED" }) do
  pcall(scanner.RegisterEvent, scanner, ev)
end
scanner:SetScript("OnEvent", function() pcall(ScanTradeSkill) end)

-- Materials for one item, bought at the cheaper of AH and vendor. nil if any price is missing.
local function CraftCost(r)
  local total = 0
  for _, rg in ipairs(r) do
    local p = ns.BuyPrice(rg[1])
    if not p then return nil end
    total = total + p * rg[2]
  end
  return total / (r.makes or 1)
end

----------------------------------------------------------------------------------------------

local NPC_NAMES = {
  [14829] = "Yebb Neblegear",
  [14832] = "Kerri Hicks",
  [14841] = "Rinling",
  [14833] = "Chronos",
}
local NPC_ORDER = { 14829, 14832, 14841, 14833 }

-- One NPC's hand-ins as { text, items, tag, tickets, cost = whole quest, perTicket }, cheapest
-- per ticket first, unpriced last.
local function Rows(npcID)
  local rows = {}
  for _, q in ipairs(NPCS[npcID]) do
    local itemID, count, tickets = q[1], q[2], q[3]
    local buy = ns.Price(itemID)
    local recipe = RECIPES[itemID]
    local craftable = recipe and KnowsRecipe(recipe.spell)
    local craft = craftable and CraftCost(recipe)
    local each, tag
    if craft and (not buy or craft <= buy) then
      each, tag = craft, "  |cff66ccff[craft]|r"
    elseif craftable then
      each, tag = buy, "  |cff66ccff[craftable, buying is cheaper]|r"
    else
      each, tag = buy, ""
    end
    local items = count .. " x " .. (ns.ItemName(itemID) or q[4])
    rows[#rows + 1] = {
      text = items .. " |cff808080(" .. tickets .. (tickets == 1 and " ticket)|r" or " tickets)|r") .. tag,
      items = items,
      tag = tag,
      tickets = tickets,
      cost = each and each * count,
      perTicket = each and each * count / tickets,
    }
  end
  table.sort(rows, function(a, b)
    if a.perTicket and b.perTicket then return a.perTicket < b.perTicket end
    return a.perTicket ~= nil
  end)
  return rows
end

----------------------------------------------------------------------------------------------
-- Ticket vendor (Gelvas Grimegate): on an item priced in tickets, what the tickets you're short
-- would cost through the cheapest mix of quests at all four NPCs.

-- Forever's ticket is "Darkmoon Prize Ticket", not classic's Darkmoon Faire Prize Ticket (19182),
-- so the ticket is recognised by name and its ID read from the cost link.
local function IsTicketLink(link)
  local name = link and link:match("%[(.-)%]")
  return name and name:find("Darkmoon") and name:find("Ticket") and true or false
end

-- Whether a merchant is open. Tracked by event because merchant window replacements may never
-- show MerchantFrame or use its button names.
local merchantOpen = false
local merchantWatch = CreateFrame("Frame")
merchantWatch:RegisterEvent("MERCHANT_SHOW")
merchantWatch:RegisterEvent("MERCHANT_CLOSED")
merchantWatch:SetScript("OnEvent", function(_, event) merchantOpen = event == "MERCHANT_SHOW" end)

local function MerchantItemID(i)
  if GetMerchantItemID then
    local id = GetMerchantItemID(i)
    if id then return id end
  end
  local link = GetMerchantItemLink and GetMerchantItemLink(i)
  return link and tonumber(link:match("item:(%d+)"))
end

-- The ticket price of item `id` at the open merchant and the ticket's item ID, or nil when it
-- isn't sold for tickets.
local function MerchantTicketPrice(id)
  if not merchantOpen or not (GetMerchantNumItems and GetMerchantItemCostInfo and GetMerchantItemCostItem) then
    return nil
  end
  for i = 1, GetMerchantNumItems() or 0 do
    if MerchantItemID(i) == id then
      for k = 1, GetMerchantItemCostInfo(i) or 0 do
        local _, value, link = GetMerchantItemCostItem(i, k)
        if IsTicketLink(link) then return value, tonumber(link:match("item:(%d+)")) end
      end
      return nil
    end
  end
  return nil
end

-- Cheapest set of quests giving at least `need` tickets, as { { row, times }, ... } and the
-- total cost. Unbounded knapsack over every priced quest; need is a few hundred at most.
local function TicketPlan(need)
  local quests = {}
  for _, npc in ipairs(NPC_ORDER) do
    for _, r in ipairs(Rows(npc)) do
      if r.cost then
        r.npc = NPC_NAMES[npc]
        quests[#quests + 1] = r
      end
    end
  end
  if #quests == 0 then return nil end
  local best, pick = { [0] = 0 }, {}
  for t = 1, need do
    for qi, q in ipairs(quests) do
      local c = best[math.max(0, t - q.tickets)] + q.cost
      if not best[t] or c < best[t] then best[t], pick[t] = c, qi end
    end
  end
  local counts, order, t = {}, {}, need
  while t > 0 do
    local qi = pick[t]
    if not counts[qi] then order[#order + 1] = qi end
    counts[qi] = (counts[qi] or 0) + 1
    t = math.max(0, t - quests[qi].tickets)
  end
  local plan = {}
  for _, qi in ipairs(order) do plan[#plan + 1] = { row = quests[qi], times = counts[qi] } end
  table.sort(plan, function(a, b) return a.row.perTicket < b.row.perTicket end)
  return plan, best[need]
end

local function VendorTooltip(tooltip, price, ticketID)
  local have = ticketID and GetItemCount and GetItemCount(ticketID, true) or 0
  local need = price - have
  tooltip:AddLine(" ")
  tooltip:AddLine(string.format("Darkmoon tickets: costs %d, you have %d", price, have), 1, 0.82, 0)
  if need <= 0 then
    tooltip:AddLine("You have enough tickets", 0.2, 1, 0.6)
    return true
  end
  local plan, total = TicketPlan(need)
  if not plan then
    tooltip:AddLine("No quest prices from Auctionator yet", 0.6, 0.6, 0.6)
    return true
  end
  local gold = 0
  for _, p in ipairs(plan) do
    local v = p.row.cost * p.times
    if v >= 10000 then gold = math.max(gold, #tostring(math.floor(v / 10000))) end
  end
  if total >= 10000 then gold = math.max(gold, #tostring(math.floor(total / 10000))) end
  ns.MoneyHeader(tooltip, "Cheapest quests for " .. need .. " more", { "cost" }, { gold }, 1, 0.82, 0)
  for _, p in ipairs(plan) do
    local got = p.row.tickets * p.times
    local left = p.row.npc .. ": " .. (p.times > 1 and (p.times .. " x (" .. p.row.items .. ")") or p.row.items)
      .. " |cff808080(" .. got .. (got == 1 and " ticket)|r" or " tickets)|r") .. p.row.tag
    ns.MoneyLine(tooltip, left, { p.row.cost * p.times }, { gold }, 1, 1, 1, 1, 1, 1)
  end
  ns.MoneyLine(tooltip, "Total", { total }, { gold }, 0.2, 1, 0.6, 0.2, 1, 0.6)
  return true
end

----------------------------------------------------------------------------------------------
-- Sayge's fortunes: which two answers give which 2-hour buff. Where two routes give the same
-- buff, the first is shown. { buff, first answer (of 4), second answer (of 3), their text }
-- The tooltip shows only the numbers; the text is kept for reference.
local SAYGE = 14822
local FORTUNES = {
  { "+10% Damage", 1, 1, "Slay the man", "Execute your friend painfully" },
  { "+10% Strength", 3, 2, "Confiscate the corn", "Help your brother in" },
  { "+10% Agility", 3, 3, "Confiscate the corn", "Keep your brother out without letting him know" },
  { "+10% Stamina", 3, 1, "Confiscate the corn", "Speak against your brother openly" },
  { "+10% Intellect", 2, 2, "Turn him over to liege", "Show not so quiet defiance" },
  { "+10% Spirit", 2, 1, "Turn him over to liege", "Confront the diplomat" },
  { "+10% Armor", 1, 3, "Slay the man", "Let your friend go" },
  { "+10% Magic Resistance", 1, 2, "Slay the man", "Execute your friend painlessly" },
}

local function SaygeTooltip(tooltip)
  tooltip:AddLine(" ")
  tooltip:AddDoubleLine("Sayge's fortunes", "answers", 1, 0.82, 0, 1, 0.82, 0)
  for _, f in ipairs(FORTUNES) do
    tooltip:AddDoubleLine(f[1], string.format("pick %d - %d", f[2], f[3]), 0.2, 1, 0.6, 1, 1, 1)
  end
  return true
end

----------------------------------------------------------------------------------------------
-- Darkmoon cards: on any card, what the other seven of its set cost at Auctionator prices, the
-- ones you still need (bags and bank, this character), the deck and the trinket the deck's quest
-- gives, and the trinket beside the tooltip. IDs from Wowhead's Forever pages (2026-11-30).
-- Forever has two IDs per deck (the original and one from 1.60.1); the cheaper price is used.
local SETS = {
  { name = "Beasts", cards = { 19227, 19230, 19231, 19232, 19233, 19234, 19235, 19236 },
    decks = { 19228, 235278 }, trinket = 19288 },
  { name = "Elementals", cards = { 19268, 19269, 19270, 19271, 19272, 19273, 19274, 19275 },
    decks = { 19267, 235276 }, trinket = 19289 },
  { name = "Warlords", cards = { 19258, 19259, 19260, 19261, 19262, 19263, 19264, 19265 },
    decks = { 19257, 235277 }, trinket = 19287 },
  { name = "Portals", cards = { 19276, 19278, 19279, 19280, 19281, 19282, 19283, 19284 },
    decks = { 19277, 235275 }, trinket = 19290 },
}
local SET_OF = {}
for _, s in ipairs(SETS) do
  for _, id in ipairs(s.cards) do SET_OF[id] = s end
end

local function Digits(v) return v and v >= 10000 and #tostring(math.floor(v / 10000)) or 0 end

local RANKS = { "Ace", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight" }
local TICK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:0|t "

local function CardTooltip(tooltip, id)
  local set = SET_OF[id]
  local get = C_Item and C_Item.GetItemCount or GetItemCount
  -- the other seven, each priced; the total, and what the ones you don't have come to
  local rows, all, need, nNeed, unpriced = {}, 0, 0, 0, 0
  for i, c in ipairs(set.cards) do
    if c ~= id then
      local p = ns.Price(c)
      local have = get and (get(c, true) or 0) > 0
      rows[#rows + 1] = { ns.ItemName(c) or (RANKS[i] .. " of " .. set.name), p, have }
      if p then all = all + p else unpriced = unpriced + 1 end
      if not have then
        nNeed = nNeed + 1
        if p then need = need + p end
      end
    end
  end
  local deck
  for _, d in ipairs(set.decks) do
    local p = ns.Price(d)
    if p and (not deck or p < deck) then deck = p end
  end
  local trinket = ns.Price(set.trinket)

  local gold = math.max(Digits(all), Digits(deck), Digits(trinket))
  local function Line(text, p, r, g, b)
    r, g, b = r or 1, g or 1, b or 1
    if p then
      ns.MoneyLine(tooltip, text, { p }, { gold }, r, g, b, r, g, b)
    else
      tooltip:AddDoubleLine(text, "no price", r, g, b, 0.5, 0.5, 0.5)
    end
  end
  tooltip:AddLine(" ")
  ns.MoneyHeader(tooltip, set.name .. " Deck", { "price" }, { gold }, 1, 0.82, 0)
  for _, r in ipairs(rows) do
    -- yours: ticked, "(have)", greyed out since there's nothing to buy (green would read as
    -- "good price")
    if r[3] then Line(TICK .. r[1] .. "  (have)", r[2], 0.55, 0.55, 0.55) else Line(r[1], r[2]) end
  end
  local note = unpriced > 0 and (" |cff808080(" .. unpriced .. " not priced)|r") or ""
  Line("Total" .. note, all, 1, 0.82, 0)
  if nNeed > 0 and nNeed < 7 then
    Line("Still to buy (" .. nNeed .. ")", need, 1, 0.82, 0)
  end
  tooltip:AddLine(" ")
  Line("Deck, made", deck)
  Line(ns.ItemName(set.trinket) or "Trinket", trinket)
  if ns.ShowCompanion then ns.ShowCompanion(tooltip, set.trinket) end
  return true
end

ns.AddModule({
  key = "darkmoon",
  category = "events",
  label = "Darkmoon Faire",
  tip = "Hover Yebb Neblegear, Kerri Hicks, Rinling or Chronos: their ticket quests with what each "
    .. "costs to complete, best value per ticket first, then the best hand-in at each of the other three. Hand-ins you can craft "
    .. "are tagged, and use the material cost when crafting is cheaper than buying them made. "
    .. "At the ticket vendor, items show the cheapest quests for the tickets you're short. "
    .. "Sayge shows which answers give which buff. On a Darkmoon card: what the rest of its set, "
    .. "the deck and the trinket cost, with the trinket beside the tooltip.",
  options = {
    { key = "quests", label = "Turn-in NPCs: their quests", default = true,
      tip = "Each turn-in NPC's hand-ins with per-ticket and total cost, best value first." },
    { key = "others", label = "Turn-in NPCs: best at the others", default = true,
      tip = "Under a turn-in NPC, the best hand-in at each of the other three." },
    { key = "vendor", label = "Ticket vendor", default = true,
      tip = "At Gelvas Grimegate, the cheapest quests for the tickets you're short." },
    { key = "sayge", label = "Sayge's fortunes", default = true,
      tip = "Which two answers give each +10% buff." },
    { key = "cards", label = "Darkmoon cards: set, deck and trinket prices", default = true,
      tip = "On a card: what the other seven of its set cost (and the ones you don't have), the "
        .. "deck and the trinket it turns into, with the trinket shown beside the tooltip." },
  },
  OnItem = function(tooltip, id, db)
    if SET_OF[id] and db.cards ~= false then return CardTooltip(tooltip, id) end
    if db.vendor == false then return false end
    local price, ticketID = MerchantTicketPrice(id)
    if not price then return false end
    return VendorTooltip(tooltip, price, ticketID)
  end,
  OnUnit = function(tooltip, npcID, db)
    if npcID == SAYGE then
      if db.sayge == false then return false end
      return SaygeTooltip(tooltip)
    end
    if not NPCS[npcID] then return false end
    local showQuests, showOthers = db.quests ~= false, db.others ~= false
    if not (showQuests or showOthers) then return false end

    local rows = Rows(npcID)
    -- The best hand-in at each other NPC. Green when its cost per ticket beats this NPC's best.
    local mine = rows[1] and rows[1].perTicket
    local others = {}
    for _, id in ipairs(NPC_ORDER) do
      if id ~= npcID then
        others[#others + 1] = { name = NPC_NAMES[id], row = Rows(id)[1] }
      end
    end
    table.sort(others, function(a, b)
      local pa, pb = a.row and a.row.perTicket, b.row and b.row.perTicket
      if pa and pb then return pa < pb end
      return pa ~= nil
    end)

    -- Two money columns, per ticket then cost. One gold slot width per column for the whole
    -- tooltip so both blocks line up; 0 when no row in that column reaches a gold.
    local goldDigits = { 0, 0 }
    local function Measure(r)
      if not r then return end
      for c, v in ipairs({ r.perTicket, r.cost }) do
        if v and v >= 10000 then
          goldDigits[c] = math.max(goldDigits[c], #tostring(math.floor(v / 10000)))
        end
      end
    end
    for _, r in ipairs(rows) do Measure(r) end
    for _, o in ipairs(others) do Measure(o.row) end
    local LABELS = { "per ticket", "cost" }

    if showQuests then
      tooltip:AddLine(" ")
      ns.MoneyHeader(tooltip, "Darkmoon quests, best value first", LABELS, goldDigits, 1, 0.82, 0)
      for i, r in ipairs(rows) do
        if not r.perTicket then
          tooltip:AddDoubleLine(r.text, "no price", 0.6, 0.6, 0.6, 0.5, 0.5, 0.5)
        elseif i == 1 then
          ns.MoneyLine(tooltip, r.text .. "  |cff33ff99<< best|r", { r.perTicket, r.cost }, goldDigits,
            0.2, 1, 0.6, 0.2, 1, 0.6)
        else
          ns.MoneyLine(tooltip, r.text, { r.perTicket, r.cost }, goldDigits, 1, 1, 1, 1, 1, 1)
        end
      end
    end

    if not showOthers then return true end
    tooltip:AddLine(" ")
    ns.MoneyHeader(tooltip, "Best at the other NPCs", LABELS, goldDigits, 1, 0.82, 0)
    for _, o in ipairs(others) do
      local p = o.row and o.row.perTicket
      local text = o.name .. ": " .. (o.row and o.row.text or "?")
      if not p then
        tooltip:AddDoubleLine(text, "no price", 0.6, 0.6, 0.6, 0.5, 0.5, 0.5)
      elseif not mine or p < mine then
        ns.MoneyLine(tooltip, text .. "  |cff33ff99<< better value|r", { o.row.perTicket, o.row.cost }, goldDigits,
          0.2, 1, 0.6, 0.2, 1, 0.6)
      else
        ns.MoneyLine(tooltip, text, { o.row.perTicket, o.row.cost }, goldDigits, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8)
      end
    end
    return true
  end,
})
