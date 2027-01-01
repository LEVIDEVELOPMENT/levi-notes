# Levi-notes

**By LEVI** · [Discord](https://discord.gg/MmFq9zenuY) · [Website](https://leviwebsite.vercel.app/)

![A note stuck behind a car's windshield](preview.webp)

Write a note by hand and stick it on a car, a wall or a door. Everybody who walks by can read it, take it, write back or tear it up. Free.

**[Download Levi-notes.zip](https://github.com/LEVIDEVELOPMENT/levi-notes/raw/main/Levi-notes.zip)**

## Install

1. Unzip it and put the `Levi-notes` folder in `resources`. Keep the name: the script does not run under another one.
2. Add `ensure Levi-notes` to `server.cfg`.

That is all. The script stands alone: it is not tied to a framework, a database or any other script, so it runs on every server. Each player has one pocket, shared by all their characters.

For admins, add this to `server.cfg`:

```
add_ace group.admin command.noteclear allow
```

## How it works

| Command | What it does |
| --- | --- |
| `/note` | Opens the paper. Write, choose a pen, press Stick it and look at the place |
| `/notes` | The notes you took. Read them, stick them up again or tear them up |
| `/noteclear 20` | Admins: removes every note within 20 meters. From the server console: all notes |

- While you stick it: `E` sticks it, the mouse wheel turns it, `Backspace` goes back to the paper.
- Stand next to a note and press `E` to read it.
- A note on a car stays on that car, also after the garage. A note on a door moves with the door.
- Notes stay after a restart and go away after 3 days.
- Latin, Cyrillic and Arabic letters all have a handwriting font.
- The server console shows who wrote what, so you can find people who write bad things.

Keys, distances, limits and every word on the screen are in `config.lua`.

OneSync is recommended. Without it the server cannot check how far a player is from a note, and `/noteclear` only works from the console.

## The style

The look is the same as in our other scripts:

- **Slanted blocks** right on top of the game, never a big window. Every block leans 7.6 degrees (`skewX(-7.6deg)`), its text stays straight, and the corners are sharp.
- **One bright colour**, only for the main button. Everything else is dark, and turns light under the mouse.
- **A real thing in the middle**: here a real sheet of paper, not a drawn box.
- **Buttons say what happens**, with their key next to them: `E` Take it.
- **Light**: the page does nothing while it is closed, the game side only looks for notes close to you, and nothing is loaded from the internet.

| Part | Where to change it | Now |
| --- | --- | --- |
| Main button | `Config.Accent` in `config.lua` | `#FD6A18` |
| Dark blocks | `.bar` in `html/style.css` | `rgba(14,16,20,.88)` |
| Light blocks and keys | `.bar` in `html/style.css` | `#eceef0` |
| Pens | `PENS` in `html/app.js` | blue, black, red |
| Paper on the screen | `html/paper.webp` | 960 x 1245 |
| Paper in the world | `html/world.png` | 256 x 332 |
| Letters | `html/fonts`, buttons use `html/inter.woff2` | |

All sizes are in `rem`: `1rem` is 10 pixels on a 1080p screen, and everything grows with the screen.

## The files

Settings, game side, server side and page are kept apart, so you always know where to look:

```
Levi-notes
  config.lua        everything you may want to change, with comments
  client/main.lua   the game side: the paper in the world, sticking and reading
  server/main.lua   keeps the notes and checks everything a player sends
  html/             the page: index.html, style.css, app.js, pictures and fonts
```

## Rights

Copyright © 2027 LEVI. All rights reserved. Use it for free on your own server and change it as you like. Do not sell it, upload it again or remove the name. The full text is in `LICENSE.txt`. Discord: https://discord.gg/MmFq9zenuY

## Credits

Paper: made from [Paper003](https://ambientcg.com/view?id=Paper003) by ambientCG, CC0. Fonts: Nothing You Could Do, Caveat, Aref Ruqaa and Inter, SIL Open Font License, see `html/fonts`.
