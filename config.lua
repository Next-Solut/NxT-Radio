Config = {}

-- Language: 'de' | 'en' (or add your own file in locales/<lang>.lua)
Config.Locale = 'de'

-- Framework: 'auto' | 'nxt' | 'esx' | 'qb' | 'qbox' | 'standalone'
Config.Framework = 'auto'
-- Inventory: 'auto' | 'NxT-Inventory' | 'ox_inventory' | 'qb-inventory' | 'qs-inventory' | 'origen_inventory' | 'tgiann-inventory' | 'codem-inventory'
Config.Inventory = 'auto'
-- Notify: 'auto' | 'nxt' | 'ox' | 'qb' | 'esx' | 'okok' | 'mythic' | 'gta'
Config.Notify = 'auto'

Config.Command = 'radio'
Config.OpenKey = 'F10' -- Keybind to toggle radio UI (set '' to disable)
Config.RequireItem = false
Config.RadioItem = 'radio'

Config.MinFrequency = 1.0
Config.MaxFrequency = 999.9
Config.DefaultVolume = 50 -- 0 - 100
Config.AllowDecimals = true

Config.EnableProp = true
Config.PropModel = 'prop_cs_hand_radio'
Config.ShowMemberList = true -- Show live compact list of players on your current frequency

-- Radio Jammer (saved persistently in data/jammer.json until removed)
Config.Jammer = {
    enabled = true,
    item = 'radio_jammer',
    prop = 'prop_radar_01',
    radius = 35.0,
    command = 'jammer',
    removeDistance = 2.2
}

-- Restricted channels: key = exact integer channel (math.floor(freq))
Config.RestrictedChannels = {
    [1] = { label = 'LSPD Funk 1', jobs = { police = 0 } },
    [2] = { label = 'LSPD Funk 2', jobs = { police = 0 } },
    [3] = { label = 'LSPD Einsatz', jobs = { police = 0 } },
    [4] = { label = 'EMS Leitstelle', jobs = { ambulance = 0, ems = 0 } },
    [5] = { label = 'EMS Einsatz', jobs = { ambulance = 0, ems = 0 } },
    [6] = { label = 'Mechaniker', jobs = { mechanic = 0 } }
}

-- Quick preset buttons shown inside the radio UI
Config.Presets = {
    { label = 'LSPD 1', freq = 1.0 },
    { label = 'LSPD 2', freq = 2.0 },
    { label = 'EMS',    freq = 4.0 },
    { label = 'MECH',   freq = 6.0 }
}
