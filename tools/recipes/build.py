"""Writes RecipeItems.lua: every recipe item a profession uses, with the spell it teaches.

Source: the game's own tables, from wago.tools (product wowf = WoW Forever). Put these CSVs in
one folder, each from https://wago.tools/db2/<table>/csv?product=wowf : Item, ItemSparse,
ItemEffect, ItemXItemEffect, SpellName.

    python -I tools/recipes/build.py <csv folder> <addon folder>
"""
import collections, csv, os, sys

src, addon = sys.argv[1:3]
def read(t):
    with open(os.path.join(src, t + ".csv"), encoding="utf-8") as f:
        return list(csv.DictReader(f))

# skill line -> name. 2942 is Forever's own First Aid line; its books use both.
LINES = {164: "Blacksmithing", 165: "Leatherworking", 171: "Alchemy", 182: "Herbalism", 185: "Cooking",
         186: "Mining", 197: "Tailoring", 202: "Engineering", 333: "Enchanting", 356: "Fishing",
         393: "Skinning", 129: "First Aid"}
SAME = {2942: 129}
# books that raise the skill cap: they teach no recipe, so you have them once your cap is this high
CAPS = {16072: 225, 16083: 225, 16084: 225}

item_class = {r["ID"]: r["ClassID"] for r in read("Item")}
effects = {r["ID"]: r for r in read("ItemEffect")}
taught = collections.defaultdict(list)
for x in read("ItemXItemEffect"):
    e = effects.get(x["ItemEffectID"])
    if e and e["TriggerType"] == "6":  # learn
        taught[x["ItemID"]].append(int(e["SpellID"]))
spell_name = {r["ID"]: r["Name_lang"] for r in read("SpellName")}

out, specs = collections.defaultdict(list), {}
for r in read("ItemSparse"):
    if item_class.get(r["ID"]) != "9":
        continue
    line = int(r["RequiredSkill"])
    line = SAME.get(line, line)
    item = int(r["ID"])
    spell = taught[r["ID"]][0] if taught[r["ID"]] else 0
    cap = CAPS.get(item, 0)
    if line not in LINES or not (spell or cap):
        continue
    spec = int(r["RequiredAbility"])
    if spec:
        specs[spec] = spell_name[str(spec)]
    level = int(r["RequiredLevel"])
    f = [item, spell, int(r["RequiredSkillRank"]), spec, level if level > 1 else 0, cap]
    while f[-1] == 0:
        f.pop()
    out[line].append(":".join(str(v or "") for v in f))

with open(os.path.join(addon, "RecipeItems.lua"), "w", encoding="utf-8", newline="\n") as f:
    f.write("-- Written by tools/recipes/build.py from Forever's item tables; don't edit by hand.\n"
            "-- Recipe items per profession skill line, space separated:\n"
            "--   item:spell taught:skill needed:specialization spell:character level:skill cap it gives\n"
            "local ADDON, ns = ...\n\nns.RecipeItems = {\n")
    for line in sorted(out):
        f.write("  [%d] = { -- %s, %d\n" % (line, LINES[line], len(out[line])))
        rows = sorted(out[line], key=lambda s: int(s.split(":")[0]))
        for i in range(0, len(rows), 6):
            f.write('    "%s",\n' % " ".join(rows[i:i + 6]))
        f.write("  },\n")
    f.write("}\n\nns.RecipeSpecs = {\n")
    for s in sorted(specs):
        f.write('  [%d] = "%s",\n' % (s, specs[s]))
    f.write("}\n")
print(sum(map(len, out.values())), "recipes,", len(specs), "specializations")
