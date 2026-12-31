# TooltipExtras

A World of Warcraft addon for WoW Forever that adds profit lines to item tooltips, one profession at a time. Tick the professions you want on the settings page. Prices come from Auctionator, so you need it installed.

## Professions
- **Enchanting:** on a lesser essence (Magic, Astral, Mystic, Nether, Eternal, Planar, Cosmic, Celestial), **Combine to Greater** with the profit or loss from turning 3 into 1. On a greater, **Split to Lesser** with the profit or loss from turning 1 into 3.
  - **Disenchant value:** on green, blue and purple weapons and armour, what it can disenchant into: each material with its quantity range and price each, the chance of getting it, its expected value, and the expected total. Uses the original game's disenchant table, checked against Wowhead Forever. The expected value also fills Auctionator's own Disenchant line, under Vendor and Auction.
  - **Disenchanted from:** on a dust, essence, shard or Nexus Crystal, which gear gives it: green, blue or purple, weapon or armour, the item level range, how many and the chance.
- **Mining:** on ore, **Smelt to Bar** with the profit or loss per bar from smelting instead of selling the ore. Covers Copper, Tin, Silver, Iron, Gold, Mithril, Truesilver, Dark Iron (8 ore), Thorium, Azerothium (2 ore + Coal) and Heavy Thorium. Extra reagents like Coal count at their auction price.
- **Blacksmithing:** on stone, **Make Grinding Stone** with the profit or loss per grinding stone from making it instead of selling the stone. Covers Rough, Coarse, Heavy, Solid and Dense.
- **Engineering:** on stone, **Make Blasting Powder** with the profit or loss per powder from making it instead of selling the stone. Covers Rough, Coarse, Heavy, Solid and Dense.
- **Tailoring:** on cloth, **Weave to Bolt** with the profit or loss per bolt from weaving instead of selling the cloth. Covers Linen, Wool, Silk, Mageweave and Runecloth.
- **Leatherworking:** on leather, **Upgrade to <next leather>** with the profit or loss per upgraded leather. Covers Ruined Leather Scraps to Light, then Light to Medium, Heavy, Thick and Rugged. On hides, **Cure Hide** with the profit or loss from curing, with the salt at its auction price (Light, Medium, Heavy, Thick and Rugged Hide). On Deeprock Salt, **Salt Shaker** with the profit or loss from refining it into Refined Deeprock Salt.
- **Recipe reagents:** on a recipe linked in chat (every profession), the Reagents line becomes a priced list: each reagent's price, its cost for the recipe, and the total.
- **Fishing:** on a raw fish, the best zones to catch it with its catch % there and the skill each zone needs, the skill green if your skill catches it there, yellow if you need a lure, red if not even then. Fish that come from schools name the school.

Profit is green, loss is red. It takes off the 5% auction house cut by default (you can turn that off). When the other item's price (the greater, lesser, bar, bolt, upgraded leather, cured hide or salt) wasn't seen today, the line shows its age, e.g. "(3d old)".

## Events
- **Darkmoon Faire:** hover Yebb Neblegear, Kerri Hicks, Rinling or Chronos to see their ticket quests: what each costs to complete and how many tickets it gives, best value per ticket first, buying the items off the auction house. Below that, the best quest at each of the other three NPCs, marked when it's better value. Hand-ins you can craft are tagged and cost the materials when that's cheaper than buying them made. The cheapest is marked `<< best`. Open your profession window once so it knows your recipes. On a Darkmoon card: what the other seven cards of its set cost, the ones you don't have yet, the deck and the trinket it turns into, with the trinket's tooltip beside it. On a deck: the trinket.
  - Hovering Sayge lists which two answers give each of his +10% buffs.
  - At the ticket vendor (Gelvas Grimegate), items priced in tickets show how many tickets you have and the cheapest quests, from any of the four NPCs, to get the rest.

- **Recipes and your characters:** hover a recipe to see which of your characters know it, which can learn it now, and which have the profession but need more skill, with the skill they need. Log in to each character once so it's included.
- **Un'Goro power crystals:** hover a power crystal to see what each crystal pylon makes with it, the other crystal you need, and which pylon to go to.
- **Quest accepted line:** the quest name in the "Quest accepted" chat message is a link. Click it to open the quest log on that quest, or hover it for the quest's tooltip.
- **Quest book rewards:** hover a Dire Maul class book to see its quest's Royal Seal of Eldre'Thalas trinket in a second tooltip beside it. Raid trophies with a choice of reward (Onyxia, Nefarian, Hakkar, Ossirian, C'Thun) show every reward's tooltip side by side. Dire Maul librams show the arcanum Lorekeeper Lydros gives for them (Libram of Voracity: all five, one per stat; Libram of Binding: the one for The Dawn Waker secret), plus what the quest takes and what it costs. An arcanum shows what its libram quest takes (the libram, diamond and reagents), each priced, with the total. Shift+right-click (or another click or key, set with the bind button in the settings) puts the reward's link in chat; it works on Darkmoon cards and decks too, and a note on the second tooltip says so. An item that can turn into several things links all of them: libram choices, mage scroll results, disenchant materials.
- **Seal of Ascension:** on the Unadorned Seal and its gems, which parts of the UBRS key you have (green) and which LBRS boss drops the rest.
- **Quest items** (needs Questie): on item tooltips, whether a quest in your log needs it (with your count), whether it starts a quest, or whether it's a quest item left over from finished quests that you can delete. Normal items only get a line while a quest needs them.
- **RestedXP guides** (needs RestedXP Guides): on quest items and on quests in your quest log, which guides use the quest, and whether that's still ahead of you, already passed, outside your route or in no guide at all. For the guide you're running it names the step. Quests in the log list get a small mark that says the same.
- **Items to keep:** mark items to hang on to. The window (settings button or `/tte keep`) lists your bags and bank; select rows and Keep. Also a key binding on the hovered item, or `/tte keep <item> [note]`. Their tooltip says so, with your note, and Quest items never calls them leftovers.
- **Green Hills of Stranglethorn:** hover Barnil Stonepot in Booty Bay to see what each chapter costs if you buy the pages you don't have off the auction house, and the total.

- **Cloth reputation:** hover a city's cloth quartermaster (or Belanaa Windveil for the High Order in Dalaran) to see how much Runecloth (and gold) it takes to reach each standing above yours with that faction, using the repeatable Additional Runecloth turn-in.
- **Thorium Brotherhood:** hover Master Smith Burninate for the hand-ins to each standing above yours and their auction cost: the Fiery Flux supply turn-ins to Friendly (cheapest way in green), then Dark Iron Residue.
- **Argent Dawn scourgestones:** hover Duke Nicholas Zverenhoff at Light's Hope Chapel for the Minion's, Invader's or Corruptor's Scourgestones to each standing (only Corruptor's past Honored), and how far yours get you.
- **Tier tokens:** hover a Corrupted tier token (Warden, Sentinel, Harbinger) to see the piece it becomes for your class and spec, with its tooltip beside it.
- **Rep hand-in items:** hover Timbermaw feathers, beads, Legashi horns or Blackmaw pouches, Barkskin Burrow's Deadwood Tribal Beads, Carved Centaur Totems for Magram or Gelkis, or Kirin Tor Motes of Unstable Magic (up to Honored): your rep bar, how many more it takes to each standing, and the auction cost for the ones you can buy.

- **Mage scrolls:** untranslated Comprehension scrolls list what they can decipher into (random within the scroll's tier); the link click links them all.

## Other
- **Chat links:** hover a link in chat (item, recipe, spell, quest, achievement, currency) to see its tooltip without clicking. Recipe reagent lists show on these hovers too. With Chattynator, its own hover tooltips are used and get the reagent lists.

- **Undermine crate buyer:** at Pix Xizzix, a panel beside the vendor buys as many Damaged Undermine Supply Crates as you ask for (or as many as your Reals and bag space allow) in one go.
- **Best way to sell:** of Auctionator's Vendor, Auction and Disenchant lines, the one worth the most turns green (after the 5% auction house cut, if that's on).

- **Skip the bind prompt:** looting a scourgestone, Skin of Shadow or Frayed Abomination Stitching in a group confirms the "will bind to you" prompt for you. One tick box per item.
- **Bag item totals:** Alt+click items in your bags or bank to mark them (or Alt+click and drag over several). The click can be changed in the settings with a bind button: click it, then press the combo you want (a click with modifiers, or a key); a window lists them with each one's best value and adds up what they're worth vendored, auctioned, disenchanted, and each sold its best way. Stacks of the same item can be combined into one row. Bank items count while the bank is open, or any time from EllesmereUI's or Baganator's saved views (your bank away from it, alts' bags and banks).
- **Neutral auction prices** (off by default): a Neutral AH line under Auctionator's Auction line, with the Booty Bay / Gadgetzan / Everlook price from AuctionatorSync's neutral list. Requires AuctionatorSync v1.4.3 or later.

## Using it
`/tte` (or `/tooltipextras`), the addon list button or Options > AddOns > TooltipExtras opens the settings. Settings are account-wide.

Icon: inv_enchant_essenceeternallarge (Greater Eternal Essence), scaled up by `tools/make_icon.py`.
