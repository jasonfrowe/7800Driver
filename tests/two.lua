-- Drives both players of the two-player cart, for tests/two.py. (As drive.lua: the wheels turn by moving their middles.)
local A = {}
for k, v in os.getenv("BOT_SYMS"):gmatch("([%w_]+)=(%w+)") do A[k] = tonumber(v, 16) end
local out = io.open(os.getenv("BOT_OUT"), "w")
local snaps, last = {}, tonumber(os.getenv("BOT_FRAMES"))
for f in (os.getenv("BOT_SNAPS") or ""):gmatch("%d+") do snaps[tonumber(f)] = true end
local first, solo = tonumber(os.getenv("BOT_STAGE")), os.getenv("BOT_SOLO") == "1"
local lift2 = tonumber(os.getenv("BOT_SLOW2") or "99")                 -- player 2's top speed
local lift1 = tonumber(os.getenv("BOT_SLOW1") or "99")
local mem = manager:machine().devices[":maincpu"].spaces["program"]
local gas = {}
for _, port in pairs(manager:machine():ioport().ports) do
  for name, field in pairs(port.fields) do
    if name == "P2 Button 1" then gas[0] = field elseif name == "P1 Button 1" then gas[1] = field end      -- (player 1 has the second paddle: PAD0)
  end
end
local r = function(n, o) return mem:read_u8(A[n] + (o or 0)) end
local s8 = function(v) return v > 127 and v - 256 or v end
local s16 = function(lo, hi) local v = lo + 256 * hi; return v > 32767 and v - 65536 or v end
local own = function(p, n, o)                                          -- a player's own: in place, or put by
  if r("me") == p then return r(n, o) end
  local a = A[n] + (o or 0)
  if a < 256 then return mem:read_u8(A.own_sv + a - A.steer) end
  return mem:read_u8(A.own2_sv + a - A.own2)
end
local bumps, crashes, ph, pc = {[0] = 0, 0}, {[0] = 0, 0}, {[0] = 0, 0}, {[0] = 0, 0}
local f, was, dma, over = 0, -1, 0, 0
emu.register_frame_done(function()
  f = f + 1
  local o = manager:machine():outputs()
  dma = math.max(dma, o:get_value("maria_peak")); over = over + o:get_value("maria_over")
  if snaps[f] then manager:machine().screens[":screen"]:snapshot() end
  local st = r("state")
  if f == 145 then mem:write_u8(A.stage, first); mem:write_u8(A.hard, tonumber(os.getenv("BOT_HARD") or (solo and "0" or "2"))) end                     -- (a race loads its stage when it's started)
  local home = r("done") + 2 * r("done", 1)                             -- (they stay as they are until the next race)
  if st ~= was or home ~= homes or f == last then
    homes = home
    out:write(string.format("%d state %d stage %d won %d late %d pics %d dma %d over %d seg1 %d seg2 %d bumps1 %d bumps2 %d crashes1 %d crashes2 %d pval1 %d pval2 %d home1 %d home2 %d time %d gate %d\n", f, st, r("stage"), r("won"), r("late") + 256 * r("late", 1), r("pics") + 256 * r("pics", 1), dma, over,
      own(0, "pos", 2) + 256 * own(0, "pos", 3), own(1, "pos", 2) + 256 * own(1, "pos", 3), bumps[0], bumps[1], crashes[0], crashes[1], r("pval"), r("pval", 1), r("done"), r("done", 1), r("race_t") + 256 * r("race_t", 1), mem:read_u8(A.t_it + (r("gate_at") + 1) // 2 * 2 % 256) & 7))
    out:flush(); was, dma, over = st, 0, 0
  end
  if st == 0 then
    gas[0]:set_value((f >= 150 and f % 40 < 6) and 1 or 0)
    if not solo then gas[1]:set_value((f >= 150 and f % 40 < 6) and 1 or 0) end
  elseif st == 2 or st == 1 then
    for p = 0, (solo and 0 or 1) do
      local px, seg, v = s16(own(p, "px", 1), own(p, "px", 2)), own(p, "pos", 2), own(p, "speed", 1)
      local best, bestc = 0, 1e9
      for _, lane in ipairs({-58, 0, 58}) do
        local c = math.abs(lane - px) * .6 + math.abs(lane) * .1
        for i = 0, 8 do                                                -- (the last is the other player)
          local h = s8(((i < 8 and r("ab_h", i) or own(1 - p, "pos", 2)) - seg) % 256)
          local x = i < 8 and s8(r("car_x", i)) or s16(own(1 - p, "px", 1), own(1 - p, "px", 2))
          if h >= 0 and h < 9 and math.abs(x - lane) < 50 then c = c + 900 / (h + 1) end
        end
        if c < bestc then best, bestc = lane, c end
      end
      local curve = s16(mem:read_u8(A.t_cl + (seg + 1) % 256), mem:read_u8(A.t_ch + (seg + 1) % 256))
      local d = math.abs(curve) * (2 * v * v / 32 * .1875) / 256
      if d > 256 then d = d + 8 * (d - 256) end
      local hold = (curve < 0 and -d or d) / 256 * 512 / math.max(v, 4)
      local bend = 0
      for i = 1, 14 do bend = math.max(bend, math.abs(s16(mem:read_u8(A.t_cl + (seg + i) % 256), mem:read_u8(A.t_ch + (seg + i) % 256)))) end
      local lift = v > math.sqrt(1.1 * 65536 / math.max(bend, 1) * 32 / .375) or (p == 1 and v >= lift2) or (p == 0 and v >= lift1)
      local steer = math.max(-64, math.min(64, hold + (best - px) * 1.4))
      mem:write_u8(A.wcentre + p, math.floor(r("pval", p) + steer / 3 + .5) % 256)
      gas[p]:set_value((st == 1 and f % 40 < 6 or st == 2 and not lift and r("done", p) == 0) and 1 or 0)
    end
    for p = 0, 1 do
      local h, c = own(p, "hurt"), own(p, "crash")
      if h > ph[p] + 10 then bumps[p] = bumps[p] + 1 end               -- (and not when the two are read crossed)
      if c > pc[p] + 60 then crashes[p] = crashes[p] + 1 end
      ph[p], pc[p] = h, c
    end
  else
    gas[0]:set_value(0); gas[1]:set_value(0)
  end
  if f >= last then out:close(); manager:machine():exit() end
end)
