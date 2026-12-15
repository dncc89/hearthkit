local addonName, ns = ...

-- Written by Pi from the character snapshot and QuestieDB; /reload to see changes. Format and how
-- Pi fills it: lab/wow-forever/LEVELING.md.
ns.guide = {
    updated = 1797336508,
    character = "Feline-Nightblade",
    next = {
        { area = "Wetlands", text = "Damaged Crate up the coast: turn in Reclaiming Goods, take The Search Continues", map = 1437, x = 13.5, y = 41.4, quest = 281 },
        { area = "Wetlands", text = "Sealed Barrel: turn in, take Search More Hovels", map = 1437, x = 13.6, y = 38.2, quest = 284 },
        { area = "Wetlands", text = "Half-buried Barrel: turn in, take Return the Statuette", map = 1437, x = 13.9, y = 34.8, quest = 285 },
        { area = "Wetlands", text = "Giant Wetlands Crocolisks on the north coast: skins for Halloran, keep the meat", map = 1437, x = 18.6, y = 25.0, quest = 471 },
        { area = "Wetlands", text = "Mosshide Trappers: Crude Flint for Rethiel", map = 1437, x = 31.2, y = 33.9, quest = 277 },
        { area = "Wetlands", text = "Excavation site: Merrin Rockweaver, turn in, take the next (back to Tarrel)", map = 1437, x = 38.9, y = 52.3, quest = 305 },
        { area = "Wetlands", text = "Ormer Ironbraid next to her: take Ormer's Revenge", map = 1437, x = 38.2, y = 50.9, quest = 294, done = "accepted" },
        { area = "Wetlands", text = "Mottled Raptors and Screechers west of the dig", map = 1437, x = 26.0, y = 47.7, quest = 294 },
        { area = "Wetlands", text = "Ormer Ironbraid: turn in Ormer's Revenge", map = 1437, x = 38.2, y = 50.9, quest = 294 },
        { area = "Wetlands", text = "Black Oozes south of Dun Modr: Sida's Bag", map = 1437, x = 44.9, y = 26.1, quest = 470 },
        { area = "Wetlands", text = "Dun Modr: Longbraid the Grim, turn in Fall of Dun Modr", map = 1437, x = 49.8, y = 18.3, quest = 472 },
        { area = "Wetlands", text = "Rethiel the Greenwarden: turn in Fire Taboo", map = 1437, x = 56.4, y = 40.4, quest = 277 },
        { area = "Wetlands", text = "Menethil: James Halloran, turn in Apprentice's Duties (take the Crocolisk Gumbo recipe)", map = 1437, x = 8.6, y = 55.7, quest = 471 },
        { area = "Wetlands", text = "Menethil: Sida, turn in Digging Through the Ooze", map = 1437, x = 11.8, y = 58.0, quest = 470 },
        { area = "Wetlands", text = "Menethil: Tarrel Rockweaver, turn in In Search of the Excavation Team", map = 1437, x = 11.5, y = 52.2, quest = 306 },
        { area = "Wetlands", text = "Menethil: Karl Boran, turn in Return the Statuette, take the next", map = 1437, x = 8.3, y = 58.6, quest = 286 },
        { area = "Wetlands", text = "Menethil: Captain Stoutfist, turn in Return the Statuette. Then the boat to Auberdine", map = 1437, x = 9.9, y = 57.5, quest = 98189 },

        { area = "Darkshore", text = "Auberdine: fly to Astranaar" },

        { area = "Ashenvale", text = "Worn Chest north of Shael'dryn: the Iron Shaft", map = 1440, x = 54.4, y = 35.4, quest = 1026 },
        { area = "Ashenvale", text = "Shael'dryn: turn in Raene's Cleansing", map = 1440, x = 53.5, y = 46.2, quest = 1026 },
        { area = "Ashenvale", text = "Forest Song: Kayneth Stillwind, turn in", map = 1440, x = 85.2, y = 44.7, quest = 4581 },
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
                "To 98: Cured Medium Hide (Medium Hide + Salt). Skin beasts on the route for the hides.",
                "98-125: Dark Leather Belt (Fine Leather Belt, Cured Medium Hide, Fine Thread, Gray Dye).",
                "125: Expert from Telonis in Darnassus, a hop from the Auberdine boat. Then Hillman's Cloak (Heavy Leather + Fine Thread) to 153.",
                "Salt, thread and dye come from trade supplies vendors.",
            },
            steps = {
                { area = "Ashenvale", text = "Aayndia Floralwind in Astranaar: Journeyman trainer, learn new recipes", map = 1440, x = 35.9, y = 52.1 },
                { area = "Darnassus", text = "Telonis: Expert Leatherworking at 125", map = 1457, x = 64.6, y = 21.5 },
            },
        },
    },
    zones = {
        ["Wetlands"] = {
            "Cozy Sleeping Bag: lie on it 3 min outside towns for +3% XP (2 h, 1 h cooldown).",
            "At 27: Uncovering the Past (Prospector Whelgar at the dig, relics 32 51) and Ormer's next (Scytheclaws and Razormaws by the dig, 34 48). Do them on the dig visit if you've dinged.",
            "Skip solo: The Dark Iron War and Bring Back a Bang (elite Dark Iron dwarves at the Dun Modr camp), and A Grim Task (34). Abandon the two in your log.",
            "Come back at 28: War Banners and From the Ashes (Stoutfist), Highland Hides (Halloran).",
            "Come back at 29: The Cursed Crew (shipwreck 15 24), Bloom of the Heavens (Sylessa, Menethil), Howin Kindfeather's raptor quests (49 42).",
            "Stoutfist's A Friend of the Family goes to Bolvar in Stormwind: take it if you're heading there.",
            "Halloran's rewards: take the Gumbo recipe. The Poncho (+5 Stamina) only trades your cloak's Agility and Strength for it.",
            "Return the Statuette's Mariner Boots are below your Dark Leather Boots: take them to sell.",
        },
        ["Ashenvale"] = {
            "Come back at 28: The Tower of Althalaxx (circles at 66.6 57.0 and 81.6 48.6), Vengeful Trail (Maseara, Forest Song).",
            "Come back at 29: Forsaken Diseases (Kayneth's next). At 30: Raene's Cleansing goes on (Rusty Chests, 69 85).",
            "Fallen Sky Lake (30) waits for about 32.",
        },
        ["Stonetalon Mountains"] = {
            "Next trip from Astranaar: Retrieval for Mauren (26) and Gerenzo Wrenchwhistle (27), both in your log.",
        },
        ["Redridge Mountains"] = {
            "Skip solo: An Unwelcome Guest (Bellygrub, 24 elite), Shadow Magic (Blackrock Shadowcasters, elite).",
        },
        ["Duskwood"] = {
            "Not routed. Check the main road for elite Stitched Patrollers first; QuestieDB lists them, Forever may not have them.",
            "If it's clear: Jitters' Growling Gut (20), Raven Hill (20), Eight-Legged Menaces (21), Wolves at Our Heels (21), Deliveries to Sven (23).",
        },
        ["Stormwind City"] = {
            "Gear: leather greens, required level 20-24, Stamina first. Feral: Agility/Strength (of the Monkey, Tiger, Bear). Caster: Intellect/Spirit (of the Owl, Eagle).",
            "Transmogrifier: Fyrenz Vishonar, if you want to change looks while here.",
        },
    },
    quests = {
        [1017] = { note = "Level 25: Sarilus Foulborne stands alone in the northern Barrens. Off route: do it only if you pass there, else abandon. Turn in to Velene Starstrike, Ashenvale.", map = 1413, x = 48.2, y = 19.1 },
        [1140] = "Level 28: come back at 28. Circles at 66.6 57.0 and 81.6 48.6; turn in to Delgren at Maestra's Post.",
        [289] = { note = "Level 29: come back at 29. Cursed Sailors and Marines at the shipwreck; Snellig (29) is aboard.", map = 1437, x = 15.0, y = 23.7 },
        [303] = "Elite Dark Iron dwarves: skip solo and abandon.",
        [88756] = "Level 31 and inside the elite Dark Iron camp: skip solo and abandon.",
        [1035] = "Level 30: come back at 32. The Fallen Moonstone is on the Shadethicket Oracle at Fallen Sky Lake; turn in to Pelturas.",
        [1096] = { note = "Level 27: the arm drops from Gerenzo himself. Do it on the next Stonetalon trip; turn in to Ziz.", map = 1442, x = 64.5, y = 40.2 },
        [1078] = { note = "Level 26: Crystalized Scales from Stonetalon basilisks (Blackened ones here, Singed and Scorched further south). Turn in to Collin Mauren, Stormwind.", map = 1442, x = 35.5, y = 47.7 },
        [1076] = "Level 21, nearly gray: abandon unless you pass Westfall.",
        [91] = { note = "Level 23 but alone in Redridge: do it if you go there. Pendants drop from Shadowhide gnolls east of Lakeshire.", map = 1433, x = 70.8, y = 47.1 },
        [34] = { note = "Bellygrub is a level 24 elite: skip solo. Abandon it or bring a group.", map = 1433, x = 10.6, y = 49.3 },
    },
}
