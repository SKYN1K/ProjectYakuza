require "ProjectYakuza/Registry"
ProjectYakuza.MajimaMusic = {
    {sound = "ProjectYakuza_Majima_ReceiveYouTheSubtype", title = "Receive You The Subtype",
        artist = "Hidenori Shoji / SEGA", album = "Yakuza 0 (original game audio)", duration = 105.11},
    {sound = "PY_MajimaMusic_ReceiveYouTheMadtype", title = "Receive You the Madtype", artist = "Yuri Fukuda", album = "Yakuza Kiwami Original Soundtrack", duration = 234.097},
    {sound = "PY_MajimaMusic_ReceiveAndSlashYou", title = "Receive and Slash You", artist = "Hidenori Shoji", album = "Ryu ga Gotoku 5 Yume, Kanaeshi Mono Original Soundtrack", duration = 225.344},
    {sound = "PY_MajimaMusic_ReceiveYouTheArchetype", title = "Receive You The Archetype", artist = "Hidenori Shoji", album = "Ryu ga Gotoku Ishin! Original Soundtrack Vol.1", duration = 202.846},
    {sound = "PY_MajimaMusic_ReceiveYouTheHyperactive", title = "Receive You (The Hyperactive)", artist = "Hidenori Shoji", album = "Yakuza: Like a Dragon Original Soundtrack", duration = 288.158},
    {sound = "PY_MajimaMusic_ReceiveAndBiteYou", title = "Receive And Bite You", artist = "Yuichi Kanatani", album = "Yakuza 4 Original Soundtrack Vol.1", duration = 176.541},
    {sound = "PY_MajimaMusic_ReceiveAndStabYou", title = "Receive And Stab You", artist = "Hidenori Shoji", album = "Ryu ga Gotoku 3 Original Soundtrack", duration = 136.778},
    {sound = "PY_MajimaMusic_ReceiveYouTheArousal", title = "Receive You The Arousal", duration = 204.024},
}

-- Each standard style has its original single-pass encounter track.
-- CombatMusic owns repeat, manual playlists, fading and style changes.
local function encounter(sound,title,duration)
    return {{sound="ProjectYakuza_Majima_"..sound,title=title,
        album="Yakuza 0 (original game audio)",duration=duration}}
end
ProjectYakuza.MajimaStyleMusic={
    ["majima.mad_dog"]=ProjectYakuza.MajimaMusic,
    ["majima.thug"]=encounter("OneEyedAssassin","One-Eyed Assassin",76.810271),
    ["majima.breaker"]=encounter("OneEyedDancer","One-Eyed Dancer",107.032875),
    ["majima.slugger"]=encounter("OneEyedSlugger","One-Eyed Slugger",117.185333),
}
