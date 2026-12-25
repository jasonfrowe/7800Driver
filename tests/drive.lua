-- Drives the game for tests/drive.py: presses the paddle's button and turns its wheel, by moving where "straight on" is
-- (wcentre), as this MAME's scripts can't turn a paddle. It sees what a player does: the bend ahead, its place, the cars.
-- BOT_SYMS: name=address pairs. BOT_OUT: the log. BOT_SNAPS: frames to picture. BOT_FRAMES: when to stop. BOT_STAGE: the first, 0-4
local A = {}
for k, v in os.getenv("BOT_SYMS"):gmatch("([%w_]+)=(%w+)") do A[k] = tonumber(v, 16) end
local out = io.open(os.getenv("BOT_OUT"), "w")
local snaps, last = {}, tonumber(os.getenv("BOT_FRAMES"))
for f in (os.getenv("BOT_SNAPS") or ""):gmatch("%d+") do snaps[tonumber(f)] = true end
local first = tonumber(os.getenv("BOT_STAGE") or "0")
local start = tonumber(os.getenv("BOT_START") or "150")
local mem = manager:machine().devices[":maincpu"].spaces["program"]
local gas, snap
for _, port in pairs(manager:machine():ioport().ports) do
  for name, field in pairs(port.fields) do if name == "P1 Button 1" then gas = field end end
end
local r = function(n, o) return mem:read_u8(A[n] + (o or 0)) end
local s8 = function(v) return v > 127 and v - 256 or v end
local s16 = function(lo, hi) local v = lo + 256 * hi; return v > 32767 and v - 65536 or v end
local lanes, to = 0, {}
-- after a gate, once the next stage is all there: is the cartridge's RAM what's in that stage's file? (BOT_GEN: where they are)
local function whole(stage)
  local h = io.open(string.format("%s/stage%d.bin", os.getenv("BOT_GEN"), stage + 1), "rb")
  local b, bad = h:read("*a"), 0
  h:close()
  local function same(at, from, n) for i = 0, n - 1 do if mem:read_u8(at + i) ~= b:byte(from + i + 1) then bad = bad + 1 end end end
  same(0x5E00, 0, 0x2200) same(A.lut_lo, 0x2000, 320) same(A.info, 0x2140, 64) same(A.sections, 0x2180, 128)
  return bad
end
local phase, wrong = 0, 0
local lap = tonumber(os.getenv("BOT_ROUND") or "0")
local pv, pc, seen, hand, off = 0, 0, {}, 0, 0
local f, was, wstage, crashes, bumps, dma, over = 0, -1, -1, 0, 0, 0, 0
emu.register_frame_done(function()
  f = f + 1
  local o = manager:machine():outputs()
  dma = math.max(dma, o:get_value("maria_peak")); over = over + o:get_value("maria_over")
  if snaps[f] then manager:machine().screens[":screen"]:snapshot() end
  local st, stage = r("state"), r("stage")
  if phase ~= 0 and r("ph") == 0 and st == 2 then wrong = wrong + whole(stage) end
  phase = r("ph")
  if f == start - 1 and first > 0 then mem:write_u8(A.first, first) end
  if st ~= was or stage ~= wstage or f == last then
    out:write(string.format("%d state %d stage %d timer %d score %d0 late %d crashes %d bumps %d off %d lanes %d pics %d dma %d over %d speed %d seg %d bonus %d pval %d haspad %d wrong %d\n", f, st, stage, r("timer"), r("score") + 256 * r("score", 1),
      r("late") + 256 * r("late", 1), crashes, bumps, off, lanes, r("pics") + 256 * r("pics", 1), dma, over, r("speed", 1), r("pos", 2) + 256 * r("pos", 3) - r("gate_was"), r("bonus"), r("pval"), r("haspad"), wrong))
    out:flush()
    was, wstage, dma, over = st, stage, 0, 0
  end
  if st == 0 or st == 4 then
    gas:set_value((f >= start and f % 40 < 6) and 1 or 0)
  elseif st == 2 then
    if lap > 0 then mem:write_u8(A.round, lap); lap = 0 end
    local px = s16(r("px", 1), r("px", 2))
    local seg = r("pos", 2)
    local v = r("speed", 1)
    -- a lane without a car just ahead, as near as may be
    local see = math.min(9, r("far_k") - A.HIDE)            -- in fog it sees no more than we do
    local best, bestc = 0, 1e9
    for _, lane in ipairs({-58, 0, 58}) do
      local c = math.abs(lane - px) + math.abs(lane) * .1
      for i = 0, r("cars") do
        local h = s8(r("car_h", i))
        if h >= 0 and h < see and math.abs(s8(r("car_x", i)) - lane) < 56 then c = c + 900 / (h + 1) end
      end
      if c < bestc then best, bestc = lane, c end
    end
    local curve = s16(mem:read_u8(A.t_cl + (seg + 1) % 256), mem:read_u8(A.t_ch + (seg + 1) % 256))
    local how, GRIP = os.getenv("BOT_HOW"), 256
    -- what holds the car in this bend, in the wheel's units
    local GAIN, PUSH = tonumber(os.getenv("BOT_GAIN") or "3"), tonumber(os.getenv("BOT_PUSH") or "0.1875")
    local push = function(c, v)                             -- pixels a step, in 1/256
      local d = math.abs(c) * (2 * v * v / 32 * PUSH) / 256
      if d > GRIP then d = d + 8 * (d - GRIP) end
      return c < 0 and -d or d
    end
    local hold = push(curve, v) / 256 * 512 / math.max(v, 4)
    local bend = 0                                          -- the worst of what's in sight
    for i = 1, 14 do bend = math.max(bend, math.abs(s16(mem:read_u8(A.t_cl + (seg + i) % 256), mem:read_u8(A.t_ch + (seg + i) % 256)))) end
    local lift = how ~= "flat" and v > math.sqrt(1.1 * GRIP * 256 / math.max(bend, 1) * 32 / (2 * PUSH))
    local steer = hold + (best - px) * 1.4
    if os.getenv("BOT_HANDS") == "good" then                -- a good player: looks further for a way through, and lifts off rather than hit
      local bc = 1e9
      for _, lane in ipairs({-62, -31, 0, 31, 62}) do
        local c = math.abs(lane - px) * .5
        for i = 0, r("cars") do
          local h = s8(r("car_h", i))
          local x, t = s8(r("car_x", i)), s8(r("car_to", i))
          if h >= 0 and h < see and math.min(math.abs(x - lane), math.abs(t - lane)) < 46 then c = c + 900 / (h + 1) end
        end
        if c < bc then best, bc = lane, c end
      end
      steer = hold + (best - px) * 1.6
      for i = 0, r("cars") do
        local h = s8(r("car_h", i))
        if h >= 0 and h < 2 and math.abs(s8(r("car_x", i)) - px) < 44 and r("car_vh", i) < v then lift = true end
      end
    end
    if how == "clear" then for i = 0, 8 do mem:write_u8(A.car_h + i, 20) end; steer = hold - px * 1.4 end
    if how == "ram" then                                    -- after the nearest car
      local near = 99
      for i = 0, r("cars") do
        local h = s8(r("car_h", i))
        if h >= 0 and h < near then near = h; steer = hold + (s8(r("car_x", i)) - px) * 1.4 end
      end
    end
    if os.getenv("BOT_HANDS") == "human" then               -- it only half expects the bend, sees 9 frames late, and turns 2 lines a frame
      steer = hold * .5 + (best - px) * 1.1
      table.insert(seen, steer)
      steer = #seen > 9 and table.remove(seen, 1) or 0
      local d = math.max(-2 * GAIN, math.min(2 * GAIN, math.max(-64, math.min(64, steer)) - hand))
      hand = hand + d
      steer = hand
    end
    if how == "off" then steer = 64 end                      -- off the road
    if r("offr") > 0 then off = off + 1 end
    for i = 0, r("cars") do                                         -- cars that change lanes in sight
      local t, h = r("car_to", i), s8(r("car_h", i))
      if to[i] and t ~= to[i] and h >= 1 and h < 9 then lanes = lanes + 1 end
      to[i] = t
    end
    if r("hurt") > pv then bumps = bumps + 1 end
    pv = r("hurt")
    steer = math.max(-64, math.min(64, steer))
    if first >= 0 then mem:write_u8(A.wcentre, math.floor(r("pval") + steer / GAIN + .5) % 256) end
    gas:set_value(lift and 0 or 1)
    if r("crash") > pc then crashes = crashes + 1 end
    pc = r("crash")
  else
    gas:set_value(0)
  end
  if f >= last then out:close(); manager:machine():exit() end
end)
