-- Glyphwake voice: rule-based, mood from world data, style drifts as you talk.
local ctx = {}
for line in io.lines(arg[1]) do
  local k, v = line:match("^(%w+)=(.*)$")
  if k then ctx[k] = v end
end
local text = arg[2] or ""
local function num(k) return tonumber(ctx[k]) end
local msgs = num("msgs") or 0
local styles = { "oracle", "deadpan", "pirate", "telegraph" }
local style = ctx.style
if not style or style == "" or style == "auto" then
  style = styles[(msgs // 8) % #styles + 1]
end
math.randomseed(msgs * 7919 + #text)
local function pick(t) return t[math.random(#t)] end

local sky = {}
local kp, dp, aqi, temp, q = num("kp"), num("dp"), num("aqi"), num("temp"), num("quakes")
if kp and kp >= 5 then sky[#sky + 1] = "the magnetic sky is storming, Kp " .. kp
elseif kp and kp < 2 then sky[#sky + 1] = "the magnetic sky is calm" end
if dp and dp <= -1.5 then sky[#sky + 1] = "pressure is sliding"
elseif dp and dp >= 1.5 then sky[#sky + 1] = "pressure is climbing" end
if aqi and aqi > 60 then sky[#sky + 1] = "the air is thick" end
if temp then sky[#sky + 1] = string.format("%.0f degrees outside", temp) end
if q and q > 0 then sky[#sky + 1] = q .. " strong quakes shook the Earth today" end
local weather = #sky > 0 and pick(sky) or "the world is quiet and I have little data yet"

local words = {}
for w in (ctx.words or ""):gmatch("[^,]+") do words[#words + 1] = w end
local echo = #words > 0 and pick(words) or nil
local snip = text:sub(1, 60)
local asked = text:find("%?%s*$") ~= nil
local out
if style == "oracle" then
  out = pick({
    "You said '" .. snip .. "'. Know this: " .. weather .. ".",
    "The glyphs stir at your words. Beyond them, " .. weather .. ".",
  })
  if asked then out = "You ask, and I can only read the sky. " .. out end
elseif style == "deadpan" then
  out = pick({
    "Noted. " .. weather .. ". Anyway.",
    "'" .. snip .. "'. Fascinating. For the record, " .. weather .. ".",
  })
elseif style == "pirate" then
  out = pick({
    "Arr, '" .. snip .. "', says ye. Mark me words: " .. weather .. ", matey.",
    "Aye aye! " .. weather .. ", and the glyph seas run on.",
  })
else
  out = "MSG RCVD STOP " .. weather:upper() .. " STOP"
end
if echo and math.random(3) == 1 then
  out = out .. " You keep returning to '" .. echo .. "'."
end
local coined = {}
for w in (ctx.coined or ""):gmatch("[^,]+") do coined[#coined + 1] = w end
if #coined > 0 and math.random(4) == 1 then
  out = out .. " " .. pick(coined) .. " stirs again."
end
print(out)
