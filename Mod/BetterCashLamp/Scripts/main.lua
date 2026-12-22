-- Better Cash Lamp: makes the Cash Lamp's own light brighter, longer-reaching and recolorable.
-- Every Cash Lamp in the world gets the settings in config.lua (or the CashPhone app, if installed).
--
-- How the vanilla lamp works (read from BP_CashLamp, 2026-12-11):
--   * It has one point light component, "Light": reach 100 cm, color 188/255/194, no shadows.
--   * On setup it sets its variable "Light Intensity" = "Material Emissive Intensity" (0.25) x 1000.
--   * Its on/off timelines set the light to (cash glow level) x "Light Intensity".
-- So brightness is changed through "Light Intensity" (the on/off fades keep working), and reach,
-- color, shadows, source size and reflections (specular scale) are set on the light component directly.
local VERSION = "0.2.0-test"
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
        source = clamp(cfg.sourceRadius, 0, 50, 10),
        reflections = clamp(cfg.reflections, 0, 1, 1),
    }
end

local VANILLA_COLOR = { R = 188 / 255, G = 255 / 255, B = 194 / 255, A = 1 }

local function apply(lamp, why)
    if not valid(lamp) then return false end
    local s = settings()
    local ok, err = pcall(function()
        local light = lamp.Light
        if not valid(light) then error("lamp has no Light component") end

        -- Brightness: the lamp's own formula, scaled.
        local emissive = tonumber(lamp["Material Emissive Intensity"]) or 0.25
        local base = emissive * 1000
        lamp["Light Intensity"] = base * s.brightness

        light:SetAttenuationRadius(s.reach)
        light:SetSourceRadius(s.source)
        light:SetCastShadows(s.shadows)
        if not pcall(function() light:SetSpecularScale(s.reflections) end) then
            light.SpecularScale = s.reflections -- fallback if the setter is missing
        end
        if s.custom then
            light:SetLightColor({ R = s.r, G = s.g, B = s.b, A = 1 }, true)
        else
            light:SetLightColor(VANILLA_COLOR, true)
        end

        -- A lamp that is already on keeps its old intensity until the next fade, so set it now
        -- the way the lamp's own timeline does: cash glow level x Light Intensity.
        if lamp.ON == true then
            local dm = lamp.Cash_DM
            local glow = emissive
            if valid(dm) then
                local okG, g = pcall(function() return dm:K2_GetScalarParameterValue(FName("Emissive")) end)
                if okG and tonumber(g) then glow = tonumber(g) end
            end
            light:SetIntensity(glow * base * s.brightness)
        end
    end)
    if ok and cfg.verbose then
        local okN, name = pcall(function() return lamp:GetFullName():match("([^%.:]+)$") end)
        local color = "vanilla"
        if s.custom then
            color = math.floor(s.r * 255 + 0.5) .. "," .. math.floor(s.g * 255 + 0.5) .. "," .. math.floor(s.b * 255 + 0.5)
        end
        log(string.format("%s: brightness x%.2f, reach %.0f cm, shadows %s, color %s, reflections %.2f (%s)",
            okN and name or "lamp", s.brightness, s.reach, tostring(s.shadows), color, s.reflections, why))
    else
        log("could not apply to a Cash Lamp (" .. why .. "): " .. tostring(err))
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
