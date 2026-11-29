-- Heater Snow Melt 2.0 for Ski-E-O
--
-- The game's snow simulation melts snow wherever its heat map
-- (SnowHeatSubsystem.SnowHeatRT, 512x512, spanning the whole landscape)
-- holds heat. Heaters and fire pits are supposed to write into it, but in
-- this build nothing does, so they never melt anything. This mod draws a
-- heat disc for each warmth source into that map.
--
-- Mapping (confirmed against heated paths on Lake Louise):
--   u = (X - landscapeMinX) / landscapeSize,  v = (Y - landscapeMinY) / landscapeSize

------------------------------------------------------------------ TUNING
local STRENGTH = 1.5              -- heat at the centre (1.0 already melts quickly; lower = slower)
-- Melt circle as a fraction of each source's warmth circle
local HEATER_RADIUS_FRACTION = 1   -- propane heaters
local FIREPIT_RADIUS_FRACTION = 0.5  -- fire pits (their warmth circle is larger)
local OTHER_RADIUS_FRACTION = 1    -- any other warmth source
local INCLUDE_FIRE_PITS = true    -- fire pits and other warmth sources, not just propane heaters
local ONLY_WHEN_ACTIVE = true     -- skip sources the game has switched off
local REFRESH_MS = 1500           -- how often to check for changes
local FORCE_REDRAW_SECONDS = 20   -- redraw even without changes (covers map reloads)
-- Ring profile from outside in: { radius fraction, heat fraction }
local RINGS = { { 1.00, 0.35 }, { 0.90, 0.55 }, { 0.80, 0.75 }, { 0.70, 0.90 }, { 0.60, 1.00 } }
-------------------------------------------------------------------------

local MOD = "HeaterSnowMelt"
local liveKey = "SkiEOMods.enabled." .. MOD
local WARMTH = 0 -- EAoEEffectKind::Warmth

local function log(m) print("[" .. MOD .. "] " .. tostring(m) .. "\n") end
local function safe(f) local ok, r = pcall(f) if ok then return r end return nil end
local function valid(o) return o ~= nil and safe(function() return o:IsValid() end) == true end

local UEHelpers = require("UEHelpers")
local KRL = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")

local mapping            -- { minX, minY, size }
local lastSignature = ""
local lastRT = nil
local lastDraw = 0
local weDrewSomething = false
local lastModState = true
local reported = {}

local function reportOnce(key, msg)
    if not reported[key] then reported[key] = true log(msg) end
end

local function landscapeMapping()
    local land = FindFirstOf("Landscape")
    if valid(land) then
        local o, e = {}, {}
        pcall(function() land:GetActorBounds(false, o, e, false) end)
        if type(e.X) == "number" and e.X > 0 and type(o.X) == "number" then
            local size = math.max(e.X, e.Y) * 2
            return { minX = o.X - size / 2, minY = o.Y - size / 2, size = size }
        end
    end
    return nil
end

local function heatRT()
    local hs = FindFirstOf("SnowHeatSubsystem")
    return valid(hs) and safe(function() return hs.SnowHeatRT end) or nil
end

-- Collect warmth sources: { x, y, radiusCm }
local function collectSources()
    local list = {}
    local seen = {}
    local function add(fx, owner)
        if not valid(fx) or not valid(owner) then return end
        local addr = safe(function() return fx:GetAddress() end)
        if addr == nil or seen[addr] then return end
        seen[addr] = true
        if safe(function() return owner.bIsPreview end) == true then return end
        if safe(function() return fx.EffectKind end) ~= WARMTH then return end
        if ONLY_WHEN_ACTIVE and safe(function() return fx:IsEffectActive() end) == false then return end
        local r = safe(function() return fx.EffectRadius end)
        local loc = safe(function() return owner:K2_GetActorLocation() end)
        if type(r) == "number" and r > 0 and loc then
            local cls = safe(function() return owner:GetClass():GetFName():ToString() end) or ""
            local frac = OTHER_RADIUS_FRACTION
            if cls:find("PropaneHeater", 1, true) then frac = HEATER_RADIUS_FRACTION
            elseif cls:find("FirePit", 1, true) then frac = FIREPIT_RADIUS_FRACTION end
            list[#list + 1] = { x = loc.X, y = loc.Y, r = r * frac }
        end
    end

    for _, heater in ipairs(FindAllOf("BP_PropaneHeater_C") or {}) do
        add(safe(function() return heater.AoEEffect end), heater)
    end
    if INCLUDE_FIRE_PITS then
        local reg = FindFirstOf("PlaceableRegistrySubsystem")
        local sources = valid(reg) and safe(function() return reg.AoESources end)
        if sources then
            pcall(function()
                sources:ForEach(function(_, e)
                    local fx = e:get()
                    if valid(fx) then add(fx, safe(function() return fx:GetOwner() end)) end
                end)
            end)
        end
    end
    return list
end

local function signatureOf(list)
    local parts = {}
    for _, s in ipairs(list) do parts[#parts + 1] = string.format("%.0f,%.0f,%.0f", s.x, s.y, s.r) end
    table.sort(parts)
    return table.concat(parts, ";")
end

local function clearHeat(world, rt)
    pcall(function() KRL:ClearRenderTarget2D(world, rt, { R = 0, G = 0, B = 0, A = 1 }) end)
end

local function redraw(world, rt, list)
    local W = rt.SizeX or 512
    clearHeat(world, rt)
    if #list == 0 then return 0 end
    local canvasT, sizeT, ctxT = {}, {}, {}
    KRL:BeginDrawCanvasToRenderTarget(world, rt, canvasT, sizeT, ctxT)
    local canvas = canvasT.Canvas
    local drawn = 0
    if valid(canvas) then
        pcall(function()
            for _, s in ipairs(list) do
                local px = (s.x - mapping.minX) / mapping.size * W
                local py = (s.y - mapping.minY) / mapping.size * W
                local rpx = s.r / mapping.size * W
                for _, ring in ipairs(RINGS) do
                    local r = math.max(0.75, rpx * ring[1])
                    local v = STRENGTH * ring[2]
                    canvas:K2_DrawPolygon(nil, { X = px, Y = py }, { X = r, Y = r }, 24, { R = v, G = v, B = v, A = 1.0 })
                end
                drawn = drawn + 1
            end
        end)
    else
        reportOnce("nocanvas", "Could not get a canvas for the heat map")
    end
    pcall(function() KRL:EndDrawCanvasToRenderTarget(world, ctxT) end)
    return drawn
end

local function tick()
    local world = UEHelpers.GetWorld()
    local rt = heatRT()
    if not (valid(world) and valid(rt) and valid(KRL)) then return end
    mapping = mapping or landscapeMapping()
    if not mapping then reportOnce("nomap", "No landscape found yet") return end

    local list = collectSources()
    local sig = signatureOf(list)
    local rtAddr = safe(function() return rt:GetAddress() end)
    local now = os.clock()
    if sig == lastSignature and rtAddr == lastRT and (now - lastDraw) < FORCE_REDRAW_SECONDS then return end

    local changed = sig ~= lastSignature
    local n = redraw(world, rt, list)
    lastSignature, lastRT, lastDraw = sig, rtAddr, now
    weDrewSomething = n > 0
    if changed then log("Heat map updated: " .. n .. " warmth source(s) melting snow") end
end

if type(LoopInGameThreadWithDelay) ~= "function" then
    log("UE4SS with game-thread scheduling is required")
    return
end

ModRef:SetSharedVariable(liveKey, true)
ModRef.OnUnload = function()
    pcall(function()
        local world, rt = UEHelpers.GetWorld(), heatRT()
        if valid(world) and valid(rt) then clearHeat(world, rt) end
    end)
    ModRef:SetSharedVariable(liveKey, nil)
end

RegisterLoadMapPreHook(function()
    mapping = nil
    lastSignature, lastRT, lastDraw = "", nil, 0
end)

LoopInGameThreadWithDelay(REFRESH_MS, function()
    local active = ModRef:GetSharedVariable(liveKey) ~= false
    if active ~= lastModState then
        lastModState = active
        if active then
            lastSignature, lastRT, lastDraw = "", nil, 0
            log("Turned on from Mods menu")
        else
            pcall(function()
                local world, rt = UEHelpers.GetWorld(), heatRT()
                if valid(world) and valid(rt) then clearHeat(world, rt) end
            end)
            weDrewSomething = false
            log("Turned off from Mods menu (heat cleared)")
        end
    end
    if active then
        local ok, err = pcall(tick)
        if not ok then reportOnce("tickerr", "Error: " .. tostring(err)) end
    end
end)

log(string.format("Loaded. Heaters melt %.0f%%, fire pits %.0f%% of their warmth circle, strength %.2f.",
    HEATER_RADIUS_FRACTION * 100, FIREPIT_RADIUS_FRACTION * 100, STRENGTH))
