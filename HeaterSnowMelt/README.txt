Heater Snow Melt 2.1.0 for Ski-E-O! Ski Resort Tycoon
=====================================================

Propane heaters, fire pits and other warmth sources melt the snow inside
their warmth circle, like a heated path does. Full melt near the source,
softening toward the edge.

  - Propane heaters melt their whole warmth circle
  - Fire pits melt 50% of theirs (their circle is much larger)
  - Works on existing and newly placed sources, updates within ~2 seconds
  - Toggle it on/off live from the in-game Mods menu

REQUIREMENTS
  The same Lua mod setup other Ski-E-O mods use (UE4SS 4.x with the
  Ski-E-O Mods menu, which Z's Mod Manager installs). If mods such as
  Decoration Anarchy work for you, this will too.

INSTALL
  Copy the HeaterSnowMelt folder into:
    ...\steamapps\common\skieogame\mods\
  so you have ...\mods\HeaterSnowMelt\mod.ini . Restart the game.

TUNING
  Open Scripts\main.lua in a text editor. The settings at the top:
    STRENGTH                 melt speed (default 1.5)
    HEATER_RADIUS_FRACTION   heater melt circle vs warmth circle (1.0)
    FIREPIT_RADIUS_FRACTION  fire pit melt circle vs warmth circle (0.5)
    OTHER_RADIUS_FRACTION    any other warmth source (1.0)
    ONLY_WHEN_ACTIVE         skip sources the game has switched off
    RINGS                    edge softness profile

HOW IT WORKS
  The game's snow simulation melts snow wherever its heat map
  (SnowHeatSubsystem) holds heat. In this build the heaters and fire pits
  never write to it, so they don't melt anything. This mod draws a heat
  disc for each warmth source into that map. The heat map is coarse
  (about 5.5 m per pixel), so melted areas are roundish with soft edges.

NOTES
  Built and tested on game build CL8239. A game update could change the
  snow system; if melting stops after an update, the mod needs a refresh.
  Removing the mod (or turning it off in the Mods menu) clears all of its
  heat; nothing is written into your save.
