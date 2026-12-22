"""Build Dist/BetterCashLamp-test.zip from Mod/BetterCashLamp.

The zip uses the full game path (CashCleanerSimulator/Binaries/Win64/ue4ss/Mods/...) so Vortex
installs it in place. The file name stays fixed so Vortex replaces the mod on each build; the
version lives in VERSION.txt and in main.lua.
"""
import os
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MOD = os.path.join(ROOT, "Mod")
OUT = os.path.join(ROOT, "Dist", "BetterCashLamp-test.zip")
PREFIX = "CashCleanerSimulator/Binaries/Win64/ue4ss/Mods/"
SKIP = {"cashphone.values.ini", "cashphone.applied.ini"}

os.makedirs(os.path.dirname(OUT), exist_ok=True)
with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
    for root, _, files in os.walk(os.path.join(MOD, "BetterCashLamp")):
        for f in sorted(files):
            if f in SKIP:
                continue
            path = os.path.join(root, f)
            rel = os.path.relpath(path, MOD).replace(os.sep, "/")
            z.write(path, PREFIX + rel)
print("wrote", OUT)
