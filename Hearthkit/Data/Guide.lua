local addonName, ns = ...

-- Written by Pi from the character snapshot and QuestieDB; /reload to see changes. Format and how
-- Pi fills it: lab/wow-forever/LEVELING.md.
ns.guide = {
    updated = 1796906453,
    character = "Feline-Nightblade",
    next = {
        { area = "Stonetalon Mountains", text = "Sleeping bag: Pocket Litter, turn in Stepping Stones, take Scramble. Optional: Rekindle, light the Firepit beside it", map = 1442, x = 40.8, y = 52.6, quest = 79192 },
        { area = "Stonetalon Mountains", text = "Mound of Dirt just north: turn in Scramble, take Wet Job (the rest is in the notes)", map = 1442, x = 39.6, y = 49.8, quest = 79980 },
        { area = "Stonetalon Mountains", text = "Windshear Crag: Ziz Fizziks, turn in Further Instructions", map = 1442, x = 59.0, y = 62.6, quest = 1095 },
        { area = "Ashenvale", text = "Bathran's Haven: loot 5 Plant Bundles", map = 1440, x = 31.2, y = 23.0, quest = 1010 },
        { area = "Ashenvale", text = "Orendil Broadleaf: turn in, take Orendil's Cure", map = 1440, x = 26.4, y = 38.6, quest = 1020, done = "accepted" },
        { area = "Ashenvale", text = "Take The Ancient Statuette from Talen", map = 1440, x = 14.8, y = 31.3, quest = 1007, done = "accepted" },
        { area = "Ashenvale", text = "Grab the statuette on the strand, then back to Talen", map = 1440, x = 14.2, y = 20.6, quest = 1007 },
        { area = "Ashenvale", text = "Saltspittle murlocs by Teronis' corpse: kill until the Glowing Gem drops", map = 1440, x = 20.9, y = 42.8, quest = 1023 },
        { area = "Ashenvale", text = "Astranaar: Pelturas Whitemoon, turn in and take Elune's Tear", map = 1440, x = 37.4, y = 51.8, quest = 1033, done = "accepted" },
        { area = "Ashenvale", text = "Astranaar: Raene Wolfrunner, turn in and take the next part", map = 1440, x = 36.6, y = 49.6, quest = 1024, done = "accepted" },
        { area = "Ashenvale", text = "Elune's Tear: pick up the glowing stone east of Astranaar", map = 1440, x = 46.3, y = 46.3, quest = 1033 },
        { area = "Ashenvale", text = "Shael'dryn: turn in Raene's Cleansing", map = 1440, x = 53.5, y = 46.2, quest = 1024 },
        { area = "Ashenvale", text = "Astranaar: Pelturas, turn in and take The Ruins of Stardust", map = 1440, x = 37.4, y = 51.8, quest = 1034, done = "accepted" },
        { area = "Ashenvale", text = "Ruins of Stardust: 5 handfuls from the bushes", map = 1440, x = 33.5, y = 67.8, quest = 1034 },
        { area = "Ashenvale", text = "Astranaar: Pelturas, turn in. Then the Talondeep Path to Stonetalon", map = 1440, x = 37.4, y = 51.8, quest = 1034 },

        { area = "Stonetalon Mountains", text = "Talondeep Path from Astranaar (shorter than flying to the Peak). Kaela Shadowspear: turn in On Guard, take the next (Gaxim, next to her)", map = 1442, x = 59.9, y = 66.8, quest = 1070 },
        { area = "Stonetalon Mountains", text = "Gaxim Rustfizzle: turn in, take A Gnome's Respite", map = 1442, x = 59.5, y = 67.2, quest = 1071, done = "accepted" },
        { area = "Stonetalon Mountains", text = "Take Super Reaper 6000 from Ziz Fizziks", map = 1442, x = 59.0, y = 62.6, quest = 1093, done = "accepted" },
        { area = "Stonetalon Mountains", text = "Windshear Crag: 10 Venture Co. Loggers, 10 Deforesters", map = 1442, x = 66.8, y = 51.9, quest = 1071 },
        { area = "Stonetalon Mountains", text = "Same valley: Venture Co. Operators drop the blueprints", map = 1442, x = 62.4, y = 53.0, quest = 1093 },
        { area = "Stonetalon Mountains", text = "Piznik in Windshear Mine: take Gerenzo's Orders, wait while he mines, take the ore", map = 1442, x = 71.9, y = 60.0, quest = 1090 },
        { area = "Stonetalon Mountains", text = "Ziz Fizziks: turn in the blueprints and the ore", map = 1442, x = 59.0, y = 62.6, quest = 1092 },
        { area = "Stonetalon Mountains", text = "Gaxim: turn in A Gnome's Respite. Then south down the Webwinder Path, through Malaka'jin (Horde) into the Barrens", map = 1442, x = 59.5, y = 67.2, quest = 1071 },

        { area = "The Barrens", text = "Nailed Plank south of Camp Taurajo: turn in the note, take Stepping Stones", map = 1413, x = 46.4, y = 73.8, quest = 79008 },
        { area = "The Barrens", text = "Ratchet (neutral): Sputtervalve, turn in Further Instructions, take the next. Grab the flight path", map = 1413, x = 63.0, y = 37.2, quest = 1095, done = "accepted" },

        { area = "Stormwind City", text = "Auction House: replace the level 12 pieces (see the Stormwind notes)" },
        { area = "Stormwind City", text = "Collin Mauren: turn in A Scroll from Mauren. Skip his Westfall follow-up", map = 1453, x = 53.0, y = 86.6, quest = 1075 },
        { area = "Stormwind City", text = "Deeprun Tram to Ironforge" },

        { area = "Ironforge", text = "Lomac Gearstrip: turn in An Old Colleague. Skip his potion follow-up. Then east through Dun Morogh into Loch Modan", map = 1455, x = 72.1, y = 51.9, quest = 1072 },

        { area = "Loch Modan", text = "Mountaineer Rockgar at Dun Algaz: take The Algaz Gauntlet", map = 1432, x = 25.4, y = 10.4, quest = 455, done = "accepted" },

        { area = "Wetlands", text = "Dragonmaw camp by the road north: 8 Scouts, 6 Grunts. Then on to Menethil", map = 1437, x = 48.3, y = 76.8, quest = 455 },
        { area = "Wetlands", text = "Menethil: Tarrel Rockweaver, turn in Unrequited Love", map = 1437, x = 11.5, y = 52.2, quest = 98461 },
        { area = "Wetlands", text = "Take Spoils of War from Valstag Ironjaw", map = 1437, x = 10.1, y = 56.9, quest = 98197, done = "accepted" },
        { area = "Wetlands", text = "Take Claws from the Deep from Karl Boran", map = 1437, x = 8.3, y = 58.6, quest = 279, done = "accepted" },
        { area = "Wetlands", text = "Caitlin Grassman: turn in Seeking Caitlin, take Alchemical Hazards", map = 1437, x = 11.9, y = 58.8, quest = 98282, done = "accepted" },
        { area = "Wetlands", text = "Take The Greenwarden from First Mate Fitzsimmons", map = 1437, x = 10.9, y = 59.6, quest = 463, done = "accepted" },
        { area = "Wetlands", text = "Timber and iron lie around the harbor's west edge. Then Valstag", map = 1437, x = 5.0, y = 57.0, quest = 98197 },
        { area = "Wetlands", text = "North coast: 12 Bluegill Murlocs and Gobbler (18.1 39.8 or 15.2 41.5)", map = 1437, x = 16.4, y = 39.0, quest = 279 },
        { area = "Wetlands", text = "Wenna Silkbeard (Special Goods), up the north coast: buy the Mystic Sarong (needs level 24, about 1g)", map = 1437, x = 25.6, y = 25.8 },
        { area = "Wetlands", text = "Menethil: Karl Boran, turn in Claws from the Deep", map = 1437, x = 8.3, y = 58.6, quest = 279 },
        { area = "Wetlands", text = "Thelgen Rock: Leech and Cave Stalkers until a gland drops", map = 1437, x = 47.7, y = 62.1, quest = 98282 },
        { area = "Wetlands", text = "Take Daily Delivery from Einar Stonegrip", map = 1437, x = 49.9, y = 39.4, quest = 469, done = "accepted" },
        { area = "Wetlands", text = "Rethiel the Greenwarden: turn in, take Tramping Paws", map = 1437, x = 56.4, y = 40.4, quest = 276, done = "accepted" },
        { area = "Wetlands", text = "Mosshide gnolls: 15 Gnolls, 10 Mongrels. Then back to Rethiel", map = 1437, x = 62.5, y = 67.0, quest = 276 },
        { area = "Wetlands", text = "Menethil: Caitlin, turn in the gland", map = 1437, x = 11.9, y = 58.8, quest = 98282 },
        { area = "Wetlands", text = "Menethil: Valstag, turn in The Algaz Gauntlet", map = 1437, x = 10.1, y = 56.9, quest = 455 },
        { area = "Wetlands", text = "Menethil: James Halloran, turn in, take Young Crocolisk Skins", map = 1437, x = 8.6, y = 55.7, quest = 484, done = "accepted" },
        { area = "Wetlands", text = "Young Wetlands Crocolisks just north of town, then Halloran", map = 1437, x = 17.8, y = 47.1, quest = 484 },
        { area = "Wetlands", text = "Wetlands list done (about 25 and a half): boat from Menethil to Auberdine, fly to Stonetalon Peak for the return trip (order in the notes below)" },
    },
    professions = {
        {
            name = "Fishing",
            notes = {
                "Ashenvale, Stonetalon and Wetlands catch a fish every cast from skill 150. A Shiny Bauble (+25, fishing supplies vendors) gets you there now.",
                "Fish where the route already stops; no detours needed until 225. Inland water (Astranaar's lake, Mirkfallon Lake) gives Raw Bristle Whisker Catfish, the fish Cooking needs.",
                "If fish keep getting away or you mostly catch junk, tell Pi: Forever's thresholds may differ.",
                "At 225: Artisan comes from Nat Pagle's quest in Dustwallow Marsh. Its fish live in 225+ zones, so leave it for later levels.",
            },
            steps = {
                { area = "Ashenvale", text = "Lake around Astranaar, between quest turn-ins", map = 1440, x = 37.0, y = 51.0 },
                { area = "Stonetalon Mountains", text = "Mirkfallon Lake, north of the Venture Co. valley (optional)", map = 1442, x = 50.0, y = 40.0 },
                { area = "Wetlands", text = "Menethil Harbor docks: the route passes here three times", map = 1437, x = 7.0, y = 60.0 },
            },
        },
        {
            name = "Skinning",
            notes = {
                "Expert trained (150 of 225): keep skinning beasts on the route.",
                "Skinning feeds Leatherworking: keep the Medium Hides for Cured Medium Hide.",
            },
        },
        {
            name = "Cooking",
            notes = {
                "To 150: cook the Raw Bristle Whisker Catfish you fish up on this route. Orange to 140, yellow to 160.",
                "No catfish recipe yet? Catherine Leland sells it in the Stormwind canals (45.8 58.2).",
                "Know Crocolisk Steak? Wetlands crocolisks (Young Crocolisk Skins) drop the meat; add Mild Spices. Yellow from 120.",
                "Past 150 you need Expert Cooking, a book usable from 125. Then Goblin Deviled Clams (trainer recipe) to 175.",
            },
            steps = {
                { area = "Ashenvale", text = "Shandrina at Mystral Lake: buy the Expert Cookbook once you're 125", map = 1440, x = 49.6, y = 67.0 },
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
        ["Darkshore"] = {
            "Skipped: only The Absent Minded Prospector is up here.",
        },
        ["Ashenvale"] = {
            "Route: this western loop from Astranaar, then Stonetalon by the Talondeep Path with a Barrens hop for the Cozy Sleeping Bag chain, then the Auberdine boat to Menethil.",
            "Return trip right after the Wetlands list, at about 25 and a half: fly in to Stonetalon Peak, then south. Stonetalon Supply Run (26) and the sleeping bag steps (Pocket Litter, Mound of Dirt) near the Peak, Ziz at Windshear Crag (turn in Further Instructions, Gerenzo at 27), then the Talondeep Path into Ashenvale for An Aggressive Defense and Raene's Cleansing (Raene), Ruuzel (Talen), Culling the Threat, The Tower of Althalaxx, Kayneth Stillwind (Forest Song). Elemental Bracers (Velene, 49.8 67.2) too. Going then rather than later keeps the 24-25 quests from turning green, and the bag's +3% XP starts sooner.",
            "Fallen Sky Lake (30) waits for about 32.",
        },
        ["Stonetalon Mountains"] = {
            "Gaxim then offers An Old Colleague (Ironforge) and A Scroll from Mauren (Stormwind): talk quests, take them if you'll pass.",
            "Come back at 27: Gerenzo Wrenchwhistle (Ziz's next), his arm from Gerenzo in Windshear Mine.",
            "Sleeping bag chain after the Mound of Dirt: Wet Job sends you to the Carved Figurine at the Loch Modan dam (49.4 12.9), then Thoradin's Wall in Arathi (22.5 24.1) for the last two steps and the bag. Quest level 32, but each step is only an object to reach; see the Arathi notes.",
            "Come back at 26: Stonetalon Supply Run (Night Elf Courier, 48.7 39.9).",
        },
        ["Wetlands"] = {
            "Return trip after this list: Stonetalon Peak first (Supply Run at 26, sleeping bag: Pocket Litter, Mound of Dirt), south to Ziz at Windshear Crag (Further Instructions, Gerenzo at 27), then the Talondeep Path into Ashenvale for the 24-27 quests in your log and Kayneth at Forest Song.",
            "Come back at 26: In Search of the Excavation Team (Tarrel), Digging Through the Ooze (Sida).",
            "Come back at 27: Reclaiming Goods (Karl Boran's next).",
            "Extra if you pass Ironforge: Pilot Longbeard's Stonegear's Search (23) leads to Search for Incendicite (22); the ore veins are at Thelgen Rock (48 61).",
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
            "Skip legs: the Mystic Sarong waits in the Wetlands.",
            "Transmogrifier: Fyrenz Vishonar, if you want to change looks while here.",
        },
        ["The Barrens"] = {
            "Horde land: a guard pulling you flags you for PvP, so give Camp Taurajo, Malaka'jin and Sun Rock room. The flag wears off a few minutes out of combat.",
            "Back to Stonetalon the same way: the road through Malaka'jin, then up the Webwinder Path and west to Sun Rock Retreat.",
        },
        ["Arathi Highlands"] = {
            "Level 30-40 zone: stay by the wall.",
            "The climb: barrel, the board sticking out, cart top, wall top. Follow the wall south on its right side, jump up where it steps, and the hallway ends at the bag.",
            "The Southshore boat sails on to Auberdine.",
            "Using the bag: only outside inns and cities. Lie on it 3 min for +3% XP (2 h, 1 h cooldown); logging out in it counts as an inn.",
        },
    },
    quests = {
        [4581] = { note = "Level 29 talk quest: Kayneth Stillwind at Forest Song, far east Ashenvale. Keep it for the Ashenvale return.", map = 1440, x = 85.2, y = 44.7 },
        [1025] = "Raene's level 24 quest, taken before you left: keep it for the Ashenvale return.",
        [1026] = "Level 27: keep it for the Ashenvale return.",
        [1023] = "Turn in to Raene Wolfrunner in Astranaar.",
        [1024] = "Shael'dryn stands east of Astranaar, past Elune's Tear.",
        [1092] = "Turn in to Ziz Fizziks.",
        [469] = "Turn in to James Halloran in Menethil Harbor.",
        [455] = "Turn in to Valstag Ironjaw in Menethil Harbor.",
        [98461] = "Turn in to Tarrel Rockweaver in Menethil Harbor.",
        [1035] = "Level 30: come back at 32. The Fallen Moonstone is on the Shadethicket Oracle at Fallen Sky Lake; turn in to Pelturas.",
        [1009] = "Level 25: come back at 27.",
        [1008] = { note = "Level 19: not routed, but the statuette step puts you on the Zoram Strand where its naga are. Grab the heads there if you like; turn in to Shindrell Swiftfire, Astranaar.", map = 1440, x = 14.5, y = 22.0 },
        [1054] = { note = "Level 25: come back at 27. Dal Bloodclaw, Thistlefur camp. Raene Wolfrunner, Astranaar.", map = 1440, x = 39.6, y = 36.3 },
        [973] = { note = "Level 24: come back at 26. Ilkrud Magthrull, south of Maestra's Post.", map = 1440, x = 25.3, y = 60.7 },
        [91] = { note = "Level 23 but alone in Redridge: do it if you go there. Pendants drop from Shadowhide gnolls east of Lakeshire.", map = 1433, x = 70.8, y = 47.1 },
        [34] = { note = "Bellygrub is a level 24 elite: skip solo. Abandon it or bring a group.", map = 1433, x = 10.6, y = 49.3 },
        [79192] = { note = "Turn in at the Pocket Litter.", map = 1442, x = 40.8, y = 52.6 },
        [79980] = { note = "Turn in at the Mound of Dirt.", map = 1442, x = 39.6, y = 49.8 },
        [79974] = { note = "Carved Figurine at the Loch Modan dam; then Thoradin's Wall in Arathi (see the Arathi notes).", map = 1432, x = 49.4, y = 12.9 },
        [1095] = { note = "Turn in to Ziz Fizziks at Windshear Crag when you're back in Stonetalon.", map = 1442, x = 59.0, y = 62.6 },
    },
}
