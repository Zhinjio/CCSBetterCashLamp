-- Better Cash Lamp settings. Restart the game after editing (or use the CashPhone app, if installed:
-- changes there apply at once to every Cash Lamp in the world).
-- Every Cash Lamp gets these settings. The lamp's on/off button still works.
return {
    -- How bright the light is, as a multiple of the vanilla Cash Lamp. 1 = vanilla. 0.1 to 200.
    brightness = 40,

    -- How far the light reaches, in cm (vanilla: 100). 50 to 5000. Very large values cost performance.
    reach = 1500,

    -- Light color as 0-255 sRGB values (like a color picker). Vanilla is pale green: 188, 255, 194.
    -- Set useCustomColor = false to keep the vanilla color.
    useCustomColor = true,
    colorR = 255,
    colorG = 220,
    colorB = 180,

    -- Shadows: on means walls and objects block the light (vanilla: off). Off is cheaper but the light
    -- shines through walls.
    shadows = false,

    -- Size of the glowing source in cm (vanilla: 7.5). Bigger gives softer shadow edges. 0 to 50.
    sourceRadius = 10,

    -- Reflections: how strongly the light makes shiny surfaces near the lamp glint (vanilla: 1).
    -- Lower values can tame the bright glare and lens flare right next to the lamp while the room
    -- stays lit. 0 to 1.
    reflections = 1,

    -- Extra lines in UE4SS.log for testing.
    verbose = true,
}
