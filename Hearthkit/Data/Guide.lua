local addonName, ns = ...

-- Written by Pi from the character snapshot and QuestieDB; /reload to see changes. Format and how
-- Pi fills it: lab/wow-forever/LEVELING.md.
ns.guide = {
    updated = 1796990897,
    character = "Feline-Nightblade",
    next = {
        { area = "Wetlands", text = "Sleeping bag first: north on the road past Dun Modr, then over Thandol Span into Arathi", map = 1437, x = 49.8, y = 18.3 },

        { area = "Arathi Highlands", text = "Refuge Pointe: grab the flight path", map = 1417, x = 45.7, y = 46.1 },
        { area = "Arathi Highlands", text = "Thoradin's Wall, Messenger Bag: turn in Eagle's Fist, take This Must Be The Place", map = 1417, x = 22.5, y = 24.1, quest = 79975 },
        { area = "Arathi Highlands", text = "Climb to the Hastily Rolled-Up Satchel and turn in: the bag is yours (climb in the notes)", map = 1417, x = 22.5, y = 24.1, quest = 79976 },
        { area = "Arathi Highlands", text = "Fly from Refuge Pointe to Menethil", map = 1417, x = 45.7, y = 46.1 },

        { area = "Wetlands", text = "Menethil: Captain Stoutfist, turn in Report to Captain Stoutfist", map = 1437, x = 9.9, y = 57.5, quest = 473 },
        { area = "Wetlands", text = "Damaged Crate up the coast: turn in Reclaiming Goods, take The Search Continues", map = 1437, x = 13.5, y = 41.4, quest = 281 },
        { area = "Wetlands", text = "Sealed Barrel: turn in, take Search More Hovels", map = 1437, x = 13.6, y = 38.2, quest = 284 },
        { area = "Wetlands", text = "Half-buried Barrel: turn in, take Return the Statuette", map = 1437, x = 13.9, y = 34.8, quest = 285 },
        { area = "Wetlands", text = "Giant Wetlands Crocolisks on the north coast: skins for Halloran", map = 1437, x = 18.4, y = 27.0, quest = 471 },
        { area = "Wetlands", text = "Mosshide Trappers: Crude Flint for Rethiel", map = 1437, x = 26.7, y = 35.4, quest = 277 },
        { area = "Wetlands", text = "Excavation site: Merrin Rockweaver, turn in, take the next (back to Tarrel)", map = 1437, x = 38.9, y = 52.3, quest = 305 },
        { area = "Wetlands", text = "Black Oozes: Sida's Bag", map = 1437, x = 58.9, y = 28.9, quest = 470 },
        { area = "Wetlands", text = "Rethiel the Greenwarden: turn in Fire Taboo", map = 1437, x = 56.4, y = 40.4, quest = 277 },
        { area = "Wetlands", text = "Menethil: James Halloran, turn in Apprentice's Duties", map = 1437, x = 8.6, y = 55.7, quest = 471 },
        { area = "Wetlands", text = "Menethil: Sida, turn in Digging Through the Ooze", map = 1437, x = 11.8, y = 58.0, quest = 470 },
        { area = "Wetlands", text = "Menethil: Tarrel Rockweaver, turn in In Search of the Excavation Team", map = 1437, x = 11.5, y = 52.2, quest = 306 },
        { area = "Wetlands", text = "Menethil: Karl Boran, turn in Return the Statuette. Then the boat to Auberdine", map = 1437, x = 8.3, y = 58.6, quest = 286 },

        { area = "Darkshore", text = "Auberdine: fly to Astranaar" },

        { area = "Ashenvale", text = "Worn Chest north of Shael'dryn: the Iron Shaft", map = 1440, x = 54.4, y = 35.4, quest = 1026 },
        { area = "Ashenvale", text = "Shael'dryn: turn in Raene's Cleansing", map = 1440, x = 53.5, y = 46.2, quest = 1026 },
        { area = "Ashenvale", text = "Foulweald camp: the furbolgs for An Aggressive Defense", map = 1440, x = 56.0, y = 63.5, quest = 1025 },
        { area = "Ashenvale", text = "Forest Song: Kayneth Stillwind, turn in", map = 1440, x = 85.2, y = 44.7, quest = 4581 },
        { area = "Ashenvale", text = "Thistlefur camp north of Astranaar: Dal Bloodclaw's skull", map = 1440, x = 39.6, y = 36.3, quest = 1054 },
        { area = "Ashenvale", text = "Astranaar: Raene Wolfrunner, turn in An Aggressive Defense and Culling the Threat", map = 1440, x = 36.6, y = 49.6, quest = 1054 },
        { area = "Ashenvale", text = "South of Maestra's Post: Ilkrud Magthrull's tome", map = 1440, x = 25.3, y = 60.7, quest = 973 },
        { area = "Ashenvale", text = "Maestra's Post: Delgren the Purifier, turn in The Tower of Althalaxx", map = 1440, x = 26.2, y = 38.7, quest = 973 },
        { area = "Ashenvale", text = "Zoram Strand: Ruuzel for the Ring of Zoram", map = 1440, x = 7.2, y = 13.1, quest = 1009 },
        { area = "Ashenvale", text = "Talen: turn in Ruuzel", map = 1440, x = 14.8, y = 31.3, quest = 1009 },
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
                "175-225: Mithril Head Trout. Stuart Fleming in Menethil (8.2 58.6) or Kelsey Yance in Booty Bay sells the recipe; the raw trout comes from inland water in level 30+ zones.",
                "At 225: Artisan comes from Clamlette Surprise, Dirge Quikcleave in the Gadgetzan inn (Tanaris 52.6 28.1), level 35. Bring 12 Giant Egg, 10 Zesty Clam Meat, 20 Alterac Swiss to finish in one trip.",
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
        ["Arathi Highlands"] = {
            "Level 30-40 zone: stay by the road and the wall. Prowl past anything in the way.",
            "The climb: barrel, the board sticking out, cart top, wall top. Follow the wall south on its right side, jump up where it steps, and the hallway ends at the bag.",
            "Using the bag: only outside inns and cities. Lie on it 3 min for +3% XP (2 h, 1 h cooldown); logging out in it counts as an inn.",
            "The Southshore boat sails on to Auberdine.",
        },
        ["Wetlands"] = {
            "Skipped: Blisters on the Land (Rethiel's next) sends you back west to the Fen Creepers (27 37) and east again to turn in.",
            "Come back at 30: War Banners (Stoutfist's next, Dragonmaw camp 46 45) and Carnage (Rethiel's last).",
            "Extra if you pass Ironforge: Pilot Longbeard's Stonegear's Search (23) leads to Search for Incendicite (22); the ore veins are at Thelgen Rock (48 61).",
        },
        ["Ashenvale"] = {
            "Order: east side first (Shael'dryn, Foulweald, Forest Song), then Astranaar, then the west side.",
            "Come back at 30: Raene's Cleansing goes on (Rusty Chests, 69 85) and so does The Tower of Althalaxx.",
            "Fallen Sky Lake (30) waits for about 32.",
        },
        ["Stonetalon Mountains"] = {
            "Come back at 27: Gerenzo Wrenchwhistle (Ziz's next), his arm from Gerenzo himself (64.5 40.2).",
            "Come back at 26: Stonetalon Supply Run (Night Elf Courier, 48.7 39.9).",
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
        [98815] = "Thicket raptors aren't in the quest data. The name points to Arathi, so look there while you're at the wall. Level 28: keep it if you don't find them.",
        [1035] = "Level 30: come back at 32. The Fallen Moonstone is on the Shadethicket Oracle at Fallen Sky Lake; turn in to Pelturas.",
        [1096] = { note = "Level 27: the arm drops from Gerenzo himself. Do it on the next Stonetalon trip; turn in to Ziz.", map = 1442, x = 64.5, y = 40.2 },
        [1078] = { note = "Level 26: Crystalized Scales from Stonetalon basilisks (Blackened ones here, Singed and Scorched further south). Turn in to Collin Mauren, Stormwind.", map = 1442, x = 35.5, y = 47.7 },
        [1076] = "Level 21, nearly gray: abandon unless you pass Westfall.",
        [91] = { note = "Level 23 but alone in Redridge: do it if you go there. Pendants drop from Shadowhide gnolls east of Lakeshire.", map = 1433, x = 70.8, y = 47.1 },
        [34] = { note = "Bellygrub is a level 24 elite: skip solo. Abandon it or bring a group.", map = 1433, x = 10.6, y = 49.3 },
    },
}
