local addonName, ns = ...

-- Written by Pi from the character snapshot and QuestieDB; /reload to see changes. Format and how
-- Pi fills it: lab/wow-forever/LEVELING.md.
ns.guide = {
    updated = 1797508460,
    character = "Feline-Nightblade",
    next = {
        { area = "Stormwind City", text = "Simon Tanner in Old Town: learn Fine Leather Belt and Light Leather Pants", map = 1453, x = 71.7, y = 63.0 },
        { area = "Stormwind City", text = "Auction House: Light Leather and Light Hide (Kingsblood for later). Craft belts, then pants" },
        { area = "Stormwind City", text = "Fly to Lakeshire" },

        { area = "Redridge Mountains", text = "Lakeshire: Verner Osgood, take Howling in the Hills", map = 1433, x = 25.9, y = 47.3, quest = 126, done = "accepted" },
        { area = "Redridge Mountains", text = "Lakeshire: WANTED poster for Lieutenant Fangore", map = 1433, x = 21.7, y = 46.4, quest = 180, done = "accepted" },
        { area = "Redridge Mountains", text = "Lakeshire: Guard Howe, south of town, take Blackrock Bounty", map = 1433, x = 26.4, y = 57.9, quest = 128, done = "accepted" },
        { area = "Redridge Mountains", text = "Yowler, the gnoll north of Lakeshire: his paw", map = 1433, x = 22.6, y = 21.4, quest = 126 },
        { area = "Redridge Mountains", text = "Render's Rock: 15 Blackrock Champions", map = 1433, x = 24.8, y = 11.5, quest = 128 },
        { area = "Redridge Mountains", text = "Corporal Keeshan inside: take Missing In Action, escort him out", map = 1433, x = 23.3, y = 12.6, quest = 219 },
        { area = "Redridge Mountains", text = "Lakeshire: turn in Howling in the Hills (Osgood), Missing In Action (Marris 28.4 49.0)", map = 1433, x = 25.9, y = 47.3, quest = 219 },
        { area = "Redridge Mountains", text = "Guard Howe: turn in Blackrock Bounty", map = 1433, x = 26.4, y = 57.9, quest = 128 },
        { area = "Redridge Mountains", text = "Shadowhide gnolls east (elite): pendants for Solomon's Law, pull one at a time", map = 1433, x = 75.0, y = 48.2, quest = 91 },
        { area = "Redridge Mountains", text = "Lieutenant Fangore (elite), north of the gnoll camp", map = 1433, x = 75.1, y = 37.1, quest = 180 },
        { area = "Redridge Mountains", text = "Lakeshire town hall: turn in Solomon's Law (Conacher) and Fangore (Magistrate Solomon)", map = 1433, x = 24.9, y = 44.5, quest = 180 },
        { area = "Redridge Mountains", text = "Ride west and south through Three Corners to Darkshire" },

        { area = "Duskwood", text = "Darkshire: Felicia Maline, get the flight point", map = 1431, x = 77.5, y = 44.3 },
        { area = "Duskwood", text = "Commander Ebonlocke: take The Night Watch", map = 1431, x = 73.5, y = 46.8, quest = 56, done = "accepted" },
        { area = "Duskwood", text = "Madame Eva: take The Totem of Infliction", map = 1431, x = 75.8, y = 45.3, quest = 101, done = "accepted" },
        { area = "Duskwood", text = "Calor: take Worgen in the Woods", map = 1431, x = 75.8, y = 47.6, quest = 173, done = "accepted" },
        { area = "Duskwood", text = "Elaine Carevin: take The Hermit", map = 1431, x = 75.3, y = 48.8, quest = 165, done = "accepted" },
        { area = "Duskwood", text = "Skeletal Warriors and Mages southeast: Night Watch, keep Skeleton Fingers for Eva", map = 1431, x = 79.3, y = 70.5, quest = 56 },
        { area = "Duskwood", text = "Nightbane Shadow Weavers: Worgen in the Woods", map = 1431, x = 63.2, y = 54.9, quest = 173 },
        { area = "Duskwood", text = "Darkshire: turn in The Night Watch (take the next) and Worgen in the Woods (take the next)", map = 1431, x = 73.5, y = 46.8, quest = 173 },
        { area = "Duskwood", text = "Nightbane Dark Runners: Worgen in the Woods part two", map = 1431, x = 63.8, y = 61.3, quest = 221 },
        { area = "Duskwood", text = "Skeletal Horrors in the middle: Night Watch part two, more Skeleton Fingers", map = 1431, x = 43.8, y = 51.4, quest = 57 },
        { area = "Duskwood", text = "Venom Web Spiders: Vial of Spider Venom for Eva", map = 1431, x = 38.5, y = 34.2, quest = 101 },
        { area = "Duskwood", text = "Abercrombie's hut: turn in The Hermit", map = 1431, x = 28.1, y = 31.5, quest = 165 },
        { area = "Duskwood", text = "Raven Hill Cemetery ghouls: Ghoul Fangs for Eva", map = 1431, x = 23.8, y = 37.1, quest = 101 },
        { area = "Duskwood", text = "Skeletal Fiends west: Night Watch part two", map = 1431, x = 19.9, y = 44.2, quest = 57 },
        { area = "Duskwood", text = "Darkshire: turn in Night Watch (Ebonlocke), Totem of Infliction (Eva), Worgen part two (Calor)", map = 1431, x = 75.8, y = 45.3, quest = 101 },
        { area = "Duskwood", text = "Darkshire: fly to Menethil Harbor", map = 1431, x = 77.5, y = 44.3 },

        { area = "Wetlands", text = "Menethil: James Halloran, turn in Crocs of the Sky", map = 1437, x = 8.6, y = 55.7, quest = 98072 },
        { area = "Wetlands", text = "Menethil: Tarrel Rockweaver, turn in In Search of the Excavation Team", map = 1437, x = 11.5, y = 52.2, quest = 306 },
        { area = "Wetlands", text = "Damaged Crate up the coast: turn in Reclaiming Goods, take The Search Continues", map = 1437, x = 13.5, y = 41.4, quest = 281 },
        { area = "Wetlands", text = "Sealed Barrel: turn in, take Search More Hovels", map = 1437, x = 13.6, y = 38.2, quest = 284 },
        { area = "Wetlands", text = "Half-buried Barrel: turn in, take Return the Statuette", map = 1437, x = 13.9, y = 34.8, quest = 285 },
        { area = "Wetlands", text = "Menethil: Karl Boran, turn in Return the Statuette, take the next", map = 1437, x = 8.3, y = 58.6, quest = 286 },
        { area = "Wetlands", text = "Menethil: Captain Stoutfist, turn in Return the Statuette. Then the boat to Auberdine", map = 1437, x = 9.9, y = 57.5, quest = 98189 },

        { area = "Darkshore", text = "Auberdine: Gershala Nightwhisper, turn in The Corruption Abroad", map = 1439, x = 38.3, y = 43.0, quest = 3765 },
        { area = "Darkshore", text = "Auberdine: fly to Astranaar" },

        { area = "Ashenvale", text = "Worn Chest north of Shael'dryn: the Iron Shaft", map = 1440, x = 54.4, y = 35.4, quest = 1026 },
        { area = "Ashenvale", text = "Shael'dryn: turn in Raene's Cleansing", map = 1440, x = 53.5, y = 46.2, quest = 1026 },
        { area = "Ashenvale", text = "Forest Song: Kayneth Stillwind, turn in", map = 1440, x = 85.2, y = 44.7, quest = 4581 },
        { area = "Ashenvale", text = "At 28: Circles of Imprisonment for Tower of Althalaxx, here and at 66.6 57.0", map = 1440, x = 81.6, y = 48.6, quest = 1140 },
        { area = "Ashenvale", text = "Maestra's Post: Delgren, turn in Tower of Althalaxx", map = 1440, x = 26.2, y = 38.7, quest = 1140 },
        { area = "Ashenvale", text = "Harlown Darkweave: buy Pattern: Herbalist's Gloves (learn it at 115)", map = 1440, x = 18.2, y = 60.0 },
        { area = "Ashenvale", text = "Talondeep Path south of Astranaar into Stonetalon", map = 1440, x = 42.2, y = 71.0 },

        { area = "Stonetalon Mountains", text = "Windshear Crag: Gerenzo Wrenchwhistle, take his arm", map = 1442, x = 63.5, y = 40.0, quest = 1096 },
        { area = "Stonetalon Mountains", text = "Ziz Fizziks: turn in Gerenzo Wrenchwhistle", map = 1442, x = 59.0, y = 62.6, quest = 1096 },
        { area = "Stonetalon Mountains", text = "Blackened Basilisks: Crystalized Scales for Mauren", map = 1442, x = 38.8, y = 49.2, quest = 1078 },
        { area = "Stonetalon Mountains", text = "Charred Vale: Bloodfury harpies, plus Singed Basilisks for any scales left", map = 1442, x = 32.5, y = 65.0, quest = 1057 },
        { area = "Stonetalon Mountains", text = "Stonetalon Peak: Keeper Albagorm, turn in Reclaiming the Charred Vale", map = 1442, x = 37.1, y = 8.1, quest = 1057 },
        { area = "Stonetalon Mountains", text = "Fly back toward Stormwind for Mauren" },

        { area = "Stormwind City", text = "Collin Mauren: turn in Retrieval for Mauren", map = 1453, x = 53.0, y = 86.6, quest = 1078 },
    },
    professions = {
        {
            name = "Fishing",
            notes = {
                "Expert (150-225): skill-ups come at the same pace in any water, so fish for loot. Floating Wreckage pools in Expert zones give Mithril Bound Trunks.",
                "Booty Bay in Stranglethorn is the easy spot: the Ratchet boat goes there, and the pools spawn inside the bay. Stay in town; the coast outside has level 40+ pirates.",
                "Expert zones need 225 for a sure catch. Use a Bright Bauble (+75) on pools so they don't get away.",
                "Arathi's Faldir's Cove (behind Stromgarde) also has Expert pools, but it's a level 30+ area. Leave it until later.",
                "For Cooking, fish inland water on the route instead (Astranaar's lake, Mirkfallon Lake) for Raw Bristle Whisker Catfish.",
                "At 225: Artisan comes from Nat Pagle's quest in Dustwallow Marsh. Its fish live in 225+ zones, so leave it for later levels.",
            },
            steps = {
                { area = "Stranglethorn Vale", text = "Booty Bay: Floating Wreckage pools in the bay (Ratchet boat)", map = 1434, x = 27.0, y = 77.0 },
                { area = "Ashenvale", text = "Lake around Astranaar for catfish, between quest turn-ins", map = 1440, x = 37.0, y = 51.0 },
            },
        },
        {
            name = "Skinning",
            notes = {
                "Expert (163 of 225): keep skinning beasts on the route.",
                "Skinning feeds Leatherworking: keep the Medium Hides for Cured Medium Hide.",
            },
        },
        {
            name = "Cooking",
            notes = {
                "Expert (145 of 225). Next: Crocolisk Gumbo, Halloran's recipe reward for Apprentice's Duties. Orange to 160.",
                "Gumbo needs Crocolisk Meat (the Giant Wetlands Crocolisks on the route) and Soothing Spices from a cooking supplies vendor.",
                "Goblin Deviled Clams, a trainer recipe, is orange too and uses the Tangy Clam Meat in your bags. Learn it at any city cooking trainer.",
                "175-225: Mithril Head Trout. Stuart Fleming in Menethil (8.2 58.6) or Kelsey Yance in Booty Bay sells the recipe; the raw trout comes from inland water in level 30+ zones.",
                "At 225: Artisan comes from Clamlette Surprise, Dirge Quikcleave in the Gadgetzan inn (Tanaris 52.6 28.1), level 35. Bring 12 Giant Egg, 10 Zesty Clam Meat, 20 Alterac Swiss to finish in one trip.",
            },
            steps = {
                { area = "Wetlands", text = "Giant Wetlands Crocolisks: keep the Crocolisk Meat for Gumbo", map = 1437, x = 18.6, y = 25.0 },
            },
        },
        {
            name = "Leatherworking",
            notes = {
                "89-104: Fine Leather Belt (6 Light Leather, 2 Coarse Thread), yellow now, gray at 115. Your 38 Light Leather makes 6; buy the rest.",
                "104-115: Light Leather Pants (10 Light Leather, 1 Cured Light Hide, 1 Fine Thread), gray at 130. About 300 Light Leather and 15 Light Hide in all for these two.",
                "115-125: Herbalist's Gloves (8 Medium Leather, 4 Kingsblood, 2 Fine Thread), orange to 135. Your Medium Leather covers it. Pattern from Harlown Darkweave, west Ashenvale.",
                "125: Expert from Telonis in Darnassus (level 20, 50s). Then Heavy Leather (5 Medium Leather) to 131 and Hillman's Shoulders (Cured Medium Hide, 4 Medium Leather, Fine Thread) to 145.",
                "145-151: Heavy Armor Kit (5 Heavy Leather, Fine Thread). After that, Raptor Hide Belt; pattern from Androd Fadran in Arathi, for when you level there.",
                "Patterns in your bags: Green Leather Armor learns at 130, Barbaric Leggings at 145.",
                "Keep skinned Medium Leather and Medium Hides for 115-145. Thread, salt and dye come from trade supplies vendors.",
            },
            steps = {
                { area = "Darnassus", text = "Telonis: Expert Leatherworking at 125", map = 1457, x = 64.4, y = 21.5 },
            },
        },
    },
    zones = {
        ["Wetlands"] = {
            "Cozy Sleeping Bag: lie on it 3 min outside towns for +3% XP (2 h, 1 h cooldown).",
            "Skip solo: The Dark Iron War and Bring Back a Bang (elite Dark Iron dwarves at the Dun Modr camp), and A Grim Task (34).",
            "Come back at 28: War Banners and From the Ashes (Stoutfist), Highland Hides (Halloran).",
            "Come back at 29: Ormer's Revenge part two (Ormer at the dig), The Cursed Crew (shipwreck 15 24), Bloom of the Heavens (Sylessa, Menethil), Howin Kindfeather's raptor quests (49 42).",
            "Stoutfist's A Friend of the Family goes to Bolvar in Stormwind: take it, you're back there for Mauren.",
            "Return the Statuette's Mariner Boots are below your Dark Leather Boots: take them to sell.",
        },
        ["Ashenvale"] = {
            "Come back at 28: Vengeful Trail (Maseara, Forest Song).",
            "Come back at 29: Forsaken Diseases (Kayneth's next). At 30: Raene's Cleansing goes on (Rusty Chests, 69 85).",
            "Fallen Sky Lake (30) waits for about 32.",
        },
        ["Stonetalon Mountains"] = {
            "Stonetalon Peak has the flight point; take it on the way out.",
        },
        ["Redridge Mountains"] = {
            "East side (Shadowhide gnolls, Lieutenant Fangore) is elite in Forever. Pull singles; if it goes badly, leave Solomon's Law and Fangore for a group.",
            "Skip solo (elites): Tharil'zun, WANTED: Gath'Ilzogg, WANTED: Incinerator Gar'im, Shadow Magic, An Unwelcome Guest (Bellygrub). What Comes Around... is in the Stockade dungeon.",
            "Skip: Rethban Ore (24, turns in at Northshire). Songblade Search (31, Dorin Songblade in Lakeshire) sends you to Whelgar's dig in the Wetlands; take it if you like, you're going there next.",
        },
        ["Duskwood"] = {
            "Elite: Stitched Patroller (27) around 34.8 73.4, south of the middle road. Give it room.",
            "Skip, gray or close: Jitters' Growling Gut, Raven Hill, Wolves at Our Heels, Eight-Legged Menaces, Deliveries to Sven, The Valor Family. Crime and Punishment is in the Stockade.",
            "Optional: Look To The Stars (Viktori) needs a Bronze Tube from the Auction House. Sven's Revenge (Sven, far west 7.8 34.1) is a long back-and-forth.",
            "Come back at 30: Night Watch part three (Plague Spreaders, Raven Hill), Worgen part three (31). Legend of Stalvan (28, Eva) runs through Westfall and Goldshire: only if you pass there.",
        },
        ["Stormwind City"] = {
            "Gear: leather greens, required level 20-24, Stamina first. Feral: Agility/Strength (of the Monkey, Tiger, Bear). Caster: Intellect/Spirit (of the Owl, Eagle).",
            "Transmogrifier: Fyrenz Vishonar, if you want to change looks while here.",
        },
    },
    quests = {
        [1017] = { note = "Level 25: Sarilus Foulborne stands alone in the northern Barrens. Off route: do it only if you pass there, else abandon. Turn in to Velene Starstrike, Ashenvale.", map = 1413, x = 48.2, y = 19.1 },
        [1140] = "Level 28: do it once you've dinged. Circles at 66.6 57.0 and 81.6 48.6; turn in to Delgren at Maestra's Post.",
        [86757] = { note = "Level 30: Jagged Orcish Swords from Horde Grunts (29-30), Curved Orcish Daggers from Horde Scouts. Do it at 29.", map = 1440, x = 84.0, y = 63.5 },
        [296] = "Level 29: come back at 29, Ormer Ironbraid at the dig.",
        [289] = { note = "Level 29: come back at 29. Cursed Sailors and Marines at the shipwreck; Snellig (29) is aboard.", map = 1437, x = 15.0, y = 23.7 },
        [303] = "Elite Dark Iron dwarves: skip solo and abandon.",
        [88756] = "Level 31 and inside the elite Dark Iron camp: skip solo and abandon.",
        [1035] = "Level 30: come back at 32. The Fallen Moonstone is on the Shadethicket Oracle at Fallen Sky Lake; turn in to Pelturas.",
        [1096] = { note = "Level 27: the arm drops from Gerenzo himself. Do it on the next Stonetalon trip; turn in to Ziz.", map = 1442, x = 64.5, y = 40.2 },
        [1078] = { note = "Level 26: Crystalized Scales from Stonetalon basilisks (Blackened ones here, Singed and Scorched further south). Turn in to Collin Mauren, Stormwind.", map = 1442, x = 35.5, y = 47.7 },
        [1076] = "Level 21, nearly gray: abandon unless you pass Westfall.",
        [91] = { note = "Shadowhide gnolls east of Lakeshire are elite in Forever: pull singles. Turn in to Bailiff Conacher in the town hall.", map = 1433, x = 75.0, y = 48.2 },
        [180] = { note = "Fangore is elite in Forever: clear around him first. Turn in to Magistrate Solomon.", map = 1433, x = 75.1, y = 37.1 },
        [34] = { note = "Bellygrub is a level 24 elite: skip solo. Abandon it or bring a group.", map = 1433, x = 10.6, y = 49.3 },
    },
}
