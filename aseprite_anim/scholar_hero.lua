-- scholar_hero.lua
-- 儒生主角 · 32x32 · 水墨风 · 高帧数动画
-- Aseprite CLI: Aseprite -b --script scholar_hero.lua

local W = 32
local H = 32

local sprite = Sprite(W, H, ColorMode.INDEXED)
sprite.filename = "scholar_hero.aseprite"

-- 24色调色板：水墨儒生
local C = {
  transparent = Color(0, 0, 0, 0),
  skin_lt     = Color(245, 215, 185),   -- 1 肤色亮
  skin_md     = Color(220, 185, 155),   -- 2 肤色中
  skin_dk     = Color(190, 150, 120),   -- 3 肤色暗
  hair_blk    = Color(25, 20, 25),      -- 4 墨黑发
  hair_brn    = Color(60, 40, 30),      -- 5 发褐
  robe_wht    = Color(240, 238, 232),   -- 6 衫白
  robe_crm    = Color(225, 220, 208),   -- 7 衫米
  robe_shd    = Color(195, 190, 178),   -- 8 衫影
  robe_fld    = Color(160, 155, 145),   -- 9 衫褶
  trim_bl     = Color(70, 100, 145),    -- 10 边蓝
  trim_dk     = Color(45, 70, 110),     -- 11 边蓝暗
  sash_rd     = Color(175, 45, 35),     -- 12 带红
  sash_dk     = Color(120, 30, 25),     -- 13 带红暗
  fan_bam     = Color(175, 145, 85),    -- 14 扇竹
  fan_ppr     = Color(245, 242, 235),   -- 15 扇纸
  fan_ink     = Color(35, 30, 30),      -- 16 扇墨
  brush_wood  = Color(145, 105, 60),    -- 17 笔杆
  brush_tip   = Color(50, 35, 30),      -- 18 笔毫
  eye_blk     = Color(15, 10, 10),      -- 19 目
  beard_gry   = Color(90, 80, 70),      -- 20 须
  shoe_blk    = Color(35, 25, 20),      -- 21 鞋
  outline     = Color(20, 15, 15),      -- 22 描边
  fx_glow     = Color(180, 210, 240),   -- 23 墨光特效
  fx_ink      = Color(40, 35, 45),      -- 24 墨迹
  fx_white    = Color(255, 252, 245),   -- 25 白光
  pin_gold    = Color(200, 175, 80),    -- 26 簪金
  jade_grn    = Color(120, 170, 130),   -- 27 玉佩
}

local pal = sprite.palettes[1]
pal:resize(28)
local ci = 0
for _, c in pairs(C) do
  pal:setColor(ci, c)
  ci = ci + 1
  if ci >= 28 then break end
end
sprite:setPalette(pal)

-- 索引常量 (与上面顺序一致)
local I = {
  SKIN_LT=1, SKIN_MD=2, SKIN_DK=3,
  HAIR_BLK=4, HAIR_BRN=5,
  ROBE_WHT=6, ROBE_CRM=7, ROBE_SHD=8, ROBE_FLD=9,
  TRIM_BL=10, TRIM_DK=11,
  SASH_RD=12, SASH_DK=13,
  FAN_BAM=14, FAN_PPR=15, FAN_INK=16,
  BRUSH_W=17, BRUSH_T=18,
  EYE=19, BEARD=20,
  SHOE=21, OUTLINE=22,
  FX_GLOW=23, FX_INK=24, FX_WHITE=25,
  PIN_GOLD=26, JADE=27,
}

-- ========== 绘图工具 ==========
local function px(img, x, y, c)
  if x >= 0 and x < W and y >= 0 and y < H then
    img:drawPixel(x, y, c)
  end
end

local function hline(img, x, y, len, c)
  for i = 0, len-1 do px(img, x+i, y, c) end
end

local function vline(img, x, y, len, c)
  for i = 0, len-1 do px(img, x, y+i, c) end
end

local function box(img, x, y, w, h, c)
  hline(img, x, y, w, c)
  hline(img, x, y+h-1, w, c)
  vline(img, x, y, h, c)
  vline(img, x+w-1, y, h, c)
end

local function fill(img, x, y, w, h, c)
  for j = 0, h-1 do hline(img, x, y+j, w, c) end
end

-- ========== 角色部件 ==========

-- 发髻 (topknot) at (cx, top)
local function drawTopknot(img, cx, top)
  -- 髻体
  fill(img, cx-2, top, 5, 4, I.HAIR_BLK)
  fill(img, cx-1, top-1, 3, 1, I.HAIR_BRN)
  px(img, cx, top-2, I.HAIR_BLK)
  -- 簪子横插
  hline(img, cx-4, top+1, 9, I.PIN_GOLD)
  px(img, cx-4, top, I.PIN_GOLD)
  px(img, cx+4, top, I.PIN_GOLD)
  -- 髻底描边
  hline(img, cx-2, top+4, 5, I.OUTLINE)
end

-- 头部 (face) at (x, y) 10x10 区域
local function drawHead(img, x, y, faceDir, expression)
  -- faceDir: 1=右, -1=左, 0=正面
  -- expression: "calm", "strain", "hurt", "faint"

  -- 头发轮廓（顶部+两侧）
  fill(img, x+1, y, 8, 2, I.HAIR_BLK)
  fill(img, x+1, y-1, 6, 1, I.HAIR_BRN)
  vline(img, x, y+2, 4, I.HAIR_BLK)
  vline(img, x+9, y+2, 4, I.HAIR_BLK)

  -- 面部
  fill(img, x+2, y+2, 6, 5, I.SKIN_LT)
  fill(img, x+2, y+5, 6, 2, I.SKIN_MD)
  fill(img, x+3, y+6, 4, 1, I.SKIN_DK)

  -- 眉毛
  if faceDir >= 0 then
    hline(img, x+5, y+3, 3, I.HAIR_BLK)
    hline(img, x+6, y+4, 2, I.HAIR_BLK)
  else
    hline(img, x+2, y+3, 3, I.HAIR_BLK)
    hline(img, x+2, y+4, 2, I.HAIR_BLK)
  end

  -- 眼睛
  if expression == "calm" then
    if faceDir >= 0 then
      px(img, x+6, y+5, I.EYE)
      px(img, x+8, y+5, I.EYE)
    else
      px(img, x+2, y+5, I.EYE)
      px(img, x+4, y+5, I.EYE)
    end
  elseif expression == "strain" then
    -- 紧闭
    if faceDir >= 0 then
      hline(img, x+5, y+5, 4, I.EYE)
    else
      hline(img, x+1, y+5, 4, I.EYE)
    end
  elseif expression == "hurt" then
    -- X眼
    if faceDir >= 0 then
      px(img, x+6, y+4, I.EYE); px(img, x+7, y+5, I.EYE)
      px(img, x+7, y+4, I.EYE); px(img, x+6, y+5, I.EYE)
    end
  elseif expression == "faint" then
    -- 闭目 --
    if faceDir >= 0 then
      hline(img, x+5, y+5, 4, I.EYE)
    end
  end

  -- 胡须（三缕长须）
  if expression ~= "faint" then
    vline(img, x+3, y+7, 3, I.BEARD)
    vline(img, x+5, y+7, 4, I.BEARD)
    vline(img, x+7, y+7, 3, I.BEARD)
  end

  -- 下巴描边
  hline(img, x+2, y+7, 6, I.OUTLINE)
  -- 侧面描边
  vline(img, x, y+2, 6, I.OUTLINE)
  vline(img, x+9, y+2, 6, I.OUTLINE)
end

-- 长衫躯干 at (x, y) 宽w 高h
local function drawRobe(img, x, y, w, h, flow)
  -- flow: 袍脚飘逸偏移 0~3
  -- 主体
  fill(img, x, y, w, h-4, I.ROBE_WHT)
  fill(img, x+1, y+2, w-2, h-8, I.ROBE_CRM)
  fill(img, x+2, y+h-6, w-4, 3, I.ROBE_SHD)

  -- 蓝色镶边：领口+前襟
  hline(img, x+2, y, w-4, I.TRIM_BL)
  hline(img, x+2, y+1, w-4, I.TRIM_DK)
  vline(img, x+math.floor(w/2), y+2, h-4, I.TRIM_BL)
  vline(img, x+math.floor(w/2)+1, y+2, h-4, I.TRIM_DK)

  -- 腰带
  hline(img, x, y+math.floor(h*0.45), w, I.SASH_RD)
  hline(img, x, y+math.floor(h*0.45)+1, w, I.SASH_DK)
  -- 玉佩
  px(img, x+math.floor(w/2)-1, y+math.floor(h*0.45)+2, I.JADE)
  px(img, x+math.floor(w/2), y+math.floor(h*0.45)+2, I.JADE)
  px(img, x+math.floor(w/2), y+math.floor(h*0.45)+3, I.JADE)

  -- 袍脚飘逸
  if flow > 0 then
    for i = 0, flow-1 do
      hline(img, x-i-1, y+h-4+i, 2, I.ROBE_SHD)
      hline(img, x+w+i-1, y+h-4+i, 2, I.ROBE_SHD)
    end
  end

  -- 袍褶
  vline(img, x+2, y+4, h-8, I.ROBE_FLD)
  vline(img, x+w-3, y+4, h-8, I.ROBE_FLD)

  -- 描边
  box(img, x, y, w, h-4, I.OUTLINE)
  hline(img, x+1, y+h-4, w-2, I.OUTLINE)
end

-- 宽袖 (wide sleeve) at shoulder (sx, sy), angle 0~4
local function drawSleeve(img, sx, sy, angle, side)
  -- side: "left" or "right"
  -- angle: 0=自然下垂, 1=微抬, 2=平举, 3=高举, 4=后展
  local dir = side == "right" and 1 or -1
  local slW = 8
  local slH = 6

  if angle == 0 then
    -- 下垂
    fill(img, sx, sy, slW*dir, slH, I.ROBE_WHT)
    fill(img, sx+dir, sy+1, (slW-2)*dir, slH-2, I.ROBE_CRM)
    if side == "right" then
      box(img, sx, sy, slW, slH, I.OUTLINE)
    else
      box(img, sx-slW+1, sy, slW, slH, I.OUTLINE)
    end
    -- 袖口蓝边
    if side == "right" then
      hline(img, sx, sy+slH-1, slW, I.TRIM_BL)
    else
      hline(img, sx-slW+1, sy+slH-1, slW, I.TRIM_BL)
    end
  elseif angle == 1 then
    -- 微抬
    if side == "right" then
      fill(img, sx, sy-1, slW, slH-1, I.ROBE_WHT)
      fill(img, sx+1, sy, slW-2, slH-3, I.ROBE_CRM)
      box(img, sx, sy-1, slW, slH-1, I.OUTLINE)
      hline(img, sx, sy+slH-3, slW, I.TRIM_BL)
    else
      fill(img, sx-slW+1, sy-1, slW, slH-1, I.ROBE_WHT)
      fill(img, sx-slW+2, sy, slW-2, slH-3, I.ROBE_CRM)
      box(img, sx-slW+1, sy-1, slW, slH-1, I.OUTLINE)
      hline(img, sx-slW+1, sy+slH-3, slW, I.TRIM_BL)
    end
  elseif angle == 2 then
    -- 平举
    if side == "right" then
      fill(img, sx, sy-2, slW+2, 4, I.ROBE_WHT)
      fill(img, sx+1, sy-1, slW, 2, I.ROBE_CRM)
      box(img, sx, sy-2, slW+2, 4, I.OUTLINE)
      vline(img, sx+slW+1, sy-2, 4, I.TRIM_BL)
    else
      fill(img, sx-slW-1, sy-2, slW+2, 4, I.ROBE_WHT)
      fill(img, sx-slW, sy-1, slW, 2, I.ROBE_CRM)
      box(img, sx-slW-1, sy-2, slW+2, 4, I.OUTLINE)
      vline(img, sx-slW-1, sy-2, 4, I.TRIM_BL)
    end
  elseif angle == 3 then
    -- 高举
    if side == "right" then
      fill(img, sx+2, sy-6, 4, 6, I.ROBE_WHT)
      fill(img, sx+3, sy-5, 2, 4, I.ROBE_CRM)
      box(img, sx+2, sy-6, 4, 6, I.OUTLINE)
      hline(img, sx+2, sy-6, 4, I.TRIM_BL)
    else
      fill(img, sx-5, sy-6, 4, 6, I.ROBE_WHT)
      fill(img, sx-4, sy-5, 2, 4, I.ROBE_CRM)
      box(img, sx-5, sy-6, 4, 6, I.OUTLINE)
      hline(img, sx-5, sy-6, 4, I.TRIM_BL)
    end
  else -- angle == 4, 后展
    if side == "right" then
      fill(img, sx-2, sy, slW, slH+2, I.ROBE_WHT)
      fill(img, sx-1, sy+1, slW-2, slH, I.ROBE_CRM)
      box(img, sx-2, sy, slW, slH+2, I.OUTLINE)
      hline(img, sx-2, sy+slH+1, slW, I.TRIM_BL)
    else
      fill(img, sx-slW+3, sy, slW, slH+2, I.ROBE_WHT)
      fill(img, sx-slW+4, sy+1, slW-2, slH, I.ROBE_CRM)
      box(img, sx-slW+3, sy, slW, slH+2, I.OUTLINE)
      hline(img, sx-slW+3, sy+slH+1, slW, I.TRIM_BL)
    end
  end
end

-- 折扇 at (x, y)
local function drawFan(img, x, y, openAngle)
  -- openAngle: 0=合拢, 1=半开, 2=全开
  if openAngle == 0 then
    -- 合拢：竖条
    fill(img, x, y, 2, 8, I.FAN_BAM)
    box(img, x, y, 2, 8, I.OUTLINE)
    -- 顶端
    px(img, x, y-1, I.FAN_BAM)
    px(img, x+1, y-1, I.FAN_BAM)
  elseif openAngle == 1 then
    -- 半开扇
    -- 扇骨
    fill(img, x, y, 2, 8, I.FAN_BAM)
    box(img, x, y, 2, 8, I.OUTLINE)
    -- 扇面
    fill(img, x+2, y-3, 6, 5, I.FAN_PPR)
    fill(img, x+3, y-4, 4, 1, I.FAN_PPR)
    box(img, x+2, y-4, 6, 6, I.OUTLINE)
    -- 墨字
    px(img, x+4, y-2, I.FAN_INK)
    px(img, x+5, y-1, I.FAN_INK)
  else
    -- 全开扇
    fill(img, x, y, 2, 8, I.FAN_BAM)
    box(img, x, y, 2, 8, I.OUTLINE)
    -- 大扇面
    fill(img, x+2, y-5, 10, 7, I.FAN_PPR)
    fill(img, x+3, y-6, 8, 1, I.FAN_PPR)
    fill(img, x+4, y-7, 6, 1, I.FAN_PPR)
    box(img, x+2, y-7, 10, 9, I.OUTLINE)
    -- 扇骨线
    vline(img, x+4, y-5, 7, I.FAN_BAM)
    vline(img, x+7, y-6, 8, I.FAN_BAM)
    vline(img, x+10, y-5, 7, I.FAN_BAM)
    -- 墨书
    px(img, x+5, y-3, I.FAN_INK)
    px(img, x+6, y-2, I.FAN_INK)
    px(img, x+8, y-4, I.FAN_INK)
    px(img, x+8, y-2, I.FAN_INK)
    px(img, x+9, y-3, I.FAN_INK)
  end
end

-- 鞋 at (x, y)
local function drawShoe(img, x, y, dir)
  -- dir: 1=右, -1=左
  fill(img, x, y, 4, 2, I.SHOE)
  if dir >= 0 then
    px(img, x+4, y+1, I.SHOE)
  else
    px(img, x-1, y+1, I.SHOE)
  end
  box(img, x, y, 4, 2, I.OUTLINE)
end

-- 手 (skin colored small hand)
local function drawHand(img, x, y)
  fill(img, x, y, 3, 3, I.SKIN_LT)
  px(img, x+1, y+1, I.SKIN_MD)
  box(img, x, y, 3, 3, I.OUTLINE)
end

-- ========== 动画帧 ==========

-- ------ IDLE (6帧) ------
local function idleFrame(f)
  local img = Image(W, H, ColorMode.INDEXED)
  -- f: 0..5
  local bob = ({0, 0, 1, 1, 0, -1})[f+1]
  local sway = ({0, 0, 1, 0, -1, 0})[f+1]
  local fanFlutter = f % 3

  -- 定位：头 y=4, 躯干 y=13, 袍脚 y=26, 鞋 y=28
  local headY = 4 + bob
  local robeY = 13 + bob
  local shoeY = 28 + bob

  -- 长衫
  drawRobe(img, 10+sway, robeY, 12, 16+sway, math.abs(sway))
  -- 鞋
  drawShoe(img, 11, shoeY, 1)
  drawShoe(img, 18, shoeY, 1)
  -- 头+发髻
  drawTopknot(img, 16, headY-4)
  drawHead(img, 11, headY, 1, "calm")
  -- 左袖(后)
  drawSleeve(img, 8, robeY+2, 0, "left")
  -- 右袖(前) + 折扇
  drawSleeve(img, 22, robeY+2, 1, "right")
  drawFan(img, 26, robeY-2, fanFlutter == 0 and 1 or 2)
  drawHand(img, 28, robeY+2)

  return img
end

-- ------ MOVE / 行走 (8帧) ------
local function moveFrame(f)
  local img = Image(W, H, ColorMode.INDEXED)
  -- f: 0..7 完整步态循环
  local bob = math.floor(1.5 * math.abs(math.sin(f * math.pi / 4)))
  local lean = ({0, 1, 1, 0, 0, -1, -1, 0})[f+1]
  local stepL = ({0, 1, 2, 1, 0, -1, -2, -1})[f+1]
  local stepR = ({0, -1, -2, -1, 0, 1, 2, 1})[f+1]

  local headY = 4 + bob
  local robeY = 13 + bob
  local shoeY = 28 + bob

  drawRobe(img, 10+lean, robeY, 12, 16, math.abs(lean))

  -- 鞋交替前后
  drawShoe(img, 12+stepL, shoeY, 1)
  drawShoe(img, 18+stepR, shoeY, 1)

  drawTopknot(img, 16+lean, headY-4)
  drawHead(img, 11+lean, headY, 1, "calm")

  -- 袖子交替摆动
  local lAngle = ({0, 1, 2, 1, 0, 4, 4, 1})[f+1]
  local rAngle = ({0, 4, 4, 1, 0, 1, 2, 1})[f+1]
  drawSleeve(img, 8+lean, robeY+2, lAngle, "left")
  drawSleeve(img, 22+lean, robeY+2, rAngle, "right")

  -- 右手持折扇（合拢，行走时）
  drawFan(img, 24+lean, robeY+1, 0)
  drawHand(img, 25+lean, robeY+3)

  return img
end

-- ------ JUMP / 跳跃 (8帧) ------
local function jumpFrame(f)
  local img = Image(W, H, ColorMode.INDEXED)
  -- f: 0=蹲, 1=蓄力, 2=起跳, 3=上升, 4=滞空, 5=下落, 6=着陆, 7=恢复

  if f == 0 then
    -- 蹲
    local headY = 8; local robeY = 17; local shoeY = 28
    drawRobe(img, 10, robeY, 14, 12, 2)
    drawShoe(img, 12, shoeY, 1)
    drawShoe(img, 20, shoeY, 1)
    drawTopknot(img, 16, headY-4)
    drawHead(img, 11, headY, 1, "strain")
    drawSleeve(img, 8, robeY+1, 0, "left")
    drawSleeve(img, 24, robeY+1, 0, "right")
    drawFan(img, 26, robeY+2, 0)
    drawHand(img, 27, robeY+3)
  elseif f == 1 then
    -- 蓄力
    local headY = 9; local robeY = 18; local shoeY = 29
    drawRobe(img, 9, robeY, 14, 12, 3)
    drawShoe(img, 11, shoeY, 1)
    drawShoe(img, 19, shoeY, 1)
    drawTopknot(img, 15, headY-4)
    drawHead(img, 10, headY, 1, "strain")
    drawSleeve(img, 7, robeY, 0, "left")
    drawSleeve(img, 23, robeY, 0, "right")
    -- 双臂蓄力后展
    drawSleeve(img, 7, robeY, 4, "left")
    drawSleeve(img, 23, robeY, 4, "right")
  elseif f == 2 then
    -- 起跳
    local headY = 3; local robeY = 12; local shoeY = 27
    drawRobe(img, 10, robeY, 12, 16, 0)
    drawShoe(img, 12, shoeY, 1)
    drawShoe(img, 18, shoeY, 1)
    drawTopknot(img, 16, headY-4)
    drawHead(img, 11, headY, 1, "strain")
    -- 双臂上举
    drawSleeve(img, 8, robeY+2, 3, "left")
    drawSleeve(img, 22, robeY+2, 3, "right")
    -- 地面冲击波
    px(img, 8, 30, I.FX_GLOW)
    px(img, 24, 30, I.FX_GLOW)
    px(img, 6, 29, I.FX_GLOW)
    px(img, 26, 29, I.FX_GLOW)
  elseif f == 3 then
    -- 上升
    local headY = 2; local robeY = 11; local shoeY = 26
    drawRobe(img, 10, robeY, 12, 16, 2)
    drawShoe(img, 13, shoeY, 1)
    drawShoe(img, 19, shoeY, 1)
    drawTopknot(img, 16, headY-4)
    drawHead(img, 11, headY, 1, "calm")
    drawSleeve(img, 7, robeY+2, 3, "left")
    drawSleeve(img, 23, robeY+2, 2, "right")
    drawFan(img, 27, robeY-1, 1)
    drawHand(img, 28, robeY+1)
  elseif f == 4 then
    -- 滞空
    local headY = 1; local robeY = 10; local shoeY = 25
    drawRobe(img, 10, robeY, 12, 16, 3)
    drawShoe(img, 13, shoeY, 1)
    drawShoe(img, 19, shoeY, 1)
    drawTopknot(img, 16, headY-4)
    drawHead(img, 11, headY, 1, "calm")
    drawSleeve(img, 6, robeY+2, 2, "left")
    drawSleeve(img, 23, robeY+2, 2, "right")
    drawFan(img, 27, robeY-1, 2)
    drawHand(img, 28, robeY+1)
    -- 滞空墨气
    for i = 0, 3 do
      px(img, 4 + i*3, shoeY+2, I.FX_GLOW)
      px(img, 5 + i*3, shoeY+3, I.FX_INK)
    end
  elseif f == 5 then
    -- 下落
    local headY = 3; local robeY = 12; local shoeY = 27
    drawRobe(img, 10, robeY, 12, 16, 1)
    drawShoe(img, 12, shoeY, 1)
    drawShoe(img, 18, shoeY, 1)
    drawTopknot(img, 16, headY-4)
    drawHead(img, 11, headY, 1, "calm")
    drawSleeve(img, 7, robeY+2, 4, "left")
    drawSleeve(img, 23, robeY+2, 1, "right")
    drawFan(img, 26, robeY, 0)
    drawHand(img, 27, robeY+2)
  elseif f == 6 then
    -- 着陆
    local headY = 8; local robeY = 17; local shoeY = 28
    drawRobe(img, 9, robeY, 14, 12, 3)
    drawShoe(img, 11, shoeY, 1)
    drawShoe(img, 21, shoeY, 1)
    drawTopknot(img, 15, headY-4)
    drawHead(img, 10, headY, 1, "strain")
    drawSleeve(img, 6, robeY+1, 0, "left")
    drawSleeve(img, 23, robeY+1, 0, "right")
    -- 落地灰尘
    for i = 0, 5 do
      px(img, 6+i*4, 30, I.FX_GLOW)
      px(img, 7+i*4, 31, I.FX_GLOW)
    end
  else
    -- 恢复
    return idleFrame(0)
  end
  return img
end

-- ------ DASH / 冲刺 (6帧) ------
local function dashFrame(f)
  local img = Image(W, H, ColorMode.INDEXED)
  -- f: 0..5
  local shiftX = f * 2
  local headY = 5
  local robeY = 14
  local shoeY = 28

  -- 残影
  for i = 1, math.min(f, 3) do
    local ox = -i * 4
    fill(img, 10+ox, robeY, 12, 12, I.FX_GLOW)
    fill(img, 11+ox, headY, 10, 8, I.FX_GLOW)
    -- 残影描边
    box(img, 10+ox, robeY, 12, 12, I.FX_INK)
    box(img, 11+ox, headY, 10, 8, I.FX_INK)
  end

  drawRobe(img, 10+shiftX, robeY, 12, 14, f)
  drawShoe(img, 14+shiftX, shoeY, 1)
  drawShoe(img, 20+shiftX, shoeY, 1)
  drawTopknot(img, 16+shiftX, headY-4)
  drawHead(img, 11+shiftX, headY, 1, "strain")

  -- 前倾冲刺姿势：右袖前展，左袖后拖
  drawSleeve(img, 8+shiftX, robeY+2, 4, "left")
  drawSleeve(img, 22+shiftX, robeY, 2, "right")
  drawFan(img, 28+shiftX, robeY-4, 2)
  drawHand(img, 29+shiftX, robeY)

  -- 墨迹速度线
  for i = 0, 4 do
    px(img, 2+i*2, 8+i*3, I.FX_INK)
    px(img, 3+i*2, 8+i*3, I.FX_GLOW)
  end

  return img
end

-- ------ WALL_CLIMB / 墙攀 (8帧) ------
local function wallClimbFrame(f)
  local img = Image(W, H, ColorMode.INDEXED)
  -- f: 0..7 攀爬循环
  local bob = f % 2
  local headY = 5 + bob
  local robeY = 14 + bob
  local shoeY = 28 + bob

  -- 墙壁（右侧）
  fill(img, 24, 0, 8, H, I.TRIM_DK)
  fill(img, 25, 0, 7, H, I.TRIM_BL)
  for j = 0, H-1, 4 do
    px(img, 24, j, I.OUTLINE)
  end

  -- 角色：面向墙壁
  drawRobe(img, 11, robeY, 12, 14, 0)
  drawTopknot(img, 16, headY-4)
  drawHead(img, 11, headY, -1, "strain")

  -- 手臂：交替抓墙
  if f % 2 == 0 then
    -- 右手在上
    drawSleeve(img, 20, robeY-2, 2, "right")
    drawHand(img, 22, robeY-4)
    drawSleeve(img, 8, robeY+2, 0, "left")
  else
    -- 左手在上
    drawSleeve(img, 20, robeY+2, 0, "right")
    drawSleeve(img, 8, robeY-2, 2, "left")
    drawHand(img, 7, robeY-4)
  end

  -- 脚：蹬墙
  drawShoe(img, 19, shoeY - (f%2), 1)
  drawShoe(img, 19, shoeY - 3 + (f%2), 1)

  -- 攀爬墨迹
  px(img, 22, robeY-5, I.FX_INK)
  px(img, 23, robeY-3, I.FX_INK)

  return img
end

-- ------ ATTACK / 攻击 (10帧) ------
local function attackFrame(f)
  local img = Image(W, H, ColorMode.INDEXED)
  -- f: 0=起势, 1=蓄力1, 2=蓄力2, 3=蓄力满,
  --    4=挥扇1, 5=挥扇2, 6=击中, 7=余势1, 8=余势2, 9=收势
  local headY = 5
  local robeY = 14
  local shoeY = 28

  drawRobe(img, 10, robeY, 12, 14, 0)
  drawShoe(img, 12, shoeY, 1)
  drawShoe(img, 18, shoeY, 1)

  if f <= 3 then
    -- 蓄力阶段
    drawTopknot(img, 16, headY-4)
    drawHead(img, 11, headY, 1, "strain")
    drawSleeve(img, 8, robeY+2, 0, "left")

    if f == 0 then
      drawSleeve(img, 22, robeY+2, 1, "right")
      drawFan(img, 25, robeY, 0)
      drawHand(img, 27, robeY+2)
    elseif f == 1 then
      drawSleeve(img, 22, robeY, 2, "right")
      drawFan(img, 27, robeY-2, 1)
      drawHand(img, 29, robeY)
      -- 起墨
      px(img, 29, robeY-3, I.FX_GLOW)
    elseif f == 2 then
      drawSleeve(img, 22, robeY-2, 3, "right")
      drawFan(img, 27, robeY-5, 1)
      drawHand(img, 29, robeY-3)
      -- 蓄墨
      fill(img, 28, robeY-6, 3, 3, I.FX_GLOW)
      px(img, 29, robeY-7, I.FX_INK)
    else -- f == 3
      drawSleeve(img, 22, robeY-2, 3, "right")
      drawFan(img, 27, robeY-5, 1)
      drawHand(img, 29, robeY-3)
      -- 满蓄力墨圈
      fill(img, 27, robeY-7, 5, 5, I.FX_GLOW)
      box(img, 27, robeY-7, 5, 5, I.FX_INK)
      px(img, 29, robeY-5, I.FX_WHITE)
    end
  else
    -- 挥击阶段
    drawTopknot(img, 16, headY-4)
    drawHead(img, 11, headY, 1, "calm")

    if f == 4 then
      -- 挥扇下劈
      drawSleeve(img, 8, robeY+2, 4, "left")
      drawSleeve(img, 22, robeY-1, 2, "right")
      drawFan(img, 26, robeY-1, 2)
      drawHand(img, 28, robeY+1)
      -- 墨弧
      for i = 0, 4 do
        px(img, 28+i, robeY-2+i, I.FX_INK)
        px(img, 28+i, robeY-1+i, I.FX_GLOW)
      end
    elseif f == 5 then
      drawSleeve(img, 8, robeY+2, 4, "left")
      drawSleeve(img, 22, robeY+1, 2, "right")
      drawFan(img, 26, robeY, 2)
      drawHand(img, 28, robeY+3)
      -- 更大墨弧
      for i = 0, 6 do
        px(img, 28+i, robeY-4+i, I.FX_INK)
        px(img, 28+i, robeY-3+i, I.FX_GLOW)
        px(img, 29+i, robeY-4+i, I.FX_GLOW)
      end
    elseif f == 6 then
      -- 击中！墨爆
      drawSleeve(img, 8, robeY+2, 0, "left")
      drawSleeve(img, 22, robeY+2, 1, "right")
      drawFan(img, 26, robeY+2, 2)
      drawHand(img, 28, robeY+4)
      -- 墨爆效果
      fill(img, 27, robeY-6, 4, 3, I.FX_INK)
      fill(img, 26, robeY-3, 6, 3, I.FX_INK)
      fill(img, 28, robeY-4, 4, 4, I.FX_WHITE)
      -- 飞溅墨点
      for i = 0, 6 do
        local sx = 26 + math.floor(i * 1.5)
        local sy = robeY - 7 - (i % 3)
        px(img, sx, sy, I.FX_INK)
      end
      -- 冲击波
      px(img, 30, robeY-8, I.FX_GLOW)
      px(img, 31, robeY-2, I.FX_GLOW)
      px(img, 28, robeY+5, I.FX_GLOW)
    elseif f == 7 then
      drawSleeve(img, 8, robeY+2, 0, "left")
      drawSleeve(img, 22, robeY+3, 1, "right")
      drawFan(img, 26, robeY+4, 1)
      drawHand(img, 28, robeY+5)
      -- 残余墨迹
      px(img, 29, robeY-3, I.FX_INK)
      px(img, 30, robeY-1, I.FX_INK)
      px(img, 28, robeY+1, I.FX_GLOW)
    elseif f == 8 then
      drawSleeve(img, 8, robeY+2, 0, "left")
      drawSleeve(img, 22, robeY+3, 0, "right")
      drawFan(img, 26, robeY+4, 0)
      drawHand(img, 28, robeY+5)
      -- 渐散墨点
      px(img, 30, robeY-2, I.FX_INK)
      px(img, 29, robeY, I.FX_GLOW)
    else -- f == 9
      drawSleeve(img, 8, robeY+2, 0, "left")
      drawSleeve(img, 22, robeY+2, 1, "right")
      drawFan(img, 26, robeY, 1)
      drawHand(img, 28, robeY+2)
    end
  end
  return img
end

-- ------ DEATH / 死亡 (8帧) ------
local function deathFrame(f)
  local img = Image(W, H, ColorMode.INDEXED)
  -- f: 0=正常, 1=受击, 2=摇晃, 3=跪倒, 4=倒下,
  --    5=消散1, 6=消散2, 7=墨迹化

  if f == 0 then
    -- 正常站立但受伤
    local headY = 5; local robeY = 14; local shoeY = 28
    drawRobe(img, 10, robeY, 12, 14, 0)
    drawShoe(img, 12, shoeY, 1)
    drawShoe(img, 18, shoeY, 1)
    drawTopknot(img, 16, headY-4)
    drawHead(img, 11, headY, 1, "hurt")
    drawSleeve(img, 8, robeY+2, 0, "left")
    drawSleeve(img, 22, robeY+2, 0, "right")
    drawFan(img, 26, robeY, 0)
    drawHand(img, 27, robeY+2)
  elseif f == 1 then
    -- 受击后退
    local headY = 5; local robeY = 14; local shoeY = 28
    drawRobe(img, 11, robeY, 12, 14, 1)
    drawShoe(img, 13, shoeY, 1)
    drawShoe(img, 19, shoeY, 1)
    drawTopknot(img, 17, headY-4)
    drawHead(img, 12, headY, 1, "hurt")
    drawSleeve(img, 9, robeY+2, 4, "left")
    drawSleeve(img, 23, robeY+2, 4, "right")
    -- 受击特效
    for i = 0, 3 do
      px(img, 7-i, robeY+i*2, I.SASH_RD)
      px(img, 8-i, robeY+1+i*2, I.SASH_RD)
    end
  elseif f == 2 then
    -- 摇晃
    local headY = 6; local robeY = 15; local shoeY = 28
    drawRobe(img, 9, robeY, 14, 13, 2)
    drawShoe(img, 11, shoeY, 1)
    drawShoe(img, 21, shoeY, 1)
    drawTopknot(img, 15, headY-4)
    drawHead(img, 10, headY, -1, "hurt")
    drawSleeve(img, 6, robeY+2, 0, "left")
    drawSleeve(img, 23, robeY+2, 0, "right")
  elseif f == 3 then
    -- 跪倒
    local headY = 12; local robeY = 18; local shoeY = 28
    drawRobe(img, 10, robeY, 12, 10, 0)
    drawShoe(img, 14, shoeY, 1)
    drawShoe(img, 20, shoeY, 1)
    drawTopknot(img, 16, headY-4)
    drawHead(img, 11, headY, 1, "hurt")
    drawSleeve(img, 8, robeY+1, 0, "left")
    drawSleeve(img, 22, robeY+1, 0, "right")
    -- 落扇
    drawFan(img, 2, shoeY-2, 0)
  elseif f == 4 then
    -- 倒下
    fill(img, 6, 22, 20, 6, I.ROBE_WHT)
    fill(img, 7, 23, 18, 4, I.ROBE_CRM)
    box(img, 6, 22, 20, 6, I.OUTLINE)
    hline(img, 6, 22, 20, I.TRIM_BL)
    -- 头倒在一边
    fill(img, 22, 20, 8, 7, I.SKIN_LT)
    box(img, 22, 20, 8, 7, I.OUTLINE)
    px(img, 25, 23, I.EYE); px(img, 27, 23, I.EYE)
    vline(img, 24, 26, 3, I.BEARD)
    vline(img, 26, 26, 3, I.BEARD)
    -- 发髻散开
    fill(img, 22, 18, 6, 3, I.HAIR_BLK)
    -- 折扇落地
    drawFan(img, 2, 26, 0)
  elseif f == 5 then
    -- 消散1：身体开始化为墨迹
    fill(img, 8, 24, 16, 4, I.ROBE_CRM)
    fill(img, 8, 24, 16, 2, I.ROBE_WHT)
    box(img, 8, 24, 16, 4, I.OUTLINE)
    -- 头部半透明化
    fill(img, 22, 20, 8, 7, I.FX_GLOW)
    box(img, 22, 20, 8, 7, I.FX_INK)
    -- 上升墨点
    for i = 0, 6 do
      px(img, 10+i*2, 18-i, I.FX_INK)
      px(img, 11+i*2, 16-i, I.FX_GLOW)
    end
  elseif f == 6 then
    -- 消散2：更多墨迹
    fill(img, 12, 26, 8, 2, I.FX_INK)
    box(img, 12, 26, 8, 2, I.OUTLINE)
    -- 大量上升墨点
    for i = 0, 8 do
      px(img, 8+i*2, 12-i, I.FX_INK)
      px(img, 9+i*2, 10-i, I.FX_GLOW)
    end
    -- 半透明头部轮廓
    fill(img, 18, 14, 6, 5, I.FX_GLOW)
    box(img, 18, 14, 6, 5, I.FX_INK)
  else -- f == 7
    -- 完全化为墨迹
    -- 地面墨迹
    fill(img, 10, 28, 12, 2, I.FX_INK)
    px(img, 9, 29, I.FX_INK)
    px(img, 23, 29, I.FX_INK)
    -- 灵魂上升（墨人形轮廓）
    fill(img, 14, 6, 4, 8, I.FX_GLOW)
    fill(img, 15, 4, 2, 3, I.FX_GLOW)
    box(img, 14, 6, 4, 8, I.FX_INK)
    box(img, 15, 4, 2, 3, I.FX_INK)
    -- 眼
    px(img, 15, 5, I.EYE)
    px(img, 16, 5, I.EYE)
    -- 飘散墨点
    for i = 0, 10 do
      px(img, 6+i*2, 2+(i%3), I.FX_INK)
      px(img, 7+i*2, 1+(i%4), I.FX_GLOW)
    end
  end
  return img
end

-- ------ RESPAWN / 重生 (6帧) ------
local function respawnFrame(f)
  local img = Image(W, H, ColorMode.INDEXED)
  -- f: 0=墨点汇聚, 1=漩涡, 2=凝聚下部, 3=形成躯干,
  --    4=完整但发光, 5=正常站立

  if f == 0 then
    -- 墨点从四周汇聚
    for i = 0, 12 do
      local ang = i * 0.52
      local r = 14
      local x = 16 + math.floor(r * math.cos(ang))
      local y = 16 + math.floor(r * math.sin(ang) * 0.7)
      px(img, x, y, I.FX_INK)
      px(img, x+1, y, I.FX_GLOW)
    end
    -- 中心亮点
    px(img, 15, 15, I.FX_GLOW)
    px(img, 16, 15, I.FX_WHITE)
    px(img, 15, 16, I.FX_WHITE)
    px(img, 16, 16, I.FX_GLOW)
  elseif f == 1 then
    -- 漩涡收拢
    for i = 0, 16 do
      local ang = i * 0.4
      local r = 9
      local x = 16 + math.floor(r * math.cos(ang))
      local y = 16 + math.floor(r * math.sin(ang) * 0.7)
      px(img, x, y, I.FX_INK)
      if i % 2 == 0 then px(img, x+1, y, I.FX_GLOW) end
    end
    -- 中心更亮
    fill(img, 14, 14, 4, 4, I.FX_GLOW)
    fill(img, 15, 15, 2, 2, I.FX_WHITE)
  elseif f == 2 then
    -- 凝聚下半身（袍脚和鞋）
    -- 墨迹形态的长袍下部
    fill(img, 10, 22, 12, 6, I.ROBE_CRM)
    fill(img, 11, 23, 10, 4, I.ROBE_WHT)
    box(img, 10, 22, 12, 6, I.OUTLINE)
    drawShoe(img, 12, 28, 1)
    drawShoe(img, 18, 28, 1)
    -- 上半身还在凝聚
    fill(img, 12, 16, 8, 6, I.FX_GLOW)
    box(img, 12, 16, 8, 6, I.FX_INK)
    -- 上升墨线
    for i = 0, 4 do
      px(img, 14+i, 10-i, I.FX_INK)
      px(img, 15+i, 9-i, I.FX_GLOW)
    end
  elseif f == 3 then
    -- 形成躯干
    drawRobe(img, 10, 14, 12, 14, 0)
    drawShoe(img, 12, 28, 1)
    drawShoe(img, 18, 28, 1)
    -- 头部仍在凝聚
    fill(img, 12, 4, 8, 8, I.FX_GLOW)
    box(img, 12, 4, 8, 8, I.FX_INK)
    px(img, 15, 7, I.EYE)
    px(img, 17, 7, I.EYE)
    -- 袖子
    drawSleeve(img, 8, 16, 0, "left")
    drawSleeve(img, 22, 16, 0, "right")
  elseif f == 4 then
    -- 完整形态但发光
    drawRobe(img, 10, 14, 12, 14, 0)
    drawShoe(img, 12, 28, 1)
    drawShoe(img, 18, 28, 1)
    drawTopknot(img, 16, 1)
    drawHead(img, 11, 5, 1, "calm")
    drawSleeve(img, 8, 16, 0, "left")
    drawSleeve(img, 22, 16, 1, "right")
    drawFan(img, 26, 14, 1)
    drawHand(img, 27, 16)
    -- 全身发光
    for i = 0, 3 do
      px(img, 6+i*6, 3, I.FX_GLOW)
      px(img, 7+i*6, 31, I.FX_GLOW)
      px(img, 2, 8+i*6, I.FX_GLOW)
      px(img, 29, 8+i*6, I.FX_GLOW)
    end
  else -- f == 5
    -- 正常站立（与idle首帧一致）
    return idleFrame(0)
  end
  return img
end

-- ========== 构建精灵 ==========
sprite:deleteCel(sprite.cels[1])
sprite:deleteFrame(1)

local function addFrame(drawFn, dur)
  local img = drawFn()
  local frame = sprite:newEmptyFrame()
  frame.duration = dur / 1000.0
  sprite:newCel(sprite.layers[1], frame, img, Point(0, 0))
  return frame
end

-- 1. IDLE (6帧)
local s = #sprite.frames + 1
for i = 0, 5 do addFrame(function() return idleFrame(i) end, 200) end
sprite:newTag(s, #sprite.frames).name = "idle"

-- 2. MOVE (8帧)
s = #sprite.frames + 1
for i = 0, 7 do addFrame(function() return moveFrame(i) end, 100) end
sprite:newTag(s, #sprite.frames).name = "move"

-- 3. JUMP (8帧)
s = #sprite.frames + 1
for i = 0, 7 do addFrame(function() return jumpFrame(i) end, 100) end
sprite:newTag(s, #sprite.frames).name = "jump"

-- 4. DASH (6帧)
s = #sprite.frames + 1
for i = 0, 5 do addFrame(function() return dashFrame(i) end, 70) end
sprite:newTag(s, #sprite.frames).name = "dash"

-- 5. WALL_CLIMB (8帧)
s = #sprite.frames + 1
for i = 0, 7 do addFrame(function() return wallClimbFrame(i) end, 130) end
sprite:newTag(s, #sprite.frames).name = "wall_climb"

-- 6. ATTACK (10帧)
s = #sprite.frames + 1
for i = 0, 9 do addFrame(function() return attackFrame(i) end, 80) end
sprite:newTag(s, #sprite.frames).name = "attack"

-- 7. DEATH (8帧)
s = #sprite.frames + 1
for i = 0, 7 do addFrame(function() return deathFrame(i) end, 250) end
local dt = sprite:newTag(s, #sprite.frames)
dt.name = "death"
dt.aniDir = AniDir.FORWARD

-- 8. RESPAWN (6帧)
s = #sprite.frames + 1
for i = 0, 5 do addFrame(function() return respawnFrame(i) end, 200) end
local rt = sprite:newTag(s, #sprite.frames)
rt.name = "respawn"
rt.aniDir = AniDir.FORWARD

sprite.layers[1].name = "scholar"

sprite:saveAs("scholar_hero.aseprite")
print("Saved: scholar_hero.aseprite (" .. #sprite.frames .. " frames)")
