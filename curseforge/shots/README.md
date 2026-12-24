# Pictures for the Free QoL gallery

These are not screenshots: `curseforge/render/render.py` loads the addon's own Lua files from this folder, gives them a
small stand-in for the game's interface and made-up data (`render/wow_ui.lua`, `render/wow_data.lua`,
`render/scenes.lua`), and draws the frames the addon built. Icons are the game's own. Arial Narrow is replaced by
Liberation Sans Narrow, tooltips have a plain frame, and nothing of the 3D world is shown.

From the repo root, after a change to the addon:

```
pip install lupa pillow playwright
WOW_TEXTURES=<clone of github.com/Gethe/wow-ui-textures> python3 -I curseforge/render/render.py
python3 curseforge/build_gallery.py --published
```

The first command draws the pictures below, the second builds `images/` and `gallery.json` from `slides.json`.
Look at every picture before publishing it.

- `merchants.png` — The Merchants page of the options
- `ranks_chat.png` — Chat lines after the trainer
- `ranks.png` — The Spell ranks page
- `merchants_chat.png` — Chat lines at a merchant
- `gear_chat.png` — Durability lines
- `requests_chat.png` — Chat lines for the three requests
- `requests.png` — The Requests page
- `quests.png` — The Quests page
- `auto.png` — The Automation page
