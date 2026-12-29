-- Stock B42 model IDs for the player's primary hand, keyed by source scene.
-- PropPlayback handles extra hands and delayed draws separately.
return {
    -- Knuckle guards belong to the player even when the target has a sword.
    h10112_kobushikudaki_m = "SteelKnuckle",
    h1520_oiuchi_head_punch_ao = "SteelKnuckle",
    h1623_mount_m = "SteelKnuckle",
    h23081_senkai_houka_m = "SteelKnuckle",
    h23090_katana_kudaki = "SteelKnuckle",
    h23091_katana_kudaki_b = "SteelKnuckle",
    h3330_knuckle_soul = "SteelKnuckle",

    -- The stolen knives have player tracks. In Y0 they appear after frame 80.
    h11145_tuigeki_knife = "FightingKnife",
    h23150_dosu_gorou = "FightingKnife",
    h23160_bukinusumi_dosu = "FightingKnife",
    h23161_bukinusumi_dosu_01 = "FightingKnife",
    h23240_dosunagashi = "FightingKnife",
    h2520_stick_knife_wall = "FightingKnife",
    h2530_stick_knife_table = "FightingKnife",
    h3120_stick_knife_body = "HuntingKnife",

    -- Closed canopies fit the initial grip and stabbing or hooking motions.
    h11181_kasamawasi_c = "Umbrella_Closed_Blue",
    h11182_kasamawasi_c_shi = "Umbrella_Closed_Black",
    h11183_kasamawasi_c_col = "Umbrella_Closed_Red",
    h3110_umbrella_kick = "Umbrella_Closed_White",

    h20310_onetsu = "CookingPot",
    h20331_gabyou = "Nails",
    h20332_bakuchiku = "Firecracker",
    h20351_mikan = "RoundFood_Orange",
    h3060_drink = "BeerBottle",
    h3090_pullout_tooth = "Pliers",
    h3095_nail_strip = "Pliers",
    h3140_sprinkle_solt = "Salt",

    -- Closest available B42 shapes for the environmental and novelty moves.
    h11295_tetsui_denki = "CarBattery",
    h3000_beercase = "BeerBottleSixpack",
    h3272_kaburikasa_beer = "BeerBottleSixpack",
    h3081_kanban_88 = "MetalSheet",
    h3130_bowling = "BasketBall",
    h3150_inject_amibou = "Scalpel",
    h3190_ministove_burn = "BlowTorch",
    h3230_stungun = "SheepShears_Electric",
    h3310_nuntyaku = "ShortBat",
    h3311_nuntyaku_mjm = "ShortBat",

    h11160_tuigeki_bou = "LongShaft",
    h11260_kaiten_ranbu = "LongShaft",
    h23100_soubousashi = "LongShaft",
    h3360_boujutsu_soul = "LongShaft",
    h11290_tetsui = "SledgeHammer",
    h23030_majima_bat = "BaseballBat_Metal",
    h23180_dosubat = "BaseballBat_Metal",
    h3180_golfswing = "GolfClub",
    h3220_bat = "BaseballBat",

    -- The stick is straight. The tonfa uses B42's side-handled nightstick.
    h22020_gs_zetsugi_sude = "WoodenStick_Hand",
    h3020_2katana_10combo = "WoodenStick_Hand",
    h3320_kari_soul = "WoodenStick_Hand",
    h3070_combo_weapontonfa = "Nightstick",
    h3350_tonfa_soul = "Nightstick",

    -- Generic one- and two-handed weapon classes in the source controls.
    h11150_tuigeki_katate = "Nightstick",
    h1510_oi_kickover_utu = "Nightstick",
    h1511_oi_kickover_utu_c = "LeadPipe",
    h3101_drop_obj = "LeadPipe",
    h3250_wpn_katate = "LeadPipe",
    h3270_kaburikasa = "Plank",
    h3271_kaburikasa_c = "Plank",
    h3161_drop_trample_88 = "BarBell",
    h3260_doramukan = "BarBell",
    h3261_doramukan_88 = "BarBell",
    h3340_bukif_nage = "BarBell",
    h3341_bukic_nage = "BarBell",
}
