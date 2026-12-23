-- Mage Comprehension scrolls (WoW Forever): an untranslated scroll ("Scroll: TOPAZ YORAK")
-- deciphers into a random mage scroll from its tier's pool. The tier is the scroll's
-- "Requires Comprehension (N)" line, so this reads that line instead of keeping every item ID.
-- Pools are from the zockify.com and method.gg Forever Comprehension guides (beta data); item
-- IDs of the deciphered scrolls from Forever's ItemSparse (build 1.60.1.71139).
local ADDON, ns = ...

-- Comprehension requirement -> { { result, short effect, itemID }, ... }
local POOLS = {
  [1] = {
    { "Imbue Lesser Flame", "staff: up to +4 Fire damage", 274947 },
    { "Imbue Chillknife", "dagger: chance to chill on hit", 275067 },
    { "Rat Familiar", "+2 Intellect, 1 hr", 275069 },
    { "Scroll of Minor Evocation", "300 mana over 4 sec", 213564 },
    { "Scroll of Comprehension", "+15 Comprehension, 1 hr", 215257 },
  },
  [15] = {
    { "Imbue Frost", "staff: up to +8 Frost damage", 277485 },
    { "Imbue Striking", "staff: spells may fire Arcane Missile", 277486 },
    { "Imbue Baleflame", "staff: target -2 Fire resistance", 277487 },
    { "Imbue Iceknife", "dagger: chance to freeze on hit", 277488 },
    { "Imbue Spark", "sword: hits on you may reset Fire Blast", 277489 },
    { "Frog Familiar", "+6 Intellect, 1 hr", 277483 },
    { "Confuse Beast", "beast deals 15% less physical to you", 277484 },
    { "Cryoblast", "Frost damage around you", 217495 },
    { "Scroll of the Saber", "Blade of Silverlaine to Coldflame Saber", 277490 },
  },
  [50] = {
    { "Imbue Accuracy", "staff: +0.5% spell hit", 277494 },
    { "Imbue Quickening", "staff: spells may speed up wand", 277495 },
    { "Imbue Balefrost", "staff: target -3 Frost resistance", 277496 },
    { "Imbue Flame", "staff: up to +12 Fire damage", 277497 },
    { "Imbue Manablade", "dagger: chance to restore mana on hit", 277498 },
    { "Cat Familiar", "+12 Intellect, 1 hr", 277493 },
    { "Rebuke Elemental", "elemental takes 15% more spell damage", 277491 },
    { "Khadgar's Unlocking", "opens locks up to 125", 277492 },
    { "Scroll of the Blade", "Hypnotic Blade to Narpas Sword", 217496 },
  },
  [175] = {
    { "Imbue Greater Flame", "staff: up to +20 Fire damage", 277500 },
    { "Imbue Greater Frost", "staff: up to +20 Frost damage", 277501 },
    { "Imbue Precision", "staff: +1% crit", 277502 },
    { "Greater Cryoblast", "Frost damage around you", 277499 },
  },
}

-- The N in "Requires Comprehension (N)" on this tooltip, or nil.
local function ComprehensionTier(tooltip)
  local name = tooltip:GetName()
  if not name then return nil end
  for i = 1, tooltip:NumLines() do
    local fs = _G[name .. "TextLeft" .. i]
    local text = fs and fs:GetText()
    local n = type(text) == "string" and text:match("Comprehension %((%d+)%)")
    if n then return tonumber(n) end
  end
  return nil
end

ns.AddModule({
  key = "magescrolls",
  category = "classes",
  label = "Mage scrolls",
  tip = "On an untranslated mage scroll (Comprehension): the scrolls it can turn into when you "
    .. "decipher it. The result is random from the scroll's tier.",
  options = { { key = "results", label = "Possible deciphered scrolls", default = true } },
  OnItem = function(tooltip, id, db)
    if db.results == false then return false end
    -- gear is never a scroll: don't read through its (long) tooltip
    local info = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    local class = info and select(6, info(id))
    if class == 2 or class == 4 then return false end
    local tier = ComprehensionTier(tooltip)
    local pool = tier and POOLS[tier]
    if not pool then return false end
    tooltip:AddLine(" ")
    tooltip:AddLine("Can decipher into:", 1, 0.82, 0)
    local ids = {}
    for _, r in ipairs(pool) do
      tooltip:AddDoubleLine(r[1], r[2], 0.41, 0.8, 0.94, 0.8, 0.8, 0.8)
      ids[#ids + 1] = r[3]
    end
    if ns.LinkAll then ns.LinkAll(tooltip, ids, true) end
    return true
  end,
})
