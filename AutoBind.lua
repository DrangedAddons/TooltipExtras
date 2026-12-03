-- Bind prompts for a short list of soulbound farming items: say yes and close the popup.
--   Scourgestones (Minion's, Invader's, Corruptor's): Argent Dawn hand-ins.
--   Skin of Shadow: from the shades in Winterspring.
--   Frayed Abomination Stitching: from Stratholme's abominations, for the Argent Dawn
--     Scarlet Savant / Arcana / Bloodthirst hand-ins.
-- IDs from Wowhead's Forever pages. Two prompts can come up:
--   LOOT_BIND_CONFIRM (slot): looting a bind-on-pickup item, popup "LOOT_BIND"
--   CONFIRM_LOOT_ROLL (rollID, rollType): Need/Greed on one in a group roll, popup
--     "CONFIRM_LOOT_ROLL"
-- The popup can open after our handler runs (Blizzard's or a loot addon's frame gets the event
-- later), so it's closed again a frame later. /tte debug prints what fired.
local ADDON, ns = ...

-- option key -> { { itemID, name }, ... }; the name is the fallback when the slot has no link
local GROUPS = {
  scourgestones = {
    { 12840, "Minion's Scourgestone" },
    { 12841, "Invader's Scourgestone" },
    { 12843, "Corruptor's Scourgestone" },
  },
  skinofshadow = {
    { 12753, "Skin of Shadow" },
  },
  stitching = {
    { 12735, "Frayed Abomination Stitching" },
  },
}

local MODULE = {
  key = "autobind",
  category = "other",
  label = "Skip the bind prompt",
  tip = "Looting these in a group asks you to confirm they'll bind to you. This confirms it for "
    .. "you, for the items ticked below only.",
  options = {
    { key = "scourgestones", label = "Scourgestones (Argent Dawn)", default = true },
    { key = "skinofshadow", label = "Skin of Shadow", default = true },
    { key = "stitching", label = "Frayed Abomination Stitching", default = true },
  },
}
ns.AddModule(MODULE)

local GROUP_OF_ID, GROUP_OF_NAME = {}, {}
for key, items in pairs(GROUPS) do
  for _, it in ipairs(items) do
    GROUP_OF_ID[it[1]] = key
    GROUP_OF_NAME[it[2]] = key
  end
end

-- whether the item is on the list and its box is ticked
local function Wanted(db, link, name)
  local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
  local key = (id and GROUP_OF_ID[id]) or (not id and name and GROUP_OF_NAME[name])
  return key and db[key] ~= false
end

local function Hide(which)
  if not StaticPopup_Hide then return end
  StaticPopup_Hide(which)
  C_Timer.After(0, function() StaticPopup_Hide(which) end)
end

local loot = CreateFrame("Frame")
loot:RegisterEvent("LOOT_BIND_CONFIRM")
loot:RegisterEvent("CONFIRM_LOOT_ROLL")
loot:SetScript("OnEvent", function(_, event, a, b)
  local db = ns.ModuleDB(MODULE)
  if not db.enabled or not a then return end
  if event == "LOOT_BIND_CONFIRM" then
    local link = GetLootSlotLink and GetLootSlotLink(a)
    local name = GetLootSlotInfo and select(2, GetLootSlotInfo(a))
    ns.Debug(event, a, link or name)
    if not Wanted(db, link, name) then return end
    ConfirmLootSlot(a)
    Hide("LOOT_BIND")
  else
    local link = GetLootRollItemLink and GetLootRollItemLink(a)
    ns.Debug(event, a, b, link)
    if not Wanted(db, link) then return end
    ConfirmLootRoll(a, b)
    Hide("CONFIRM_LOOT_ROLL")
  end
end)
