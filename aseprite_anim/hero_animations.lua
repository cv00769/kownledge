-- hero_animations.lua
-- Generates a 32x32 pixel hero sprite with multiple animation tags.
-- Run in Aseprite: File > Scripts > Run Script... or use CLI:
--   Aseprite -b --script hero_animations.lua

local W = 32
local H = 32

local sprite = Sprite(W, H, ColorMode.INDEXED)
sprite.filename = "hero_animations.aseprite"

-- Color palette (16 slots, 0 = transparent)
local C = {
  skin    = Color(255, 210, 170),
  skin_dk = Color(200, 150, 120),
  hair    = Color(60, 30, 20),
  eye     = Color(20, 10, 10),
  body    = Color(50, 90, 200),
  body_dk = Color(30, 60, 140),
  cape    = Color(200, 40, 40),
  cape_dk = Color(130, 20, 20),
  boot    = Color(50, 30, 20),
  glove   = Color(220, 200, 80),
  outline = Color(20, 10, 10),
  sword   = Color(220, 230, 240),
  sword_dk = Color(130, 140, 160),
  effect  = Color(255, 255, 180),
  ghost   = Color(180, 200, 255),
}

local pal = sprite.palettes[1]
pal:resize(16)
pal:setColor(0, Color(0, 0, 0, 0))
pal:setColor(1, C.skin)
pal:setColor(2, C.skin_dk)
pal:setColor(3, C.hair)
pal:setColor(4, C.eye)
pal:setColor(5, C.body)
pal:setColor(6, C.body_dk)
pal:setColor(7, C.cape)
pal:setColor(8, C.cape_dk)
pal:setColor(9, C.boot)
pal:setColor(10, C.glove)
pal:setColor(11, C.outline)
pal:setColor(12, C.sword)
pal:setColor(13, C.sword_dk)
pal:setColor(14, C.effect)
pal:setColor(15, C.ghost)

sprite:setPalette(pal)

-- Utility: draw a pixel on the current cel's image
local function p(img, x, y, ci)
  if x < 0 or x >= W or y < 0 or y >= H then return end
  img:drawPixel(x, y, ci)
end

-- Draw an outline rectangle
local function rect(img, x, y, w, h, ci)
  for i = 0, w-1 do
    p(img, x + i, y, ci)
    p(img, x + i, y + h - 1, ci)
  end
  for i = 0, h-1 do
    p(img, x, y + i, ci)
    p(img, x + w - 1, y + i, ci)
  end
end

-- Fill a solid rectangle
local function fill(img, x, y, w, h, ci)
  for j = 0, h-1 do
    for i = 0, w-1 do
      p(img, x + i, y + j, ci)
    end
  end
end

-- Filled rect with outline color ol and fill color fi
local function filledRect(img, x, y, w, h, fi, ol)
  fill(img, x, y, w, h, fi)
  rect(img, x, y, w, h, ol)
end

-- ==============================
-- Hero body part drawers
-- 32x32 canvas, centered around (16, 16)
-- Default pose: standing, facing right
-- ==============================

-- Head: 10x10, with face
local function drawHead(img, hx, hy, faceDir)
  -- faceDir = 1 (right) or -1 (left)
  -- hair / top of head
  fill(img, hx+1, hy, 8, 2, 3)      -- hair top
  fill(img, hx, hy+1, 2, 3, 3)      -- hair left side
  fill(img, hx+8, hy+1, 2, 3, 3)    -- hair right side
  -- face skin
  fill(img, hx+2, hy+2, 6, 5, 1)    -- face
  fill(img, hx+2, hy+6, 6, 1, 2)    -- chin shadow
  -- eyes
  if faceDir >= 0 then
    p(img, hx+5, hy+4, 4)
    p(img, hx+7, hy+4, 4)
  else
    p(img, hx+3, hy+4, 4)
    p(img, hx+5, hy+4, 4)
  end
  -- outline of head
  rect(img, hx+1, hy, 8, 1, 11)
  rect(img, hx, hy+1, 1, 7, 11)
  rect(img, hx+9, hy+1, 1, 7, 11)
  rect(img, hx+1, hy+8, 8, 1, 11)
end

-- Body/torso: 8x10
local function drawBody(img, bx, by)
  -- torso
  fill(img, bx, by, 8, 8, 5)
  fill(img, bx, by+6, 8, 2, 6)     -- lower body shadow
  fill(img, bx+2, by+1, 4, 1, 6)   -- chest shadow line
  -- belt
  fill(img, bx, by+8, 8, 2, 9)
  -- outline
  rect(img, bx, by, 8, 10, 11)
end

-- Cape behind body
local function drawCape(img, cx, cy, wave)
  -- wave: 0-3 offset for animation
  fill(img, cx-1, cy+1, 3, 8, 7)
  fill(img, cx-1, cy+1+wave, 3, 7-wave, 8)
  rect(img, cx-1, cy+1, 3, 8, 11)
end

-- Arm (upper+forearm) - two segments
local function drawArm(img, sx, sy, angle, side)
  -- side: "front" or "back"
  -- angle: 0 = down, 1 = forward horizontal, etc.
  -- simplified: just draw a 2-wide arm segment
  local gloveCi = 10
  local bodyCi = 5
  if side == "back" then bodyCi = 6 end
  -- upper arm (2x4)
  fill(img, sx, sy, 2, 4, bodyCi)
  rect(img, sx, sy, 2, 4, 11)
  -- forearm (2x4) + hand/glove
  fill(img, sx, sy+4, 2, 3, bodyCi)
  fill(img, sx-1, sy+6, 4, 2, gloveCi)
  rect(img, sx-1, sy+6, 4, 2, 11)
  rect(img, sx, sy+4, 2, 3, 11)
end

-- Leg (upper+lower)
local function drawLeg(img, lx, ly, bent, front)
  -- bent: true/false
  -- front: is this the front leg?
  local pantCi = 5
  if not front then pantCi = 6 end
  -- upper leg
  fill(img, lx, ly, 3, 5, pantCi)
  rect(img, lx, ly, 3, 5, 11)
  -- lower leg
  if bent then
    fill(img, lx+1, ly+5, 3, 4, pantCi)
    rect(img, lx+1, ly+5, 3, 4, 11)
    -- boot
    fill(img, lx+1, ly+8, 4, 2, 9)
    rect(img, lx+1, ly+8, 4, 2, 11)
  else
    fill(img, lx, ly+5, 3, 4, pantCi)
    rect(img, lx, ly+5, 3, 4, 11)
    -- boot
    fill(img, lx-1, ly+8, 5, 2, 9)
    rect(img, lx-1, ly+8, 5, 2, 11)
  end
end

-- Sword
local function drawSword(img, sx, sy, angle)
  -- angle: "down", "up", "horizontal"
  if angle == "horizontal" then
    -- blade
    fill(img, sx, sy, 12, 2, 12)
    fill(img, sx, sy+1, 12, 1, 13)
    -- guard
    fill(img, sx-2, sy-1, 2, 4, 10)
    -- handle
    fill(img, sx-4, sy, 2, 2, 9)
    rect(img, sx-4, sy, 2, 2, 11)
  elseif angle == "up" then
    fill(img, sx, sy-10, 2, 12, 12)
    fill(img, sx+1, sy-10, 1, 12, 13)
    fill(img, sx-2, sy+2, 6, 2, 10)
    fill(img, sx, sy+4, 2, 3, 9)
    rect(img, sx, sy+4, 2, 3, 11)
  else -- down
    fill(img, sx, sy, 2, 10, 12)
    fill(img, sx+1, sy, 1, 10, 13)
    fill(img, sx-2, sy-1, 6, 2, 10)
    fill(img, sx, sy+10, 2, 3, 9)
    rect(img, sx, sy+10, 2, 3, 11)
  end
end

-- ==============================
-- Animation frames
-- Each function draws one pose and returns the frame image.
-- Anchor: feet around y=28, center x=16
-- ==============================

function frameIdle(bob)
  local img = Image(W, H, ColorMode.INDEXED)
  local hy = 5 + bob   -- head y
  local by = 14 + bob  -- body y
  local ly = 22 + bob  -- leg y
  drawCape(img, 11, by, bob)
  drawLeg(img, 12, ly, false, false)
  drawLeg(img, 17, ly, false, true)
  drawBody(img, 12, by)
  drawHead(img, 11, hy, 1)
  -- arms at sides
  drawArm(img, 9, by+2, 0, "back")
  drawArm(img, 19, by+2, 0, "front")
  -- sword on back (downward behind body)
  drawSword(img, 20, by-4, "down")
  return img
end

function frameWalk(step)
  -- step: 0..5
  local img = Image(W, H, ColorMode.INDEXED)
  local phases = {0, 1, 0, -1, 0, -1}
  local armSwing = {0, -2, 0, 2, 0, -2}
  local bob = math.floor(0.5 + math.abs(math.sin(step * math.pi / 3)))
  local hy = 5 + bob
  local by = 14 + bob
  local ly = 22 + bob

  drawCape(img, 11, by, bob + (step % 2))

  -- legs: alternate
  if step == 0 or step == 3 then
    -- both neutral
    drawLeg(img, 12, ly, false, false)
    drawLeg(img, 17, ly, false, true)
  elseif step == 1 or step == 2 then
    -- left leg forward, right back
    drawLeg(img, 10, ly, true, false)
    drawLeg(img, 17, ly, false, true)
  else
    -- right leg forward, left back
    drawLeg(img, 12, ly, false, false)
    drawLeg(img, 19, ly, true, true)
  end

  drawBody(img, 12, by)
  drawHead(img, 11, hy, 1)

  -- arms swinging opposite to legs
  local leftArmY = by + 2 + armSwing[step+1]
  local rightArmY = by + 2 - armSwing[step+1]
  drawArm(img, 9, leftArmY, 0, "back")
  drawArm(img, 19, rightArmY, 0, "front")

  drawSword(img, 20, by-4, "down")
  return img
end

function frameJump(phase)
  -- phase: 0=crouch, 1=launch, 2=air, 3=land
  local img = Image(W, H, ColorMode.INDEXED)
  if phase == 0 then
    -- crouch
    local hy = 8
    local by = 16
    local ly = 24
    drawCape(img, 11, by, 1)
    drawLeg(img, 11, ly, true, false)
    drawLeg(img, 18, ly, true, true)
    drawBody(img, 12, by)
    drawHead(img, 11, hy, 1)
    drawArm(img, 8, by, 1, "back")
    drawArm(img, 19, by, 1, "front")
    drawSword(img, 19, by-6, "down")
  elseif phase == 1 then
    -- launch: arms up, legs pushing
    local hy = 3
    local by = 12
    local ly = 20
    drawCape(img, 10, by, 3)
    drawLeg(img, 11, ly, true, false)
    drawLeg(img, 18, ly, true, true)
    drawBody(img, 12, by)
    drawHead(img, 11, hy, 1)
    -- arms up
    fill(img, 8, by-4, 2, 5, 6)
    rect(img, 8, by-4, 2, 5, 11)
    fill(img, 7, by-6, 4, 2, 10)
    rect(img, 7, by-6, 4, 2, 11)
    fill(img, 22, by-4, 2, 5, 5)
    rect(img, 22, by-4, 2, 5, 11)
    fill(img, 21, by-6, 4, 2, 10)
    rect(img, 21, by-6, 4, 2, 11)
    drawSword(img, 24, by-16, "up")
  elseif phase == 2 then
    -- air: tucked
    local hy = 4
    local by = 13
    local ly = 21
    drawCape(img, 9, by, 3)
    drawLeg(img, 11, ly, true, false)
    drawLeg(img, 18, ly, true, true)
    drawBody(img, 12, by)
    drawHead(img, 11, hy, 1)
    -- arms slightly forward
    fill(img, 7, by+1, 2, 4, 6)
    rect(img, 7, by+1, 2, 4, 11)
    fill(img, 6, by+4, 4, 2, 10)
    rect(img, 6, by+4, 4, 2, 11)
    fill(img, 23, by, 2, 4, 5)
    rect(img, 23, by, 2, 4, 11)
    fill(img, 22, by+3, 4, 2, 10)
    rect(img, 22, by+3, 4, 2, 11)
    drawSword(img, 24, by-6, "horizontal")
  else
    -- land
    local hy = 7
    local by = 15
    local ly = 23
    drawCape(img, 11, by, 2)
    drawLeg(img, 10, ly, true, false)
    drawLeg(img, 19, ly, true, true)
    drawBody(img, 12, by)
    drawHead(img, 11, hy, 1)
    drawArm(img, 7, by-1, 1, "back")
    drawArm(img, 21, by-1, 1, "front")
    drawSword(img, 22, by-6, "down")
    -- impact dust
    p(img, 7, 29, 14)
    p(img, 25, 29, 14)
    p(img, 8, 30, 14)
    p(img, 24, 30, 14)
  end
  return img
end

function frameDash(phase)
  -- phase: 0..3 dash movement
  local img = Image(W, H, ColorMode.INDEXED)
  local hy = 5
  local by = 14
  local ly = 22

  -- afterimage trail (ghost)
  for i = 1, phase do
    local ox = -i * 3
    fill(img, 12+ox, by, 8, 10, 15)
    fill(img, 11+ox, hy, 10, 8, 15)
    -- make them lighter by using ghost color (already set)
  end

  drawCape(img, 8, by, phase)
  -- legs: running fast, leaned forward
  drawLeg(img, 13+phase, ly, true, false)
  drawLeg(img, 18+phase, ly, false, true)
  drawBody(img, 13+phase, by)
  drawHead(img, 12+phase, hy, 1)
  -- one arm forward, one back
  fill(img, 9+phase, by-1, 2, 4, 6)
  rect(img, 9+phase, by-1, 2, 4, 11)
  fill(img, 8+phase, by+2, 4, 2, 10)
  rect(img, 8+phase, by+2, 4, 2, 11)

  fill(img, 22+phase, by+1, 2, 4, 5)
  rect(img, 22+phase, by+1, 2, 4, 11)
  fill(img, 21+phase, by+4, 4, 2, 10)
  rect(img, 21+phase, by+4, 4, 2, 11)

  drawSword(img, 24+phase, by-2, "horizontal")
  -- speed lines
  for i = 0, 3 do
    p(img, 2 + i*2, 10 + i*3, 14)
    p(img, 1 + i*2, 10 + i*3, 14)
  end
  return img
end

function frameWallClimb(phase)
  -- phase: 0..4 - climbing up a wall on the right side
  local img = Image(W, H, ColorMode.INDEXED)
  local offset = phase
  local wallX = 24
  -- wall
  fill(img, wallX, 0, 8, H, 6)
  for j = 0, H-1, 4 do
    p(img, wallX, j, 11)
  end

  -- character facing wall, body pressed against it
  local hy = 6 + (offset % 2)
  local by = 15 + (offset % 2)
  local ly = 23 + (offset % 2)

  drawHead(img, 12, hy, -1)  -- facing right towards wall
  drawBody(img, 14, by)
  -- arms: reaching up to grip wall
  if phase % 2 == 0 then
    -- left arm up, right mid
    fill(img, 12, by-5, 2, 5, 5)
    rect(img, 12, by-5, 2, 5, 11)
    fill(img, 11, by-7, 4, 2, 10)
    rect(img, 11, by-7, 4, 2, 11)

    fill(img, 12, by+1, 2, 4, 5)
    rect(img, 12, by+1, 2, 4, 11)
    fill(img, 11, by+4, 4, 2, 10)
    rect(img, 11, by+4, 4, 2, 11)
  else
    -- right arm up, left mid
    fill(img, 21, by-5, 2, 5, 5)
    rect(img, 21, by-5, 2, 5, 11)
    fill(img, 20, by-7, 4, 2, 10)
    rect(img, 20, by-7, 4, 2, 11)

    fill(img, 21, by+1, 2, 4, 5)
    rect(img, 21, by+1, 2, 4, 11)
    fill(img, 20, by+4, 4, 2, 10)
    rect(img, 20, by+4, 4, 2, 11)
  end
  -- legs: pushing up
  if phase % 2 == 0 then
    drawLeg(img, 14, ly, true, false)
    drawLeg(img, 18, ly, false, true)
  else
    drawLeg(img, 14, ly, false, false)
    drawLeg(img, 18, ly, true, true)
  end
  -- cape trailing
  fill(img, 8, by, 2, 7, 7)
  fill(img, 8, by, 2, 6, 8)
  rect(img, 8, by, 2, 7, 11)

  return img
end

function frameAttack(phase)
  -- phase: 0=windup, 1=swing peak, 2=followthrough, 3=return
  local img = Image(W, H, ColorMode.INDEXED)
  local hy = 5
  local by = 14
  local ly = 22

  drawCape(img, 11, by, phase)
  drawLeg(img, 12, ly, false, false)
  drawLeg(img, 17, ly, false, true)
  drawBody(img, 12, by)
  drawHead(img, 11, hy, 1)
  -- back arm
  drawArm(img, 9, by+2, 0, "back")

  if phase == 0 then
    -- windup: sword up and back
    fill(img, 19, by-2, 2, 4, 5)
    rect(img, 19, by-2, 2, 4, 11)
    fill(img, 18, by-5, 4, 2, 10)
    rect(img, 18, by-5, 4, 2, 11)
    drawSword(img, 20, by-16, "up")
  elseif phase == 1 then
    -- swing peak: sword horizontal forward with motion arc
    fill(img, 22, by, 2, 4, 5)
    rect(img, 22, by, 2, 4, 11)
    fill(img, 21, by+3, 4, 2, 10)
    rect(img, 21, by+3, 4, 2, 11)
    drawSword(img, 24, by+1, "horizontal")
    -- slash effect arc
    for a = -4, 4 do
      local rx = 24 + 7 * math.cos(a * 0.3)
      local ry = by + 3 + 5 * math.sin(a * 0.3)
      p(img, math.floor(rx), math.floor(ry), 14)
      p(img, math.floor(rx)+1, math.floor(ry), 14)
    end
  elseif phase == 2 then
    -- followthrough: sword down
    fill(img, 22, by+2, 2, 4, 5)
    rect(img, 22, by+2, 2, 4, 11)
    fill(img, 21, by+5, 4, 2, 10)
    rect(img, 21, by+5, 4, 2, 11)
    drawSword(img, 24, by+6, "down")
  else
    -- return
    fill(img, 20, by+1, 2, 4, 5)
    rect(img, 20, by+1, 2, 4, 11)
    fill(img, 19, by+4, 4, 2, 10)
    rect(img, 19, by+4, 4, 2, 11)
    drawSword(img, 22, by+8, "down")
  end
  return img
end

function frameDeath(phase)
  -- phase: 0..4 - collapse and fade
  local img = Image(W, H, ColorMode.INDEXED)
  if phase == 0 then
    -- normal pose starting
    drawCape(img, 11, 14, 0)
    drawLeg(img, 12, 22, false, false)
    drawLeg(img, 17, 22, false, true)
    drawBody(img, 12, 14)
    drawHead(img, 11, 5, 1)
    drawArm(img, 9, 16, 0, "back")
    drawArm(img, 19, 16, 0, "front")
  elseif phase == 1 then
    -- wobbly
    drawCape(img, 12, 15, 2)
    drawLeg(img, 13, 22, true, false)
    drawLeg(img, 18, 22, true, true)
    drawBody(img, 13, 15)
    drawHead(img, 12, 7, 1)
    drawArm(img, 8, 15, 1, "back")
    drawArm(img, 21, 15, 1, "front")
    -- X eyes
    p(img, 17, 11, 7)
    p(img, 19, 11, 7)
  elseif phase == 2 then
    -- falling back
    drawCape(img, 14, 18, 3)
    -- body rotated back
    fill(img, 10, 18, 14, 5, 5)
    rect(img, 10, 18, 14, 5, 11)
    fill(img, 10, 21, 14, 2, 6)
    -- head tilted
    fill(img, 22, 16, 8, 7, 1)
    rect(img, 22, 16, 8, 7, 11)
    p(img, 25, 19, 7)
    p(img, 27, 19, 7)
    -- legs
    drawLeg(img, 11, 23, true, false)
    drawLeg(img, 17, 23, true, true)
  elseif phase == 3 then
    -- on ground, dissolving
    fill(img, 6, 24, 20, 4, 5)
    rect(img, 6, 24, 20, 4, 11)
    fill(img, 24, 22, 6, 6, 1)
    rect(img, 24, 22, 6, 6, 11)
    p(img, 26, 24, 7)
    p(img, 28, 24, 7)
    -- dissolve particles going up
    for i = 0, 8 do
      p(img, 8 + i*2, 20 - (i % 3)*2, 15)
    end
  else
    -- ghost rising
    fill(img, 10, 8, 12, 10, 15)
    rect(img, 10, 8, 12, 10, 11)
    -- eyes
    p(img, 13, 12, 4)
    p(img, 18, 12, 4)
    -- little ghost tail
    p(img, 12, 18, 15)
    p(img, 16, 18, 15)
    p(img, 20, 18, 15)
    -- remaining pile on ground
    fill(img, 12, 27, 8, 2, 6)
    rect(img, 12, 27, 8, 2, 11)
  end
  return img
end

function frameRespawn(phase)
  -- phase: 0..3 - particles gather, form hero
  local img = Image(W, H, ColorMode.INDEXED)
  if phase == 0 then
    -- scattered particles converging
    for i = 0, 15 do
      local ang = i * 0.4
      local r = 12
      local x = 16 + math.floor(r * math.cos(ang))
      local y = 16 + math.floor(r * math.sin(ang) * 0.6)
      p(img, x, y, 14)
    end
  elseif phase == 1 then
    -- tighter cluster, glowing
    for i = 0, 20 do
      local ang = i * 0.3
      local r = 6
      local x = 16 + math.floor(r * math.cos(ang))
      local y = 16 + math.floor(r * math.sin(ang))
      p(img, x, y, 14)
    end
    fill(img, 14, 14, 4, 4, 14)
    fill(img, 15, 15, 2, 2, 15)
  elseif phase == 2 then
    -- half-formed hero, glowing
    drawCape(img, 11, 14, 1)
    drawBody(img, 12, 14)
    drawHead(img, 11, 5, 1)
    -- glow overlay
    for i = 0, 10 do
      p(img, 16 + math.floor(8 * math.cos(i*0.6)), 25 + (i%3), 14)
    end
  else
    -- fully formed hero, victory pose
    drawCape(img, 11, 13, 3)
    drawLeg(img, 11, 22, false, false)
    drawLeg(img, 18, 22, false, true)
    drawBody(img, 12, 13)
    drawHead(img, 11, 4, 1)
    -- arms up
    fill(img, 8, 10, 2, 5, 6)
    rect(img, 8, 10, 2, 5, 11)
    fill(img, 7, 8, 4, 2, 10)
    rect(img, 7, 8, 4, 2, 11)
    fill(img, 22, 10, 2, 5, 5)
    rect(img, 22, 10, 2, 5, 11)
    fill(img, 21, 8, 4, 2, 10)
    rect(img, 21, 8, 4, 2, 11)
    -- sparkle
    p(img, 4, 4, 14)
    p(img, 28, 6, 14)
    p(img, 26, 2, 14)
  end
  return img
end

-- ==============================
-- Build the sprite
-- ==============================

-- Remove default first frame/cel
sprite:deleteCel(sprite.cels[1])
sprite:deleteFrame(1)

local function addFrame(drawFn, duration_ms)
  local img = drawFn()
  local frame = sprite:newEmptyFrame()
  frame.duration = duration_ms / 1000.0
  local cel = sprite:newCel(sprite.layers[1], frame, img, Point(0, 0))
  return frame
end

-- Build each animation tag by adding frames

-- 1. Idle (2 frames)
local idleStart = #sprite.frames + 1
addFrame(function() return frameIdle(0) end, 400)
addFrame(function() return frameIdle(1) end, 400)
local idleEnd = #sprite.frames
sprite:newTag(idleStart, idleEnd).name = "idle"

-- 2. Move / walk (6 frames)
local moveStart = #sprite.frames + 1
for i = 0, 5 do
  addFrame(function() return frameWalk(i) end, 120)
end
local moveEnd = #sprite.frames
sprite:newTag(moveStart, moveEnd).name = "move"

-- 3. Jump (4 frames)
local jumpStart = #sprite.frames + 1
addFrame(function() return frameJump(0) end, 100)
addFrame(function() return frameJump(1) end, 100)
addFrame(function() return frameJump(2) end, 200)
addFrame(function() return frameJump(3) end, 150)
local jumpEnd = #sprite.frames
sprite:newTag(jumpStart, jumpEnd).name = "jump"

-- 4. Dash (4 frames)
local dashStart = #sprite.frames + 1
for i = 0, 3 do
  addFrame(function() return frameDash(i) end, 80)
end
local dashEnd = #sprite.frames
sprite:newTag(dashStart, dashEnd).name = "dash"

-- 5. Wall climb (5 frames)
local climbStart = #sprite.frames + 1
for i = 0, 4 do
  addFrame(function() return frameWallClimb(i) end, 150)
end
local climbEnd = #sprite.frames
sprite:newTag(climbStart, climbEnd).name = "wall_climb"

-- 6. Attack (4 frames)
local attackStart = #sprite.frames + 1
for i = 0, 3 do
  addFrame(function() return frameAttack(i) end, 100)
end
local attackEnd = #sprite.frames
sprite:newTag(attackStart, attackEnd).name = "attack"

-- 7. Death (5 frames)
local deathStart = #sprite.frames + 1
for i = 0, 4 do
  addFrame(function() return frameDeath(i) end, 250)
end
local deathEnd = #sprite.frames
local deathTag = sprite:newTag(deathStart, deathEnd)
deathTag.name = "death"
deathTag.aniDir = AniDir.FORWARD

-- 8. Respawn (4 frames)
local respawnStart = #sprite.frames + 1
for i = 0, 3 do
  addFrame(function() return frameRespawn(i) end, 200)
end
local respawnEnd = #sprite.frames
local respawnTag = sprite:newTag(respawnStart, respawnEnd)
respawnTag.name = "respawn"
respawnTag.aniDir = AniDir.FORWARD

-- Rename layer
sprite.layers[1].name = "hero"

-- Save
local outPath = "hero_animations.aseprite"
if app.params and app.params.output then
  outPath = app.params.output
end
sprite:saveAs(outPath)
print("Saved: " .. outPath)
