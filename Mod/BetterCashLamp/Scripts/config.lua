-- Better Cash Lamp settings. Restart the game after editing (or use the CashPhone app, if installed:
-- changes there apply at once to every Cash Lamp in the world).
-- Every Cash Lamp gets these settings. The lamp's on/off button still works.
return {
    -- How bright the light is, as a multiple of the vanilla Cash Lamp's light 3 m away. 0.1 to 200.
    brightness = 40,

    -- How far the light reaches, in cm (vanilla: 100). 50 to 5000. Very large values cost performance.
    reach = 1500,

    -- Even falloff spreads the light evenly instead of piling most of it up right at the lamp, so it can
    -- reach far without blinding you up close. The game's own UV lamps work this way.
    -- false = natural falloff, as on the vanilla Cash Lamp.
    evenFalloff = true,

    -- Shape of the even falloff. Lower keeps the light strong further out, higher fades it sooner. 1 to 16.
    -- Not used when evenFalloff = false.
    falloffCurve = 4,

    -- How brightly the floating cash itself glows (vanilla: 1). Lower is easier to look at. It does not
    -- change how much light the lamp gives. 0.05 to 4.
    glow = 0.5,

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

    -- Length of the glowing source in cm (vanilla: 10). Longer spreads out the bright glints. 0 to 100.
    sourceLength = 20,

    -- Reflections: how strongly the light makes shiny surfaces near the lamp glint (vanilla: 1).
    -- Lower values can tame the bright glare and lens flare right next to the lamp while the room
    -- stays lit. 0 to 1.
    reflections = 1,

    -- Extra lines in UE4SS.log for testing.
    verbose = true,
}
