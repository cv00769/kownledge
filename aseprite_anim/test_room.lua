-- test_room.lua
-- Generates a simple platformer test room with:
--   ground, floating platforms, walls for climbing, spikes, spawn point, goal
-- Canvas: 320 x 160 (tile-friendly, 20x10 tiles of 16px each)

local W = 320
local H = 160
local TS = 16  -- tile size

local sprite = Sprite(W, H, ColorMode.INDEXED)
sprite.filename = "test_room.aseprite"

-- Palette
local C = {
  sky1    = Color(120, 180, 220),
  sky2    = Color(160, 210, 230),
  cloud   = Color(240, 248, 255),
  ground1 = Color(120, 80, 50),
  ground2 = Color(160, 110, 70),
  ground3 = Color(90, 55, 30),
  grass1  = Color(70, 140, 70),
  grass2  = Color(100, 180, 90),
  stone1  = Color(150, 140, 130),
  stone2  = Color(110, 100, 90),
  stone3  = Color(80, 70, 60),
  spike1  = Color(200, 200, 210),
  spike2  = Color(140, 140, 150),
  wall1   = Color(100, 130, 160),
  wall2   = Color(70, 100, 130),
  spawn   = Color(80, 200, 80),
  goal    = Color(255, 215, 80),
}

local pal = sprite.palettes[1]
pal:resize(16)
pal:setColor(0, Color(0, 0, 0, 0))
pal:setColor(1, C.sky1)
pal:setColor(2, C.sky2)
pal:setColor(3, C.cloud)
pal:setColor(4, C.ground1)
pal:setColor(5, C.ground2)
pal:setColor(6, C.ground3)
pal:setColor(7, C.grass1)
pal:setColor(8, C.grass2)
pal:setColor(9, C.stone1)
pal:setColor(10, C.stone2)
pal:setColor(11, C.stone3)
pal:setColor(12, C.spike1)
pal:setColor(13, C.spike2)
pal:setColor(14, C.wall1)
pal:setColor(15, C.wall2)

sprite:setPalette(pal)

local img = Image(W, H, ColorMode.INDEXED)

local function p(x, y, ci)
  if x < 0 or x >= W or y < 0 or y >= H then return end
  img:drawPixel(x, y, ci)
end

local function fill(x, y, w, h, ci)
  for j = 0, h-1 do
    for i = 0, w-1 do
      p(x + i, y + j, ci)
    end
  end
end

local function rect(x, y, w, h, ci)
  for i = 0, w-1 do
    p(x + i, y, ci)
    p(x + i, y + h - 1, ci)
  end
  for j = 0, h-1 do
    p(x, y + j, ci)
    p(x + w - 1, y + j, ci)
  end
end

-- === SKY GRADIENT ===
for y = 0, H-1 do
  local t = y / (H - 1)
  for x = 0, W-1 do
    if t < 0.6 then
      p(x, y, 2)  -- sky2 (lighter)
    else
      p(x, y, 1)  -- sky1
    end
  end
end

-- === CLOUDS ===
local function drawCloud(cx, cy, scale)
  local s = scale or 1
  fill(cx, cy, 12*s, 4*s, 3)
  fill(cx + 4*s, cy - 2*s, 8*s, 2*s, 3)
  fill(cx - 2*s, cy + 2*s, 4*s, 2*s, 3)
end

drawCloud(30, 20, 1)
drawCloud(120, 12, 1)
drawCloud(220, 25, 1)
drawCloud(280, 10, 1)

-- === GROUND (bottom 2 tiles = 32px) ===
local groundY = H - TS * 2  -- y = 128
fill(0, groundY, W, TS * 2, 4)  -- dirt

-- grass top line
for x = 0, W-1 do
  p(x, groundY, 8)
  p(x, groundY + 1, 7)
end

-- dirt texture: darker patches
for tx = 0, 19 do
  for ty = 0, 1 do
    local bx = tx * TS
    local by = groundY + ty * TS + TS
    -- bottom edge darker
    fill(bx, by + TS - 2, TS, 2, 6)
    -- random spots
    p(bx + 3, by + 4, 6)
    p(bx + 10, by + 7, 6)
    p(bx + 6, by + 11, 6)
  end
end

-- === STONE PLATFORMS ===
local function drawPlatform(px, py, pw)
  -- top highlight
  fill(px, py, pw, 2, 9)
  -- body
  fill(px, py + 2, pw, TS - 4, 10)
  -- bottom shadow
  fill(px, py + TS - 2, pw, 2, 11)
  -- vertical edges
  for j = 2, TS - 3 do
    p(px, py + j, 11)
    p(px + pw - 1, py + j, 11)
  end
  -- brick seams
  for i = 1, pw / 8 - 1 do
    p(px + i * 8, py + 2, 11)
    p(px + i * 8 + 4, py + TS - 3, 11)
  end
end

-- Floating platforms
drawPlatform(64, 96, 48)    -- left lower platform
drawPlatform(160, 80, 48)   -- middle platform
drawPlatform(240, 64, 48)   -- right higher platform
drawPlatform(120, 112, 32)  -- small step platform
drawPlatform(10, 64, 32)    -- top-left high platform

-- === CLIMBABLE WALLS (tall stone walls) ===
local function drawWall(wx, wy, wh)
  -- wall face
  fill(wx, wy, TS, wh, 14)
  -- right edge shadow
  for j = 0, wh-1 do
    p(wx + TS - 1, wy + j, 15)
    p(wx + TS - 2, wy + j, 15)
  end
  -- left edge highlight
  for j = 0, wh-1 do
    p(wx, wy + j, 9)
  end
  -- brick lines
  for j = 0, wh, 8 do
    for i = 2, TS - 3, 8 do
      local off = (j / 8) % 2 == 0 and 0 or 4
      p(wx + i + off, wy + j, 15)
    end
  end
end

-- Left climb wall (goes from ground to near top)
drawWall(8, 32, 96)

-- Right climb wall
drawWall(W - 24, 16, 112)

-- === SPIKE TRAPS ===
local function drawSpike(sx, sy, sw)
  -- spike base
  fill(sx, sy + TS - 2, sw, 2, 11)
  -- spikes (triangles, each 4px wide)
  local n = math.floor(sw / 4)
  for i = 0, n - 1 do
    local bx = sx + i * 4
    -- triangle tip
    p(bx + 2, sy + 4, 12)
    -- next layer
    p(bx + 1, sy + 6, 12)
    p(bx + 2, sy + 6, 12)
    p(bx + 3, sy + 6, 12)
    -- base
    fill(bx, sy + 8, 4, TS - 10, 13)
    fill(bx, sy + 8, 4, 1, 12)
  end
end

-- Spikes on the ground in the middle pit area
drawSpike(176, groundY - TS, 16)
drawSpike(192, groundY - TS, 16)

-- Spikes on a platform
drawSpike(168, 80 - TS, 32)

-- === SPAWN POINT ===
local spawnX = 32
local spawnY = groundY - TS * 2
fill(spawnX, spawnY, TS, 2, 1)  -- just mark with indicator
-- spawn flag / marker
p(spawnX + 7, spawnY - 12, 1)  -- pole top
for j = 0, 12 do
  p(spawnX + 7, spawnY - 12 + j, 11)
end
-- flag
fill(spawnX + 8, spawnY - 12, 8, 6, 12)  -- using spike1 (light gray) for flag
p(spawnX + 8, spawnY - 12, 11)
p(spawnX + 15, spawnY - 12, 11)
p(spawnX + 15, spawnY - 7, 11)
fill(spawnX + 8, spawnY - 7, 8, 1, 11)
-- "S" letter on flag
p(spawnX + 10, spawnY - 10, 11)
p(spawnX + 12, spawnY - 10, 11)
p(spawnX + 9, spawnY - 9, 11)
p(spawnX + 12, spawnY - 9, 11)
p(spawnX + 10, spawnY - 8, 11)

-- === GOAL ===
local goalX = W - 48
local goalY = 48 - TS
-- goal post
for j = 0, 16 do
  p(goalX + 7, goalY + j, 11)
end
-- flag
fill(goalX + 8, goalY, 10, 8, 14)  -- wall1 color (gold-ish) for flag
p(goalX + 8, goalY, 11)
p(goalX + 17, goalY, 11)
p(goalX + 17, goalY + 7, 11)
fill(goalX + 8, goalY + 7, 10, 1, 11)
-- star on flag
p(goalX + 12, goalY + 2, 11)
p(goalX + 13, goalY + 2, 11)
p(goalX + 11, goalY + 3, 11)
p(goalX + 12, goalY + 3, 11)
p(goalX + 13, goalY + 3, 11)
p(goalX + 14, goalY + 3, 11)
p(goalX + 10, goalY + 4, 11)
p(goalX + 11, goalY + 4, 11)
p(goalX + 12, goalY + 4, 11)
p(goalX + 13, goalY + 4, 11)
p(goalX + 14, goalY + 4, 11)
p(goalX + 15, goalY + 4, 11)
p(goalX + 11, goalY + 5, 11)
p(goalX + 12, goalY + 5, 11)
p(goalX + 13, goalY + 5, 11)
p(goalX + 14, goalY + 5, 11)
p(goalX + 12, goalY + 6, 11)
p(goalX + 13, goalY + 6, 11)

-- === COIN / COLLECTIBLE DECORATIONS ===
local function drawCoin(cx, cy)
  fill(cx, cy + 2, 8, 4, 12)
  p(cx + 2, cy + 1, 12)
  p(cx + 3, cy, 12)
  p(cx + 4, cy, 12)
  p(cx + 5, cy + 1, 12)
  p(cx + 2, cy + 6, 12)
  p(cx + 3, cy + 7, 12)
  p(cx + 4, cy + 7, 12)
  p(cx + 5, cy + 6, 12)
  -- shine
  p(cx + 3, cy + 2, 13)
  p(cx + 3, cy + 3, 13)
end

drawCoin(80, 84)
drawCoin(180, 68)
drawCoin(256, 52)
drawCoin(24, 52)

-- Apply to sprite
sprite:deleteCel(sprite.cels[1])
sprite:deleteFrame(1)
local frame = sprite:newEmptyFrame()
frame.duration = 1.0
sprite.layers[1].name = "room"
sprite:newCel(sprite.layers[1], frame, img, Point(0, 0))

-- Add tags for reference
local tag = sprite:newTag(1, 1)
tag.name = "room"

-- Save
local outPath = "test_room.aseprite"
if app.params and app.params.output then
  outPath = app.params.output
end
sprite:saveAs(outPath)
print("Saved: " .. outPath)
