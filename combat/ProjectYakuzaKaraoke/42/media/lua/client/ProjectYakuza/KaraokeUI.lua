require "ISUI/ISPanel"
require "ProjectYakuza/Registry"
require "ProjectYakuza/EncounterIntro"
require "ProjectYakuza/EncounterFont"
require "ProjectYakuza/KaraokeSongs"
require "ProjectYakuza/KaraokeRhythm"
require "ProjectYakuza/KaraokeCutaway"
require "ProjectYakuza/KaraokeAssets"
require "ProjectYakuza/KaraokeMenu"

local PY = ProjectYakuza
local songs, rhythm = PY.KaraokeSongs, PY.KaraokeRhythm
local art = PY.KaraokeAssets
local UI = ISPanel:derive("PYKaraokePanel")
PY.KaraokeUI = UI

local gold, white, dim = {1,.79,.31}, {1,.98,.94}, {.8,.79,.85}
local coral, ink, plum = {1,.29,.35}, {.045,.029,.047}, {.18,.07,.12}
local wine, amber = {.53,.056,.16}, {.92,.42,.055}
local black = {0,0,0}
local lanes = {{1,.26,.56}, {.18,.71,1}, {.18,.91,.62}, {1,.46,.17}}
local modes = {"Casual", "Showtime"}
local small, medium, large = UIFont.Small, UIFont.Medium, UIFont.Large
local function box(p, x,y,w,h, col, alpha)
    if w > 0 and h > 0 then p:drawRect(x,y,w,h,alpha or 1,col[1],col[2],col[3]) end
end
local function label(p, text, x, y, col, font, align)
    local draw = align == "right" and p.drawTextRight or align == "center" and p.drawTextCentre or p.drawText
    draw(p, text, x,y,col[1],col[2],col[3],1,font or small)
end
local function brush(p, text, x,y, height, col, center)
    local font, intro = PY.EncounterFont, PY.EncounterIntro
    if not p.atlas then label(p,text,x,y,col,large,center and "center"); return end
    local layout = p.layouts[text] or intro.layoutText(font,text)
    p.layouts[text] = layout
    local scale = height / font.lineHeight
    if center then x = x - layout.width * scale / 2 end
    intro.drawText(p,font,layout,p.atlas,x+2,y+2,scale,.65,0,0,0)
    intro.drawText(p,font,layout,p.atlas,x,y,scale,1,col[1],col[2],col[3])
end
local function clock(ms)
    local sec = math.max(0, math.floor(ms/1000))
    return string.format("%d:%02d", math.floor(sec/60), sec%60)
end
local function score(v) return string.format("%.1f", v) end
local function laneFor(key)
    for i, name in ipairs(rhythm.keys) do
        if key == Keyboard["KEY_" .. name] or key == Keyboard["KEY_" .. rhythm.alternate[i]] then return i end
    end
end

-- Only toggle the particular game widgets that were visible on entry.
-- Leave mod panels, menus and the debug console under the player's control.
local function hide(s, item)
    if item and item.isVisible and item.setVisible and item:isVisible() then
        item:setVisible(false)
        s.hiddenHud[item] = true
    end
end
local function gameWidgets(s)
    if UIManager then
        if UIManager.getSpeedControls then hide(s,UIManager.getSpeedControls()) end
        if UIManager.getClock then hide(s,UIManager.getClock()) end
        if UIManager.getMoodleUI then hide(s,UIManager.getMoodleUI(0)) end
    end
    local data = getPlayerData and getPlayerData(0)
    if data then hide(s,data.equipped) end
    if getPlayerHotbar then hide(s,getPlayerHotbar(0)) end
end
function UI.hideHud(s)
    s.hiddenHud = {}
    pcall(gameWidgets,s)
end
function UI.restoreHud(s)
    if not s.hiddenHud then return end
    for item in pairs(s.hiddenHud) do pcall(item.setVisible,item,true) end
    s.hiddenHud = nil
end

function UI:isKeyConsumed(key)
    if key == Keyboard.KEY_ESCAPE or key == Keyboard.KEY_RETURN then return true end
    if isGamePaused() then return false end
    if key == Keyboard.KEY_V then return self.session.phase == "choose" end
    if self.session.phase == "perform" then return laneFor(key) ~= nil end
    return key == Keyboard.KEY_UP or key == Keyboard.KEY_DOWN or key == Keyboard.KEY_LEFT or
        key == Keyboard.KEY_RIGHT or key == Keyboard.KEY_LBRACKET or key == Keyboard.KEY_RBRACKET
end
function UI:onKeyPress(key)
    local s, k = self.session, self.controller
    if s ~= k.session then return end
    if isGamePaused() then
        if key == Keyboard.KEY_ESCAPE then
            GameKeyboard.eatKeyPress(key)
            k.close()
        elseif key == Keyboard.KEY_RETURN then
            GameKeyboard.eatKeyPress(key)
            k.resume()
        end
        return
    end
    if key == Keyboard.KEY_ESCAPE then
        GameKeyboard.eatKeyPress(key)
        k.back()
    elseif s.phase == "perform" then
        local lane = laneFor(key)
        if lane and not self.pressed[lane] then
            self.pressed[lane] = true
            k.input(lane, true)
        end
    elseif s.phase == "result" then
        if key == Keyboard.KEY_RETURN then k.back() end
    elseif key == Keyboard.KEY_V then
        GameKeyboard.eatKeyPress(key)
        k.play(true)
    elseif key == Keyboard.KEY_RETURN then k.play()
    elseif key == Keyboard.KEY_UP then k.select(s.prefs.selection-1)
    elseif key == Keyboard.KEY_DOWN then k.select(s.prefs.selection+1)
    elseif key == Keyboard.KEY_LEFT or key == Keyboard.KEY_RIGHT then k.select(nil,3-s.prefs.difficulty)
    elseif key == Keyboard.KEY_LBRACKET then k.select(nil,nil,s.prefs.delay-10)
    elseif key == Keyboard.KEY_RBRACKET then k.select(nil,nil,s.prefs.delay+10) end
end
function UI:onKeyRelease(key)
    local lane = laneFor(key)
    if lane and self.pressed[lane] then
        self.pressed[lane] = nil
        self.controller.input(lane, false)
    end
end
function UI:onMouseDown(x,y)
    if not isGamePaused() then return true end
    local a = self.pauseArea
    return a and x>=a.x and x<a.x+a.w and y>=a.y and y<a.y+a.h or false
end
function UI:onRightMouseDown() return true end
function UI:onRightMouseUp() return true end
function UI:onMouseUp(x,y)
    if self.controller.session ~= self.session then return false end
    if isGamePaused() then
        if not self:onMouseDown(x,y) then return false end
        if x < self.width/2 then self.controller.resume() else self.controller.close() end
        return true
    end
    if self.session.phase == "result" then self.controller.back(); return true end
    if self.session.phase == "choose" then
        for _,area in ipairs(self.menuHits or {}) do
            if x>=area.x and x<area.x+area.w and y>=area.y and y<area.y+area.h then
                local action,k=area.action,self.controller
                if action=="select" then k.select(area.index)
                elseif action=="difficulty" then k.select(nil,area.index)
                elseif action=="timingDown" then k.select(nil,nil,self.session.prefs.delay-10)
                elseif action=="timingUp" then k.select(nil,nil,self.session.prefs.delay+10)
                elseif action=="preview" then k.play(true)
                elseif action=="sing" then k.play()
                elseif action=="back" then k.back() end
                return true
            end
        end
    end
    return true
end
function UI:onMouseWheel(delta)
    if self.controller.session~=self.session or isGamePaused() or self.session.phase~="choose" or delta==0 then return false end
    self.controller.select(self.session.prefs.selection+(delta>0 and -1 or 1))
    return true
end

-- Viewpoint and the standard renderer share the same native UI draw calls.
local function disk(p,x,y,r,color,a)
    if p.circle and (not p.circle.isReady or p.circle:isReady()) then
        p:drawTextureScaled(p.circle,x-r,y-r,2*r,2*r,a or 1,color[1],color[2],color[3])
    else
        for i=0,23 do
            local first,second = i*math.pi/12,(i+1)*math.pi/12
            p:drawPolygon(nil,x,y,x+math.cos(first)*r,y+math.sin(first)*r,
                x+math.cos(second)*r,y+math.sin(second)*r,x,y,color[1],color[2],color[3],a or 1)
        end
    end
end
local function band(p,x,y,w,h,skew,col,a)
    p:drawPolygon(nil,x+skew,y,x+w+skew,y,x+w,y+h,x,y+h,col[1],col[2],col[3],a or 1)
end
function UI:choose(s)
    PY.KaraokeMenu.choose(self,s)
end

-- Phrase rails recycle in place. Lead vocals use two rows; interjections use
-- three. Existing chart timing drives the original game's visual vocabulary.
local cyan = {.13,.84,1}
local react = {perfect="GREAT!",good="GOOD",ok="BAD",miss="MISTAKE"}
local function outlined(p,str,x,y,col,font)
    label(p,str,x-1,y-1,black,font,"center")
    label(p,str,x+1,y+1,black,font,"center")
    label(p,str,x,y,col,font,"center")
end

local function keycap(p,n,x,y,r,uiScale,interject,rowAlpha)
    local alpha = (n.result=="miss" and .42 or 1)*(rowAlpha or 1)
    if n.result and n.result~="miss" and art.completedNote(p,n.lane,x,y,uiScale,interject,alpha) then return end
    if p.karaokeGamepad then
        local names = p.karaokePadFamily=="ps" and {"psSquare","psCross","psTriangle","psCircle"} or
            {"padX","padA","padY","padB"}
        if art.draw(p,names[n.lane],x-r,y-r,r*2,r*2,alpha) then return end
        disk(p,x,y,r,{.5,.5,.5},alpha)
        disk(p,x,y,r*.9,black,alpha)
        local names = p.karaokePadFamily=="ps" and {"[]","X","^","O"} or {"X","A","Y","B"}
        label(p,names[n.lane],x,y-p.medium*.5,white,medium,"center")
        return
    end
    -- PC keyboard prompts use a square key shell and a separate glyph atlas.
    if not art.draw(p,"keyboardKey",x-r,y-r,r*2,r*2,alpha) then
        box(p,x-r,y-r,r*2,r*2,{.66,.61,.39},alpha)
        box(p,x-r+1,y-r+1,r*2-2,r*2-2,black,alpha)
        box(p,x-r+2,y-r+2,r*2-4,r*.65,{.30,.30,.30},alpha)
    end
    if art.draw(p,"key"..rhythm.keys[n.lane],x-r*.5,y-r,r,r*2,alpha) then return end
    local zoom = math.min(1.8,r*1.30/p.keyHeight)
    local left = x-p.keyWidths[n.lane]*zoom/2
    local top = y-p.keyHeight*zoom/2
    p:drawTextZoomed(rhythm.keys[n.lane],left+1,top+1,zoom,0,0,0,alpha,large)
    p:drawTextZoomed(rhythm.keys[n.lane],left,top,zoom,1,1,1,alpha,large)
end

local function staff(p,c,page,t,x,y,w,r,inactive,uiScale,interject,rowAlpha)
    local group = c.pages[page]
    if not group then return end
    rowAlpha = rowAlpha or 1
    local start = c.start+(page-1)*c.span
    local timeScale = w/c.span
    local last = group[#group]
    local finish = math.min(start+c.span,last.at+last.hold+c.beat*.5)
    local railWidth = math.max(0,(finish-start)*timeScale)
    local cursor = math.max(0,math.min(railWidth,(t-start)*timeScale))
    local lineHeight = 7.5*uiScale
    local color = interject and {1,.30,.75} or cyan
    box(p,x,y-lineHeight*.3,railWidth,lineHeight*.6,white,.24*rowAlpha)
    art.draw(p,"laneEmpty",x,y-lineHeight/2,railWidth,lineHeight,.40*rowAlpha)
    if cursor>0 then
        box(p,x,y-lineHeight*.33,cursor,lineHeight*.66,color,.9*rowAlpha)
        art.draw(p,interject and "lanePink" or "laneCyan",x,y-lineHeight/2,cursor,lineHeight,rowAlpha)
        art.draw(p,interject and "lanePinkCap" or "laneCyanCap",x-4.5*uiScale,y-lineHeight/2,4.5*uiScale,lineHeight,rowAlpha)
    end
    for _,n in ipairs(group) do
        local pos = x+(n.at-start)*timeScale
        if n.hold>0 then
            local tail = math.min(x+w,pos+n.hold*timeScale)
            local alpha = (n.result and .55 or 1)*rowAlpha
            local h = 20.5*uiScale
            if not art.draw(p,"holdFill",pos,y-h/2,tail-pos,h,alpha) then
                box(p,pos,y-h/2,tail-pos,h,cyan,alpha*.8)
            end
            art.draw(p,"holdCap",tail,y-h/2,10.5*uiScale,h,alpha)
            local labelHeight = math.min(24*uiScale,math.max(0,tail-pos-2*r)*40/123)
            if labelHeight>=12*uiScale then
                if not art.center(p,"hold",pos+(tail-pos)/2,y-labelHeight/2,labelHeight,alpha) then
                    outlined(p,"HOLD",pos+(tail-pos)/2,y-p.small*.5,white,small)
                end
            end
            keycap(p,n,tail,y,r,uiScale,interject,rowAlpha)
        end
        local face = n
        if c.holding and c.notes[c.cursor]==n then face={lane=n.lane,result=c.holding} end
        keycap(p,face,pos,y,r,uiScale,interject,rowAlpha)
    end
    if not inactive and t>=start and t<finish then
        local px = x+(t-start)*timeScale
        local previous,following = start,finish
        for _,n in ipairs(group) do
            if n.at>t then following=n.at; break end
            previous=n.at+n.hold
        end
        local phase = math.max(0,math.min(1,(t-previous)/math.max(1,following-previous)))
        local bounce = 16*uiScale*4*phase*(1-phase)
        local py = y-bounce
        if not art.pointer(p,px,py,uiScale,interject) then
            box(p,px-3*uiScale,py-134*uiScale,6*uiScale,134*uiScale,color,.9)
            box(p,px-uiScale,py-134*uiScale,2*uiScale,134*uiScale,white,.9)
            disk(p,px,py,19*uiScale,color)
            disk(p,px,py,12*uiScale,white,.8)
        end
    end
    -- Each hit keeps its own fade, so fast sequences can overlap naturally.
    for _,n in ipairs(group) do
        local holding = c.holding and c.notes[c.cursor]==n
        local result = holding and c.holding or n.result
        local hitAt = holding and p.karaokeHoldHitAt or p.karaokeHitTimes[n]
        local dt = hitAt and t-hitAt or 1000
        if result and dt>=0 and dt<667 then
            local origin = x+(n.at+(holding and 0 or n.hold)-start)*timeScale
            art.hitGlow(p,origin,y,uiScale,result,dt)
            local size = (21+3*math.max(0,1-dt/100))*uiScale
            local alpha = math.min(1,(667-dt)/220)*rowAlpha
            if not art.center(p,result,origin,y-37*uiScale,size,alpha) then
                outlined(p,react[result],origin,y-35*uiScale,white,medium)
            end
        end
    end
end

local function reaction(p,s,t,uiScale)
    local c = s.chart
    local dt = c.lastAt and math.max(0,t-c.lastAt) or 1000
    local mood = c.last=="miss" and dt<1100 and "Sad" or
        c.combo>=12 and "Happy" or "Concentrating"
    local beat = (t-s.song.offsetMs)/c.beat
    local x,y = p.width-166*uiScale,156*uiScale
    if not art.kappa(p,x,y,uiScale,mood,beat) then
        local face = p.moods[mood]
        if face then
            p:drawTextureScaled(face,x-65*uiScale,y-45*uiScale,130*uiScale,130*uiScale,1,1,1,1)
        end
    end
end

local function songHeader(p,s,uiScale)
    if s.elapsed>=0 then return false end
    if not art.titleArtwork(p,s.song) then
        box(p,0,0,p.width,p.height,black,.7)
        brush(p,s.song.title,p.width*.5,p.height*.30,64*uiScale,white,true)
    end
    local n = math.ceil(-s.elapsed/s.chart.beat)
    outlined(p,"GET READY   "..n,p.width*.5,p.height-54*uiScale,white,large)
    return true
end

-- Display only locally supplied LRC text. Current and next lines sit over
-- their rails; timestamps approximate the color sweep without adding lyrics.
local function lyricLine(p,line,nextLine,t,x,y,w,uiScale,upcoming,interject,alpha)
    if not line or line.text=="" then return end
    if not upcoming and (t<line.ms or t-line.ms>=12000) then return end
    local manager = getTextManager()
    local width = manager:MeasureStringX(large,line.text)
    local fontHeight = manager:getFontHeight(large)
    local zoom = math.min(3.0*uiScale,90*uiScale/math.max(1,fontHeight),w/math.max(1,width))
    local ty = y-38*uiScale-fontHeight*zoom
    local edge = math.max(1,2*uiScale)
    alpha = alpha or 1
    for _,offset in ipairs({{-edge,0},{edge,0},{0,-edge},{0,edge}}) do
        p:drawTextZoomed(line.text,x+offset[1],ty+offset[2],zoom,0,0,0,alpha,large)
    end
    p:drawTextZoomed(line.text,x,ty,zoom,1,1,1,alpha,large)
    if upcoming then return end
    local duration = math.max(1,math.min(12000,(nextLine and nextLine.ms or line.ms+4000)-line.ms))
    local stop = math.floor(#line.text*math.min(1,(t-line.ms)/duration))
    while stop>0 and stop<#line.text do
        local b = string.byte(line.text,stop+1)
        if b<128 or b>=192 then break end
        stop = stop-1
    end
    if stop>0 then
        local text = string.sub(line.text,1,stop)
        for _,offset in ipairs({{-edge,0},{edge,0},{0,-edge},{0,edge}}) do
            p:drawTextZoomed(text,x+offset[1],ty+offset[2],zoom,1,1,1,alpha,large)
        end
        local color = interject and {.96,.39,.34} or {.15,.19,.91}
        p:drawTextZoomed(text,x,ty,zoom,color[1],color[2],color[3],alpha,large)
    end
end

local interjectionSongs = {PYK_04=true,PYK_05=true,PYK_06=true}
local function playHud(p,s)
    local c = s.chart
    local t = s.elapsed-s.prefs.delay
    local uiScale = math.min(p.width/1280,p.height/720)
    if songHeader(p,s,uiScale) then return end
    local input = PY.KaraokeInput
    p.karaokeGamepad = input and input.gamepad(s)~=nil or false
    p.karaokePadFamily = input and input.family and input.family(s) or "xbox"
    if p.karaokeHitChart~=c then
        p.karaokeHitChart,p.karaokeHitTimes,p.karaokeSeenCursor = c,{},1
    end
    -- Keep effect timestamps on the view, without changing notes or scoring.
    for i=p.karaokeSeenCursor,c.cursor-1 do
        local note = c.notes[i]
        p.karaokeHitTimes[note] = i==c.cursor-1 and c.lastAt or note.at+note.hold
    end
    p.karaokeSeenCursor = c.cursor
    local heldNote = c.holding and c.notes[c.cursor] or nil
    if p.karaokeHeldNote~=heldNote then
        p.karaokeHeldNote,p.karaokeHoldHitAt = heldNote,t
    end
    local x = math.floor(p.width*.09)
    local w = math.floor(p.width*.73)
    local r = math.min(19*uiScale,w/(c.span/c.beat*4.7))
    local page = math.max(1,math.min(#c.pages,math.floor((t-c.start)/c.span)+1))
    local interject = interjectionSongs[s.song.sound] or false
    local slots = interject and 3 or 2
    local currentSlot = (page-1)%slots+1
    reaction(p,s,t,uiScale)
    for slot=1,slots do
        local visible,alpha = page,1
        if slot~=currentSlot then
            local nextPage = page+(slot-currentSlot+slots)%slots
            local previous = nextPage-slots
            local sinceEnd = t-(c.start+previous*c.span)
            if previous>=1 and sinceEnd>=0 and sinceEnd<650 then
                visible,alpha = previous,math.min(1,(650-sinceEnd)/200)
            else
                local untilStart = c.start+(nextPage-1)*c.span-t
                if previous<1 or untilStart<=math.max(2000,c.span*.9) then visible=nextPage
                else visible=nil end
            end
        end
        if visible and c.pages[visible] then
            local y = p.height*(630-150*(slots-slot))/720
            local lineIndex = (s.line or 0)+visible-page
            local line = s.lines and s.lines[lineIndex]
            local nextLine = s.lines and s.lines[lineIndex+1]
            lyricLine(p,line,nextLine,t,x,y,w,uiScale,visible>page,interject,alpha)
            staff(p,c,visible,t,x,y,w,r,visible~=page,uiScale,interject,alpha)
        end
    end
end

function UI:performance(s)
    local c, song = s.chart, s.song
    -- Fade only the world. Input, prompts and lyrics run through the edit.
    local cut = PY.KaraokeCutaway.current()
    local fade = PY.KaraokeCutaway.fade()
    if cut and not cut.video then
        local bar = math.floor(self.height * .061)
        box(self,0,0,self.width,bar,black)
        box(self,0,self.height-bar,self.width,bar,black)
    end
    if fade > 0 then box(self,0,0,self.width,self.height,black,fade) end
    if s.previewEnd then
        local bottom = self.height - self.small - 12
        box(self,0,bottom-6,self.width,self.small+18,black,.8)
        label(self,song.title.."    /    Scene preview",20,bottom,gold)
        local pad=PY.KaraokeInput and PY.KaraokeInput.gamepad(s)~=nil
        local key=pad and (PY.KaraokeInput.family(s)=="ps" and "Circle" or "B") or "ESC"
        label(self,key.."    Back",self.width-20,bottom,white,small,"right")
        return
    end
    playHud(self,s)
end

function UI:results(s)
    PY.KaraokeMenu.results(self,s)
end

function UI:paused()
    local w = math.min(self.width-32, math.max(430, self.medium*22))
    local h = self.medium+24
    local x,y = (self.width-w)/2, self.height/2+24
    self.pauseArea = {x=x, y=y, w=w, h=h}
    box(self,0,0,self.width,self.height,black,.66)
    box(self,x-8,y-62,w+16,h+70,ink,.98)
    brush(self,"PAUSED",self.width/2,y-54,40,gold,true)
    box(self,x,y,w/2-2,h,gold)
    box(self,x+w/2+2,y,w/2-2,h,plum)
    local pad=PY.KaraokeInput and PY.KaraokeInput.gamepad(self.session)~=nil
    local ps=pad and PY.KaraokeInput.family(self.session)=="ps"
    label(self,(pad and (ps and "Cross" or "A") or "ENTER").."   Resume",x+w*.25,y+12,ink,medium,"center")
    label(self,(pad and (ps and "Circle" or "B") or "ESC").."   Leave",x+w*.75,y+12,white,medium,"center")
end

function UI:prerender()
    local s = self.session
    if self.controller.session ~= s then return end
    local core = getCore()
    if s.hiddenHud and (self.width~=core:getScreenWidth() or self.height~=core:getScreenHeight()) then
        pcall(gameWidgets,s)
    end
    if self.width ~= core:getScreenWidth() then self:setWidth(core:getScreenWidth()) end
    if self.height ~= core:getScreenHeight() then self:setHeight(core:getScreenHeight()) end
    self.pauseArea = nil
    self.menuHits = {}
    if s.phase=="perform" then self:performance(s)
    elseif s.phase=="result" then self:results(s)
    else self:choose(s) end
    if isGamePaused() then self:paused() end
end

function UI.show(s, controller)
    local panel = UI:new(0,0,getCore():getScreenWidth(),getCore():getScreenHeight())
    panel:initialise()
    panel.session, panel.controller, panel.pressed = s, controller, {}
    panel.karaokeAssets = art.load()
    panel.circle = getTexture("media/ui/circle.png")
    panel.moods = {}
    for _,mood in ipairs({"Happy","Sad","Concentrating"}) do
        panel.moods[mood] = getTexture("media/ui/Moodles/128/Mood_"..mood..".png")
    end
    panel.atlas, panel.layouts = getTexture(PY.EncounterFont.path), {}
    panel.small = getTextManager():getFontHeight(small)
    panel.medium = getTextManager():getFontHeight(medium)
    panel.keyHeight = getTextManager():getFontHeight(large)
    panel.keyWidths = {}
    for i,name in ipairs(rhythm.keys) do
        panel.keyWidths[i] = getTextManager():MeasureStringX(large,name)
    end
    panel:setWantKeyEvents(true)
    panel:setWantMouseEvents(true)
    if panel.setForceCursorVisible then panel:setForceCursorVisible(true) end
    panel:addToUIManager()
    panel:setAlwaysOnTop(true)
    return panel
end
