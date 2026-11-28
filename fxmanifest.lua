fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'sh_smoking'
author 'Shararah Scripts'
description 'SH Smoking & Vaping System for QBCore / Qbox'
version '1.1.0'

ui_page 'web/index.html'

files {
    'web/index.html',
}

shared_scripts {
    'shared/config.lua',
    '@ox_lib/init.lua',
}

client_scripts {
    'client/smoking_client.lua',
}

server_scripts {
    'server/smoking_server.lua',
}
