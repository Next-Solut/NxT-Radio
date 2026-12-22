-- Add these items to qb-core/shared/items.lua (for qb-inventory / qbox)

['radio'] = {
    name = 'radio',
    label = 'Funkgerät',
    weight = 350,
    type = 'item',
    image = 'radio.png',
    unique = true,
    useable = true,
    shouldClose = true,
    combinable = nil,
    description = 'Taktisches Funkgerät für Sprachkanäle.'
},

['radio_jammer'] = {
    name = 'radio_jammer',
    label = 'Funk-Jammer',
    weight = 1800,
    type = 'item',
    image = 'radio_jammer.png',
    unique = true,
    useable = true,
    shouldClose = true,
    combinable = nil,
    description = 'Stört alle Funksignale im Umkreis.'
},
