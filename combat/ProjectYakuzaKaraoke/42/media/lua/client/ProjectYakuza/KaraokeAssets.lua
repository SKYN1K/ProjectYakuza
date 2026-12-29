require "ProjectYakuza/Registry"

-- Unmodified regions from the locally installed Yakuza 0 UI atlases.
-- Source archive paths and checksums are recorded beside the PNG files.
local A = {}
ProjectYakuza.KaraokeAssets = A
local root = "media/textures/PYKaraoke/"
local sprites = {
    note = {"2d_jm_karaoke_01", 2,36,60,62},
    keyboardKey = {"2d_cf_keyglyphs64",0,0,64,64},
    keyS = {"2d_cf_keyfont64",96,192,32,64},
    keyD = {"2d_cf_keyfont64",128,128,32,64},
    keyJ = {"2d_cf_keyfont64",320,128,32,64},
    keyL = {"2d_cf_keyfont64",384,128,32,64},
    padX = {"2d_cf_icon_button_xbox",128,0,64,64},
    padA = {"2d_cf_icon_button_xbox",64,0,64,64},
    padY = {"2d_cf_icon_button_xbox",192,0,64,64},
    padB = {"2d_cf_icon_button_xbox",0,0,64,64},
    psSquare = {"2d_cf_icon_button_ps4",128,0,64,64},
    psCross = {"2d_cf_icon_button_ps4",64,0,64,64},
    psTriangle = {"2d_cf_icon_button_ps4",192,0,64,64},
    psCircle = {"2d_cf_icon_button_ps4",0,0,64,64},
    perfect = {"2d_jm_karaoke_01", 5,102,126,29},
    good = {"2d_jm_karaoke_01", 16,138,103,29},
    ok = {"2d_jm_karaoke_01", 28,172,76,29},
    miss = {"2d_jm_karaoke_01", 4,208,126,29},
    resultPerfect = {"2d_k2_karaoke_menu01",396,5,121,33},
    resultGood = {"2d_k2_karaoke_menu01",524,4,109,33},
    resultOk = {"2d_k2_karaoke_menu01",636,5,78,33},
    resultMiss = {"2d_k2_karaoke_menu01",512,207,129,33},
    hold = {"2d_jm_karaoke_01", 5,244,123,40},
    holdBar = {"2d_jm_karaoke_01", 133,245,75,38},
    holdFill = {"2d_jm_karaoke_01", 185,244,1,41},
    holdCap = {"2d_jm_karaoke_01", 187,244,21,41},
    cursor = {"2d_jm_karaoke_01", 224,242,38,38},
    cursorBase = {"2d_jm_karaoke_01", 262,242,38,40},
    cursorPink = {"2d_jm_karaoke_01",224,285,38,38},
    cursorPinkBase = {"2d_jm_karaoke_01",262,284,38,40},
    cursorCap = {"2d_jm_karaoke_01", 173,103,13,8},
    cursorShaft = {"2d_jm_karaoke_01", 173,129,13,3},
    cursorInnerCap = {"2d_jm_karaoke_01", 158,103,11,8},
    cursorInner = {"2d_jm_karaoke_01", 158,128,11,3},
    laneEmpty = {"2d_jm_mg_karaoke", 613,148,1,15},
    laneEmptyCap = {"2d_jm_mg_karaoke", 604,148,9,15},
    laneCyan = {"2d_jm_karaoke_01", 247,6,1,15},
    laneCyanCap = {"2d_jm_karaoke_01", 238,6,9,15},
    lanePink = {"2d_jm_karaoke_01",220,6,1,15},
    lanePinkCap = {"2d_jm_karaoke_01",211,6,9,15},
    hitBurst = {"2d_jm_mg_karaoke",864,0,160,160},
    hitRing = {"2d_jm_mg_karaoke",0,88,120,120},
    hitHalo = {"2d_jm_mg_karaoke",122,88,118,120},
    hitCore = {"2d_jm_mg_karaoke",775,0,89,89},
    clap = {"2d_jm_karaoke_01",272,110,86,94},
    maraca = {"2d_jm_karaoke_01",204,106,53,122},
    maracaComplete = {"maraca_complete",0,0,53,122},
    megaphone = {"2d_jm_karaoke_01",387,4,84,110},
    tambourine = {"2d_jm_karaoke_01",279,16,106,86},
    kappaHappy = {"2d_jm_karaoke_01", 650,7,132,133},
    kappaSad = {"2d_jm_karaoke_01", 792,7,132,133},
    kappaBeak = {"2d_jm_karaoke_01", 581,155,78,58},
    kappaQuiet = {"2d_jm_karaoke_01", 661,155,78,58},
    kappaDisc = {"2d_jm_karaoke_01", 746,153,173,58},
    kappaEyes = {"2d_jm_karaoke_01", 928,101,91,37},
    kappaEyesNormal = {"2d_jm_karaoke_01",928,176,91,37},
    kappaBody = {"2d_jm_karaoke_01", 934,13,86,82},
    kappaFeet = {"2d_jm_karaoke_01", 761,222,131,81},
    kappaFeetHappy = {"2d_jm_karaoke_01", 892,223,131,81},
    kappaMic = {"2d_jm_karaoke_01", 731,306,131,163},
    kappaArm = {"2d_jm_karaoke_01", 690,216,71,92},
    kappaWave = {"2d_jm_karaoke_01", 892,302,131,97},
    star = {"2d_jm_karaoke_01", 508,166,28,30},
    microphone = {"mic_complete",0,0,57,125},
    ball = {"2d_jm_mg_karaoke", 828,414,34,36},
    pattern = {"2d_jm_mg_karaoke_menu1", 1,67,506,302},
    arrow = {"2d_jm_mg_karaoke_select", 270,175,24,36},
    rail = {"2d_karaoke_saiten01", 38,9,418,25},
    post = {"2d_karaoke_saiten01", 2,8,27,494},
    rankDragon = {"2d_karaoke_result02", 5,4,374,79},
    rankKing = {"2d_karaoke_result02", 5,92,374,79},
    rankPro = {"2d_karaoke_result02", 5,180,374,79},
    rankBozo = {"2d_karaoke_result02", 5,268,374,79},
    rankToneDeaf = {"2d_karaoke_result02", 5,356,374,79},
    rankPlaqueDragon = {"rank_dragon",0,0,382,86},
    rankPlaqueKing = {"rank_king",0,0,382,86},
    rankPlaquePro = {"rank_pro",0,0,382,86},
    rankPlaqueBozo = {"rank_bozo",0,0,382,86},
    rankPlaqueToneDeaf = {"rank_tone_deaf",0,0,382,86},
}
A.sprites = sprites

function A.load()
    local textures, seen = {}, {}
    for _,sprite in pairs(sprites) do
        local name = sprite[1]
        if not seen[name] then
            seen[name] = true
            local ok, texture = pcall(getTexture,root..name..".png")
            if ok and texture then textures[name] = texture end
        end
    end
    return textures
end

function A.draw(p, name, x,y,w,h, alpha, color)
    local sprite = sprites[name]
    local texture = sprite and p.karaokeAssets and p.karaokeAssets[sprite[1]]
    if not texture or w<=0 or h<=0 then return false end
    if texture.isReady and not texture:isReady() then return false end
    local r,g,b = 1,1,1
    if color then r,g,b = color[1],color[2],color[3] end
    p:drawSubTexture(texture,sprite[2],sprite[3],sprite[4],sprite[5],
        x,y,w,h,alpha or 1,r,g,b)
    return true
end

function A.center(p,name,x,y,h,alpha)
    local sprite = sprites[name]
    if not sprite then return false end
    local w = h*sprite[4]/sprite[5]
    return A.draw(p,name,x-w/2,y,w,h,alpha)
end

function A.kappa(p,x,y,scale,mood,beat)
    local texture = p.karaokeAssets and p.karaokeAssets["2d_jm_karaoke_01"]
    if not texture or (texture.isReady and not texture:isReady()) then return false end
    -- Original normal-loop component positions from karaoke.sbb, group 11,
    -- at a 1280x720 canvas. Only the small beat bob is driven by our chart.
    local bob = mood=="Sad" and 3 or math.cos((beat or 0)*math.pi*2)*3
    local function part(name,dx,dy,w,h,body)
        A.draw(p,name,x+dx*scale,y+(dy+(body and bob or 0))*scale,w*scale,h*scale)
    end
    part(mood=="Happy" and "kappaFeetHappy" or "kappaFeet",-62.5,95.5,131,81)
    part("kappaMic",-121.5,-47.5,131,163,true)
    part("kappaBody",-38,41,86,82,true)
    if mood=="Happy" then part("kappaWave",10.5,-2.5,131,97,true)
    else part("kappaArm",-1.5,41,71,92,true) end
    part(mood=="Sad" and "kappaSad" or "kappaHappy",-61,-73,132,133,true)
    part(mood=="Happy" and "kappaEyes" or "kappaEyesNormal",-46.5,-40.5,91,37,true)
    part(mood=="Happy" and "kappaBeak" or "kappaQuiet",-41,-17,78,58,true)
    part("kappaDisc",-82.5,-88,173,58,true)
    if mood=="Happy" then part("star",78,110,23,25) end
    return true
end

function A.pointer(p,x,y,scale,interject)
    local edge = interject and {.396,.071,.196} or {.055,.114,.337}
    local ready = A.draw(p,"cursorShaft",x-6.5*scale,y-126*scale,13*scale,115*scale,1,edge)
    if not ready then return false end
    A.draw(p,"cursorCap",x-6.5*scale,y-134*scale,13*scale,8*scale,1,edge)
    -- The source layout assigns a cyan fill to a black alpha mask. Zomboid's
    -- texture tint multiplies RGB, so fill that geometry with native draws.
    local fill = interject and {1,.478,.98} or {.13,.84,1}
    local light = interject and {1,.647,1} or {.77,1,1}
    p:drawRect(x-4.5*scale,y-131*scale,9*scale,120*scale,1,fill[1],fill[2],fill[3])
    p:drawRect(x-1.5*scale,y-131*scale,3*scale,120*scale,1,light[1],light[2],light[3])
    p:drawRect(x-2.5*scale,y-133*scale,5*scale,2*scale,1,fill[1],fill[2],fill[3])
    A.draw(p,interject and "cursorPinkBase" or "cursorBase",x-19*scale,y-20*scale,38*scale,40*scale)
    A.draw(p,interject and "cursorPink" or "cursor",x-20*scale,y-20*scale,40*scale,40*scale)
    return true
end

-- Match the addon's percussion bindings. Its fourth cue uses the original
-- megaphone marker with snare feedback; this is not the game's direction map.
local instruments = {"clap","maraca","tambourine","megaphone"}
local instrumentSizes = {{43,47},{26.5,61},{53,43},{42,55}}
function A.completedNote(p,lane,x,y,scale,interject,alpha)
    if not interject then return A.completedMic(p,x,y,scale,alpha) end
    if lane==2 then
        local texture = p.karaokeAssets and p.karaokeAssets.maraca_complete
        if texture and (not texture.isReady or texture:isReady()) then
            local w,h = 26.5*scale,61*scale
            for _,degrees in ipairs({-42,-18}) do
                local angle = degrees*math.pi/180
                local cs,sn = math.cos(angle),math.sin(angle)
                local function point(dx,dy) return x+dx*cs-dy*sn,y+dy*cs+dx*sn end
                local ax,ay = point(-w/2,-h/2)
                local bx,by = point(w/2,-h/2)
                local cx,cy = point(w/2,h/2)
                local dx,dy = point(-w/2,h/2)
                p:drawTextureAllPoint(texture,ax,ay,bx,by,cx,cy,dx,dy,1,1,1,alpha or 1)
            end
            return true
        end
    end
    local size = instrumentSizes[lane]
    return A.draw(p,instruments[lane],x-size[1]*scale/2,y-size[2]*scale*.48,
        size[1]*scale,size[2]*scale,alpha)
end

function A.hitGlow(p,x,y,scale,result,ms)
    if (result~="perfect" and result~="good") or ms<0 or ms>=667 then return end
    -- SBB group21 curves sampled at the reference video's 60fps cadence.
    local f = ms*.06
    local s = scale*.6
    local burstScale = f<5 and f*.16 or f<25 and .8+(f-5)*.01 or 1
    local burstAlpha = f<5 and f/5 or f<25 and 1-(f-5)*.0108 or .784*(40-f)/15
    local burst = result=="perfect" and {1,.118,.667} or {1,.776,.392}
    local ring = result=="perfect" and {1,.514,.886} or {1,1,0}
    local function layer(name,size,a,color)
        if size>0 and a>0 then A.draw(p,name,x-size/2,y-size/2,size,size,a,color) end
    end
    layer("hitBurst",200*s*burstScale,math.max(0,burstAlpha),burst)
    layer("hitRing",120*s*math.min(1.6,f*1.6/35),math.max(0,1-f/35),ring)
    if f<25 then
        layer("hitHalo",120*s*math.max(0,(f-5)/20),math.max(0,math.min(1,(25-f)/20)))
        local coreScale = f<5 and f/5 or 1+(f-5)/20
        local coreAlpha = f<5 and 1 or f<15 and 1-(f-5)*.0294 or .706*(25-f)/10
        layer("hitCore",72*s*coreScale,math.max(0,coreAlpha))
    end
end

function A.completedMic(p,x,y,scale,alpha)
    local texture = p.karaokeAssets and p.karaokeAssets.mic_complete
    if not texture or (texture.isReady and not texture:isReady()) then return false end
    -- The original success marker is a microphone rotated 35 degrees.
    local w,h = 57*.552*scale,125*.552*scale
    local angle = -35*math.pi/180
    local cs,sn = math.cos(angle),math.sin(angle)
    local function point(dx,dy) return x+dx*cs-dy*sn,y+dx*sn+dy*cs end
    local ax,ay = point(-w/2,-h*.35)
    local bx,by = point(w/2,-h*.35)
    local cx,cy = point(w/2,h*.65)
    local dx,dy = point(-w/2,h*.65)
    p:drawTextureAllPoint(texture,ax,ay,bx,by,cx,cy,dx,dy,1,1,1,alpha or 1)
    return true
end

local titles = {PYK_01="bakamitai",PYK_02="judgement",PYK_03="cinderella",
    PYK_04="mermaid",PYK_05="3shine",PYK_06="rouge_of_love"}
function A.titleArtwork(p,song)
    local name = titles[song.sound]
    if not name then return false end
    p.karaokeTitles = p.karaokeTitles or {}
    local texture = p.karaokeTitles[name]
    if texture==nil then
        local ok, loaded = pcall(getTexture,root.."2d_k2_art_"..name..".png")
        texture = ok and loaded or false
        p.karaokeTitles[name] = texture
    end
    if not texture or (texture.isReady and not texture:isReady()) then return false end
    p:drawTextureScaled(texture,0,0,p.width,p.height,1,1,1,1)
    return true
end

function A.rank(p,points,x,y,w)
    local suffix = points>=100 and "Dragon" or points>=90 and "King" or
        points>=80 and "Pro" or points>=60 and "Bozo" or "ToneDeaf"
    local sprite = sprites["rankPlaque"..suffix]
    local texture = p.karaokeAssets and p.karaokeAssets[sprite[1]]
    local h = w*86/382
    if texture and (not texture.isReady or texture:isReady()) then
        local cs,sn = math.cos(-15.569*math.pi/180),math.sin(-15.569*math.pi/180)
        local function point(dx,dy) return x+dx*cs-dy*sn,y+h/2+dx*sn+dy*cs end
        local ax,ay = point(-w/2,-h/2)
        local bx,by = point(w/2,-h/2)
        local cx,cy = point(w/2,h/2)
        local dx,dy = point(-w/2,h/2)
        p:drawTextureAllPoint(texture,ax,ay,bx,by,cx,cy,dx,dy,1,1,1,1)
        return true
    end
    return A.draw(p,"rank"..suffix,x-w/2,y,w,h)
end
