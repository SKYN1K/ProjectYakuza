require "ProjectYakuza/Registry"
require "ProjectYakuza/KaraokeSongs"
require "ProjectYakuza/KaraokeAssets"

local PY = ProjectYakuza
local M = {}
PY.KaraokeMenu = M
local base = "media/textures/PYKaraoke/"
local black, white = {0,0,0}, {1,1,1}
local dark, pink = {.157,.157,.157}, {1,.859,.902}
local red, cream = {.776,.071,.114}, {1,.914,.745}
local modes = {"Casual", "Showtime"}
-- Stable poses in pjcm_mg_karaoke_menu.sbb / result.sbb, reference 1280x720.
local regions = {
    sleeve={"2d_k2_karaoke_disc01",12,20,920,834},
    disc={"2d_k2_karaoke_disc02",8,1,400,794},
    PYK_01={"2d_k2_karaoke_label",261,143,251,134},
    PYK_02={"2d_k2_karaoke_label",261,0,251,134},
    PYK_03={"2d_k2_karaoke_label",2,0,252,133},
    PYK_04={"2d_k2_karaoke_label",261,286,251,134},
    PYK_05={"2d_k2_karaoke_label",3,287,252,134},
    PYK_06={"2d_k2_karaoke_label",2,142,252,134},
}
M.regions = regions

local function canvas(p)
    local f = math.min(p.width/1280,p.height/720)
    return {f=f,x=(p.width-1280*f)/2,y=(p.height-720*f)/2}
end
local function box(p,c,x,y,w,h,col,a)
    if w>0 and h>0 then p:drawRect(c.x+x*c.f,c.y+y*c.f,w*c.f,h*c.f,a or 1,col[1],col[2],col[3]) end
end
local function border(p,c,x,y,w,h,col,t)
    t=t or 1
    box(p,c,x,y,w,t,col); box(p,c,x,y+h-t,w,t,col)
    box(p,c,x,y,t,h,col); box(p,c,x+w-t,y,t,h,col)
end
local function text(p,c,str,x,y,height,col,width,align)
    local tm,font = getTextManager(),UIFont.Medium
    local z = height*c.f/tm:getFontHeight(font)
    local tw = tm:MeasureStringX(font,str)*z
    if width and tw>width*c.f then z=z*width*c.f/tw; tw=width*c.f end
    local px=c.x+x*c.f
    if align=="center" then px=px-tw/2 elseif align=="right" then px=px-tw end
    p:drawTextZoomed(str,px,c.y+y*c.f,z,col[1],col[2],col[3],1,font)
end
local function sprite(p,c,name,x,y,w,h,a)
    local r=regions[name]
    if not r then return false end
    p.menuTextures=p.menuTextures or {}
    local tx=p.menuTextures[r[1]]
    if tx==nil then
        local ok,value=pcall(getTexture,base..r[1]..".png")
        tx=ok and value or false
        p.menuTextures[r[1]]=tx or false
    end
    if not tx or (tx.isReady and not tx:isReady()) then return false end
    p:drawSubTexture(tx,r[2],r[3],r[4],r[5],c.x+x*c.f,c.y+y*c.f,w*c.f,h*c.f,a or 1,1,1,1)
    return true
end
local function hit(p,c,x,y,w,h,action,index)
    p.menuHits[#p.menuHits+1]={x=c.x+x*c.f,y=c.y+y*c.f,w=w*c.f,h=h*c.f,action=action,index=index}
end
local function prompt(p,c,x,y,w,key,title,action,index,padSprite)
    box(p,c,x,y,w,32,black,.66)
    if padSprite and PY.KaraokeAssets.center(p,padSprite,c.x+(x+18)*c.f,c.y+(y+3)*c.f,26*c.f) then
        text(p,c,title,x+38,y+7,17,white,w-46)
    else
        text(p,c,"["..key.."]  "..title,x+8,y+7,17,white,w-16)
    end
    hit(p,c,x,y,w,32,action,index)
end
local function scrollArrow(p,c,x,y,up,index)
    local direction=up and -1 or 1
    local px,py=c.x+x*c.f,c.y+y*c.f
    p:drawPolygon(nil,px,py+direction*7*c.f,px-8*c.f,py-direction*5*c.f,
        px+8*c.f,py-direction*5*c.f,px,py+direction*7*c.f,dark[1],dark[2],dark[3],1)
    hit(p,c,x-16,y-16,32,32,"select",index)
end
local function sleeve(p,c,result)
    if not sprite(p,c,"sleeve",318,result and 56.1 or 54.3,644,583.8) then
        box(p,c,318,54.3,644,583.8,{.87,.87,.85})
        border(p,c,318,54.3,644,583.8,{.55,.55,.55},3)
        box(p,c,367,110,171,48,{.84,.27,.29})
        box(p,c,538,110,195,48,{.17,.65,.86})
        text(p,c,"Karaoke",378,118,32,black,150)
        text(p,c,"Best Music",548,118,32,black,175)
    end
    text(p,c,"01",779,139,28,red,48)
end

function M.choose(p,s)
    local c,pref=canvas(p),s.prefs
    local pad=PY.KaraokeInput and PY.KaraokeInput.gamepad(s)~=nil
    local ps=pad and PY.KaraokeInput.family(s)=="ps"
    local songs=PY.KaraokeSongs
    local selected=songs[pref.selection]
    p.menuHits={}
    p:drawRect(0,0,p.width,p.height,.2,0,0,0)
    -- The CD slides out to the right of the original sleeve.
    sprite(p,c,"disc",920,79.5,265,525)
    sleeve(p,c,false)
    if not sprite(p,c,selected.sound,976,293.6,191.2,100.8) then
        box(p,c,976,293.6,191.2,100.8,pink)
        text(p,c,selected.title,1071.6,334,22,black,175,"center")
    end

    box(p,c,367,195,546,229.6,pink)
    box(p,c,365.6,193.2,548.8,22.4,dark)
    text(p,c,"Song Selection",640,196,18,white,300,"center")
    local first=math.max(1,math.min(#songs-4,pref.selection-2))
    for row=1,5 do
        local index=first+row-1
        local song=songs[index]
        if song then
            local y=215.6+(row-1)*42
            if index==pref.selection then
                box(p,c,367,y,545,40,{1,.95,.98})
                border(p,c,367,y,545,40,{1,.42,.90},2.4)
            end
            text(p,c,string.format("%02d",index),398,y+11,19,black,30,"center")
            text(p,c,song.title,422,y+11,19,black,261)
            local best=pref.best[song.sound.."_"..pref.difficulty]
            text(p,c,best and string.format("%.1f pts",best) or "--",803,y+11,19,black,197,"center")
            hit(p,c,367,y,545,40,"select",index)
            if row<5 then box(p,c,365.6,y+40.25,548.8,2.1,dark) end
        end
    end
    box(p,c,365.6,215.6,2.1,210,dark)
    box(p,c,695.65,215.6,2.1,210,dark)
    box(p,c,912.3,215.6,2.1,210,dark)
    box(p,c,365.6,423.85,548.8,2.1,dark)
    -- The original table has five slots. Six-song libraries use a scrolling window.
    scrollArrow(p,c,943,234,true,(pref.selection-2+#songs)%#songs+1)
    scrollArrow(p,c,943,406,false,pref.selection%#songs+1)
    text(p,c,first.."-"..math.min(first+4,#songs).." / "..#songs,926,365,13,dark,42)

    box(p,c,367,452,273,62.3,{.635,.902,1})
    box(p,c,640,452,273,62.3,cream)
    box(p,c,365.95,452.1,548.1,22.4,dark)
    text(p,c,"Difficulty",640,454.5,18,white,190,"center")
    for i=1,2 do
        local x=367+(i-1)*273
        if i==pref.difficulty then
            box(p,c,x+2,476,269,36,white,.7)
            border(p,c,x+2,476,269,36,red,2)
        end
        text(p,c,modes[i],x+136.5,485,22,black,242,"center")
        hit(p,c,x,474.5,273,40,"difficulty",i)
    end
    border(p,c,365.95,474.5,548.1,41.3,dark,2.1)
    box(p,c,638.95,474.5,2.1,41.3,dark)
    text(p,c,pad and "D-PAD UP / DOWN  Song     LEFT / RIGHT  Difficulty" or
        "UP / DOWN  Select song     LEFT / RIGHT  Difficulty",367,523,14,dark,545)

    local camera,ready=PY.KaraokeScenes.status()
    text(p,c,camera,318,641,13,ready and {.5,1,.75} or {1,.83,.4},860)
    prompt(p,c,318,660,177,pad and (ps and "Square" or "X") or "V","Preview scene","preview",nil,
        pad and (ps and "psSquare" or "padX"))
    prompt(p,c,510,660,40,pad and (ps and "L1" or "LB") or "[","","timingDown")
    box(p,c,550,660,132,32,black,.66)
    text(p,c,"Timing "..pref.delay.." ms",616,669,15,white,124,"center")
    prompt(p,c,682,660,40,pad and (ps and "R1" or "RB") or "]","","timingUp")
    prompt(p,c,894,660,148,pad and (ps and "Cross" or "A") or "ENTER","Sing","sing",nil,
        pad and (ps and "psCross" or "padA"))
    prompt(p,c,1052,660,133,pad and (ps and "Circle" or "B") or "ESC","Leave","back",nil,
        pad and (ps and "psCircle" or "padB"))
    -- Kept for older diagnostic tools; all input uses the exact menuHits above.
    p.list={x=c.x+367*c.f,y=c.y+215.6*c.f,w=545*c.f,row=42*c.f,first=first}
end

function M.results(p,s)
    local c,chart=canvas(p),s.chart
    p:drawRect(0,0,p.width,p.height,.2,0,0,0)
    sleeve(p,c,true)
    box(p,c,367,206,546,191.8,pink)
    box(p,c,365.6,204.2,548.8,22.4,dark)
    text(p,c,"Results",640,207,18,white,260,"center")
    border(p,c,365.6,226.6,548.8,172.5,dark,2.1)
    for _,y in ipairs({266.85,308.85}) do box(p,c,365.6,y,548.8,2.1,dark) end
    for i,name in ipairs({"Song","Difficulty","Details"}) do
        local y=236.5+(i-1)*42
        box(p,c,370,y,82.8,21,red)
        text(p,c,name,411.4,y+3,15,white,76,"center")
    end
    text(p,c,s.song.title,460,237,22,black,438)
    text(p,c,modes[s.prefs.difficulty],460,279,22,black,438)
    local names={"resultPerfect","resultGood","resultOk","resultMiss"}
    local fallback={"GREAT!","GOOD","BAD","MISTAKE"}
    local counts={chart.perfect,chart.good,chart.ok,chart.miss}
    local centers={507.7,624.6,737.3,849.3}
    for i,name in ipairs(names) do
        local x=centers[i]
        box(p,c,x-49,348,98,43,white,.84)
        if not PY.KaraokeAssets.center(p,name,c.x+x*c.f,c.y+322*c.f,23.1*c.f) then
            text(p,c,fallback[i],x,324,18,black,103,"center")
        end
        text(p,c,tostring(counts[i]),x,365,22,black,92,"center")
    end
    box(p,c,366,464,273,53.2,cream)
    border(p,c,366,464,273,53.2,dark,1.4)
    box(p,c,370,475,99,21,red)
    text(p,c,"Total score",419.5,479,14,white,91,"center")
    text(p,c,string.format("%.1f",chart.score),618,474,33,black,139,"right")
    -- The original stamp sits over the lower-right CD image.
    if not PY.KaraokeAssets.rank(p,chart.score,c.x+794*c.f,c.y+461*c.f,267.4*c.f) then
        text(p,c,"KARAOKE",794,480,28,red,250,"center")
    end
    if s.newBest then text(p,c,"PERSONAL BEST",502,527,15,red,273,"center") end
    text(p,c,"Longest combo  "..chart.best,367,421,16,dark,530)
    box(p,c,953,660,232,32,black,.66)
    local pad=PY.KaraokeInput and PY.KaraokeInput.gamepad(s)~=nil
    local key=pad and (PY.KaraokeInput.family(s)=="ps" and "Cross" or "A") or "ENTER"
    text(p,c,"["..key.."]  Song selection",1069,668,17,white,216,"center")
end

return M
