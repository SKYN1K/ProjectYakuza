-- From the CMN sound lanes, relative to each exported clip start at 30 fps.
-- Rows contain frame, sound key and optional victim number. Omitted targets follow the actor.
-- Catalog impacts are handled on successful contact. The seven native actions include their own hits.
local sounds={
    Bat={name="MetalBaseballBatHit",gain=0.65},
    Blade={name="ProjectYakuza_Majima_Cue_Blade",gain=0.53,effect=true},
    Block={name="ProjectYakuza_Majima_Cue_Block",gain=0.29,effect=true},
    Blood={name="ProjectYakuza_Majima_Cue_Blood",gain=0.36,effect=true},
    Burn={name="ProjectYakuza_Majima_Cue_Burn",gain=0.32,effect=true},
    Clang={name="ProjectYakuza_Majima_Cue_Clang",gain=0.38,effect=true},
    Cloth={name="ProjectYakuza_Majima_Cue_Cloth",gain=0.36,effect=true},
    Crunch={name="ProjectYakuza_Majima_Cue_Crunch",gain=0.53,effect=true},
    Dodge={name="ProjectYakuza_Majima_Cue_Dodge",gain=0.53,effect=true},
    Draw={name="ProjectYakuza_Majima_Cue_Draw",gain=0.36,effect=true},
    DrawKnife={name="ProjectYakuza_Majima_HeatWeapon9",gain=0.53},
    Drive={name="ProjectYakuza_Majima_Cue_Drive",gain=0.53,effect=true},
    Fall={name="ProjectYakuza_Majima_Throw",gain=0.65},
    Fist={name="ProjectYakuza_Y6_PunchImpact",gain=0.65},
    Foot={name="ProjectYakuza_Y6_KickImpact",gain=0.65},
    Grab={name="ProjectYakuza_Majima_Grab",gain=0.53},
    Grip={name="ProjectYakuza_Majima_Cue_Grip",gain=0.53,effect=true},
    Heavy={name="ProjectYakuza_Majima_Cue_Heavy",gain=0.53,effect=true},
    Hitman={name="ProjectYakuza_Majima_Cue_Hitman",gain=1,voice=true},
    Kick={name="ProjectYakuza_Majima_Cue_Kick",gain=0.4,effect=true},
    L1={name="ProjectYakuza_Majima_Cue_L1",gain=1,voice=true},
    L2={name="ProjectYakuza_Majima_Cue_L2",gain=1,voice=true},
    L3={name="ProjectYakuza_Majima_Cue_L3",gain=1,voice=true},
    L4={name="ProjectYakuza_Majima_Cue_L4",gain=1,voice=true},
    Large={name="ProjectYakuza_Majima_Cue_Large",gain=1,voice=true},
    Lift={name="ProjectYakuza_Majima_Cue_Lift",gain=1,voice=true},
    Light={name="ProjectYakuza_Majima_Cue_Light",gain=0.53,effect=true},
    Long={name="ProjectYakuza_Majima_Cue_Long",gain=0.53,effect=true},
    NeckKick={name="ProjectYakuza_Majima_Cue_NeckKick",gain=0.65,effect=true},
    Ouch={name="ProjectYakuza_Majima_Cue_Ouch",gain=1,voice=true},
    Parts={name="ProjectYakuza_Majima_Cue_Parts",gain=0.35,effect=true},
    Roll={name="ProjectYakuza_Majima_Cue_Roll",gain=0.53,effect=true},
    S1={name="ProjectYakuza_Majima_Cue_S1",gain=1,voice=true},
    S2={name="ProjectYakuza_Majima_Cue_S2",gain=1,voice=true},
    S3={name="ProjectYakuza_Majima_Cue_S3",gain=1,voice=true},
    S4={name="ProjectYakuza_Majima_Cue_S4",gain=1,voice=true},
    Short={name="ProjectYakuza_Majima_Cue_Short",gain=1,voice=true},
    Shot={name="PistolShoot",gain=0.34},
    Sip={name="Swallowing",gain=0.53},
    Slugger={name="ProjectYakuza_Majima_Cue_Slugger",gain=1,voice=true},
    Spin={name="ProjectYakuza_Majima_Cue_Spin",gain=0.36,effect=true},
    Stab={name="ProjectYakuza_Majima_KnifeImpact",gain=0.65},
    Sway={name="ProjectYakuza_Majima_Cue_Sway",gain=0.36,effect=true},
    Swing={name="ProjectYakuza_Majima_Cue_Swing",gain=0.53,effect=true},
    Taunt={name="ProjectYakuza_Majima_Cue_Taunt",gain=1,voice=true},
    Throw={name="ProjectYakuza_Majima_Cue_Throw",gain=0.53,effect=true},
    Upper={name="ProjectYakuza_Majima_Cue_Upper",gain=0.53,effect=true},
    Wall={name="ProjectYakuza_Y6_HeatImpact",gain=0.65},
    Water={name="LureHitWater",gain=0.53},
    Whoosh={name="ProjectYakuza_Majima_Cue_Whoosh",gain=0.36,effect=true},
    XL={name="ProjectYakuza_Majima_Cue_XL",gain=1,voice=true},
    XL1={name="ProjectYakuza_Majima_Cue_XL1",gain=1,voice=true},
    XL2={name="ProjectYakuza_Majima_Cue_XL2",gain=1,voice=true},
    XL3={name="ProjectYakuza_Majima_Cue_XL3",gain=1,voice=true},
}
local scenes={
    h11060_kyougeki={ -- PYHeat012_A, h11060_kyougeki from frame 29
        {36,"Large"},{42,"Swing"},{88,"XL"},{97,"Kick"},
        {117,"Cloth",1},{173,"Cloth"},{187,"Cloth"},{207,"Fall",1},
    },
    h11065_kyougeki={ -- PYHeat013_A, h11065_kyougeki from frame 41
        {26,"Large"},{32,"Swing"},{62,"Swing"},{91,"XL"},
        {104,"Kick"},{161,"Cloth"},{175,"Cloth"},{195,"Fall",1},
    },
    h11145_tuigeki_knife={ -- PYHeat014_A, h11145_tuigeki_knife from frame 0
        {0,"Sway"},{2,"Hitman"},{17,"Blade"},{23,"DrawKnife"},
        {28,"Blade"},{35,"Slugger"},{68,"Fall",1},
    },
    h11150_tuigeki_katate={ -- PYHeat015_A, h11150_tuigeki_katate from frame 0
        {15.99,"Cloth"},{20.88,"XL"},{28.98,"Light"},{39.97,"Light"},
        {52.99,"Fall",1},
    },
    h11160_tuigeki_bou={ -- PYHeat016_A, h11160_tuigeki_bou from frame 0
        {0,"Long"},{0,"Short"},{18,"Long"},{19,"Swing"},
        {20,"Large"},{30,"Fall",1},
    },
    h11181_kasamawasi_c={ -- PYHeat017_A, h11181_kasamawasi_c from frame 0
        {31,"Heavy"},{67,"Large"},{67,"Long"},{102,"Long"},
        {130,"Taunt"},{150,"Crunch"},{181,"Crunch"},{190,"XL"},
        {268,"Fall",1},{353,"Whoosh"},
    },
    h11182_kasamawasi_c_shi={ -- PYHeat018_A, h11182_kasamawasi_c_shi from frame 0
        {31,"Heavy"},{67,"Large"},{67,"Long"},{102,"Long"},
        {130,"Taunt"},{150,"Crunch"},{181,"Crunch"},{190,"XL"},
        {268,"Fall",1},{353,"Whoosh"},
    },
    h11183_kasamawasi_c_col={ -- PYHeat019_A, h11183_kasamawasi_c_col from frame 0
        {31,"Heavy"},{67,"Large"},{67,"Long"},{102,"Long"},
        {130,"Taunt"},{150,"Crunch"},{181,"Crunch"},{190,"XL"},
        {268,"Fall",1},{353,"Whoosh"},
    },
    h11230_umekomi={ -- MajimaThug_WallSlam, h11230_umekomi from frame 0
        {11,"Throw"},{24,"Wall",1},{24.96,"Short"},{60,"Swing"},
        {65,"Fist",1},{80,"Fist",1},{94,"Fist",1},{103,"Whoosh"},
        {114,"XL"},{125,"Wall",1},{132,"Fall",1},
    },
    h11260_kaiten_ranbu={ -- PYHeat024_A, h11260_kaiten_ranbu from frame 0
        {12.99,"Long"},{16.98,"Short"},{24.99,"Roll"},{58.98,"Long"},
        {84.98,"Long"},{115.98,"Kick"},{139.97,"Fall",1},{174,"Heavy"},
        {202.98,"Large"},{240,"Grab"},
    },
    h11340_final_drive={ -- PYHeat029_A, h11340_final_drive from frame 0
        {48,"Whoosh"},{67,"Swing"},{67,"XL3"},{72,"Drive"},
        {82,"Fall",3},{85,"Fall",1},{89,"Fall",2},
    },
    h1400_aki_guardbreak={ -- MajimaBreaker_GuardBreak, h1400_aki_guardbreak from frame 0
        {14,"Short"},{14,"Upper"},{32,"Swing"},{41,"Large"},
        {43,"Block",1},{51,"Fist",1},{58,"Fall",1},
    },
    h1480_snatch_weapon={ -- PYHeat035_A, h1480_snatch_weapon from frame 0
        {28,"Sway",1},{40,"Large"},{42,"Swing"},{76,"Fall",1},
        {125,"Grab"},
    },
    h1500_oi_trample_ao={ -- PYHeat037_A, h1500_oi_trample_ao from frame 6
        {0,"Kick"},{0,"Short"},
    },
    h1510_oi_kickover_utu={ -- PYHeat038_A, h1510_oi_kickover_utu from frame 11
        {1,"Large"},{22,"Fall",1},
    },
    h1511_oi_kickover_utu_c={ -- PYHeat039_A, h1511_oi_kickover_utu_c from frame 0
        {20,"Kick"},{24,"Large"},{44,"Fall",1},
    },
    h1520_oiuchi_head_punch_ao={ -- PYHeat040_A, h1520_oiuchi_head_punch_ao from frame 0
        {5,"Swing"},{8,"Large"},
    },
    h1621_mount_c={ -- PYHeat044_A, h1621_mount_c from frame 39
        {10,"Grab"},{27,"Short"},{43,"Swing"},{68,"Short"},
        {91,"Swing"},{93,"Large"},{118,"Swing"},{121,"Short"},
        {172,"Large"},{196,"Dodge"},{222,"Ouch"},{242,"Whoosh"},
    },
    h20010={ -- PYHeat046_A, h20010 from frame 0
        {2.4,"Grip"},{4.32,"Ouch"},{17.48,"Throw"},{22.97,"Roll"},
        {48.58,"Whoosh"},{56.79,"Large"},{56.84,"Kick"},{75.61,"Fall",1},
    },
    h2020_table90_lapel={ -- PYHeat051_A, h2020_table90_lapel from frame 0
        {7,"Short"},{8,"Throw"},{25,"Swing"},{31,"Short"},
        {69,"Fall",1},{80,"Kick"},{87,"Large"},{137,"Fall",1},
        {307,"Fall",1},{456,"Fall",1},
    },
    h2030_table90_neck={ -- PYHeat052_A, h2030_table90_neck from frame 0
        {5,"Throw"},{6,"Short"},{38,"Kick"},{41,"Short"},
        {65,"Fall",1},{74,"Whoosh"},{78,"Large"},{108,"Cloth"},
        {232,"Fall",1},{323,"Fall",1},
    },
    h20310_onetsu={ -- PYHeat053_A, h20310_onetsu from frame 0
        {29,"Large"},{34,"Swing"},{52,"Fall",1},{68,"Kick"},
        {86,"Short"},{107,"Whoosh"},{130,"Water"},{291,"Kick"},
    },
    h20331_gabyou={ -- PYHeat054_A, h20331_gabyou from frame 0
        {0,"Cloth"},{48,"Grab"},{93,"Swing"},{96,"Short"},
        {136,"Swing"},{180,"Large"},{233,"Kick"},{236,"XL"},
        {271,"Fall",1},
    },
    h20332_bakuchiku={ -- PYHeat055_A, h20332_bakuchiku from frame 0
        {0,"Cloth"},{31,"Kick"},{48,"Grab"},{85,"Swing"},
        {96,"Short"},{138,"Swing"},{180,"Large"},{233,"Kick"},
        {236,"XL"},{271,"Fall",1},
    },
    h20351_mikan={ -- PYHeat056_A, h20351_mikan from frame 0
        {21,"Kick"},{36,"Whoosh"},{52,"Swing"},{74,"Swing"},
        {99,"Kick"},{137,"Sip",1},
    },
    h2120_knock_togetoge={ -- PYHeat060_A, h2120_knock_togetoge from frame 0
        {12,"Short"},{12,"Swing"},{22,"Cloth"},{60,"XL"},
    },
    h22020_gs_zetsugi_sude={ -- PYHeat063_A, h3320_kari_soul from frame 21
        {0,"Short"},{1,"Light"},{12,"Long"},{13,"Short"},
        {26,"Light"},{32,"Light"},{44,"Light"},{46,"Large"},
        {58,"Light"},{64,"Light"},{74,"Large"},{76,"Long"},
        {91,"Light"},{98,"Light"},{111,"Large"},{113,"Long"},
        {124,"Fall",1},{136,"Spin"},{170,"XL"},{172,"Light"},
        {176,"Long"},{199,"Sway"},
    },
    h23030_majima_bat={ -- MajimaSlugger_HeatBat, h23030_majima_bat from frame 0
        {67,"Heavy"},{68,"L3"},{85,"Bat",1},{99,"Fall",1},
        {125,"Long"},{133,"S1"},{155,"Bat",1},{169,"Long"},
        {186,"Long"},{188,"L2"},{205,"Bat",1},{229,"Cloth"},
        {248,"Fall",1},
    },
    h23040_mjm_keritobashi={ -- PYHeat070_A, h23040_mjm_keritobashi from frame 0
        {0,"Sway"},{23,"Swing"},{54,"Short"},{88,"Kick"},
        {96,"L3"},
    },
    h23041_mjm_keritobashi_w={ -- PYHeat071_A, h23041_mjm_keritobashi_w from frame 0
        {0,"Sway"},{23,"Swing"},{54,"Short"},{88,"Kick"},
        {96,"L3"},{144,"Water"},
    },
    h2306_throw_window_g_c={ -- PYHeat074_A, h2306_throw_window_g_c from frame 35
        {0,"Lift"},{3,"Grip"},{28,"Throw"},
    },
    h23070_haiheki_kick={ -- MajimaThug_WallKick, h23070_haiheki_kick from frame 0
        {10,"Kick"},{40,"Swing"},{53,"Large"},{67,"Fist",1},
        {90,"Throw"},{104,"Kick"},{112,"XL"},{130,"Foot",1},
        {141,"Fall",1},
    },
    h23160_bukinusumi_dosu={ -- MajimaThug_BladeSteal, h23160_bukinusumi_dosu from frame 0
        {0,"Cloth"},{15,"Short"},{49,"DrawKnife"},{137,"Dodge"},
        {188,"Blade"},{188,"Large"},{197,"Stab",1},{220,"DrawKnife"},
        {231,"Fall",1},{256,"Blood",1},
    },
    h23161_bukinusumi_dosu_01={ -- PYHeat084_A, h23161_bukinusumi_dosu_01 from frame 0
        {0,"Cloth"},{15,"Short"},{49,"DrawKnife"},{137,"Dodge"},
        {188,"Blade"},{188,"Large"},{220,"DrawKnife"},{231,"Fall",1},
    },
    h23170_bukinusumi_gun={ -- PYHeat085_A, h23170_bukinusumi_gun from frame 0
        {15,"Dodge"},{33,"L1"},{59,"Sway"},{113,"Parts"},
        {113,"Shot"},{212,"Fall",1},
    },
    h23180_dosubat={ -- PYHeat086_A, h23180_dosubat from frame 0
        {0,"Sway"},{49,"S1"},{50,"Blade"},{62,"Heavy"},
        {67,"S2"},{71,"Heavy"},{95,"L3"},{97,"Blade"},
        {145,"Heavy"},{152,"XL"},{153,"Long"},{165,"Long"},
        {183,"Heavy"},{209,"Fall",1},{230,"Sway"},
    },
    h23190_shiraha={ -- PYHeat087_A, h23190_shiraha from frame 0
        {0,"Swing"},{5,"S2"},{7,"Block"},{10,"Clang"},
        {64,"Kick"},{93,"Cloth"},{115,"Draw"},{118,"XL1"},
        {133,"Blood",1},{150,"Fall",1},{184,"Whoosh"},
    },
    h23191_shiraha_b={ -- PYHeat088_A, h23191_shiraha_b from frame 0
        {0,"Swing"},{5,"S2"},{7,"Block"},{10,"Clang"},
        {64,"Kick"},{93,"Cloth"},{115,"Draw"},{118,"XL2"},
        {133,"Blood",1},{150,"Fall",1},{184,"Whoosh"},
    },
    h23200_doushiuchi={ -- PYHeat089_A, h23200_doushiuchi from frame 0
        {4,"Whoosh"},{39,"Dodge"},{70,"Swing"},{73,"L1"},
        {148,"Swing"},{163,"Sway"},{198,"Cloth"},{204,"L2"},
        {211,"Kick"},{274,"Whoosh"},{276,"Fall",1},{276,"S1"},
        {298,"Fall",2},
    },
    h23210_karameuchi={ -- PYHeat090_A, h23210_karameuchi from frame 0
        {0,"Grab"},{15,"S1"},{39,"Spin"},{40,"XL1"},
        {52,"Kick"},{83,"Fall",2},{91,"Fall",3},{99,"Grab"},
        {125,"Kick"},{131,"XL2"},{141,"Fall",1},
    },
    h23220_shimeotoshi={ -- PYHeat091_A, h23220_shimeotoshi from frame 0
        {0,"Grip"},{15,"Short"},{18,"Grab"},{38,"Whoosh"},
        {84,"Crunch"},{87,"Cloth"},{118,"Fall",1},
    },
    h23221_shimeotoshi_omote={ -- PYHeat092_A, h23221_shimeotoshi_omote from frame 0
        {0,"Dodge"},{55,"Grip"},{139,"Short"},{139,"Whoosh"},
        {144,"Grab"},{209,"Crunch"},{223,"Cloth"},{245,"Fall",1},
    },
    h23230_kubiuchi={ -- MajimaThug_NeckKick, h23230_kubiuchi from frame 0
        {19,"NeckKick"},{21,"XL"},
    },
    h23340_backcrush_mjm={ -- MajimaThug_BackCrush, h23340_backcrush_mjm from frame 0
        {11,"Swing"},{34,"S4"},{43,"Fist",1},{53,"Spin"},
        {97,"Kick"},{97,"L3"},{104,"Foot",1},{120,"Fall",1},
    },
    h23350_dosu_hajiki={ -- PYHeat097_A, h23350_dosu_hajiki from frame 0
        {57,"Clang"},{57,"XL1"},
    },
    h2520_stick_knife_wall={ -- PYHeat098_A, h2520_stick_knife_wall from frame 0
        {2,"Short"},{2,"Throw"},{13,"Blade"},{21,"Blade"},
        {23,"Large"},{33,"DrawKnife"},{43,"Grab",1},{71,"Fall",1},
    },
    h2530_stick_knife_table={ -- PYHeat099_A, h2530_stick_knife_table from frame 0
        {0,"Throw"},{16,"Blade"},{30,"Blade"},{31,"Short"},
        {37,"DrawKnife"},{54,"Grab",1},{74,"Fall",1},
    },
    h2650_grail_knock={ -- PYHeat101_A, h2650_grail_knock from frame 0
        {10,"Large"},{10,"Throw"},{36,"Swing"},{133,"Kick"},
        {133,"XL"},{250,"Crunch",1},{270,"Kick"},{270,"Short"},
        {279,"Fall",1},{297,"Cloth",1},{353,"Cloth",1},
    },
    h3000_beercase={ -- PYHeat102_A, h3000_beercase from frame 45
        {3,"Short"},{4.98,"Cloth",1},{18,"Fall",1},{181.98,"Light"},
        {186,"Roll",1},{427.98001,"Light"},{453.98999,"Light"},{483,"Heavy"},
        {494,"XL"},
    },
    h3020_2katana_10combo={ -- PYHeat103_A, h3020_2katana_10combo from frame 10
        {1,"Light"},{3,"Short"},{10,"Long"},{28,"Light"},
        {35,"Large"},{40,"Long"},{53,"Light"},{63,"Light"},
        {69,"Short"},{77,"Long"},{91,"Light"},{95,"Short"},
        {103,"Long"},{118,"Light"},{127,"Short"},{130,"Light"},
        {148,"Light"},{155,"Light"},{162,"Large"},{167,"Long"},
        {181,"Light"},{184,"Short"},{193,"Long"},{215,"Light"},
        {227,"Light"},{247,"Light"},{251,"Large"},{261,"Long"},
        {284,"Spin"},{311,"Whoosh"},{311,"XL"},{317,"Long"},
        {324,"Fall",1},
    },
    h3060_drink={ -- PYHeat104_A, h3060_drink from frame 0
        {1,"Large"},{4,"Cloth"},{11,"Sip",1},{68,"Cloth"},
        {97,"Fall",1},{125,"Fall",1},
    },
    h3070_combo_weapontonfa={ -- PYHeat105_A, h3070_combo_weapontonfa from frame 12
        {0,"Large"},{2,"Light"},{35,"Light"},{36,"Short"},
        {46,"Light"},{55,"Light"},{57,"Short"},{67,"Light"},
        {74,"Grab"},{82,"Grip"},{93,"Light"},{111,"Whoosh"},
        {111,"XL"},{114,"Long"},{141,"Fall",1},
    },
    h3081_kanban_88={ -- PYHeat106_A, h3081_kanban_88 from frame 0
        {5,"Light"},{12,"Lift"},{32,"Swing"},{39,"Dodge",1},
        {57,"Fall",1},
    },
    h3090_pullout_tooth={ -- PYHeat107_A, h3090_pullout_tooth from frame 0
        {0,"Cloth"},{7,"Crunch",1},{30,"Blood",1},{30,"Large"},
        {71,"Fall",1},
    },
    h3095_nail_strip={ -- PYHeat108_A, h3095_nail_strip from frame 0
        {2,"Light"},{10,"Cloth"},{37,"Blood",1},{37,"Large"},
        {51,"Cloth",1},{81,"Fall",1},
    },
    h3101_drop_obj={ -- PYHeat109_A, h3101_drop_obj from frame 0
        {26,"Throw"},{37,"Short"},{70,"Large"},
    },
    h3130_bowling={ -- PYHeat112_A, h3130_bowling from frame 13
        {0,"Large"},{3,"Throw"},{26,"Fall",1},
    },
    h3140_sprinkle_solt={ -- PYHeat113_A, h3140_sprinkle_solt from frame 0
        {0,"Grab"},{4,"Short"},{6,"Cloth"},{42,"Throw"},
        {64,"Fall",1},
    },
    h3150_inject_amibou={ -- PYHeat114_A, h3150_inject_amibou from frame 0
        {10,"Short"},{11,"Light"},{14,"Swing"},{41,"Fall",1},
    },
    h3161_drop_trample_88={ -- PYHeat115_A, h3161_drop_trample_88 from frame 35
        {1,"Large"},{3,"Throw"},{30,"Spin"},{36,"Lift"},
        {54,"Kick"},
    },
    h3180_golfswing={ -- PYHeat116_A, h3180_golfswing from frame 24
        {5,"Long"},{8,"Large"},{12,"Swing"},{21,"Long"},
        {25,"Swing"},{35,"Long"},{56,"Fall",1},
    },
    h3190_ministove_burn={ -- PYHeat117_A, h3190_ministove_burn from frame 0
        {7,"Heavy"},{12,"Large"},{29,"Burn",1},{54,"Fall",1},
    },
    h3220_bat={ -- PYHeat118_A, h3220_bat from frame 41
        {0,"Long"},{4,"Large"},{30,"Fall",1},{77,"Sway"},
        {111,"Long"},{121,"XL"},{145,"Fall",1},
    },
    h3230_stungun={ -- PYHeat119_A, h3230_stungun from frame 0
        {4,"Short"},{6,"Light"},{9,"Swing"},{62,"XL"},
        {63,"Light"},{115,"Fall",1},
    },
    h3250_wpn_katate={ -- PYHeat120_A, h3250_wpn_katate from frame 19
        {0,"Short"},{21,"Swing"},{38,"Short"},{57,"Large"},
        {62,"Swing"},{84,"Fall",1},
    },
    h3260_doramukan={ -- PYHeat121_A, h3260_doramukan from frame 63
        {1,"Throw"},{6,"XL"},{11,"Throw"},
    },
    h3270_kaburikasa={ -- PYHeat123_A, h3270_kaburikasa from frame 0
        {8,"Large"},{9,"Heavy"},{40,"Light"},{51,"Light"},
        {70,"XL"},{78,"Light"},{101,"Fall",1},{105,"Fall",1},
    },
    h3271_kaburikasa_c={ -- PYHeat124_A, h3271_kaburikasa_c from frame 0
        {5,"Throw"},{29,"Short"},{64,"Whoosh"},{89,"XL"},
        {95,"Swing"},{126,"Swing"},{155,"Fall",1},
    },
    h3272_kaburikasa_beer={ -- PYHeat125_A, h3272_kaburikasa_beer from frame 0
        {5,"Throw"},{29,"Short"},{64,"Whoosh"},{89,"XL"},
        {95,"Swing"},{126,"Swing"},{155,"Fall",1},
    },
    h3310_nuntyaku={ -- PYHeat126_A, h3310_nuntyaku from frame 0
        {6,"Light"},{8,"S1"},{10,"Light"},{19,"Light"},
        {29,"S3"},{33,"Light"},{46,"Light"},{54,"Light"},
        {59,"Light"},{71,"Light"},{93,"Light"},{94,"S4"},
        {111,"L1"},{113,"Long"},{171,"Grip"},{174,"L2"},
        {219,"Lift"},{232,"Throw"},{264,"Fall",1},
    },
    h3311_nuntyaku_mjm={ -- PYHeat127_A, h3311_nuntyaku_mjm from frame 0
        {7,"Dodge"},{8,"L3"},{68,"Light"},{80,"L4"},
        {89,"Light"},{94,"Long"},{94,"Swing"},{129,"Sway"},
        {187,"Light"},{192,"S2"},{205,"Light"},{283,"Long"},
        {283,"Swing"},{321,"Fall",1},{324,"Whoosh"},
    },
    h3320_kari_soul={ -- PYHeat128_A, h3320_kari_soul from frame 21
        {0,"Short"},{1,"Light"},{12,"Long"},{13,"Short"},
        {26,"Light"},{32,"Light"},{44,"Light"},{46,"Large"},
        {58,"Light"},{64,"Light"},{74,"Large"},{76,"Long"},
        {91,"Light"},{98,"Light"},{111,"Large"},{113,"Long"},
        {124,"Fall",1},{136,"Spin"},{170,"XL"},{172,"Light"},
        {176,"Long"},{199,"Sway"},
    },
    h3350_tonfa_soul={ -- PYHeat132_A, h3350_tonfa_soul from frame 26
        {2,"Grab"},{28,"Short"},{58,"Light"},{62,"Large"},
        {63,"Swing"},{64,"Light"},{79,"Fall",1},{104,"Light"},
        {110,"XL"},{116,"Swing"},{118,"Long"},{156,"Sway"},
    },
    h5430_knock_table110={ -- PYHeat135_A, h5430_knock_table110 from frame 0
        {2,"Throw"},{3,"Short"},{17,"Fall",1},{38,"Kick"},
        {42,"Large"},
    },
    h5460_knock_table110_back={ -- PYHeat136_A, h5460_knock_table110_back from frame 0
        {3,"Short"},{4,"Throw"},{45,"Kick"},{48,"Large"},
        {73,"Fall",1},
    },
}
return {sounds=sounds,scenes=scenes}
