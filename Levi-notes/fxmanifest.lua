-- Levi-notes © 2027 LEVI. All rights reserved. Free to use, not to sell or upload again. See LICENSE.txt | https://discord.gg/MmFq9zenuY
fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'Levi-notes'
author 'LEVI'
description 'Write a note and stick it on a car, a wall or a door. Everybody who walks by can read it'
version '1.0.0'

shared_script 'config.lua'
client_script 'client/main.lua'
server_script 'server/main.lua'

ui_page 'html/index.html'

files {
    'LICENSE.txt',
    'html/index.html',
    'html/style.css',
    'html/app.js',
    'html/paper.webp',
    'html/world.png',
    'html/inter.woff2',
    'html/fonts/*.woff2',
}
