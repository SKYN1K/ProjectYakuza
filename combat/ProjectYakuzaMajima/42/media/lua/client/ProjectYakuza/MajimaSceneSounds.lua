-- Heat actions can borrow a prop from another style. Match the contact to
-- the scene, even when the equipped item is hidden or its model is delayed.
local S = {}
local fist, fall, stomp = "BareHandsHit", "BodyHitGround", "AttackStomp"
local cut, stab = "FightingKnifeHit", "FightingKnifeStab"
local bat, pole, stick = "BaseballBatHit", "LongStickHit", "WoodenStickHit"
local club, pipe, weight = "NightstickHit", "LeadPipeHit", "BarbellHit"
local umbrella, board = "UmbrellaHit", "PlankHit"
local splash, gulp = "LureHitWater", "Swallowing"
local zap, spark = "RadioZap", "LightbulbBurnedOut"
local sounds = {
    h11290_tetsui = "SledgehammerHit",
    h23030_majima_bat = bat, h3220_bat = bat,
    h23180_dosubat = {cut, bat, stab, bat},
    h23150_dosu_gorou = cut, h23350_dosu_hajiki = cut,
    h23160_bukinusumi_dosu = stab, h23161_bukinusumi_dosu_01 = {stab, fist},
    h11145_tuigeki_knife = {cut, stab, fist},
    h23240_dosunagashi = {cut, cut, cut, stab},
    h2520_stick_knife_wall = {fall, stab}, h2530_stick_knife_table = {fall, stab},
    h3120_stick_knife_body = "HuntingKnifeHit",
    h11160_tuigeki_bou = pole, h11260_kaiten_ranbu = pole,
    h23100_soubousashi = pole, h3360_boujutsu_soul = pole,
    h22020_gs_zetsugi_sude = stick, h3020_2katana_10combo = stick, h3320_kari_soul = stick,
    h3310_nuntyaku = stick, h3311_nuntyaku_mjm = stick,
    h3070_combo_weapontonfa = club, h3350_tonfa_soul = club, h11150_tuigeki_katate = club,
    h1510_oi_kickover_utu = stomp, h1511_oi_kickover_utu_c = stomp,
    h1500_oi_trample_ao = stomp, h3101_drop_obj = {pipe, stomp},
    h3161_drop_trample_88 = {weight, stomp}, h3250_wpn_katate = pipe,
    h3260_doramukan = weight, h3261_doramukan_88 = weight,
    h3340_bukif_nage = weight, h3341_bukic_nage = weight,
    h3270_kaburikasa = board, h3271_kaburikasa_c = board, h3272_kaburikasa_beer = board,
    h11181_kasamawasi_c = umbrella, h11182_kasamawasi_c_shi = umbrella,
    h11183_kasamawasi_c_col = umbrella, h3110_umbrella_kick = umbrella,
    h3180_golfswing = "GolfclubHit",
    h20332_bakuchiku = {fist, fist, "FireCrackerSingleExplode"},
    h2306_throw_window_g_c = "SmashWindow",
    h2300_throw_window = fall, h2300_throw_window_w = fall, h2301_throw_window_w = fall,
    h11240_tomoenage = fall, h11330_mouko_noukudaki = fall, h5090_mia_throw_powerbomb = {fist, fall},
    h1530_nage_oiuchi_lapel = fall, h1540_nage_oiuchi_neck = fall,
    h20180_gun_bunnage = fall, h20430_backdrop = fall, h2140_brainbuster_bench = fall,
    h2020_table90_lapel = fall, h2030_table90_neck = fall,
    h5430_knock_table110 = fall, h5460_knock_table110_back = fall,
}

-- Keep the existing impact effects on these moves. The timed-action
-- drinking, welding and burning sounds require stop signals, so use only
-- one-shot events here. Each array follows the move's original contacts.
local propSounds = {
    h20310_onetsu = {"SaucepanHit", "EmptyPotFromWater", splash, splash, "SaucepanDrop"},
    h3000_beercase = {"HitBarricadePlank", "SmashBoneHit", "BreakFurniture"},
    h3060_drink = {gulp, gulp, gulp, gulp, gulp, fall},
    h3081_kanban_88 = "HitBarricadeMetal",
    h3090_pullout_tooth = "SmashBoneHit",
    h3095_nail_strip = "SheetMetalSnipsHit",
    h3130_bowling = "BowlingPinHit",
    h3140_sprinkle_solt = "AddDryItemInBeverage",
    h3150_inject_amibou = "ScalpelHit",
    h3190_ministove_burn = "FryingPanHit",
    -- Short electrical cracks between zaps keep the rapid pulses distinct.
    h3230_stungun = {zap, zap, spark, spark, zap},
}

function S.impact(m, i, sprite, styleId)
    -- DoorSlamming uses the vehicle's own close sound at each slam.
    if m.prop == "car" then
        if m.scene == "h11065_kyougeki" and i == 1 then return fall, "blunt" end
        return nil, "blunt"
    end
    local sound = propSounds[m.scene] or sounds[m.scene]
    if type(sound) == "table" then sound = sound[i] end
    sound = sound or fist
    if sound == bat and (sprite == "BaseballBat_Metal" or styleId == "majima.slugger") then
        sound = "MetalBaseballBatHit"
    end
    local family = "blunt"
    if propSounds[m.scene] or sound == fist or sound == stomp or sound == fall then family = "unarmed"
    elseif sound == cut or sound == stab or sound == "HuntingKnifeHit" then family = "blade" end

    -- One sound for a simultaneous crowd hit, retaining effects on every victim.
    local contacts = m.contacts
    local previous = contacts and contacts[i - 1]
    if previous and previous.frame and previous.frame == contacts[i].frame then return nil, family end
    return sound, family
end

return S
