fx_version 'cerulean'
game 'gta5'

author 'FearX'
description 'FearX HUD V2'
version '1.0.0'

shared_scripts {
    'config.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    'server/main.lua'
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js',
    'html/fonts/montserrat.woff2',
    'html/img/*.png',
    'html/img/*.jpg',
    'html/img/*.webp'
}
