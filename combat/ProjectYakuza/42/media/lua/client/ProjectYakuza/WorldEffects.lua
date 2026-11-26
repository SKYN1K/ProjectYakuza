require "ProjectYakuza/Registry"
require "ProjectYakuza/TextureWarmup"
require "ProjectYakuza/VisualStability"
local W={sprites=setmetatable({}, {__mode="k"})}
ProjectYakuza.WorldEffects=W

function W.detached(sprite,scale,speed)
    local instance=IsoSpriteInstance.get(sprite)
    W.sprites[instance]=sprite
    instance:setScale(scale,scale);instance:setFrameSpeedPerFrame(speed or 0)
    return instance
end
function W.ready(instance)
    local sprite=W.sprites[instance]
    if not sprite or not sprite.getTextureForFrame then return true end
    local texture=sprite:getTextureForFrame(0,IsoDirections.N)
    if ProjectYakuza.VisualStability then return ProjectYakuza.VisualStability.texture(texture)end
    return texture and(not texture.isReady or texture:isReady())or false
end
function W.phase(instance,phase,speed)
    local sprite=W.sprites[instance]
    if sprite and not isGamePaused()then
        instance:setFrameSpeedPerFrame(phase)
        sprite:update(instance)
    end
    instance:setFrameSpeedPerFrame(speed)
end
function W.renderCentered(character,instance,frameHeight,scale,x,y,color,anchorX,anchorY,anchorZ)
    if not W.ready(instance)then return end

    anchorX,anchorY,anchorZ=anchorX or 0,anchorY or 0,anchorZ or 0
    local tile=Core.getTileScale()
    local sx=(anchorX-anchorY)*32*tile
    local sy=(anchorX+anchorY)*16*tile-anchorZ*96*tile

    instance:render(character,character:getX()+anchorX,character:getY()+anchorY,character:getZ()+anchorZ,IsoDirections.N,
        sx-x,sy-y-frameHeight*scale/2,color)
end

function W.attach(character,sprite,frameHeight,scale,height,loop,speed,horizontal)
    local tile=Core.getTileScale()
    local x=-character:getOffsetX()-tile-(horizontal or 0)
    local y=89*tile+height-character:getOffsetY()-frameHeight*scale/2
    character:AttachExistingAnim(sprite,math.floor(x+0.5),math.floor(y+0.5),loop,0,false,0)
    local list=character:getAttachedAnimSprite()
    local instance=list:get(list:size()-1)
    W.sprites[instance]=sprite
    instance:setScale(scale,scale)
    instance:setFrameSpeedPerFrame(speed)
    return instance
end
