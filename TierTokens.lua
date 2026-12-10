-- Tier tokens: on a Corrupted <slot> of the Warden / Sentinel / Harbinger, the tier piece it
-- becomes for your class and talent spec, as a tooltip beside the token's.
-- Tokens (Wowhead Forever, 2026-12): Onyxia drops the helm, Tracker Stillwind the boots, Kathris
-- the shoulders. Warden: Hunter, Mage, Druid. Sentinel: Paladin, Rogue, Priest. Harbinger:
-- Warrior, Shaman, Warlock.
-- Sets: Forever's tier 1 item sets 2098-2115 (Wowhead Forever item sets and item tooltips).
-- Spec: Forever has one spec per class; its talent tree is split into groups (Arms, Fury, ...).
-- The group with the most points spent is your spec, the way LibSpecialization (DBM) reads it.
-- Feral: 3 points in Shredding Attacks (node 104945) means cat, otherwise bear.
local ADDON, ns = ...

-- token itemID -> slot index (1 head, 2 shoulders, 3 chest, 4 hands, 5 legs, 6 feet)
local TOKENS = {
  [279031] = 1, [279032] = 1, [279033] = 1, -- Helm
  [279028] = 2, [279029] = 2, [279030] = 2, -- Pauldrons
  [279024] = 3, [279025] = 3, [279026] = 3, -- Chestguard
  [279034] = 4, [279035] = 4, [279036] = 4, -- Gloves
  [279037] = 5, [279038] = 5, [279039] = 5, -- Leggings
  [279040] = 6, [279041] = 6, [279042] = 6, -- Boots
}
-- token itemID -> its classes (the token's own "Classes:" line)
local WARDEN = { HUNTER = true, MAGE = true, DRUID = true }
local SENTINEL = { PALADIN = true, ROGUE = true, PRIEST = true }
local HARBINGER = { WARRIOR = true, SHAMAN = true, WARLOCK = true }
local TOKEN_CLASSES = {
  [279031] = WARDEN, [279028] = WARDEN, [279024] = WARDEN, [279034] = WARDEN, [279037] = WARDEN, [279040] = WARDEN,
  [279032] = SENTINEL, [279029] = SENTINEL, [279025] = SENTINEL, [279035] = SENTINEL, [279038] = SENTINEL, [279041] = SENTINEL,
  [279033] = HARBINGER, [279030] = HARBINGER, [279026] = HARBINGER, [279036] = HARBINGER, [279039] = HARBINGER, [279042] = HARBINGER,
}

-- set: { name, role, pieces head..feet }
local S = {
  manaflare   = { "Manaflare Regalia", "Mage", { 280455, 280454, 280450, 280451, 280453, 280452 } },
  grimstitch  = { "Grimstitch Armor", "Rogue", { 280877, 280876, 280879, 280875, 280872, 280878 } },
  demonheart  = { "Demonheart Raiment", "Warlock", { 280887, 280882, 280883, 280888, 280886, 280889 } },
  wildstalker = { "Wildstalker Armor", "Hunter", { 280898, 280897, 280896, 280893, 280895, 280894 } },
  glory       = { "Battlegear of Glory", "Arms and Fury", { 280904, 280903, 280902, 280899, 280901, 280900 } },
  gloryTank   = { "Battleplate of Glory", "Protection", { 280910, 280909, 280908, 280905, 280907, 280906 } },
  convHeal    = { "Vestments of Conviction", "Holy and Discipline", { 280918, 280917, 280912, 280913, 280915, 280914 } },
  convShadow  = { "Raiments of Conviction", "Shadow", { 280924, 280923, 280919, 280920, 280922, 280921 } },
  justiceRet  = { "Justice Battlegear", "Retribution", { 280930, 280929, 280928, 280925, 280927, 280926 } },
  justiceHoly = { "Justice Armor", "Holy", { 280936, 280935, 280934, 280931, 280933, 280932 } },
  justiceProt = { "Justice Battleplate", "Protection", { 280937, 280942, 280941, 280938, 280940, 280939 } },
  spiritResto = { "The Spiritcaller", "Restoration", { 280951, 280944, 280950, 280949, 280947, 280945 } },
  spiritEnh   = { "The Spiritcaller's Rage", "Enhancement", { 280957, 280956, 280955, 280952, 280954, 280953 } },
  spiritEle   = { "The Spiritcaller's Storm", "Elemental", { 280963, 280962, 280961, 280958, 280960, 280959 } },
  groveResto  = { "Grovekeeper Raiment", "Restoration", { 280977, 280976, 280974, 280965, 280971, 280967 } },
  groveBear   = { "Grovekeeper Rage", "Feral (bear)", { 280986, 280987, 280988, 280991, 280989, 280990 } },
  groveBal    = { "Grovekeeper Eclipse", "Balance", { 280998, 280999, 281000, 281003, 281001, 281002 } },
  groveCat    = { "Grovekeeper Ferocity", "Feral (cat)", { 280992, 280993, 280994, 280997, 280995, 280996 } },
}

-- class -> every set it has, in the order shown when the spec can't be read
local CLASS_SETS = {
  MAGE = { S.manaflare }, ROGUE = { S.grimstitch }, WARLOCK = { S.demonheart }, HUNTER = { S.wildstalker },
  WARRIOR = { S.glory, S.gloryTank },
  PRIEST = { S.convHeal, S.convShadow },
  PALADIN = { S.justiceHoly, S.justiceProt, S.justiceRet },
  SHAMAN = { S.spiritEle, S.spiritEnh, S.spiritResto },
  DRUID = { S.groveBal, S.groveCat, S.groveBear, S.groveResto },
}

-- talent group ID -> set (LibSpecialization's Forever group IDs)
local FERAL = 11347
local GROUP_SET = {
  [11650] = S.glory, [11657] = S.glory, [11670] = S.gloryTank,             -- Arms, Fury, Protection
  [11486] = S.justiceHoly, [11541] = S.justiceProt, [11559] = S.justiceRet, -- Holy, Protection, Retribution
  [11608] = S.convHeal, [11615] = S.convHeal, [11622] = S.convShadow,      -- Discipline, Holy, Shadow
  [11326] = S.spiritEle, [11363] = S.spiritEnh, [11362] = S.spiritResto,   -- Elemental, Enhancement, Restoration
  [11328] = S.groveBal, [11340] = S.groveResto,                            -- Balance, Restoration
}

-- piece names, shown until the game has loaded the item
local NAMES = {
  [280450] = "Manaflare Robes", [280451] = "Manaflare Gloves", [280452] = "Manaflare Boots",
  [280453] = "Manaflare Pants", [280454] = "Manaflare Mantle", [280455] = "Manaflare Crown",
  [280872] = "Grimstitch Pants", [280875] = "Grimstitch Gloves", [280876] = "Grimstitch Spaulders",
  [280877] = "Grimstitch Mask", [280878] = "Grimstitch Boots", [280879] = "Grimstitch Chestpiece",
  [280882] = "Demonheart Spaulders", [280883] = "Demonheart Robes", [280886] = "Demonheart Leggings",
  [280887] = "Demonheart Skullcap", [280888] = "Demonheart Gloves", [280889] = "Demonheart Boots",
  [280893] = "Wildstalker's Gauntlets", [280894] = "Wildstalker's Greaves", [280895] = "Wildstalker's Legguards",
  [280896] = "Wildstalker's Breastplate", [280897] = "Wildstalker's Spaulders", [280898] = "Wildstalker's Helm",
  [280899] = "Gauntlets of Glory", [280900] = "Greaves of Glory", [280901] = "Legplates of Glory",
  [280902] = "Breastplate of Glory", [280903] = "Shoulders of Glory", [280904] = "Helm of Glory",
  [280905] = "Handguards of Glory", [280906] = "Sabatons of Glory", [280907] = "Legguards of Glory",
  [280908] = "Chestguard of Glory", [280909] = "Pauldrons of Glory", [280910] = "Greathelm of Glory",
  [280912] = "Robes of Conviction", [280913] = "Handguards of Conviction", [280914] = "Boots of Conviction",
  [280915] = "Leggings of Conviction", [280917] = "Pauldrons of Conviction", [280918] = "Halo of Conviction",
  [280919] = "Garb of Conviction", [280920] = "Gloves of Conviction", [280921] = "Treads of Conviction",
  [280922] = "Pants of Conviction", [280923] = "Mantle of Conviction", [280924] = "Crown of Conviction",
  [280925] = "Justice Gauntlets", [280926] = "Justice Greaves", [280927] = "Justice Leggings",
  [280928] = "Justice Breastplate", [280929] = "Justice Spaulders", [280930] = "Justice Crown",
  [280931] = "Justice Gloves", [280932] = "Justice Treads", [280933] = "Justice Legplates",
  [280934] = "Justice Tunic", [280935] = "Justice Epaulets", [280936] = "Justice Headpiece",
  [280937] = "Justice Greathelm", [280938] = "Justice Handguards", [280939] = "Justice Sabatons",
  [280940] = "Justice Legguards", [280941] = "Justice Chestguard", [280942] = "Justice Pauldrons",
  [280944] = "Spiritcaller Epaulets", [280945] = "Spiritcaller Greaves", [280947] = "Spiritcaller Pants",
  [280949] = "Spiritcaller Gauntlets", [280950] = "Spiritcaller Breastplate", [280951] = "Spiritcaller Helmet",
  [280952] = "Spiritcaller Grips", [280953] = "Spiritcaller Treads", [280954] = "Spiritcaller Leggings",
  [280955] = "Spiritcaller Armor", [280956] = "Spiritcaller Spaulders", [280957] = "Spiritcaller Crown",
  [280958] = "Spiritcaller Gloves", [280959] = "Spiritcaller Boots", [280960] = "Spiritcaller Kilt",
  [280961] = "Spiritcaller Embrace", [280962] = "Spiritcaller Mantle", [280963] = "Spiritcaller Headdress",
  [280965] = "Grovekeeper Handguards", [280967] = "Grovekeeper Boots", [280971] = "Grovekeeper Legguards",
  [280974] = "Grovekeeper Chestguard", [280976] = "Grovekeeper Pauldrons", [280977] = "Grovekeeper Cover",
  [280986] = "Grovekeeper Headdress", [280987] = "Grovekeeper Spaulders", [280988] = "Grovekeeper Armor",
  [280989] = "Grovekeeper Leggings", [280990] = "Grovekeeper Treads", [280991] = "Grovekeeper Gauntlets",
  [280998] = "Grovekeeper Cowl", [280999] = "Grovekeeper Shoulderpads", [281000] = "Grovekeeper Vest",
  [281001] = "Grovekeeper Trousers", [281002] = "Grovekeeper Stompers", [281003] = "Grovekeeper Grips",
  [280992] = "Grovekeeper Antlers", [280993] = "Grovekeeper Mantle", [280994] = "Grovekeeper Leathers",
  [280995] = "Grovekeeper Kilt", [280996] = "Grovekeeper Sandals", [280997] = "Grovekeeper Mitts",
}

local MODULE = {
  key = "tiertokens",
  category = "classes",
  label = "Tier tokens",
  tip = "On a Corrupted tier token (Warden, Sentinel, Harbinger): the tier piece it becomes for "
    .. "your class and talent spec, as a tooltip beside it. Your spec is the talent group with "
    .. "the most points; with none spent, every set for your class is shown.",
  options = {
    { key = "spec", label = "Only my spec's piece", default = true,
      tip = "Unticked: the piece from every set your class has." },
  },
}
ns.AddModule(MODULE)

-- the talent group with the most points spent; nil when it can't be read
local function TalentGroup()
  if not (C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits) then return nil end
  local config = C_ClassTalents.GetActiveConfigID()
  if not config then return nil end
  local info = C_Traits.GetConfigInfo(config)
  local tree = info and info.treeIDs and info.treeIDs[1]
  if not tree then return nil end
  local groups = C_Traits.GetGroupDisplayInfoByTreeID(tree)
  if type(groups) ~= "table" then return nil end
  local ids = {}
  for _, g in ipairs(groups) do
    if type(g.groupID) == "number" then ids[#ids + 1] = g.groupID end
  end
  if #ids == 0 then return nil end
  local spent = C_Traits.GetGroupCurrencyInfo(config, ids)
  local best, bestN
  for _, g in ipairs(type(spent) == "table" and spent or {}) do
    local c = g.currencyInfos and g.currencyInfos[1]
    local n = c and c.spent
    if type(g.traitNodeGroupID) == "number" and type(n) == "number" and n > 0
      and (not bestN or n > bestN or (n == bestN and g.traitNodeGroupID < best)) then
      best, bestN = g.traitNodeGroupID, n
    end
  end
  return best, config
end

-- Feral: cat with 3 points in Shredding Attacks (node 104945), bear otherwise
local function FeralSet(config)
  local node = C_Traits.GetNodeInfo(config, 104945)
  local entry = node and node.entryIDs and node.entryIDs[1]
  local e = entry and C_Traits.GetEntryInfo(config, entry)
  local def = e and e.definitionID and C_Traits.GetDefinitionInfo(e.definitionID)
  if not (def and def.spellID == 16966 and node.maxRanks == 3) then return nil end
  return node.ranksPurchased == 3 and S.groveCat or S.groveBear
end

-- your spec's set, or nil when it can't be told
local function MySet(class)
  local list = CLASS_SETS[class]
  if #list == 1 then return list[1] end
  local ok, group, config = pcall(TalentGroup)
  if not (ok and group) then return nil end
  if group == FERAL then
    local fok, set = pcall(FeralSet, config)
    return fok and set or nil
  end
  return GROUP_SET[group]
end

MODULE.OnItem = function(tooltip, id, db)
  local slot = TOKENS[id]
  if not slot then return false end
  local _, class = UnitClass("player")
  if not (class and TOKEN_CLASSES[id][class]) then return false end
  local sets = CLASS_SETS[class]
  local mine = db.spec ~= false and MySet(class)
  if mine then sets = { mine } end

  tooltip:AddLine(" ")
  tooltip:AddLine(#sets > 1 and (mine == nil and db.spec ~= false
      and "Becomes, by spec (no talent spec found):" or "Becomes, by spec:")
    or "Becomes, for " .. sets[1][2] .. ":", 1, 0.82, 0)
  local ids = {}
  for _, set in ipairs(sets) do
    local piece = set[3][slot]
    ids[#ids + 1] = piece
    local name = ns.ItemName(piece) or NAMES[piece] or ("item " .. piece)
    if #sets > 1 then
      tooltip:AddDoubleLine("  |cffa335ee" .. name .. "|r", set[2], 1, 1, 1, 0.6, 0.6, 0.6)
    else
      tooltip:AddDoubleLine("  |cffa335ee" .. name .. "|r", set[1], 1, 1, 1, 0.6, 0.6, 0.6)
    end
  end
  if ns.ShowCompanion then ns.ShowCompanion(tooltip, ids) end
  return true
end
