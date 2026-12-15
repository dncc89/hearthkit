local addonName, ns = ...

-- Synced defaults: this file lives in the vault, so edits reach every machine.
-- Changes made in Settings > AddOns > Hearthkit are stored in the account macro "Hearthkit"
-- (synced by Blizzard) and win over these values; the panel's Defaults button reverts to them.
ns.config = {
    camera = {
        enabled = true,
        -- Seconds to glide between zoom distances (zoom speed caps at 50 yd/s).
        interpolationTime = 0.5,
        -- Zoom distance in yards per state. Druid forms (cat … flight) apply out of combat; combat
        -- uses the combat zoom in every form.
        zoom = {
            normal = 6,
            combat = 15,
            taxi = 20,
            cat = 6,
            bear = 9,
            travel = 9,
            aquatic = 9,
            moonkin = 8,
            flight = 12,
        },
        -- Seconds without zoom input before the camera glides back to the normal (or form) zoom,
        -- out of combat and off a flight (0 = never).
        idleReset = 10,
        -- Horizontal camera shift in yards per state (test_cameraOverShoulder; positive = character
        -- left of center). A non-zero shift switches off the Motion Sickness options Keep Character
        -- Centered and Reduce Unexpected Camera Movement, which would block it.
        shoulder = {
            normal = 0,
            combat = 0,
            taxi = 0,
            cat = 0,
            bear = 0,
            travel = 0,
            aquatic = 0,
            moonkin = 0,
            flight = 0,
        },
        -- States with their own zoom; entering a disabled combat or flight state leaves the camera
        -- alone, and a disabled druid form uses the normal zoom.
        states = {
            combat = true,
            taxi = true,
            cat = true,
            bear = true,
            travel = true,
            aquatic = true,
            moonkin = true,
            flight = true,
        },
    },
    -- Minimap markers and tooltips from the QuestieDB addon. Gray quests follow Blizzard's
    -- "Trivial Quests" tracking toggle. While townsfolk is on, Hearthkit switches off Blizzard's
    -- tracking for the service types below and draws them itself.
    quests = {
        enabled = true,   -- available-quest "!" markers
        tooltips = true,  -- list available quests on quest givers' world tooltips
        maxLevelAbove = 4, -- hide quests more than this many levels above you (red starts at 5)
        hideNearby = 0,   -- yards around you where Blizzard's own "!" blips take over (0 = never)
        townsfolk = true, -- service markers
        services = {
            flightMaster = true,
            innkeeper = true,
            banker = true,
            auctioneer = true,
            stablemaster = true,
            repair = true,
            battlemaster = false,
            transmogrifier = true,
            classTrainer = true,
            professionTrainer = true,
            mailbox = false, -- QuestieDB's Forever mailboxes are crowd-sourced traces with many false points; Blizzard's tracking shows the real ones
        },
        pinSize = 16,     -- Blizzard's minimap blips are 16 px
    },
    -- Film grain over the 3D world (the UI stays clean). Intensity 0 turns it off.
    grain = {
        intensity = 0.5, -- 0-1; 1 = 30% grain opacity
        size = 1,        -- 1 fine, 2 medium, 3 coarse
        fixed = false,   -- hold one pattern instead of a new one every frame
    },
    tooltip = {
        followCursor = true, -- opens toward the screen's center; off in the gamepad UI regardless
        opacity = 0.8,       -- background opacity; 1 is Blizzard's
        healthBar = false,   -- the health bar under unit tooltips
    },
    -- Player, target and focus frames around the screen center while you have a target, a focus or
    -- a fight; idle, back at their Edit Mode spot (idleClassic) or faded out. Offsets in UI units from screen center.
    unitFrames = {
        enabled = true,
        x = 0,           -- shift of the group (negative = left)
        y = 0,           -- frames' top edge (negative = below center)
        gap = 200,       -- space between player (left) and target (right)
        focusGap = 10,   -- space between target and focus (above it)
        idleClassic = true, -- idle: back to the Edit Mode spot, fully shown (overrides fade)
        fade = true,
        fadedAlpha = 0,  -- opacity with nothing to show; below 0.5 faded frames ignore clicks
        fadeDelay = 1,   -- seconds after losing target/focus/combat before going idle
        fadeTime = 0.3,  -- seconds
    },
    -- Bottom UI (action bars, XP/reputation bars, micro menu, bags bar) fades out unless you have a
    -- target, are in combat, have a bag or the spellbook open, hold something on the cursor, or hover it.
    actionBars = {
        fade = true,
        fadedAlpha = 0,  -- opacity with nothing to show; below 0.5 faded bars ignore clicks
        fadeDelay = 1,   -- seconds after the last reason to show before fading out
        fadeTime = 0.3,  -- seconds
        hideEndCaps = false,   -- gryphons/wyverns at the main action bar's ends
        hideBags = false,      -- bags bar, always (keybinds still open bags)
        hideMicroMenu = false, -- micro menu, always (still shown on vehicle and pet battle bars)
    },
    -- Chat stays at its Edit Mode spot but lifts above bottom action bars it overlaps (narrow screens).
    chatPlacement = {
        avoidActionBars = true,
        gap = 4,         -- space between the chat input bar and the action bar below it
    },
    -- Fishing mode (minimap button or /hk fish): Space casts Fishing and reels in the bobber.
    -- Both values are on the panel's Fishing page.
    fishingMode = {
        sfxVolume = 1.0, -- effects volume while the mode is on (0-1); never lowers a higher setting
        -- Blizzard equipment set to put on when casting without a pole; "" or a missing set uses
        -- the first fishing pole in the bags.
        equipmentSet = "",
    },
    -- Chat and the objective tracker stay faded until hovered; chat also shows while you type.
    hoverFade = {
        chat = true,
        chatInGroup = true, -- keep chat shown in a party or raid
        objectives = true,
        fadedAlpha = 0,  -- opacity while not hovered
        fadeDelay = 1,   -- seconds after the cursor leaves before fading out
        fadeTime = 0.3,  -- seconds
    },
}
