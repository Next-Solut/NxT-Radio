fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'NxT-Radio'
author 'Next-Solutions'
description 'Modern Configurable Funk/Radio System for pma-voice, NxT-Base & NxT-Inventory'
version '1.0.0'

ui_page 'web/dist/index.html'

files {
    'web/dist/index.html',
    'web/dist/assets/*'
}

shared_scripts {
    'config.lua',
    'locales/*.lua',
    'shared/locale.lua',
    'shared/bridge.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    'server/main.lua'
}

dependencies {
    'pma-voice'
}
