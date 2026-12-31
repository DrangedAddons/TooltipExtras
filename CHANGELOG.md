# Changelog

## 0.71.0
- **Quest accepted line** (Quests): the quest name on the "Quest accepted" chat line is now a link. Click it to open the quest log on that quest; the quest also flashes in the list. Hover it for the quest's tooltip with your progress. Shift-click puts the quest's link in the chat box.
- The game doesn't let addons open the quest log in combat: a click there says so, and works after the fight.
- /tte questlink prints a sample line for a quest in your log, to try it without accepting one. Three options, all on by default.

## 0.70.0
- **Un'Goro power crystals** (Quests): hover a Red, Blue, Green or Yellow Power Crystal to see what the crystal pylons make with it. Each line has the other crystal it needs, how many of it are in your bags, and which pylon to go to with its coordinates. Replaces the three plain "Hand in" lines.
- Crystal Force, Ward, Yield, Charge, Spire and Restore show the two crystals they take and their pylon.
- If you haven't done Making Sense of It yet, it says so: the pylons don't take crystals before that. New option, on by default.

## 0.69.0
- **Recipes: your characters** (Professions): hover a recipe to see which of your characters can use it. Each one with the profession gets a line: Can learn now, Needs skill 265 (has 180), or Knows it. A missing specialization (Armorsmith, Dragonscale Leatherworking) is named too. If nobody has the profession, it says so.
- Log in to each character once to have it listed; its skills and recipes are saved from then on and updated whenever you play it.
- /tte chars lists the saved characters, /tte forget <name> removes one. Four options, all on by default.

## 0.68.0
- Quest rewards: Libram of Binding shows the Arcanum of Binding that Lorekeeper Lydros gives for it, what it's for (the Ancient Hilt, a step of The Dawn Waker secret), and what the quest takes, priced: the libram, a Pristine Black Diamond, 2 Large Brilliant Shards and an Arcane Crystal. The arcanum shows the same cost list.

## 0.67.0
- **RestedXP guides** (Quests): hover a quest item, or a quest in the quest log, to see which RestedXP guides use it. The first line sums it up: Still ahead, Already passed, Not on your route, or Not in any guide. Under it, each guide: the one you're running with the step that uses the quest next ("Turn in, step 45"), guides later on your route, and other sets of guides with how they sit against your level.
- "Ahead, may be skipped" means the only guides left that use it are below your level, so RestedXP may jump past them.
- Other items (cloth, murloc eyes) get the lines when a quest in your log wants them or a guide still ahead has you collect them for one.
- Quest log list: a small mark on each quest. RestedXP logo: still ahead. Grey logo: passed, or only in guides outside your route. Red cross: not in any guide.
- Works with the built-in guides and the ones you've imported. Needs RestedXP Guides; four options, all on by default.

## 0.66.1
- Less work per tooltip, same lines as before. The quest log is read once and reused until it changes (5 seconds at most), where every item tooltip used to read all of it twice.
- Column widths are measured once and remembered, so tables (Argent Dawn, rep hand-ins, disenchant, Darkmoon, recipes) draw with far less measuring.
- Items to keep: the window refreshes once for a burst of bag or bank changes, and it only listens for them while it's open. Moving things around in the bank no longer rescans the bank for every slot.
- Bag item totals: marks are repainted once per change, and bag redraws cost almost nothing while nothing is marked.
- Undermine crate buyer: nothing runs in the background away from the vendor.
- The Enchanting setting's tooltip now mentions "Disenchanted from".

## 0.66.0
- **Undermine crate buyer** (Other): at Pix Xizzix (Stranglethorn Vale), a panel docks beside the vendor window for Damaged Undermine Supply Crates. It shows the price, your Tarnished Undermine Reals and how many crates they buy, your bag space, and how many you hold. Type a number or press Max, then Buy crates: it buys them one after another, waiting for each to arrive, and accepts the game's purchase confirmations while it runs. It stops on its own when it's done, when you run out of Reals or bag space, if the vendor stops selling, or when you close the vendor; Stop ends it early. New option, on by default.

## 0.65.0
- **Tier tokens** (Classes): hover a Corrupted tier token (Helm, Pauldrons, Chestguard, Gloves, Leggings or Boots of the Warden, Sentinel or Harbinger) to see the tier piece it becomes for your class and talent spec, with its full tooltip beside the token's. Your spec is the talent group you've spent the most points in: Restoration gets the healing set, Protection the tank set, and so on. Feral druids get the cat set with 3 points in Shredding Attacks and the bear set otherwise. With no talents spent, or with "Only my spec's piece" unticked, every set for your class is shown. Tokens for other classes show nothing extra.

## 0.64.0
- Quest rewards: raid trophies with a choice of reward (Head of Onyxia, Head of Nefarian, Heart of Hakkar, Head of Ossirian, Eye of C'Thun) now show every reward's full tooltip, side by side next to the trophy's, so you can compare them. The link hint sits on top of the first.
- Their names show even before the game has loaded the items, instead of "item 18406".

## 0.63.0
- **Disenchanted from** (Enchanting): hover a disenchanting material (Strange Dust, the essences, shards, Nexus Crystal) to see which gear gives it. One row per quality and weapon or armour, with the item level range, how many you get and the chance, e.g. Large Brilliant Shard: green gear 56-65, 5%; blue gear 56+, 99.87%. Item level is the gear's item level, not its required level. Same table as Disenchant value. New option, on by default.

## 0.62.0
- Rep hand-in items: Kirin Tor. Hover a Mote of Unstable Magic for the rep bar and how many motes (and hand-ins) it takes to each standing, with the auction cost. More Unstable Magic gives 150 rep for 5 motes and is only offered below Honored, so the table stops at Honored and nothing past it is counted. At Honored it says the hand-ins are over. New tick box, on by default.

## 0.61.0
- Quest rewards: a Dire Maul libram now also shows what its quest takes, priced like a recipe's reagents (the libram, the diamond and the other hand-ins, each with its auction price, and the total). Libram of Voracity lists it once, since all five arcana come from the same quest. Uses the existing "Librams and arcana" tick box.

## 0.60.4
- Drag into trade is removed. The game doesn't let an addon put items into the trade window: after one went in, the trade took nothing else until a reload.

## 0.60.3
- Drag into trade is switched off: after it put one item in, nothing else could be put into the trade, by hand either. It no longer takes any click or key, and its settings are hidden.

## 0.60.2
- Drag into trade: `/tte debug` now says why a drag stops or what it's over, and an error in the drag is printed instead of silently ending it. The drag still only puts in the first item; this is to find out why.

## 0.60.1
- Drag into trade: dragging over more bag items puts them in too, not just the first. Holding the button kept the game pointing at the first slot, so the slot under the cursor is now found by position. Bag item totals' drag uses the same check.

## 0.60.0
- **Drag into trade** (Other): with the trade window open, Alt+click a bag item to put it in the next free trade slot, or Alt+click and drag over several to put them all in. The click is a bind button in the settings, so it can be another click or a key (the key puts in the hovered item). Soulbound items are skipped. While trading, this takes the click over from Bag item totals when both use the same one.

## 0.59.0
- **Rep hand-in items** (Reputation): hover a repeatable rep hand-in item for the faction's rep bar, how many you have, and how many more of each hand-in item it takes to reach each standing above yours, with the number of hand-ins in brackets. Tradable ones also show what the rest would cost on the auction house. One tick box per faction:
  - Timbermaw Hold: Deadwood Headdress Feather and Winterfall Spirit Beads (5 for 50 rep), Severed Legashi Horn and Blackmaw Pouch (5 for 100, pouches priced).
  - Barkskin Burrow: Deadwood Tribal Beads (8 for 150). Ceremonial Mastic shows it too, and unused ones count as rep you have.
  - Magram and Gelkis Clan Centaur: Carved Centaur Totem (5 for 750 at Economic Warfare, priced). Shows the clan you stand higher with.
- Rep bars show Hated, Hostile and Unfriendly properly instead of calling them Neutral.

## 0.58.3
- Skip the bind prompt: Frayed Abomination Stitching added, ticked by default.

## 0.58.2
- Argent Dawn: the Argent Dawn Valor Token shows the same rep bar and scourgestone table as the scourgestones.

## 0.58.1
- Fixed: hovering an arcanum gave "Quest rewards failed ... RecipeCost.lua:107: bad argument #1 to 'ipairs'" instead of its hand-in list.

## 0.58.0
- Quest rewards: an arcanum (Lesser Arcanum of Voracity, Rumination, Rapidity, and the rest) shows what its libram quest takes, laid out like a recipe's reagents: the libram, the diamond and the other hand-ins, each with its auction price, and the total. Hand-ins from Wowhead Forever's quest pages. New option, on by default.

## 0.57.1
- Linking rewards in chat puts in all of them: Libram of Voracity's five arcana, not two or three. The links go in one at a time, as shift-clicking each would, so the chat box's own limit applies instead of a 255-character count that also counted the links' hidden code. Items the game hadn't loaded yet were skipped; the click now waits for them (up to a second).

## 0.57.0
- **Dire Maul librams** (Quest rewards): hover one to see the arcanum Lorekeeper Lydros gives for it and what it does, e.g. Libram of Rumination: Lesser Arcanum of Rumination, +150 mana (head or legs). A single arcanum also shows its own tooltip beside it. Libram of Voracity lists all five, one per stat (Strength, Agility, Stamina, Intellect, Spirit). Items and effects come from Forever's own game data.
- **Linking everything an item turns into:** the link click (Shift + right-click by default, under Chat links) now links all of an item's outcomes, not just quest rewards: Voracity's five arcana, every scroll an untranslated mage scroll can decipher into, and the materials a piece of gear can disenchant into.
- A chat message only holds about three item links. When there are more, the click puts in as many as fit and says so; send it and click again for the next ones.

## 0.56.3
- Settings: "Click to link an item's reward in chat" and its Click button move from Quest rewards to Chat links. Your click carries over.

## 0.56.2
- Settings: tick box labels and notes wrap to stay inside their category's box; a label that needs two lines gets a taller row.

## 0.56.1
- Settings: an open category sits in a box, with its modules indented inside it, so it's clear where one category ends and the next begins. The line under the title is shorter so it no longer runs off the page.

## 0.56.0
- Settings: each category (Professions, Events, Quests, Reputation, Classes, Other) opens and closes with the +/- beside it or a click on its name. They start closed, so the page is a short list; each heading shows how many modules it holds and how many are off. Which are open is remembered.

## 0.55.0
- Settings: the Hold + click dropdowns (Bag item totals, Quest rewards' link) are now one bind button, like the game's key bindings. Click it, then click it again holding the modifiers you want, or press a key with them; Escape cancels. A plain left or right click is refused, since it would also use the item. A key works over the hovered item. Your old Hold and click choices carry over.

## 0.54.0
- **Skip the bind prompt** (new module, under Other): the scourgestone option moves here out of Argent Dawn, and **Skin of Shadow** joins it. Looting either in a group no longer asks you to confirm it binds to you. One tick box each, both on by default.

## 0.53.0
- **Link rewards in chat** (Quest rewards module): over an item that shows a reward (Dire Maul books, Essence of Eranikus, raid trophies, hand-in items, Darkmoon cards and decks), **Shift + right-click** puts the reward's link in chat. Rewards you choose from are all linked. It goes into the open chat box, or opens one; nothing is sent. A strip on top of the second tooltip shows the click; with no second tooltip, a grey line under the rewards does.
- The click can be changed under Quest rewards (+): **Hold** and **and click**, like Bag item totals. There's a key binding too: Key Bindings > TooltipExtras > **Link the hovered item's reward in chat**.

## 0.52.3
- Darkmoon cards: cards you have are greyed out with a tick and "(have)" instead of green, so green doesn't read as a good price.

## 0.52.2
- Quest items: an item no quest uses but with a Use of its own (Darkmoon cards combine into a deck, containers open) no longer says "No quest in your log uses this / probably a leftover". In the keep window it sits under Other items.

## 0.52.1
- Darkmoon cards: the other 7 cards are listed one by one with their prices, the total under them. Cards you have (bags and bank) are green with a tick, and "Still to buy" totals the rest when you have some.

## 0.52.0
- **Darkmoon cards** (Darkmoon Faire module, new option, on by default): on any card of the Beasts, Elementals, Warlords or Portals set, the Auctionator price of the other 7 cards, of the ones you don't have (bags and bank, this character), of the deck and of the trinket it turns into (Blue Dragon, Maelstrom, Heroism, Twisting Nether). The trinket's tooltip shows beside it.
- Quest rewards: a Darkmoon deck shows its trinket, with the trinket's tooltip beside it.

## 0.51.2
- Disenchant: green weapons of item level 51-65 showed chances adding to 102% (75% essence, 22% dust, 5% shard). Dust is now 20%, so every row adds to 100%. Wowhead Forever's counts back the 75/20 split.
- tools/disenchant/build.py flags any row whose chances don't add to 100.

## 0.51.1
- Disenchant: chances that aren't whole numbers show two decimals. A blue of item level 56+ read "100%" Large Brilliant Shard next to its 0.13% Nexus Crystal; the shard chance is 99.87% and now shows that.

## 0.51.0
- Seal of Ascension: the checklist also shows when you hover Highlord Omokk, War Master Voone or Overlord Wyrmthalak in Lower Blackrock Spire, with that boss's gem marked "drops here" while you still need it.

## 0.50.0
- **Seal of Ascension** (new, under Quests): on the Unadorned Seal of Ascension and the three gems, a checklist of the Upper Blackrock Spire key's parts. The ones you have (bags and bank, this character only) are green with a tick; the ones you still need show the Lower Blackrock Spire boss that drops them: Gemstone of Spirestone from Highlord Omokk, Gemstone of Smolderthorn from War Master Voone, Gemstone of Bloodaxe from Overlord Wyrmthalak. Gone once Seal of Ascension is done.

## 0.49.0
- Bag item totals: the click that marks items can be changed. Under Bag item totals (+): **Hold** (Alt, Ctrl, Shift, two of them, or None) **and click** (left, right, middle, mouse 4 or 5). Alt + left click stays the default. The totals window's hint shows the click you picked.
- Bag item totals: a key binding, Key Bindings > TooltipExtras > **Bag totals: add or remove hovered item**. Bind any key, with a modifier if you like, and press it over an item.
- Settings: module options can be dropdowns now, not only tick boxes.

## 0.48.3
- Rep bar: fixed the bar's texture path from 0.48.2, which could leave the fill blank.

## 0.48.2
- Fixed: "attempt to compare local 'width' (a secret number value)" from Money.lua when hovering items in combat. The rep bar sized its fill from the tooltip's width, and a frame's size is secret in combat; the bar's overlay is reused for other tooltip lines (like the disenchant lines on a green), so the error came up there too. The bar now fills itself (status bars), and nothing reads a size.
- Quest rewards: the second tooltip's left-or-right check can't hit the same error in combat.

## 0.48.1
- Argent Dawn scourgestones: the stones under the rep bar are a table with lined-up columns, on the stones and on the Duke. **Have**, then one column per standing above yours (Revered, Exalted...) with how many more of that stone it takes once all your stones are in. A standing your stones already reach says "done". The more stones you get, the lower each column.

## 0.48.0
- Reputation tooltips all use the rep bar: the faction name, then a bar for your standing filled to where you are, and paler to where what you're carrying (bags and bank) gets you.
  - Duke Nicholas Zverenhoff: your scourgestones and unused Valor Tokens.
  - Master Smith Burninate: the Fiery Flux hand-ins you can make (up to Friendly), then your Dark Iron Residue.
  - Cloth quartermasters: your Runecloth.
  - The hand-in lists below stay as they were, under "Runecloth to each standing" and "Hand-ins to each standing".

## 0.47.0
- Argent Dawn scourgestones: hovering any scourgestone shows all your stones together.
  - A rep bar like the game's, filled to where you are in your standing, and paler to where handing in every stone you have (and using the tokens) gets you. Its text: "Honored 445 / 12,000 > 1,445", or "> Revered" when your stones reach it.
  - Below it, Corruptor's, Invader's and Minion's, each with how many you have (bags and bank) and how many more of that stone would get you to the first standing your stones don't reach ("Corruptor's 18   +212 for Revered").

## 0.46.0
- Argent Dawn scourgestones: the Valor Token each hand-in gives counts too. Using the token gives another 25 rep, so a hand-in is worth 50 and the stone counts roughly halve.
  - Minion's and Invader's hand-ins stop giving rep at Honored but their tokens don't, so from Honored they're worth 25 and still count toward Revered and Exalted.
  - Unused Valor Tokens in your bags and bank count as rep you already have; the Duke's tooltip shows how many and what they're worth.
  - No rep cap is listed for the token in Forever, so it's counted to Exalted.

## 0.45.3
- Reputation tooltips, shorter. Your bag addon already shows how many you have, so the long "You have…" lines are gone.
  - On a scourgestone: your standing ("Argent Dawn: Honored 420 / 12,000"), the rep per hand-in, and "To Revered: 18 / 464" (yours / needed), green once you have enough.
  - On the Duke: the rep per hand-in, then per standing the hand-ins and each stone as yours / needed ("Minion's 140 / 6,400"). Past Honored, Corruptor's only.
  - Master Smith Burninate and the cloth quartermasters lose the extra "per hand-in" notes.

## 0.45.2
- Reputation tooltips say whether a number is items or hand-ins. Item counts name the item and say how many go in each hand-in ("464 Corruptor's Scourgestones (464 hand-ins, 1 each)", "1,600 Minion's Scourgestones (20 per hand-in)"); hand-in counts say "hand-ins". Same on the Duke, the scourgestones, Master Smith Burninate and the cloth quartermasters. "Turn-in" is now "hand-in" throughout.
- Reputation tooltips: "You have" counts your bank too, and says how many of them are in it.
- Quest items: a quest Questie lists more than once (Corruptor's Scourgestones showed three times) shows once. Repeatable hand-ins read "Hand in: <quest> (repeatable)" in blue instead of "not picked up".

## 0.45.1
- Reputation tooltips: the grey "+6% rep (Diplomat 3)" line is gone. Diplomat and rep buffs still count in the numbers.

## 0.45.0
- Argent Dawn scourgestones: hovering a Minion's, Invader's or Corruptor's Scourgestone shows your Argent Dawn standing and how far into it you are, how many of that stone it takes to reach the next standing, and how far the ones you have get you ("140: 7 turn-ins, 175 rep, 4,660 to go"). Minion's and Invader's say they give no rep from Honored on. Diplomat and rep buffs count. Its own tick box, on by default.

## 0.44.0
- Quest rewards: more items that start a quest show what it gives.
  - **Essence of Eranikus**: the Chained Essence of Eranikus trinket, beside it like the Dire Maul books.
  - Raid boss trophies, as "Quest reward, choose one of:" with the item links (hover one for its stats):
    - **Head of Onyxia** (both factions): Onyxia Blood Talisman, Dragonslayer's Signet, Onyxia Tooth Pendant.
    - **Head of Nefarian** (both factions): Master Dragonslayer's Medallion, Orb or Ring.
    - **Heart of Hakkar**: Zandalarian Hero Badge, Charm or Medallion.
    - **Head of Ossirian the Unscarred**: Charm, Amulet, Choker or Pendant of the Shifting Sands.
    - **Eye of C'Thun**: Amulet, Cloak or Ring of the Fallen God.
  - Rewards checked on Wowhead Forever. Onyxia, Nefarian and C'Thun give theirs on the quest after the trophy's.

## 0.43.0
- **Quest rewards** (was Quest book rewards): an item a quest in your log wants now shows what turning that quest in gives you: "Turn in <quest> for:" with the item rewards, and the ones you choose from under "choose one of". Read from the game's quest log, so it works for any quest you have, Forever's own included. A quest with a single item reward also shows that item in the second tooltip, like the Dire Maul books. Its own tick box, on by default.

## 0.42.0
- **Quest book rewards** (new, under Quests): hover one of the Dire Maul class books (The Emerald Dream, Garona, Codex of Defense and the rest) and the trinket its quest gives, that class's **Royal Seal of Eldre'Thalas**, shows as a second tooltip beside it. The book's tooltip also gets a "Quest reward:" line. All nine classes.
- New file: restart the game client once (a /reload won't load it).

## 0.41.2
- **Fixed: the settings ran off the bottom of the page.** There are more settings than the Options > AddOns page is tall, and the lower ones were drawn over the Close button and past the window. The page now scrolls: mouse wheel, or the bar at its right edge. Opening a module's parts with + makes it longer, and it scrolls that far.

## 0.41.1
- Reputation (cloth quartermasters, Thorium Brotherhood, Argent Dawn scourgestones): the rep per turn-in now counts **Diplomat** from the Legacy Tree, +2% a rank. In Forever that talent replaces the old Human 10%, so Humans no longer get 10% on their own. Rep buffs count too, when you have them: WHEE! (Darkmoon Faire), Unburdened and Grim Visage (Hallow's End), +10% each. A grey line under the header shows the bonus used, e.g. "+6% rep (Diplomat 3)".

## 0.41.0
- **Minimap button.** Click it to open the settings; drag it to move it. Launchpad and other minimap collectors now list TooltipExtras, since they find addons by their minimap button.
- **Show minimap button** tick box at the top of the settings, on by default.
- New files (the button's libraries): restart the game client once (a /reload won't load them).

## 0.40.2
- Argent Dawn scourgestones: the bind prompt still showed. Now also confirms the Need/Greed roll prompt for scourgestones in a group, closes the popup again a moment later in case it opens after the confirm, and matches the stone by name when the loot link isn't ready. `/tte debug` prints which prompt fired.

## 0.40.1
- Argent Dawn scourgestones: new tick box **Loot scourgestones without the bind prompt** (on by default). Looting a Minion's, Invader's or Corruptor's Scourgestone in a group no longer asks you to confirm it will bind to you. Other items still ask.

## 0.40.0
- **Argent Dawn scourgestones** (new, under Reputation): hover Duke Nicholas Zverenhoff at Light's Hope Chapel for how many scourgestones it takes to reach each Argent Dawn standing above yours. Up to Honored: the turn-ins needed and what that is in Minion's (20 each), Invader's (10 each) or Corruptor's (1 each) Scourgestones. Past Honored: Corruptor's only, since Minion's and Invader's stop giving rep there. Plus how far the stones in your bags get you. 25 rep a turn-in, +10% for Humans. Stones are soulbound, so it counts stones, not gold.
- New file: restart the game client once (a /reload won't load it).

## 0.39.1
- Disenchant: a blue of item level 56 or more now shows a **0.13%** Nexus Crystal chance instead of 0.5%. Wowhead Forever's counts (about 100 crystals in 80,000 disenchants) put it near 1 in 770; the original game's table said 1 in 200. The expected value on those blues drops to match. Rows changed: armor 3 56-99, weapon 3 56-99.
- Disenchant: chances under 1% show two decimals.

## 0.39.0
- Items to keep: items are grouped by status instead of bags and bank: **Kept**, **Needed for a quest**, **For a quest you haven't picked up**, **No quest uses it**, **Safe to delete**, **Other items**, each with a count. Tiles only in the bank say "Bank"; items you no longer carry are greyed.
- Items to keep: **Tiles** or **List** view (next to the search box, remembered). The list shows each item's name, where it is (in bags / in bank) and its status on the right, including your keep note.

## 0.38.1
- Items to keep: fixed the empty window. It called the old global GetItemInfo, which Forever doesn't have, so every item failed. It uses C_Item.GetItemInfo now.
- Items to keep: the keyring is included, where keys like the Mallet of Zul'Farrak sit.
- Items to keep: when nothing shows, it says how many kinds of item it found in your bags and bank.

## 0.38.0
- Items to keep: the window shows your items as tiles, like a bag, under **Bags**, **Bank** and **Kept, not carried** (greyed). Each tile's border is its status colour (blue kept or needed, pale blue quest not picked up, orange no quest uses it, red safe to delete), and a tick marks items on your keep list. Hover a tile for its tooltip, click to select, Shift-click for a range.
- Items to keep: opening it from the /dranged window or Options closes that window, so the two don't overlap.
- Items to keep: if the window can't fill in, it now says why in chat instead of staying blank.

## 0.37.0
- Items to keep: the window now lists what's in your bags and bank, so you pick from your own items instead of typing them in.
  - Show **Quest and unique items** (default), **Everything** or **Kept items**, and search by name.
  - Each row shows the item, how many are in your bags and bank, and its status on the right (kept with your note, needed for a quest, leftover...).
  - Click rows to select them (Shift-click for a range, or Select all / Select none), add a note if you like, then **Keep** or **Don't keep**.
  - The bank is read when you open it and remembered per character, so it lists even when you're away from the bank.

## 0.36.0
- **Items to keep** (new): mark items you want to hang on to, like the Mallet of Zul'Farrak for the gong. A kept item's tooltip shows **On your keep list** (or **Keep: <your note>**) in blue, and Quest items never calls it a leftover.
  - Settings: **Edit keep list...** opens the list. Shift-click an item into the Item box (or type its ID), add a note if you like, then Add. Right-click a row to remove it.
  - Key binding: Key Bindings > TooltipExtras > **Keep / unkeep hovered item**. Hover an item and press it.
  - Chat: **/tte keep** opens the list, **/tte keep <item link or ID> [note]** adds one, **/tte unkeep <item link or ID>** removes one.
  - The list is account-wide.
- New files (KeepList.lua, Bindings.xml): restart the game client once (a /reload won't load them).

## 0.35.0
- Quest items: keys and other soulbound unique items that can't be equipped (Lamora's Key, Gemstone of Bloodaxe) now get a line too. They can be blue (needed), pale blue (quest not picked up) or orange (no quest in your log uses it / its quests are done), but never red: a key may still open a door.
- Quest items: your quest log is checked for every item, so an item a quest in your log needs shows **Needed for** even when it isn't a Quest Item, and even before the Questie list has finished building. Objective names must match the item exactly, so Linen Cloth doesn't match Bolt of Linen Cloth.
- Quest items: if Questie isn't ready a few seconds after login, the list build retries for about a minute.
- **/tte quest** shows whether the Questie list is built; **/tte quest <itemID>** shows which quests use that item and what your quest log matches.

## 0.34.0
- Quest items: every item with a "Quest Item" line now gets a line, even ones Questie doesn't know (Forever's own quests).
  - Your quest log is checked directly too: an objective naming the item shows **Needed for <quest>**, and the item a quest gives you to use shows **Used for <quest>** (blue).
  - A quest item Questie doesn't know and no quest in your log uses shows **No quest in your log uses this** in orange, with a grey note that it's probably a leftover but not certain. Red "safe to delete" stays for items Questie can confirm.

## 0.33.4
- Quest items: a quest in your log keeps the line blue even when you have more than it needs, and the count shows what's in your bags (13/10). No more grey "you have enough": better to keep extras than delete a stack by mistake.

## 0.33.3
- Quest items: fixed "Starts a quest: quest 0" on lots of items. Questie stores 0 for items that start no quest, and that was read as a quest. The same bug could also mark normal items "safe to delete".

## 0.33.2
- Quest items: new colours that don't blend into normal tooltip text. Bright blue when a quest needs the item (in your log, or it starts one), pale blue for a quest you haven't picked up, red for safe to delete, grey when you already have enough.

## 0.33.1
- Quest items: the line now sits right under the item name, or under the item's "Quest Item" line, instead of at the bottom.
- Each kind of line has its own colour: gold for still needed, orange for starts a quest, blue for a quest you haven't picked up, green for safe to delete, grey for needed but you already have enough.

## 0.33.0
- **Quest items** (new, under Quests, needs Questie): one line on item tooltips.
  - **Needed for <quest> (3/5)** when a quest in your log wants the item. Grey once that objective is done.
  - **Starts a quest: <quest>** on quest starter items you haven't done.
  - **Quest item: <quest> (not picked up)** on quest-only items whose quest you haven't done and isn't in your log.
  - **Quest leftover: safe to delete** on quest-only items every quest of which is done, or is for another race, class or faction, or lost to a pick-one quest you took instead.
  - Normal items (cloth, bars, herbs) only get the "Needed for" line and are never called leftovers. Items Questie doesn't know get no line.
- The item-to-quest list is built from Questie's database a few seconds after login, so the line appears shortly after you log in.
- New file: restart the game client once (a /reload won't load it).

## 0.32.3
- Thorium Brotherhood: the Flux block now reads "To Friendly (you're at 700 / 3,000 Neutral)", with the turn-ins and items indented under it, so it's clear those costs only get you to Friendly. The residue rows read "To Honored" and so on, "counted from Friendly".

## 0.32.2
- Thorium Brotherhood: a thin line and a little space between the Flux hand-ins and the Dark Iron Residue rows.

## 0.32.1
- Thorium Brotherhood: Incendosaur Scale and Coal get their own priced lines, and each Flux way (Kingsblood, Iron Bar, Heavy Leather) is priced on its own item. Before, one missing price (usually the scales) showed "no price" on all three ways.

## 0.32.0
- **Thorium Brotherhood** (new, under Reputation): hover Master Smith Burninate in Searing Gorge for what it takes to reach each standing above yours, with the auction house cost. Below Friendly: the turn-ins of Restoring Fiery Flux Supplies (2 Incendosaur Scale + 1 Coal, and 4 Kingsblood, 4 Iron Bar or 10 Heavy Leather), each way priced and the cheapest in green. From Friendly: Dark Iron Residue for Gaining Acceptance (4 each) to Honored, Revered and Exalted, plus how far the residue in your bags gets you. 25 rep a hand-in, +10% for Humans. Where residue stops giving rep isn't listed for Forever, so it's counted all the way to Exalted.
- New file: restart the game client once (a /reload won't load it).

## 0.31.0
- **Neutral auction prices** (new, under Other, off until you tick it): a **Neutral AH** line under Auctionator's Auction line with the price at the neutral auction houses (Booty Bay, Gadgetzan, Everlook), from AuctionatorSync's neutral price list. Follows Auctionator's stack price (Shift) and shows the age when it's a day or more old. Requires AuctionatorSync v1.4.3 or later.
- New file: restart the game client once (a /reload won't load it).

## 0.30.1
- Bag item totals: fixed Alt+click doing nothing in Baganator's saved views (the bank away from the bank, alts' bags and banks). Those buttons were taken for live bag slots.

## 0.30.0
- Bag item totals: **Combine stacks of the same item** tick at the bottom of the window (on by default). Four stacks of 20 show as one row, x80 (4 stacks), with the values added up. Right-clicking that row removes all four. Soulbound and tradeable copies stay on separate rows.

## 0.29.0
- Bag item totals: works in Baganator, in your bags, your bank, the bank view away from the bank, and alts' bags and banks. No hover needed first. Baganator uses Alt+click to flash matching items, so those flash as you mark them. Soulbound comes from Baganator's saved copy, so it's exact there.
- Bag item totals: marks in Baganator now follow the items when it redraws (it reuses its slot buttons).

## 0.28.0
- Bag item totals: works in EllesmereUI's saved view too, where you look at your bank (or an alt's bags or bank) from your bags without being at the bank. Hover one item there first, then Alt+click or drag as usual. Those items stay in the list until you remove them or clear, since they come from the saved copy. Soulbound is a guess there (bind on pickup and quest items count as bound).

## 0.27.0
- Bag item totals: works in the bank too (EllesmereUI's bank window, and other bank addons once you've hovered the item). Bag and bank items can be in the same selection. Bank items drop out of the list when the bank closes, since the game only shows what's in the bank while it's open.

## 0.26.0
- **Leatherworking:** Deeprock Salt shows **Salt Shaker** with the profit or loss from refining it into Refined Deeprock Salt (1 to 1) instead of selling it. Its own tick, "Refining Deeprock Salt", sits under Leatherworking. The Salt Shaker has a cooldown of about 3 days.

## 0.25.0
- Bag item totals: Alt+click and keep holding, then drag over more items to add them all. Starting on a marked item removes instead, so you can drag to unmark too. Selection now happens on the press, not the release. If the drag starts to pick the item up, it's put straight back.

## 0.24.0
- Bag item totals: the list has **Vendor**, **Auction** and **Disenchant** columns, each row's best value in green, and a **Total** row under the list in the same columns. Below that, the total if each item is sold its best way and how many go each way. Soulbound items show "bound" under Auction; a dash means no value that way. The window is wider and shows 12 rows before scrolling.

## 0.23.0
- Bag item totals: the window lists the selected items, best value first. Each row has the item's icon, name in its quality colour, stack size, and its best value with which way that is (auction, vendor or disenchant). Hover a row for the item's tooltip; right-click it to remove it. The list scrolls past 10 items, and the totals sit below it.

## 0.22.0
- **Bag item totals** (new, under Other, starts ticked): Alt+click items in your bags to mark them (a gold shade and a tick). A window adds up the marked items: all vendored, all auctioned, all disenchanted, and each sold its best way, with how many go each way. Auction and disenchant count the 5% auction house cut when that setting is on. Alt+click a marked item to unmark it; **Clear** or closing the window unmarks everything. Marks follow the items when EllesmereUI Bags redraws, and drop off items that are sold, moved or used.
- Works in EllesmereUI Bags, and in other bag addons once you've hovered the item. Not while the auction house is open, where Auctionator uses Alt+click.
- Adds the DrangedAddons window kit (Theme.lua, Widgets.lua, Window.lua) for the totals window.
- New files: restart the game client once (a /reload won't load them).

## 0.21.1
- No change in game. The disenchant table can now be checked against fresh Wowhead Forever counts and updated with `tools/disenchant` (see its README). The first check, 2026-11-14, found no rows that needed changing.

## 0.21.0
- Auctionator's **Disenchant** line, under Vendor and Auction, now shows the expected disenchant value on Forever gear. Auctionator only knows Warlords of Draenor and later gear, so TooltipExtras fills it in when Auctionator has none. Auctionator's files aren't touched. It follows the Enchanting **Disenchant value** tick box and needs Auctionator's "Show estimated disenchant item value" setting on.
- **Best way to sell** (new, under Other, starts ticked): of Auctionator's Vendor, Auction and Disenchant lines, the one worth the most turns green. Auction and disenchant count the 5% auction house cut when that setting is on, since vendoring has none.

## 0.20.0
- **Enchanting: Disenchant value** (new, starts ticked). On green, blue and purple weapons and armour: each material it can disenchant into with its quantity range and price each, the chance of getting it, its expected value (chance x average quantity x price), and the expected total. Auctionator's own disenchant line only covers Warlords of Draenor and later gear, so it shows nothing on Forever.
- The disenchant table is the original game's, checked against Wowhead Forever's disenchant counts for every material; they match. Forever has no Burning Crusade materials, so blues above level 65 give Large Brilliant Shards and purples above 60 give 1-2 Nexus Crystals.
- Essences count at the better of their own price and their combine/split value (3 lesser = 1 greater).
- New file: restart the game client once (a /reload won't load it).

## 0.19.1
- Chat links: with Chattynator loaded, TooltipExtras leaves hover tooltips to Chattynator instead of showing a second one. Recipe reagent lists still show on Chattynator's hovers.

## 0.19.0
- **Chat links** (new, under Other): hover an item, recipe, spell, quest, achievement or currency link in chat to see its tooltip without clicking. Starts ticked. Recipe reagent lists show on these hovers too; bag and profession-window hovers still keep the game's Reagents line.
- New file: restart the game client once (a /reload won't load it).

## 0.18.8
- Settings: the category notes wrap inside their column, so the Professions note no longer runs into Events. The Professions note is shorter too.
- Settings: **Recipe reagents** sits under its own **All professions** sub-heading below the professions, since it works on every profession's recipes rather than being one.

## 0.18.7
- Recipe reagents: a second thin gold line sits just below the Total row, so it's boxed in above and below.

## 0.18.6
- Recipe reagents: a thin gold line sits just above the Total row, so the total stands apart from the reagents without adding space.

## 0.18.5
- Recipe reagents: the "each" column is gone. Each reagent shows its single price in grey after the name, e.g. `8 x Soul Dust (4s 47c)`, and the cost column stays. A blank line separates the reagent list from the effect text.

## 0.18.4
- Recipe reagents: fixed the priced list not replacing the Reagents line. Forever splits that line with a `|n` line break, which was read as part of the first reagent's name.

## 0.18.3
- `/tte debug` turns on chat output for tracking down problems: what the recipe reagent hook sees on a linked recipe, and why it does or doesn't draw. If the reagent list hits an error, it's now printed once instead of failing silently.

## 0.18.2
- Recipe reagents: fixed the priced list never showing. The tooltip line hook was registered for every type instead of the plain line type the Reagents line uses, and the "Reagents:" match is more forgiving.

## 0.18.1
- Recipe reagents: only on recipes linked in chat. Hovered recipes and the profession window keep the game's own Reagents line.

## 0.18.0
- **Recipe reagents:** the priced reagent list now works for every profession, not just Enchanting: Alchemy, Blacksmithing, Cooking, Enchanting, Engineering, First Aid, Leatherworking, Mining and Tailoring (522 reagents from CraftRoute's Forever data). It has its own row under Professions, **Recipe reagents**, and starts ticked. The tick box under Enchanting from 0.17.0 is gone.

## 0.17.0
- **Enchanting:** enchant links and enchanting recipes (chat links, the profession window) swap the game's "Reagents:" line for a priced list. Each reagent gets a row with its count, the price each and the cost for the recipe, then the **Total**. Prices are the cheaper of the AH and the vendor price Auctionator has seen. The coins sit in aligned columns. Reagents you don't have enough of are red, as before. If a reagent has no price, its row says so and the total says "prices missing". It's a new tick box under Enchanting and starts ticked.

## 0.16.2
- Fishing: the catch % and the skill level each sit in their own column and line up down the tooltip. The header row labels them **catch** and **skill**. "your skill" is gone, and the zone rows show just the number.

## 0.16.1
- Fishing: added **Whimsyfin**, Forever's new fish (3% of catches in Redridge Mountains, from the School of Whimsyfin).

## 0.16.0
- Fishing: each zone now shows the fish's **catch %**, its share of everything caught in that zone (from Wowhead Forever's zone fishing tables), e.g. Raw Sagefish: Hillsbrad Foothills 34%, Loch Modan 20%, Stonetalon Mountains 14%. Up to 3 zones, best first. Zones under a quarter of the best one's share, or with under 200 recorded catches, are left out.
- Fishing: added Darkshore Grouper (29% in Darkshore) and the new Forever zones Riverglades and Zephras Isle (their skill shows as "?" until known).
- Fishing: Whitescale Salmon, Darkclaw Lobster, Large Raw Mightfish and Summer Bass have no Forever catches yet, so they use classic's rates and say "(classic data)". Spinefin Halibut is gone from the list (it's a mob drop, not a catch).

## 0.15.1
- Fishing: zone names stay white. Only the skill level is coloured green, yellow or red.

## 0.15.0
- **Fishing:** raw fish list the best zones to catch them, best first, with the fishing skill each zone needs so fish don't get away. Each zone is coloured by your fishing skill (pole and gear included): green if you catch it there now, yellow if you need a lure (the biggest one your skill can use), red if even a lure won't do it. Sagefish, Greater Sagefish, Oily Blackmouth, Firefin Snapper and Deviate Fish also name their school. Winter Squid and Summer Bass say which season. Zones come from Wowhead Forever's catch data. Whitescale Salmon, Spinefin Halibut, Darkclaw Lobster and Large Raw Mightfish have no Forever data yet and say so. Under Professions, with tick boxes for zones, colours and schools. All start ticked.

## 0.14.1
- Mage scrolls: lists checked against the method.gg guide. Dropped Imbue Spellbreak from the Comprehension 175 list (not in the game data). Tidied the Cryoblast, Confuse Beast and Rebuke Elemental lines. The heading now reads "Can decipher into:".

## 0.14.0
- **Mage scrolls:** untranslated Comprehension scrolls ("Scroll: TOPAZ YORAK" and the rest) list the scrolls they can turn into when deciphered, with a short effect for each. The result is random from the scroll's tier (Comprehension 1, 15, 50 or 175), read from its "Requires Comprehension" line. Under a new **Classes** heading in settings, starts ticked. Pools come from a Forever beta guide, so a few may be out of date.

## 0.13.0
- Settings: each profession and event has a **+** that opens its parts, each with its own tick box. The module's own box still turns all of it on or off, and open rows are remembered.
  - Darkmoon Faire: turn-in NPCs' quests, best deal at the other NPCs, ticket vendor, Sayge's fortunes.
  - Leatherworking: leather upgrades, curing hides.
  - Blacksmithing, Engineering, Enchanting, Mining, Tailoring, Green Hills and Cloth quartermasters have one part each for now.

## 0.12.3
- Settings page: modules are grouped under headings. **Professions** (Blacksmithing, Enchanting, Engineering, Leatherworking, Mining, Tailoring) on the left; **Events** (Darkmoon Faire), **Quests** (Green Hills of Stranglethorn) and **Reputation** (Cloth quartermasters, renamed from Cloth reputation) on the right. Your tick choices are kept.

## 0.12.2
- Cloth reputation: added **Belanaa Windveil**, the High Order cloth quartermaster in Dalaran. Same turn-in as the cities: Additional Runecloth, 20 Runecloth for 50 rep.

## 0.12.1
- Cloth reputation: shorter tooltip. The header is just "<Faction> reputation", and the "Additional Runecloth: 20 for 50 rep" note is gone.

## 0.12.0
- **Cloth reputation:** hovering a city's cloth quartermaster shows how much Runecloth you need to reach each standing above yours (Friendly, Honored, Revered, Exalted) with their faction, the number of turn-ins, and what the Runecloth costs on the AH. Covers Stormwind, Ironforge, Gnomeregan Exiles, Darnassus, Orgrimmar, Darkspear Trolls, Thunder Bluff and Undercity. Uses Forever's Additional Runecloth (20 Runecloth for 50 rep, +10% for Humans). The one-time donations aren't counted. It has its own tick box and starts ticked.

## 0.11.2
- Conversion lines name their profession in front, e.g. `Blacksmithing: Make Grinding Stone` and `Engineering: Make Blasting Powder`. Mining, Tailoring, Leatherworking and Enchanting essences get the same tag.

## 0.11.1
- Stone's grinding stone and blasting powder lines sit together, with no blank line between them.

## 0.11.0
- **Blacksmithing:** stone now also shows **Make Grinding Stone** with the profit or loss per grinding stone, against selling the stone. Rough and Coarse take 2 stone, Heavy 3, Solid and Dense 4. With Engineering ticked too, you can compare it with the blasting powder line. It has its own tick box and starts ticked.

## 0.10.0
- **Engineering:** stone now shows **Make Blasting Powder** with the profit or loss per powder, against selling the stone. Covers Rough, Coarse and Heavy (1 stone each), and Solid and Dense (2 stone each). Only on the stone, since powder can't be turned back. It has its own tick box and starts ticked.

## 0.9.0
- **Green Hills of Stranglethorn:** hovering Barnil Stonepot in Booty Bay shows what each chapter costs if you buy its pages off the AH, and the total. Pages you already carry (bags or bank) aren't counted. Chapters you've turned in or hold show as done, and the whole thing says done once the final quest is complete. Pages with no auction price are named. It has its own tick box and starts ticked.

## 0.8.1
- Sayge's tooltip is shorter: one line per buff, like `+10% Damage    pick 1 - 1` (first menu answer, then second).

## 0.8.0
- Darkmoon Faire: hovering **Sayge** lists each fortune buff (+10% Damage, Strength, Agility, Stamina, Intellect, Spirit, Armor, Magic Resistance) with the two answers to pick, numbered by their place in his menus.

## 0.7.2
- Ticket vendor: fixed the ticket section never showing. Forever's ticket is the Darkmoon Prize Ticket, a different item from classic's Darkmoon Faire Prize Ticket. Tickets are now recognised by name, and your count uses the real item.

## 0.7.1
- Ticket vendor: the ticket section now shows with any merchant window, including replacements of the default one. It finds the hovered item in the vendor's list instead of relying on the default window's buttons.

## 0.7.0
- Darkmoon Faire ticket vendor (Gelvas Grimegate): hovering an item priced in tickets shows its ticket price, how many tickets you have (bags and bank), and the cheapest quests to make up the difference, with each quest's cost and a total. The quests can come from any of the four turn-in NPCs and can be a mix, whichever adds up to the tickets you need for the least gold. Crafting is used where you know the recipe and it's cheaper, the same as on the NPCs.

## 0.6.0
- Darkmoon Faire: a **per ticket** column next to **cost**, with its own aligned coin columns. Both blocks share them, so they line up top to bottom. The order is still best value per ticket first.

## 0.5.5
- Darkmoon Faire: costs only show the coins they need. Copper-only costs show just copper, silver costs show silver and copper, and the leading coin isn't zero-padded. The coins still sit in their columns.

## 0.5.4
- Darkmoon Faire: the cost column now lines up exactly. Gold, silver and copper each sit in a fixed-width slot with the coin icons at fixed spots, so the icons form straight columns in both blocks. (0.5.3's padded text still drifted, because digits aren't all the same width.)

## 0.5.3
- Darkmoon Faire: the cost column lines up. Silver and copper always show two digits (`05`), and when any row in a block costs gold, every row in it shows gold too (`0`).

## 0.5.2
- Darkmoon Faire: each quest now shows what it costs to complete next to the tickets it gives, in place of the cost per ticket. The order is still best value per ticket first. The other NPCs' lines say `<< better value` (was `<< cheaper`), since a better deal can still cost more in total.

## 0.5.1
- Darkmoon Faire: under an NPC's own hand-ins, **Best at the other NPCs** lists the best hand-in at each of the other three, cheapest first. It's green and marked `<< cheaper` when it beats this NPC's best, so you can see where to go.

## 0.5.0
- **Darkmoon Faire:** hover a ticket turn-in NPC to see their hand-ins ranked by cost per ticket, buying the items off the AH. The cheapest is green and marked `<< best`. Items with no auction price go to the bottom.
  - Yebb Neblegear: beast parts (Small Furry Paws up to Evil Bat Eyes and Glowing Scorpid Blood).
  - Kerri Hicks: Blacksmithing (Coarse Weightstones up to Dense Grinding Stones).
  - Rinling: Engineering (Copper Modulators up to Thorium Widgets).
  - Chronos: Leatherworking (Embossed Leather Boots up to Rugged Armor Kits).
- Hand-ins this character can craft are tagged `[craft]` and cost the materials instead, bought at the cheaper of AH and vendor price (vendor prices come from Auctionator's merchant scans). If the item made is cheaper on the AH than its materials, the row says `[craftable, buying is cheaper]` and uses the AH price. Known recipes are saved per character when you open the profession window, so open it once after updating.
- The settings list is now **Professions and events**, with a Darkmoon Faire tick box (starts ticked).

## 0.4.1
- **Leatherworking:** hides now show **Cure Hide** with the profit or loss from curing instead of selling the hide. The salt counts at its auction price. Covers Light and Medium Hide (Salt), Heavy Hide (3 Salt), Thick Hide (Deeprock Salt) and Rugged Hide (Refined Deeprock Salt, makes 2 Cured Rugged Hides, so the profit is per craft).

## 0.4.0
- **Leatherworking:** leather now shows **Upgrade to <next leather>** with the profit or loss per upgraded leather, against selling what you have. Covers Ruined Leather Scraps to Light (3 per), Light to Medium (4), Medium to Heavy (5), Heavy to Thick (6) and Thick to Rugged (6). Rugged Leather gets no line. It has its own tick box under Professions and starts ticked.

## 0.3.1
- Mining and Tailoring lines now show only on ore and cloth. Bars and bolts can't be turned back, so they no longer get a line.

## 0.3.0
- **Tailoring:** cloth and bolts now show **Weave to Bolt** (on the cloth) or **Weave from Cloth** (on the bolt), with the profit or loss per bolt from weaving instead of selling the cloth. Covers Linen (2 per bolt), Wool (3), Silk (4), Mageweave (5) and Runecloth (5). It has its own tick box under Professions and starts ticked.

## 0.2.0
- **Mining:** ores and bars now show **Smelt to Bar** (on the ore) or **Smelt from Ore** (on the bar), with the profit or loss per bar from smelting instead of selling the ore. Covers Copper, Tin, Silver, Iron, Gold, Mithril, Truesilver, Dark Iron (8 ore per bar), Thorium, Azerothium (2 ore + Coal per bar) and Heavy Thorium. Coal counts at its auction price.
- The settings page now has a **Professions** list. Tick the ones you want tooltip lines for (Enchanting, Mining). Both start ticked.
- The 5% auction house cut box moved to the top of the page and applies to every profession. Your old setting carries over.

## 0.1.2
- Essence swap is down to one line. A lesser essence shows **Combine to Greater** and a greater shows **Split to Lesser**, each with the profit or loss (green or red). No more price rows, verdict line or flip line.
- The profit takes off the 5% AH cut when that option is on. If the other essence's price is out of date, the line says how old it is.

## 0.1.1
- Essence swap now says clearly what to do. Whichever of **3 lessers** or **1 greater** sells for more is green and tagged `<< better`. The other is greyed out.
- New verdict line: "Combine 3 into 1, sell the greater" or "Split 1 into 3, sell the lessers", with how much that gains on essences you already own (after the AH cut, if that option is on).
- The old profit line was an AH flip (buy one side, convert, sell the other). It read as a loss even when converting your own essences paid off. It's now labelled "Flip: ..." and only shows when the flip itself makes money.
- Trimmed to two price rows, 3 x lesser and the greater. Auctionator already shows single-item prices.

## 0.1.0
- First version. **Essence swap prices** on lesser and greater enchanting essences: the price of one lesser, three lessers and one greater (from Auctionator), and the profit or loss from combining 3 into 1 or splitting 1 into 3, after the 5% auction house cut (can be turned off). Old prices show their age.
- Settings in Options > AddOns > TooltipExtras, or `/tte`.
