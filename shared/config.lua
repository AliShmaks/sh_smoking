Config = {}

-- ============================================================
--  SH Smoking  |  Shararah Scripts
-- ============================================================

-- Thank you for downloading this script!

-- Below you can change multiple options to suit your server needs.

Config.CoreSettings = {
    Notify = {
        Type = 'ox', -- support for qb-core notify, okokNotify, mythic_notify and ox_lib notify,
        --use 'qb' for default qb-core notify
        --use 'okok' for okokNotify
        --use 'mythic' for mythic_notify
        --use 'ox' for ox_lib notify
    },
    Target = {
        Type = 'ox', -- support for qb-target and ox_target
        -- use 'qb' for qb-target
        --use 'ox' for ox_target
    },    
    Inventory = { --support for qb-inventory and ox_inventory
        Type = 'ox',
        --use 'qb' for qb-inventory
        --use 'ox' for ox_inventory
    },
}

Config.Blips = { -- if using the target zones for a smoking shop then you can enabled a blip for the location here
    {
        useblip = true,
        title = 'Smoking Shop',
        colour = 5,
        id = 648,
        coords = vector3(-1171.62, -1571.17, 4.4),
        scale = 0.7,
    },
}

Config.DebugPoly = false -- displays zones if using target locations for shops
Config.UseTargetShop = true -- if set to true this creates target zones for players to purchase smoking items - set to false if you have used your own methods of obtaining the items

Config.InteractionLocations = { 
    --name must be unique
    --coords is location
    --size is for ox target only
    --width is width of zone
    --height is height of zone
    --heading is direction
    --icon is target icon
    --label is target label
    --distance is target distance
    { 
        Name = 'shop1', 
        Coords = vector3(-1171.62, -1571.17, 4.4),
        Size = vec3(1.5,1.5,3), --for ox_target only
        Width = 1.5, 
        Height = 1.5, 
        Heading = 100,
        Icon = 'fa-solid fa-smoking', 
        Label = 'Open Smoking Shop', 
        Distance = 2.0, 
    },
}

-- true = the fitting command /cigarfit exists. Set it to false when you are done fitting: the command is then NOT registered at all
-- (it does not show in the chat command list). Restart the resource after changing it.
Config.DevTools = true

Config.Consumables = {
    --<<!! IMPORTANT NOTES !!>>--

    --["marlboro"] - this is the useable item name
    --label - this is the label for progressCircle
    --duration - in seconds the duration to use the item so 10 would be 10 seconds
    --requiredItem = name of the item that is required to use this item
    --requiredLabel = label of required item for notification
    --returnItem - boolean value if the useable item should return something [packs return cigarettes]
    --returned = item name to be returned for example 'cigs' are returned from the packets
    --amountReturned = amount of returned item recieved for example 20 cigs from a pack
    --dict = animation dict
    --anim - animation name
    --flags = animation flags
    --prop = prop name for animation
    --bone = bone index for animation
    --pos = vec3 value for position of prop during animation
    --rot = vec3 value for rotation of prop during animation
    --stress = amount of stress reduction received from using item (NOT used by 'cigs' - see Config.Cigarette.StressPerPuff)
    --armour = amount of armour received from using item
    --damageHealth = amount of health to be removed from using item (NOT used by 'cigs' - see Config.Cigarette.HealthDamagePerPuff)

    ["marlboro"] = {
        label = 'Opening Marlboro pack',
        duration = 10,
        requiredItem = nil,
        requiredLabel = '',
        returnItem = true,
        returned = 'cigs',
        amountReturned = 20,
        dict = 'amb@prop_human_parking_meter@female@base',
        anim = 'base_female',
        flags = 49,
        prop = 'v_ret_ml_cigs',
        hold = { bone = 57005, pos = vec3(0.115, 0.012, -0.030), rot = vec3(-63.0, 38.0, -2.0) }, -- pack in hand during PackDraw, fitted in game with /packfit
        bone = 57005,
        pos = vec3(0.14, 0.01, -0.03),
        rot = vec3(2.0, 68.0, -32.0),
        stress = 0,
        armour = 0,
        damageHealth = 0,
    },
    ["cedars"] = {
        label = 'Opening Cedars pack',
        duration = 10,
        requiredItem = nil,
        requiredLabel = '',
        returnItem = true,
        returned = 'cigs',
        amountReturned = 20,
        dict = 'amb@prop_human_parking_meter@female@base',
        anim = 'base_female',
        flags = 49,
        prop = 'v_ret_ml_cigs3',
        hold = { bone = 57005, pos = vec3(0.115, 0.012, -0.030), rot = vec3(-63.0, 38.0, -2.0) }, -- pack in hand during PackDraw, fitted in game with /packfit
        bone = 57005,
        pos = vec3(0.14, 0.01, -0.03),
        rot = vec3(2.0, 68.0, -32.0),
        stress = 0,
        armour = 0,
        damageHealth = 0,
    },
    ["davidoff"] = {
        label = 'Opening Davidoff pack',
        duration = 10,
        requiredItem = nil,
        requiredLabel = '',
        returnItem = true,
        returned = 'cigs',
        amountReturned = 20,
        dict = 'amb@prop_human_parking_meter@female@base',
        anim = 'base_female',
        flags = 49,
        prop = 'p_cigar_pack_02_s',
        hold = { bone = 57005, pos = vec3(0.115, 0.012, -0.030), rot = vec3(-63.0, 38.0, -2.0) }, -- pack in hand during PackDraw, fitted in game with /packfit
        bone = 57005,
        pos = vec3(0.14, 0.01, -0.03),
        rot = vec3(2.0, 68.0, -32.0),
        stress = 0,
        armour = 0,
        damageHealth = 0,
    },
    ["winston"] = {
        label = 'Opening Winston pack',
        duration = 10,
        requiredItem = nil,
        requiredLabel = '',
        returnItem = true,
        returned = 'cigs',
        amountReturned = 20,
        dict = 'amb@prop_human_parking_meter@female@base',
        anim = 'base_female',
        flags = 49,
        prop = 'p_cigar_pack_02_s',
        hold = { bone = 57005, pos = vec3(0.115, 0.012, -0.030), rot = vec3(-63.0, 38.0, -2.0) }, -- pack in hand during PackDraw, fitted in game with /packfit
        bone = 57005,
        pos = vec3(0.14, 0.01, -0.03),
        rot = vec3(2.0, 68.0, -32.0),
        stress = 0,
        armour = 0,
        damageHealth = 0,
    },
    ["cigs"] = {
        label = 'Smoking cigarette',
        duration = 20,
        requiredItem = 'lighter',
        requiredLabel = 'Lighter',
        returnItem = false,
        returned = nil,
        amountReturned = 0,
        dict = 'amb@world_human_aa_smoke@male@idle_a',
        anim = 'idle_c',
        flags = 49,
        prop = 'prop_cs_ciggy_01',
        bone = 28422,
        pos = vec3(0.0, 0.0, 0.0),
        rot = vec3(0.0, 0.0, 0.0),
        stress = 25,
        armour = 0,          
        damageHealth = 5,    
    },
    --<<!! CIGARS !!>>-- single items (no packs). They work like "cigs": use it, light it with E, puff, put away ...
    --The cigar item is used up when it is lit (like a cigarette). They need a lighter.
    ["cohiba"] = {
        cigar = true,        -- a single cigar: works exactly like the cigarette (E = light, puffs, R, give ...)
        label = 'Smoking cigar',
        duration = 20,
        requiredItem = 'lighter',
        requiredLabel = 'Lighter',
        returnItem = false,
        returned = nil,
        amountReturned = 0,
        dict = 'amb@world_human_aa_smoke@male@idle_a',
        anim = 'idle_c',
        flags = 49,
        prop = 'prop_cigar_02',
        bone = 28422,
        pos = vec3(0.0, 0.0, 0.0),
        rot = vec3(0.0, 0.0, 0.0),
        stress = 25,
        armour = 0,
        damageHealth = 5,
        -- Where THIS cigar sits in the hand / in the mouth. Fit it while smoking with
        --   /cigpose hand x y z rx ry rz     /cigpose mouth x y z rx ry rz     (or /cignudge), then /cigsave prints the numbers.
        hold  = { bone = 64096, pos = vec3(-0.005, 0.030, -0.010), rot = vec3(-10.0, 0.0, 250.0) }, -- fitted in game with /cigarfit
        mouth = { bone = 47419, pos = vec3(0.010, 0.000, 0.011), rot = vec3(50.0, 0.0, -80.0) }, -- fitted in game with /cigarfit
        mouthLight = { bone = 47419, pos = vec3(-0.001, 0.005, 0.010), rot = vec3(70.0, 105.0, -120.0) }, -- cigar in the mouth while the lighter is used, fitted with /cigarfit
    },
    ["padron"] = {
        cigar = true,        -- a single cigar: works exactly like the cigarette (E = light, puffs, R, give ...)
        label = 'Smoking cigar',
        duration = 20,
        requiredItem = 'lighter',
        requiredLabel = 'Lighter',
        returnItem = false,
        returned = nil,
        amountReturned = 0,
        dict = 'amb@world_human_aa_smoke@male@idle_a',
        anim = 'idle_c',
        flags = 49,
        prop = 'prop_cigar_01',
        bone = 28422,
        pos = vec3(0.0, 0.0, 0.0),
        rot = vec3(0.0, 0.0, 0.0),
        stress = 25,
        armour = 0,
        damageHealth = 5,
        -- Where THIS cigar sits in the hand / in the mouth. Fit it while smoking with
        --   /cigpose hand x y z rx ry rz     /cigpose mouth x y z rx ry rz     (or /cignudge), then /cigsave prints the numbers.
        hold  = { bone = 64096, pos = vec3(-0.004, 0.031, -0.010), rot = vec3(0.0, 0.0, 250.0) }, -- fitted in game with /cigarfit
        mouth = { bone = 47419, pos = vec3(0.010, 0.003, 0.007), rot = vec3(50.0, 0.0, -80.0) }, -- fitted in game with /cigarfit
        mouthLight = { bone = 47419, pos = vec3(-0.001, 0.005, 0.010), rot = vec3(70.0, 105.0, -120.0) }, -- cigar in the mouth while the lighter is used, fitted with /cigarfit
    },

    ["vape"] = {
        label = 'Smoking vape',
        duration = 20,
        requiredItem = 'vapejuice',
        requiredLabel = 'Vape Juice',
        returnItem = false,
        returned = nil,
        amountReturned = 0,
        dict = 'amb@world_human_smoking@male@male_b@base',
        anim = 'base',
        flags = 49,
        prop = 'ba_prop_battle_vape_01',
        bone = 28422,
        pos = vec3(-0.029, 0.007, -0.005),
        rot = vec3(91.0, 270.0, -360.0),
        stress = 25,
        armour = 0,
        damageHealth = 0,
    },
}

--------------------------------------------------------------------------------
-- MANUAL CIGARETTE SYSTEM
-- Cigarettes ("cigs") are no longer a timed progress bar. The player lights,
-- positions and smokes them manually. Consumption + stress are per PUFF only.
-- The hand pose / idle animation / prop of the cigarette still come from
-- Config.Consumables['cigs'] above (bone, pos, rot, dict, anim, flags, prop).
--------------------------------------------------------------------------------
Config.Cigarette = {
    -- Control IDs (https://docs.fivem.net/docs/game-references/controls/)
    Keys = {
        Light    = 38,  -- E
        Position = 45,  -- R
        Fast     = 24,  -- Left click
        Throw    = 73,  -- X  (put out / throw away the cigarette)
        Give     = 47,  -- G  (give the lit cigarette to the nearest player, E confirms)
        Pose     = 306, -- N  (cycle the cigarette hold pose: pose 1 > pose 2 > ... > off)
    },

    -- Text shown in the on-screen hint panel (change if you change Keys above)
    Labels = { Light = 'E', Position = 'R', Fast = 'Left Click', Throw = 'X', Give = 'G', Pose = 'N' },

    -- ===================== CIGARETTE PACKS =====================
    -- true  = a pack is NOT opened into 20 loose cigarettes any more. The pack stays ONE item that remembers how many
    --         cigarettes are left (20 = Config.Consumables[pack].amountReturned). Use the pack: the player takes it out of
    --         the pocket, brings it to the mouth, ONE cigarette goes into the mouth, the pack goes back into the pocket.
    --         The cigarette stays in the mouth, press E to light it (needs a lighter). The cigarette is taken out of the
    --         pack when it is LIT (put it away before lighting = nothing is lost). The empty pack disappears.
    -- false = the old behaviour (10 second progress bar, the pack turns into 20 loose 'cigs' items)
    PackMode = true,

    -- false = the player does NOTHING while holding the cigarette (it just sits in the hand).
    -- true  = old looping "holding a cigarette" pose from Config.Consumables['cigs'].
    UseHoldIdle = false,

    -- ===================== HOLD POSES (press N while smoking) =====================
    -- N cycles through these poses, and after the last one it goes back to "no pose".
    -- The chosen pose is REMEMBERED (saved per player on their PC): the next cigarette starts in it too.
    --
    -- HOW IT WORKS: the pose is the FIRST FRAME of the animation, frozen. Nothing moves while you hold it.
    -- LEFT CLICK plays the FULL animation (hand to mouth, drag, smoke, back down), then it freezes on
    -- the first frame again. So pick a clip that is a complete smoking movement.
    --
    -- dict / clip : the animation (frozen on its first frame / played in full on left click)
    -- freezeAt    : OPTIONAL 0.0 - 1.0, which frame of the clip to freeze on (default 0.0 = first frame)
    -- puff        : OPTIONAL separate clip for left click ({ dict, clip, smokePct }). Normally leave it out
    --               so the pose clip itself plays. smokePct = when the smoke comes out (0..1 of the clip).
    --               Smoothing knobs inside puff = { ... } (only if you see the arm drop at the start / end):
    --               blendIn / blendOut (default 50.0 = instant / -4.0; a SMALL blendIn makes the arm drop, keep it high), overlapMs (default 300, how early
    --               the pose takes over again), flag (default 50 = hold the last frame instead of dropping).
    -- idle        : OPTIONAL looping clip ({ dict, clip }) played INSTEAD of the frozen frame. The pose is then not
    --               frozen: head and body keep moving naturally (a small idle loop), and left click still plays
    --               the full clip. Example: idle = { dict = 'amb@world_human_smoking@male@male_b@base', clip = 'base' }
    --               (the cigarette position may need a new /cigmove fit with it)
    -- seamless    : OPTIONAL true = use when the pose and the left-click clip are the SAME clip (no puff / idle). The frozen clip is
    --               just un-frozen and frozen again instead of being re-played, so the arms never flash down at the start / end.
    -- hold        : OPTIONAL cigarette position in the hand for THIS pose (same format as Hold below).
    --               Tune it with /cigmove while the pose is active (arrows / Q / E / mouse wheel), then paste it here.
    Poses = {
        { label = 'Relaxed', dict = 'amb@world_human_smoking@male@male_b@idle_a', clip = 'idle_a', flag = 49,
          hold = { bone = 64096, pos = vec3(0.023, 0.016, 0.021), rot = vec3(55.0, 75.0, 170.0) } }, -- fitted with /cigmove
        { label = 'Casual',  dict = 'amb@world_human_aa_smoke@male@idle_a',       clip = 'idle_a', flag = 49 },
        { label = 'Elegant', dict = 'amb@world_human_smoking@female@idle_a',      clip = 'idle_a', flag = 49,
          seamless = true }, -- no hand-drop flash on left click / at the end (see the seamless note above)
        -- add your own:
        -- { label = 'My pose', dict = 'your@dict', clip = 'your_clip', flag = 49, freezeAt = 0.0,
        --   hold = { bone = 64096, pos = vec3(0.0, 0.014, -0.01), rot = vec3(0.0, 0.0, 70.0) } },
    },

    ServerMinPuffInterval = 120, -- ms, server-side anti-spam between two puffs
    FinishDelayMs = 1800,        -- ms the last puff's animation/smoke is allowed to finish

    -- Stress: applied PER PUFF (never over time). Original cig was 25 per 20 puffs = 1.25
    StressEvent = 'hud:server:RelieveStress',
    StressPerPuff = 3.00,        -- if your HUD only accepts whole numbers use e.g. 1 or 2

    -- Health damage PER PUFF (original: 5 per cigarette). Fractions are accumulated. 0 = off.
    HealthDamagePerPuff = 0.25,

    -- ===================== REALISTIC SEQUENCES (pocket / lighter / hand <-> mouth) =====================
    -- true  = the sequences below
    -- false = exactly your previous behaviour (cigarette appears in the hand, timer based light / move)
    RealisticSequences = true,

    CigHand = 'R', -- hand that holds the cigarette (R or L)

    -- Points on the body the hand has to reach (x = right, y = forward, z = up, relative to the player).
    -- A prop is only moved when the hand REALLY is at one of these points (measured from the bones).
    Pockets = {
        pocketCig     = vec3(0.17, -0.17, -0.05), -- back pocket: cigarette comes out of here
        pocketLighter = vec3(0.19, 0.08, -0.08),  -- front pocket: lighter comes out of here / goes back in
    },

    -- Every sequence is ONE animation clip + events, played in this order.
    --   from / to    = which part of the clip is played (0.0 = start, 1.0 = end)
    --   act          = what happens: cigShow, cigMouth, cigHand, lighterShow, flameOn, lighterHide
    --   target       = the event happens when the hand reaches 'mouth', 'pocketCig' or 'pocketLighter'
    --   hand         = 'cig' (the cigarette hand), 'lighter' (the lighter hand), or 'R' / 'L'
    --   within       = how close the hand must be to the target (meters)
    --   at / latest  = earliest clip phase / fallback phase (fires anyway) so nothing can get stuck
    --   finishHoldMs = after the last event, the arm is released (smooth blend out) after this time
    -- Measure what your clip really does with:  /cigscan Light   (prints the result in F8)
    Sequences = {
        -- Use the item: take the cigarette out of the back pocket into the hand
        Draw = {
            enabled = true,
            dict = 'amb@world_human_smoking@male@male_a@enter', clip = 'enter', flag = 48,
            from = 0.0, to = 0.30, rate = 0.9, finishHoldMs = 350,
            -- pocket -> hand ONLY: if the hand starts going up to the mouth after the cigarette is out, the clip is stopped
            stopNear = { target = 'mouth', within = 0.30 },
            events = {
                { act = 'cigShow', hand = 'cig', target = 'pocketCig', within = 0.15, at = 0.0, latest = 0.20 },
            },
        },
        -- E: cigarette to the mouth -> lighter out of the pocket -> flame -> lighter back into the pocket
        --    -> cigarette from the mouth back into the hand
       Light = {
    dict = 'amb@world_human_smoking@male@male_a@enter', clip = 'enter', flag = 48,
    from = 0.18, to = 1.0, rate = 0.85, finishHoldMs = 500, -- from: starts a little earlier so you SEE the hand go up to the mouth
    -- ONLY the hand-to-mouth part is slower: from the start until the cigarette is in the mouth (+ slowTailMs).
    -- The rest of the sequence runs at `rate`. Smaller slowRate = slower (1.0 = normal speed).
    slowRate = 0.45, slowUntilEvent = 1, slowTailMs = 500,
    events = {
        -- 1. the cigarette goes into the mouth only when the hand has really reached the mouth
        { act = 'cigMouth',    hand = 'cig',     target = 'mouth',         within = 0.14, at = 0.18, latest = 0.45 },
        -- 2. the lighter appears as soon as the hand goes down to the pocket (= when he takes it out), not later at the flame.
        --    zOnly = only the HEIGHT of the hand is checked (within = how many meters above/below the pocket).
        --    Want it even earlier? make `within` bigger (0.40).  Too early? make it smaller (0.20).
{ act = 'lighterShow', hand = 'lighter', target = 'pocketLighter', zOnly = true, within = 0.30, at = 0.0, latest = 0.30 },        -- 3. flame when the lighter is up at the mouth
        { act = 'flameOn', hand = 'lighter', target = 'mouth', within = 0.35, at = 0.38, latest = 0.55 },
        { act = 'lighterHide', hand = 'lighter', target = 'mouth',         within = 0.20, at = 0.55, latest = 0.70 },
        { act = 'cigHand',     hand = 'cig',     target = 'mouth',         within = 0.14, at = 0.70, latest = 0.90 },
    },
},
        -- USE A PACK (Cigarette.PackMode): pack out of the pocket -> up to the mouth -> ONE cigarette into the mouth
        -- -> the pack goes back into the pocket. The cigarette stays in the mouth.
        --   packShow = the pack appears in the hand,  packCigMouth = the cigarette appears in the mouth,  packHide = the pack is put away
        -- Where the pack sits in the hand = bone / pos / rot of the pack in Config.Consumables (or add  hold = { bone, pos, rot }  there).
        -- Too early / too late?  change at / latest / within. Watch it live with  /cigseq  (debug) and measure with  /cigscan PackDraw
        PackDraw = {
            enabled = true,
            dict = 'amb@world_human_smoking@male@male_a@enter', clip = 'enter', flag = 48,
            from = 0.0, to = 0.45, rate = 0.9, finishHoldMs = 0, -- 0 = the animation STOPS the moment the pack is back in the pocket (no lighter movement)
            -- slower until the cigarette is in the mouth (event 2), so you SEE it
            slowRate = 0.6, slowUntilEvent = 2, slowTailMs = 300,
            events = {
                { act = 'packShow',     hand = 'cig', target = 'pocketCig',     within = 0.15, at = 0.0,  latest = 0.20 },
                { act = 'packCigMouth', hand = 'cig', target = 'mouth',         within = 0.14, at = 0.18, latest = 0.45 },
                { act = 'packHide',     hand = 'cig', target = 'pocketLighter', zOnly = true, within = 0.20, at = 0.22, latest = 0.34 }, -- hand comes down to the pocket = pack is put away and the animation STOPS
            },
        },
        -- USE A CIGAR: cigar out of the pocket -> up to the mouth (it goes into the mouth) -> the animation is released and the
        -- arm comes down (it does NOT go back to the pocket). The cigar stays in the mouth, E lights it (the LightMouth sequence below). Same timing idea as PackDraw.
        CigarDraw = {
            enabled = true,
            dict = 'amb@world_human_smoking@male@male_a@enter', clip = 'enter', flag = 48,
            -- nothing to put back (unlike the pack): the clip is released shortly after the cigar is in the mouth, the arm just comes down
            from = 0.0, to = 0.40, rate = 0.9, finishHoldMs = 250, -- raise finishHoldMs if the arm leaves too early, lower it if it goes down too far
            slowRate = 0.6, slowUntilEvent = 2, slowTailMs = 300,
            events = {
                { act = 'cigShow',  hand = 'cig', target = 'pocketCig', within = 0.15, at = 0.0,  latest = 0.20 },
                { act = 'cigMouth', hand = 'cig', target = 'mouth',     within = 0.14, at = 0.18, latest = 0.40 },
            },
        },
        -- E with the cigarette ALREADY in the mouth (after using a pack): lighter out of the pocket -> flame -> lighter away.
        -- The cigarette stays in the mouth the whole time.
        LightMouth = {
            enabled = true,
            dict = 'amb@world_human_smoking@male@male_a@enter', clip = 'enter', flag = 48,
            from = 0.26, to = 1.0, rate = 0.85, finishHoldMs = 500,
            events = {
                { act = 'lighterShow', hand = 'lighter', target = 'pocketLighter', zOnly = true, within = 0.30, at = 0.0,  latest = 0.40 },
                { act = 'flameOn',     hand = 'lighter', target = 'mouth',         within = 0.35, at = 0.38, latest = 0.55 },
                { act = 'lighterHide', hand = 'lighter', target = 'mouth',         within = 0.20, at = 0.55, latest = 0.70 },
            },
        },
        -- R: hand -> mouth. The hand goes up, the cigarette is attached when the hand is AT the mouth, hand lowers.
        -- (no dict/clip = uses the HandPuff clip)
        MoveIn = {
            flag = 48, from = 0.0, to = 1.0, finishHoldMs = 250,
            events = { { act = 'cigMouth', hand = 'cig', target = 'mouth', within = 0.14, at = 0.0, latest = 0.60 } },
        },
        -- R again: the hand reaches up to the mouth, takes the cigarette, brings it down to the hand
        MoveOut = {
            flag = 48, from = 0.0, to = 1.0, finishHoldMs = 350,
            events = { { act = 'cigHand', hand = 'cig', target = 'mouth', within = 0.14, at = 0.0, latest = 0.60 } },
        },
    },

    -- The lighter shown in the hand while lighting (base game prop). Bone 64016 = right thumb, 4089 = left thumb.
    -- Tune live: /cigpose lighter x y z rx ry rz   |   /cignudge lighter px 0.01   |   /cigflame x y z scale
    Lighter = {
        model = 'p_cs_lighter_01',
        hand = 'R',      -- which hand holds the lighter
        bone = 64016,
        pos = vec3(0.0, -0.03, -0.02),
        rot = vec3(-50.0, 50.0, -50.0),
        flameMs = 1500,  -- how long the flame burns
        -- warm light around the flame while it burns (lights up the hand / face a little)
        glow = { enabled = true, r = 255, g = 160, b = 60, range = 2.2, intensity = 3.5 },
        -- the visible fire (game particle, every nearby player sees it)
        flame = { asset = 'core', name = 'ent_amb_candle_flame', offset = vec3(0.0, 0.0, 0.04), scale = 0.35 },
    },

    -- (used only when RealisticSequences = false)
    -- Lighting animation. Length = real clip length clamped between minMs and maxMs.
    Light = { dict = 'amb@world_human_smoking@male@male_a@enter', clip = 'enter', flag = 48, minMs = 1500, maxMs = 4500 },

    -- Where the cigarette sits while just held in the hand (used when UseHoldIdle = false).
    -- Tune live while smoking with:  /cigpose hand x y z rx ry rz   (copy the final numbers here)
    Hold = { bone = 64096, pos = vec3(0.000, 0.014, -0.010), rot = vec3(0.0, 0.0, 70.0) }, -- SKEL_R_Finger11 (follows the fingers, needs no animation)

    -- Test positions for /cigpreset 1..8. 1-6 use the index-finger bone (best for 'between the fingers').
    HoldPresets = {
        { bone = 64096, pos = vec3(0.0, 0.0, -0.01), rot = vec3(0.0, 0.0, 70.0) },   -- 1 researched finger-bone value
        { bone = 64096, pos = vec3(0.0, 0.0, -0.01), rot = vec3(0.0, 0.0, 160.0) },
        { bone = 64096, pos = vec3(0.0, 0.0, -0.01), rot = vec3(0.0, 0.0, 250.0) },
        { bone = 64096, pos = vec3(0.0, 0.0, -0.01), rot = vec3(0.0, 0.0, 340.0) },
        { bone = 64096, pos = vec3(0.0, 0.0, -0.01), rot = vec3(0.0, 90.0, 70.0) },
        { bone = 64096, pos = vec3(0.0, 0.0, -0.01), rot = vec3(90.0, 0.0, 70.0) },
        { bone = 28422, pos = vec3(0.04, 0.0, -0.01), rot = vec3(0.0, 0.0, 90.0) },  -- 7 hand bone
        { bone = 28422, pos = vec3(0.04, 0.0, -0.01), rot = vec3(0.0, 90.0, 0.0) },  -- 8 hand bone
    },

    -- (used only when RealisticSequences = false) Hand <-> mouth movement (R). Uses the first part of the HandPuff clip (hand rising to the mouth).
    -- swapMs = moment the cigarette is re-attached, totalMs = when the arm animation is stopped.
    -- Change them live with /cigtime move swapMs totalMs
    Move = { flag = 48, swapMs = 1100, totalMs = 1800 },

    -- Where the cigarette sits in the mouth ONLY while the lighter is used (E after a pack). Not set = the normal Mouth below.
    -- Fit it in game with /lightfit, then paste the printed line here:  MouthLight = { bone = 47419, pos = vec3(..), rot = vec3(..) },

    MouthLight = { bone = 47419, pos = vec3(0.007, 0.004, 0.004), rot = vec3(85.0, 85.0, 50.0) }, -- fitted in game with /lightfit

    -- Where the cigarette sits when it is in the mouth
    Mouth = { bone = 47419, pos = vec3(0.015, 0.003, 0.004), rot = vec3(60.0, 0.0, 95.0) }, -- fitted in game with /cigarfit

    -- Puff while the cigarette is in the HAND (left OR right click).
    -- ONE complete smoking clip is played (hand goes up to the mouth, drag, hand comes back down).
    -- The next puff is possible when the clip has finished.
    HandPuff = {
        consume = 5.0,
        dict = 'amb@world_human_aa_smoke@male@idle_a',
        clip = 'idle_a',
        flag = 48,           -- 48 = upper body only, player can keep walking
        autoTiming = true,   -- true = use the REAL clip length (clamped below) and time the smoke automatically
        minMs = 2500,        -- shortest allowed puff
        maxMs = 6000,        -- longest allowed puff (clip is stopped here)
        smokePct = 0.6,      -- smoke comes out at 60% of the clip
        durationMs = 4000,   -- only used when autoTiming = false
        smokeDelayMs = 2400, -- only used when autoTiming = false
    },

    -- Clips to try with /cigpuff 1-6 (pick the one that looks best, then put it in HandPuff above)
    PuffAnims = {
        { dict = 'amb@world_human_smoking@male@male_a@idle_a', clip = 'idle_c' },
        { dict = 'amb@world_human_smoking@male@male_b@idle_a', clip = 'idle_a' },
        { dict = 'amb@world_human_smoking@male@male_b@idle_a', clip = 'idle_b' },
        { dict = 'amb@world_human_aa_smoke@male@idle_a',       clip = 'idle_a' },
        { dict = 'amb@world_human_aa_smoke@male@idle_a',       clip = 'idle_c' },
        { dict = 'amb@world_human_smoking@female@idle_a',      clip = 'idle_b' },
    },

    -- Right-click puff while the cigarette is in the MOUTH: slow, no arm animation, not interruptible.
    -- (not used anymore: there is no right-click puff)
    NormalPuff = {
        consume = 5.0, -- % of the cigarette removed per puff (100 / 5 = 20 puffs)
        inhale = { dict = 'amb@world_human_aa_smoke@male@idle_a', clip = 'idle_a', flag = 48 },
        exhale = { dict = 'amb@world_human_aa_smoke@male@idle_a', clip = 'idle_b', flag = 48 },
        inhaleMs = 1800,
        exhaleMs = 2200,
    },

    -- Left-click quick puffs. ONLY while the cigarette is in the mouth (no arm animation). The faster you click, the faster the animation speed.
    FastPuff = {
        consume = 5.0,
        inhale = { dict = 'amb@world_human_aa_smoke@male@idle_a', clip = 'idle_a', flag = 48 },
        exhale = { dict = 'amb@world_human_aa_smoke@male@idle_a', clip = 'idle_b', flag = 48 },
        inhaleMs = 450,            -- at speed 1.0
        exhaleMs = 450,            -- at speed 1.0
        minIntervalMs = 220,       -- fastest allowed click rate (prevents overlapping actions)
        referenceIntervalMs = 900, -- clicking every 900ms = speed 1.0; every 300ms = speed 3.0
        maxSpeed = 3.0,
    },

    -- Giving the lit cigarette to another player: press G -> arrow above the nearest player -> E to give, G to cancel.
    -- The receiver gets the cigarette lit, with exactly the amount that is left.
    Give = {
        range = 3.0,         -- meters
        timeoutMs = 8000,    -- arrow disappears if you do nothing
        dict = 'mp_common',
        giverClip = 'givetake1_a',
        receiverClip = 'givetake1_b',
        animMs = 1500,
        marker = { type = 2, height = 0.35, scale = 0.18, r = 255, g = 255, b = 255, a = 200 }, -- small arrow above the head
    },

    -- Coughing: if you take too many quick puffs (cigarette in MOUTH) in a short time the player coughs.
    -- The cough blocks new puffs until it is finished. Each puff before it still counted normally.
    Cough = {
        enabled = true,
        dict = 'timetable@gardener@smoking_joint',
        clip = 'idle_cough',
        flag = 48,          -- upper body only, player can keep walking
        puffs = 6,          -- this many quick puffs ...
        windowMs = 2500,    -- ... inside this time = cough
        cooldownMs = 12000, -- minimum time between two coughs
        minMs = 1500,       -- cough length = real clip length clamped between minMs and maxMs
        maxMs = 4000,
    },

    -- Exhale smoke particle (played once per puff on every nearby player's screen)
    Smoke = { asset = 'core', name = 'exp_grd_bzgas_smoke', bone = 20279, offset = vec3(0.0, 0.0, 0.0), scale = 0.12, durationMs = 1800, range = 60.0 },
}

--------------------------------------------------------------------------------
-- MANUAL VAPE SYSTEM
-- The vape is NOT consumed. Vape juice fills the vape's tank (PuffsPerJuice puffs).
-- Every left click = ONE puff (hand goes to the mouth, drag, hand comes back down).
-- The vape never stays in the mouth. When the tank is empty the next puff uses
-- 1 vapejuice from the inventory to refill it. Tank is saved in the player metadata.
--------------------------------------------------------------------------------
Config.Vape = {
    Prop = 'ba_prop_battle_vape_01',

    PuffsPerJuice = 60,          -- 1 vape juice = 60 puffs (one cigarette = 20 puffs)
    ServerMinPuffInterval = 1500, -- ms, server-side anti-spam between two puffs

    -- Control IDs (https://docs.fivem.net/docs/game-references/controls/)
    Keys   = { Puff = 24, Throw = 73 },        -- Left click / X
    Labels = { Puff = 'Left Click', Throw = 'X' },

    StressPerPuff = 1.0,         -- applied per puff (0 = off)

    -- When you use the vape, the player first takes it out of the pocket (the same pocket animation as the cigarette).
    -- false = the vape is simply in the hand at once.
    PocketDraw = true,
    -- Only for the moment it comes out of the pocket (that animation uses the RIGHT hand).
    -- Not set = the cigarette hold position is used. Afterwards the vape goes to the Hold position below.
    -- DrawHold = { bone = 28422, pos = vec3(0.0, 0.0, 0.0), rot = vec3(0.0, 0.0, 0.0) },

    -- Where the vape sits in the hand (one pose, used all the time: resting AND during the puff).
    -- Make it fit in ~1 minute: stand with the vape out and type /vapefit (keys are shown on screen),
    -- press ENTER when it looks right, then paste the printed line (F8 console) here.
Hold = {
    bone = 18905,
    pos = vec3(0.129, 0.031, 0.006),
    rot = vec3(-170.0, 90.0, -10.0)
},

    -- true  = loop the Idle animation below between the puffs (NOTE: the original vape animation takes it to the mouth)
    -- false = no animation between the puffs: the vape just sits in the hand (Rest pose), animation only on left click
    HoldIdle = false,
    Idle = { dict = 'amb@world_human_smoking@male@male_b@base', clip = 'base', flag = 49 },

    -- Left click = ONE puff: the vape goes up to the mouth, the cloud comes out, the hand comes back down.
    -- This is the clip + timing public FiveM vape scripts use (short "take it to the mouth" clip, cut after ~1.9 s).
    -- Other option (looping, longer): dict 'amb@world_human_smoking@female@idle_a' clip 'idle_b', flag 49
    --   with Hold = { bone = 28422, pos = vec3(0.015, -0.009, 0.003), rot = vec3(55.0, 0.0, 110.0) }
    Puff = {
        dict = 'mp_player_inteat@burger',
        clip = 'mp_player_int_eat_burger',
        flag = 50,           -- 2 + 16 + 32 = upper body only, player can keep walking
        autoTiming = false,  -- puff length is set below
        minMs = 1500,
        maxMs = 6000,
        smokePct = 0.5,
        durationMs = 1900,   -- how long the animation plays per click (the next click works after this)
        smokeDelayMs = 950,  -- when the cloud comes out (ms after the click)
    },

    -- Vape cloud: bigger and longer than cigarette smoke
    Smoke = { asset = 'core', name = 'exp_grd_bzgas_smoke', bone = 20279, offset = vec3(0.0, 0.0, 0.0), scale = 0.30, durationMs = 3500, range = 60.0 },
}

Config.Language = {
    Notifications = {
        Busy = 'You are already doing something!',
        Cancelled = 'Action cancelled!',
        Finished = 'Your cigarette is finished.',
        ThrownAway = 'You put out your cigarette.',
        NoCig = 'You do not have a cigarette!',
        NoCigar = 'You do not have this cigar!',
        NoPack = 'You do not have a cigarette pack!',
        PackLeft = '%d cigarettes left in the pack.',
        PackEmpty = 'That was the last cigarette. The pack is empty.',
        PropFailed = 'Could not take out the cigarette.',
        GiveNoOne = 'No one is close enough.',
        GiveBusy = 'You cannot give it to that person right now.',
        Gave = 'You gave your cigarette away.',
        Received = 'Someone gave you a lit cigarette.',
        FastNeedsMouth = 'Put the cigarette in your mouth (R) to take quick puffs.',
        NoVape = 'You do not have a vape!',
        VapeNoJuice = 'Your vape is empty and you have no vape juice.',
        VapeRefilled = 'You filled your vape with new juice.',
        VapePutAway = 'You put your vape away.',
    },
}
