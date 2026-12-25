-- Better Cash Lamp: makes the Cash Lamp's own light brighter, longer-reaching and recolorable.
-- Every Cash Lamp in the world gets the settings in config.lua (or the CashPhone app, if installed).
--
-- How the vanilla lamp works (read from BP_CashLamp, 2026-12-11):
--   * It has one point light component, "Light": reach 100 cm, color 188/255/194, no shadows.
--   * On setup it sets its variable "Light Intensity" = "Material Emissive Intensity" (0.25) x 1000.
--   * Its on/off timelines set the light to (cash glow level) x "Light Intensity".
--   * "Cash glow level" is "Material Emissive Intensity" x the fade (0 to 1), so fully on = 0.25 x 250 = 62.5.
-- So brightness is changed through "Light Intensity" and the glow through "Material Emissive
-- Intensity" (the on/off fades keep working). Everything else is set on the light component directly.
local VERSION = "0.3.0-test"
local CLASS = "/Game/Core/Objects/BP_CashLamp.BP_CashLamp_C"

local cfg = require("config")

-- Optional CashPhone integration (same pattern as Better Quest List and NewGangs): when
-- CashPhoneFramework_Beta is installed and enabled, its phone app can change the settings in
-- cashphone.ini. Without it, nothing here runs and config.lua is used as is.
local function cashPhoneOptional(path)
    local function unavailable() return false end
    local absent = { prepare = unavailable, start = unavailable }
    local folder = path:match("^(.*)/include/[^/]+$")
    local marker = folder and io.open(folder .. "/enabled.txt", "rb")
    if not marker then return absent end
    marker:close()
    local file = io.open(path, "rb")
    if not file then return absent end
    file:close()
    return dofile(path)
end
local CashPhone
do
    local src = debug.getinfo(1, "S").source
    local mods = src:gsub("^@", ""):gsub("\\", "/"):match("^(.*)/[^/]+/[Ss]cripts/[^/]+$")
    if mods then
        local ok, client = pcall(cashPhoneOptional, mods .. "/CashPhoneFramework_Beta/include/CashPhoneClient.lua")
        if ok and type(client) == "table" then
            local okP, used = pcall(client.prepare, cfg, src)
            if okP and used ~= false then CashPhone = client
            elseif not okP then print("[BetterCashLamp] CashPhone settings not loaded: " .. tostring(used) .. "\n") end
        end
    end
end

local function log(msg) print("[BetterCashLamp] " .. tostring(msg) .. "\n") end
local function vlog(msg) if cfg.verbose then log(msg) end end
local function valid(o) return o ~= nil and o.IsValid ~= nil and o:IsValid() end
local function clamp(v, lo, hi, default)
    v = tonumber(v)
    if v == nil or v ~= v then return default end
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

-- Settings as numbers, clamped to safe ranges.
local function settings()
    return {
        brightness = clamp(cfg.brightness, 0.1, 200, 40),
        reach = clamp(cfg.reach, 50, 5000, 1500),
        custom = cfg.useCustomColor ~= false,
        r = clamp(cfg.colorR, 0, 255, 255) / 255,
        g = clamp(cfg.colorG, 0, 255, 220) / 255,
        b = clamp(cfg.colorB, 0, 255, 180) / 255,
        shadows = cfg.shadows == true,
        even = cfg.evenFalloff ~= false,
        falloff = clamp(cfg.falloffCurve, 1, 16, 4),
        glow = clamp(cfg.glow, 0.05, 4, 0.5), -- never 0: the light level is a multiple of the glow
        source = clamp(cfg.sourceRadius, 0, 50, 10),
        length = clamp(cfg.sourceLength, 0, 100, 20),
        reflections = clamp(cfg.reflections, 0, 1, 1),
    }
end

local VANILLA_GLOW = 0.25  -- "Material Emissive Intensity" in BP_CashLamp
local VANILLA_LIGHT = 62.5 -- light intensity of a vanilla lamp that is fully on

-- The engine reads intensity differently with inverse square falloff off: light at distance d (cm) is
-- intensity x 16 / d^2 with it on, and intensity x (1 - (d / reach)^2) ^ curve with it off. This factor
-- makes both give about the same light at 3 m, so the brightness setting means the same in both modes.
local EVEN_SCALE = 16 / (300 * 300)

local VANILLA_COLOR = { R = 188 / 255, G = 255 / 255, B = 194 / 255, A = 1 }

local function apply(lamp, why)
    if not valid(lamp) then return false end
    local s = settings()
    local ok, err = pcall(function()
        local light = lamp.Light
        if not valid(light) then error("lamp has no Light component") end

        light:SetUseInverseSquaredFalloff(not s.even)
        light:SetLightFalloffExponent(s.falloff) -- only used while even falloff is on

        -- The lamp sets its light to (glow level) x "Light Intensity", so the glow is divided out
        -- here: changing the glow does not change how much light the lamp gives.
        local full = VANILLA_LIGHT * s.brightness * (s.even and EVEN_SCALE or 1)
        local glow = VANILLA_GLOW * s.glow
        lamp["Material Emissive Intensity"] = glow
        lamp["Light Intensity"] = full / glow

        light:SetAttenuationRadius(s.reach)
        light:SetSourceRadius(s.source)
        light:SetSourceLength(s.length)
        light:SetCastShadows(s.shadows)
        if not pcall(function() light:SetSpecularScale(s.reflections) end) then
            light.SpecularScale = s.reflections -- fallback if the setter is missing
        end
        if s.custom then
            light:SetLightColor({ R = s.r, G = s.g, B = s.b, A = 1 }, true)
        else
            light:SetLightColor(VANILLA_COLOR, true)
        end

        -- A lamp that is already on keeps its old light and glow until the next fade, so set them
        -- now. While it is still fading in, its own timeline does this from the values above.
        if lamp.ON == true then
            local okF, fading = pcall(function() return lamp["Turn the ligh ON"]:IsPlaying() end)
            if not (okF and fading == true) then
                local dm = lamp.Cash_DM
                if valid(dm) then dm:SetScalarParameterValue(FName("Emissive"), glow) end
                light:SetIntensity(full)
            end
        end
    end)
    if not ok then
        log("could not apply to a Cash Lamp (" .. why .. "): " .. tostring(err))
    elseif cfg.verbose then
        local okN, name = pcall(function() return lamp:GetFullName():match("([^%.:]+)$") end)
        local color = "vanilla"
        if s.custom then
            color = math.floor(s.r * 255 + 0.5) .. "," .. math.floor(s.g * 255 + 0.5) .. "," .. math.floor(s.b * 255 + 0.5)
        end
        log(string.format("%s: brightness x%.2f, reach %.0f cm, shadows %s, color %s, falloff %s, glow x%.2f, source %.1f x %.1f cm, reflections %.2f (%s)",
            okN and name or "lamp", s.brightness, s.reach, tostring(s.shadows), color,
            s.even and string.format("even (curve %.1f)", s.falloff) or "natural", s.glow, s.source, s.length, s.reflections, why))
    end
    return ok
end

-- Hook callbacks run inside the lamp's own function; the change is made on the next game tick,
-- after the lamp's own setup has finished, so its setup cannot overwrite it.
local function later(lamp, why)
    ExecuteInGameThread(function() apply(lamp, why) end)
end

local function applyAll(why)
    local lamps = FindAllOf("BP_CashLamp_C")
    local n = 0
    for _, lamp in ipairs(lamps or {}) do
        if apply(lamp, why) then n = n + 1 end
    end
    log(string.format("applied to %d Cash Lamp(s) (%s)", n, why))
    return n
end

local function hook(fn)
    local ok, err = pcall(RegisterHook, CLASS .. ":" .. fn, function(self)
        local lamp = self:get()
        later(lamp, fn)
    end)
    if ok then vlog("hooked " .. fn) else log("could not hook " .. fn .. ": " .. tostring(err)) end
    return ok
end

ExecuteInGameThread(function()
    LoadAsset(CLASS) -- load the class by asset path, never by name search (UE4SS 3.0.1 crash, see CCSPerfFix)
    hook("ReceiveBeginPlay")
    hook("Initialize")
    hook("Light ON")
    applyAll("mod loaded")
end)

if CashPhone then
    local ok, e = pcall(CashPhone.start, cfg, function(current, previous)
        local n = applyAll("phone settings")
        return true, string.format("Better Cash Lamp: applied to %d lamp(s).", n)
    end)
    log("CashPhone settings " .. (ok and "connected" or ("failed: " .. tostring(e))))
end

log("Better Cash Lamp " .. VERSION .. " loaded.")
