-- KZT Realistic Weapons 0.9.3 Beta
-- Any problem, bug or suggestion? Join us: https://fluxer.gg/3hHRFekd

local TAG = "[RWO]"
local VERSION = "0.9.3 Beta"

do
    local absent = {}
    for _, need in {
        { "events.emit", vise.events and vise.events.emit }, { "memory.read", vise.memory and vise.memory.read },
        { "native.handle_valid", vise.native and vise.native.handle_valid }, { "events.on", vise.events and vise.events.on },
        { "storage.get", vise.storage and vise.storage.get }, { "input.just_pressed", vise.input and vise.input.just_pressed },
    } do
        if not need[2] then
            table.insert(absent, need[1])
        end
    end
    if #absent > 0 then
        vise.log(TAG .. " KZT Realistic Weapons needs a newer VISE. Update it: github.com/letilav0/VISE (missing: "
            .. table.concat(absent, ", ") .. ")")
        return
    end
end

local KEY_ACTIONS = {
    { id = "menu", label = "Open menu", defaut = 0x70 },
    { id = "actif", label = "Mod on / off", defaut = 0x7B },
    { id = "style", label = "Switch style", defaut = 0x7A },
    { id = "plus", label = "Volume up", defaut = 0x21 },
    { id = "moins", label = "Volume down", defaut = 0x22 },
    { id = "nuit", label = "Night / noon", defaut = 0x71 },
}
local KEY_CLEAR = 0x2E
local RESERVED_KEYS = { [0x09] = true, [0x0D] = true, [0x1B] = true, [0x25] = true, [0x26] = true, [0x27] = true, [0x28] = true }

local VOLUME_STEP = 0.1

local STYLES = {
    { name = "subtle", label = "Subtle", flash = 0.05, force = 0.5, portee = 0.5,
        couleur = { 255, 170, 95 }, fumee = {
            { nom = "ent_amb_steam_vent", taille = 0.12, duree = 0.15, alpha = 0.3, teinte = 0.75,
                avance = 0.15, jet = true, bouffee = true },
            { nom = "ent_amb_smoke_cig", taille = 1.2, duree = 0.8, alpha = 0.6, teinte = 0.8,
                suit = true, prolonge = true },
        } },
    { name = "cinematic", label = "Cinematic", flash = 0.1, force = 1, portee = 0.8,
        couleur = { 255, 150, 60 }, fumee = {
            { nom = "ent_amb_smoke_cig", taille = 1.8, duree = 1.2, alpha = 0.8, teinte = 0.8,
                suit = true, prolonge = true },
        } },
}

local WEAPONS = {
    [0x5875B5DC] = { name = "Glock 17", son = "pistolet", variantes = 6,
        pause = 0.1, canon = 0.2, portee = 15, force = 500, taille = 1,
        muet = "silencieux", filet = { taille = 0.5, alpha = 0.6, duree = 0.7, attente = 0.2 } },
    [0x5DD5E66D] = { name = "AKM", son = "assaut", variantes = 9,
        pause = 0.06, canon = 0.5, portee = 15, force = 600, taille = 1.2, muet = "silencieuxgros" },
    [0x13A8DC79] = { name = "Remington 700", son = "precision", variantes = 4,
        pause = 0.5, canon = 0.8, portee = 20, force = 800, taille = 1.7, bouffee = true, muet = "silencieuxecho" },
    [0x63701876] = { name = "Colt M1911A1", son = "duke1922", variantes = 4, pause = 0.1, canon = 0.2,
        portee = 15, force = 500, taille = 1, muet = "silencieux",
        filet = { taille = 0.5, alpha = 0.6, duree = 0.7, attente = 0.2 } },
    [0x29EB8AE0] = { name = "Desert Eagle .50", son = "kalinga", variantes = 4, pause = 0.15, canon = 0.22,
        portee = 16, force = 560, taille = 1.1, muet = "silencieux",
        filet = { taille = 0.55, alpha = 0.65, duree = 0.8, attente = 0.2 } },
    [0xB46F4EFE] = { name = "Beretta 93R", son = "es18", variantes = 5, pause = 0.045, canon = 0.2,
        portee = 15, force = 500, taille = 1, muet = "silencieux",
        filet = { taille = 0.5, alpha = 0.6, duree = 0.7, attente = 0.25 } },
    [0x362C337E] = { name = "Beretta 92FS", son = "es9", variantes = 5, pause = 0.1, canon = 0.2,
        portee = 15, force = 500, taille = 1, muet = "silencieux",
        filet = { taille = 0.5, alpha = 0.6, duree = 0.7, attente = 0.2 } },
    [0x58A6DAA2] = { name = "Glock 17 Switch", son = "k17mcd", variantes = 6, pause = 0.045, canon = 0.2,
        portee = 15, force = 500, taille = 1, muet = "silencieux",
        filet = { taille = 0.5, alpha = 0.6, duree = 0.7, attente = 0.25 } },
    [0x9FCAD864] = { name = "Smith & Wesson M&P9", son = "drx", variantes = 4, pause = 0.1, canon = 0.2,
        portee = 15, force = 500, taille = 1, muet = "silencieux",
        filet = { taille = 0.5, alpha = 0.6, duree = 0.7, attente = 0.2 } },
    [0xA0F6D6A7] = { name = "Bersa Thunder 380", son = "nipper", variantes = 4, pause = 0.1, canon = 0.2,
        portee = 15, force = 500, taille = 1, gain = 0.92, muet = "silencieux",
        filet = { taille = 0.5, alpha = 0.6, duree = 0.7, attente = 0.2 } },
    [0x63900E61] = { name = "Colt Python", son = "rev357", variantes = 4, pause = 0.15, canon = 0.22,
        portee = 16, force = 560, taille = 1.1, muet = "silencieux",
        filet = { taille = 0.55, alpha = 0.65, duree = 0.8, attente = 0.2 } },
    [0xB0942FB7] = { name = "S&W Model 10", son = "rev38", variantes = 4, pause = 0.15, canon = 0.22,
        portee = 16, force = 560, taille = 1.1, muet = "silencieux",
        filet = { taille = 0.55, alpha = 0.65, duree = 0.8, attente = 0.2 } },
    [0x796A1F2A] = { name = "S&W Model 29", son = "morgan", variantes = 4, pause = 0.15, canon = 0.22,
        portee = 16, force = 560, taille = 1.1, muet = "silencieux",
        filet = { taille = 0.55, alpha = 0.65, duree = 0.8, attente = 0.2 } },
    [0xA96D4140] = { name = "Taurus Raging Hunter", son = "akulus", variantes = 4, pause = 0.15, canon = 0.22,
        portee = 16, force = 560, taille = 1.1, muet = "silencieux",
        filet = { taille = 0.55, alpha = 0.65, duree = 0.8, attente = 0.2 } },
    [0x40C2BFB8] = { name = "S&W Model 642", son = "wcr1", variantes = 4, pause = 0.15, canon = 0.22,
        portee = 16, force = 560, taille = 1.1, gain = 0.95, muet = "silencieux",
        filet = { taille = 0.55, alpha = 0.65, duree = 0.8, attente = 0.2 } },
    [0x78F78BAD] = { name = "FN P90", son = "smg57", variantes = 6, pause = 0.045, canon = 0.3,
        portee = 14, force = 480, taille = 1, gain = 0.95, muet = "silencieux",
        filet = { taille = 0.6, alpha = 0.7, duree = 0.8, attente = 0.25 } },
    [0x5EA6E528] = { name = "IMI Uzi", son = "smg45", variantes = 6, pause = 0.045, canon = 0.3,
        portee = 14, force = 480, taille = 1, muet = "silencieux",
        filet = { taille = 0.6, alpha = 0.7, duree = 0.8, attente = 0.25 } },
    [0x3B209582] = { name = "B&T MP9", son = "ar9", variantes = 4, pause = 0.045, canon = 0.3,
        portee = 14, force = 480, taille = 1, muet = "silencieux",
        filet = { taille = 0.6, alpha = 0.7, duree = 0.8, attente = 0.25 } },
    [0x42A2194A] = { name = "B&T APC9K", son = "dw9", variantes = 5, pause = 0.045, canon = 0.3,
        portee = 14, force = 480, taille = 1, muet = "silencieux",
        filet = { taille = 0.6, alpha = 0.7, duree = 0.8, attente = 0.25 } },
    [0x9B877501] = { name = "H&K MP5A3", son = "smg9", variantes = 6, pause = 0.045, canon = 0.3,
        portee = 14, force = 480, taille = 1, muet = "silencieux",
        filet = { taille = 0.6, alpha = 0.7, duree = 0.8, attente = 0.25 } },
    [0xEDDA1BF8] = { name = "H&K MP5K", son = "vf5c", variantes = 6, pause = 0.045, canon = 0.3,
        portee = 14, force = 480, taille = 1, muet = "silencieux",
        filet = { taille = 0.6, alpha = 0.7, duree = 0.8, attente = 0.25 } },
    [0x241C85A2] = { name = "Ingram MAC-10", son = "w10", variantes = 5, pause = 0.045, canon = 0.3,
        portee = 14, force = 480, taille = 1, muet = "silencieux",
        filet = { taille = 0.6, alpha = 0.7, duree = 0.8, attente = 0.25 } },
    [0x817F229B] = { name = "Intratec TEC-9", son = "type9", variantes = 5, pause = 0.045, canon = 0.3,
        portee = 14, force = 480, taille = 1, muet = "silencieux",
        filet = { taille = 0.6, alpha = 0.7, duree = 0.8, attente = 0.25 } },
    [0x73C0E6BD] = { name = "Remington 870 TAC-14", son = "gorse", variantes = 4, pause = 0.3, canon = 0.65,
        portee = 17, force = 700, taille = 1.5, muet = "silencieuxgros" },
    [0xF238661C] = { name = "Remington 870", son = "pompe", variantes = 4, pause = 0.3, canon = 0.65,
        portee = 17, force = 700, taille = 1.5, muet = "silencieuxgros" },
    [0x2E40179C] = { name = "Beretta A391 Xtrema2", son = "semi12", variantes = 4, pause = 0.1, canon = 0.65,
        portee = 17, force = 700, taille = 1.4, muet = "silencieuxgros" },
    [0xA4C51AAE] = { name = "Benelli M4", son = "super400", variantes = 4, pause = 0.1, canon = 0.65,
        portee = 17, force = 700, taille = 1.4, muet = "silencieuxgros" },
    [0x218CBD7D] = { name = "Beretta A391 Short", son = "verro", variantes = 4, pause = 0.1, canon = 0.65,
        portee = 17, force = 700, taille = 1.4, muet = "silencieuxgros" },
    [0x8A47693C] = { name = "Franchi SPAS-12", son = "comshot", variantes = 4, pause = 0.1, canon = 0.65,
        portee = 17, force = 700, taille = 1.4, muet = "silencieuxgros" },
    [0x62315124] = { name = "Saiga-12K", son = "kvga", variantes = 4, pause = 0.1, canon = 0.65,
        portee = 17, force = 700, taille = 1.4, muet = "silencieuxgros" },
    [0x6EE185AC] = { name = "Beretta DT11", son = "double", variantes = 4, pause = 0.1, canon = 0.65,
        portee = 17, force = 700, taille = 1.4, muet = "silencieuxgros" },
    [0xDD26FA33] = { name = "Beretta DT11 Sawed-Off", son = "scie", variantes = 4, pause = 0.12, canon = 0.35,
        portee = 18, force = 760, taille = 1.6, muet = "silencieuxgros" },
    [0x3A7F4DE1] = { name = "Stevens 311", son = "drifter", variantes = 4, pause = 0.3, canon = 0.65,
        portee = 17, force = 700, taille = 1.5, muet = "silencieuxgros" },
    [0xF6A49C8C] = { name = "Stevens 311 Sawed-Off", son = "hobo", variantes = 4, pause = 0.12, canon = 0.35,
        portee = 18, force = 760, taille = 1.6, muet = "silencieuxgros" },
    [0xD20C3144] = { name = "FN FAL", son = "bataille", variantes = 6, pause = 0.05, canon = 0.5,
        portee = 15, force = 600, taille = 1.2, muet = "silencieuxgros" },
    [0x298D4E30] = { name = "Colt M4A1", son = "ar15", variantes = 4, pause = 0.05, canon = 0.5,
        portee = 15, force = 600, taille = 1.2, muet = "silencieuxgros" },
    [0x1CDD313E] = { name = "Springfield Hellion", son = "heathen", variantes = 4, pause = 0.05, canon = 0.5,
        portee = 15, force = 600, taille = 1.2, gain = 0.82, muet = "silencieuxgros" },
    [0x01B42DD9] = { name = "Micro Draco", son = "hind", variantes = 6, pause = 0.05, canon = 0.5,
        portee = 15, force = 600, taille = 1.2, muet = "silencieuxgros" },
    [0xB371B958] = { name = "H&K HK433", son = "vfg1", variantes = 4, pause = 0.05, canon = 0.5,
        portee = 15, force = 600, taille = 1.2, muet = "silencieuxgros" },
    [0xE685E32F] = { name = "Ruger PC Carbine", son = "sks", variantes = 6, pause = 0.08, canon = 0.6,
        portee = 16, force = 640, taille = 1.3, muet = "silencieuxgros" },
    [0xACBF3E81] = { name = "Springfield M1A", son = "dmr", variantes = 4, pause = 0.08, canon = 0.6,
        portee = 16, force = 640, taille = 1.3, gain = 0.78, muet = "silencieuxgros" },
    [0xCF339C0D] = { name = "Mk 14 EBR", son = "m306tmr", variantes = 4, pause = 0.08, canon = 0.6,
        portee = 16, force = 640, taille = 1.3, muet = "silencieuxgros" },
    [0x77080F3E] = { name = "Ruger Mini-14", son = "levier", variantes = 4, pause = 0.08, canon = 0.6,
        portee = 16, force = 640, taille = 1.3, muet = "silencieuxgros" },
    [0x5694B416] = { name = "Ruger 10/22", son = "lr22", variantes = 4, pause = 0.08, canon = 0.5,
        portee = 10, force = 250, taille = 0.6, gain = 1.1, muet = "silencieux",
        filet = { taille = 0.5, alpha = 0.5, duree = 0.6, attente = 0.2 } },
    [0xF6F083A9] = { name = "GM6 Lynx", son = "cal50", variantes = 5, pause = 0.3, canon = 0.8,
        portee = 20, force = 800, taille = 1.7, gain = 1.1, bouffee = true, muet = "silencieuxgros" },
    [0x2F824957] = { name = "Remington MSR", son = "ffsr", variantes = 4, pause = 0.3, canon = 0.8,
        portee = 20, force = 800, taille = 1.7, bouffee = true, muet = "silencieuxgros" },
    [0x3DB03763] = { name = "Remington 700 PSS", son = "mosin", variantes = 4, pause = 0.3, canon = 0.8,
        portee = 20, force = 800, taille = 1.7, bouffee = true, muet = "silencieuxecho" },
    [0xC4E9D4ED] = { name = "Remington 700 AICS", son = "sms01", variantes = 4, pause = 0.3, canon = 0.8,
        portee = 20, force = 800, taille = 1.7, bouffee = true, muet = "silencieuxlong" },
    [0xD1882243] = { name = "FN M249", son = "lmg", variantes = 4, pause = 0.05, canon = 0.65,
        portee = 17, force = 680, taille = 1.4, muet = "silencieuxgros" },
    [0xF2FB85F4] = { name = "M60E6", son = "lmg6", variantes = 6, pause = 0.05, canon = 0.65,
        portee = 17, force = 680, taille = 1.4, muet = "silencieuxgros" },
}

local MUTED = { silencieux = { variantes = 6, gain = 0.7 }, silencieuxgros = { variantes = 4, gain = 0.75 },
    silencieuxecho = { variantes = 4, gain = 0.75 }, silencieuxlong = { variantes = 4, gain = 0.75 } }

local ASSETS = { "core", "weap_core" }

local MUZZLE_BONES = { "wap_muzzle", "gun_muzzle", "muzzle", "vfx_muzzle", "gun_vfx_muzzle", "fx_muzzle",
    "wapmuzzle", "muzzle_01", "wapsupp", "wapsupp_2", "gun_barrel", "wapbarrel",
    "barrel", "barrel_end" }
local PTFX_LOOPED_AT_COORD = "0x98DF1D7AC33CD18C"

if not vise.native.available() then
    vise.log(TAG .. " natives unavailable")
    return
end

local clock = 0
local enabled = true
local night = false
local lastShot = -1
local reported = {}
local warmedUp = false
local flash = nil
local marker = nil
local waiting = nil
local lastPed = nil
local saveAt = nil
local shots = {}
local muzzleBones = {}
local lastVariant = {}
local ticks = 0

local function logOnce(key, message)
    if not reported[key] then
        reported[key] = true
        vise.log(TAG .. " " .. message)
    end
end

local config = {}
local function resetConfig()
    config.style, config.volume, config.flash, config.fumee = 1, 1, 1, 1
    config.pnj = 1
    config.echo = true
    config.pointeur = 1
    config.muet = 1
    config.pont = 1
    config.zone = 1
    config.tireurs = true
    config.types = {}
    config.cote = 1
    config.bulles = true
    config.mental = false
    config.debout, config.blinde = false, false
    config.repare = false
    config.dieu, config.focus, config.balles = false, false, 1
    config.touches = {}
    for _, entry in KEY_ACTIONS do
        config.touches[entry.id] = entry.defaut
    end
    saveAt = clock + 1
end

local function loadConfig()
    resetConfig()
    saveAt = nil
    local ok, saved = pcall(vise.storage.get, "reglages")
    if not ok or type(saved) ~= "table" then
        return
    end
    for _, field in { "volume", "flash", "fumee", "pnj", "muet", "pont", "zone" } do
        local value = saved[field]
        if type(value) == "number" and value >= 0 and value <= 2 then
            config[field] = value
        end
    end
    if type(saved.style) == "number" and STYLES[saved.style] then
        config.style = saved.style
    end
    if type(saved.pointeur) == "number" and saved.pointeur >= 0.2 and saved.pointeur <= 2 then
        config.pointeur = saved.pointeur
    end
    for _, field in { "echo", "dieu", "focus", "debout", "blinde", "repare", "mental", "bulles", "tireurs" } do
        if type(saved[field]) == "boolean" then
            config[field] = saved[field]
        end
    end
    if saved.cote == 2 then
        config.cote = 2
    end
    if saved.balles == 2 or saved.balles == 3 then
        config.balles = saved.balles
    end
    if type(saved.types) == "table" then
        for name, value in saved.types do
            if type(name) == "string" and type(value) == "number" and value >= 0 and value <= 2 then
                config.types[name] = value
            end
        end
    end
    if type(saved.touches) == "table" then
        for _, entry in KEY_ACTIONS do
            local vk = saved.touches[entry.id]
            if type(vk) == "number" and vk >= 0 and vk <= 254 and vk % 1 == 0 and (vk > 0 or entry.id ~= "menu") then
                config.touches[entry.id] = vk
            end
        end
    end
end
loadConfig()

local function saveSoon()
    saveAt = clock + 1
end

local KEY_NAMES = {
    [0] = "None", [0x08] = "Backspace", [0x09] = "Tab", [0x0D] = "Enter", [0x10] = "Shift",
    [0x11] = "Ctrl", [0x12] = "Alt", [0x13] = "Pause", [0x14] = "Caps Lock", [0x1B] = "Esc",
    [0x20] = "Space", [0x21] = "Page Up", [0x22] = "Page Down", [0x23] = "End", [0x24] = "Home",
    [0x25] = "Left", [0x26] = "Up", [0x27] = "Right", [0x28] = "Down", [0x2C] = "Print Screen",
    [0x2D] = "Insert", [0x2E] = "Delete", [0x6A] = "Num *", [0x6B] = "Num +", [0x6D] = "Num -",
    [0x6E] = "Num .", [0x6F] = "Num /", [0x90] = "Num Lock", [0x91] = "Scroll Lock",
}
local function keyName(vk)
    if KEY_NAMES[vk] then
        return KEY_NAMES[vk]
    elseif (vk >= 0x30 and vk <= 0x39) or (vk >= 0x41 and vk <= 0x5A) then
        return string.char(vk)
    elseif vk >= 0x60 and vk <= 0x69 then
        return "Num " .. (vk - 0x60)
    elseif vk >= 0x70 and vk <= 0x87 then
        return "F" .. (vk - 0x6F)
    end
    return "Key " .. vk
end

local function call(name, sig, ...)
    local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
    if not ok then
        logOnce(name, name .. ": " .. tostring(a))
        return nil
    end
    return a, b, c
end

local popup = nil
local function say(text)
    if not config.bulles then
        return
    elseif popup then
        popup(text)
        return
    end
    local ok, handle, reason = pcall(function()
        return vise.subtitle.show(text, 4000)
    end)
    if not ok or not handle or handle == 0 then
        logOnce("subtitle", "subtitle refused: " .. tostring(if ok then reason else handle))
    end
end

local function cameraForward()
    local pitch, _, yaw = call("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
    if not pitch or not yaw then
        return 0, 1, 0
    end
    local flat = math.cos(pitch)
    return -math.sin(yaw) * flat, math.cos(yaw) * flat, math.sin(pitch)
end

local function drawLight(x, y, z, r, g, b, range, power)
    call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->",
        x, y, z, r, g, b, range, power)
end

local function bonePosition(entity, bone, px, py, pz)
    local x, y, z = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", entity, bone)
    if not x then
        return nil
    end
    local dx, dy, dz = x - px, y - py, z - pz
    if dx * dx + dy * dy + dz * dz < 9 then
        return x, y, z
    end
    return nil
end

local function boneIndex(entity, name)
    local index = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", entity, vise.joaat(name))
    return index or -1
end

local function weaponObject(ped)
    for point = 0, 2 do
        local object = call("WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX", "h,i32->h", ped, point)
        if object and vise.native.handle_valid(object) then
            return object
        end
    end
    return nil
end

local function muzzlePosition(ped, hash, weapon, px, py, pz)
    local object = weaponObject(ped)
    if object then
        if not muzzleBones[hash] then
            for _, name in MUZZLE_BONES do
                local index = boneIndex(object, name)
                if index >= 0 then
                    muzzleBones[hash] = index
                    break
                end
            end
        end
        if muzzleBones[hash] then
            local x, y, z = bonePosition(object, muzzleBones[hash], px, py, pz)
            if x then
                return x, y, z
            end
        end
    end

    local fx, fy, fz = cameraForward()
    local hand = boneIndex(ped, "SKEL_R_Hand")
    if hand >= 0 then
        local x, y, z = bonePosition(ped, hand, px, py, pz)
        if x then
            return x + fx * weapon.canon, y + fy * weapon.canon, z + fz * weapon.canon
        end
    end
    local distance = weapon.canon + 0.5
    return px + fx * distance, py + fy * distance, pz + 0.5 + fz * distance
end

local function assetLoaded(asset)
    return call("STREAMING::HAS_NAMED_PTFX_ASSET_LOADED", "u32->b", vise.joaat(asset)) == true
end

local function startEffect(asset, name, x, y, z, scale, rx, rz)
    call("GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", vise.joaat(asset))
    local handle = call(PTFX_LOOPED_AT_COORD, "u32,v3,v3,f32,b,b,b,b,i32->i32",
        vise.joaat(name), x, y, z, rx or 0, 0, rz or 0, scale, false, false, false, false, 0)
    return handle or 0
end

local function stopEffect(handle)
    call("GRAPHICS::STOP_PARTICLE_FX_LOOPED", "i32,b->", handle, false)
end

local function removeEffect(handle)
    stopEffect(handle)
    call("GRAPHICS::REMOVE_PARTICLE_FX", "i32,b->", handle, false)
end

local function startSmoke(smoke, hash, weapon, x, y, z)
    if #shots >= 6 then
        return
    end
    local amount = config.fumee
    local thin = weapon.filet or {}
    local size = smoke.taille * weapon.taille * (0.6 + 0.4 * amount) * (thin.taille or 1)
    local ahead, rx, rz = smoke.avance or 0, 0, 0
    if smoke.jet then
        local pitch, _, yaw = call("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
        rx, rz = (pitch or 0) - math.pi / 2, yaw or 0
    end
    local fx, fy, fz = cameraForward()
    local handle = startEffect("core", smoke.nom, x + fx * ahead, y + fy * ahead, z + fz * ahead, size, rx, rz)
    if handle <= 0 then
        logOnce("refused " .. smoke.nom, smoke.nom .. ": refused when firing")
        return
    end
    call("GRAPHICS::SET_PARTICLE_FX_LOOPED_COLOUR", "i32,f32,f32,f32->", handle,
        smoke.teinte, smoke.teinte, smoke.teinte)
    call("GRAPHICS::SET_PARTICLE_FX_LOOPED_ALPHA", "i32,f32->", handle,
        math.min(smoke.alpha * amount * (thin.alpha or 1), 1))
    table.insert(shots, { handle = handle, smoke = smoke, hash = if smoke.suit then hash else nil,
        stopAt = clock + smoke.duree * (thin.duree or 1) })
end

local function startShotEffects(hash, weapon, x, y, z)
    waiting = nil
    if config.fumee <= 0 or not assetLoaded("core") then
        return
    end
    local wait = weapon.filet and weapon.filet.attente
    if wait then
        for _, shot in shots do
            if shot.hash == hash then
                shot.stopAt = clock
            end
        end
        waiting = { hash = hash, at = clock + wait }
    end
    for _, smoke in STYLES[config.style].fumee do
        local running = nil
        for _, shot in shots do
            if smoke.prolonge and shot.smoke == smoke and shot.hash == hash then
                running = shot
            end
        end
        if (smoke.bouffee and not weapon.bouffee) or (smoke.suit and wait) then
            continue
        elseif running then
            running.stopAt = clock + smoke.duree
        else
            startSmoke(smoke, hash, weapon, x, y, z)
        end
    end
end

local function startWaitingSmoke(ped, px, py, pz)
    if not waiting or clock < waiting.at then
        return
    end
    local hash = waiting.hash
    waiting = nil
    if call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", ped) ~= hash then
        return
    end
    local weapon = WEAPONS[hash]
    local x, y, z = muzzlePosition(ped, hash, weapon, px, py, pz)
    for _, smoke in STYLES[config.style].fumee do
        if smoke.suit then
            startSmoke(smoke, hash, weapon, x, y, z)
        end
    end
end

local function updateShotEffects(ped, px, py, pz)
    local dx, dy, dz = 0, 0, 0
    if lastPed then
        dx, dy, dz = px - lastPed[1], py - lastPed[2], pz - lastPed[3]
        if dx * dx + dy * dy + dz * dz > 1 then
            dx, dy, dz = 0, 0, 0
        end
    end
    lastPed = { px, py, pz }
    local held, mx, my, mz = nil, nil, nil, nil
    for i = #shots, 1, -1 do
        local shot = shots[i]
        if shot.hash and not held then
            held = call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", ped) or 0
            if held == shot.hash then
                mx, my, mz = muzzlePosition(ped, held, WEAPONS[held], px, py, pz)
            end
        end
        if clock >= shot.stopAt or (shot.hash and shot.hash ~= held) then
            stopEffect(shot.handle)
            table.remove(shots, i)
        elseif shot.hash and mx then
            call("GRAPHICS::SET_PARTICLE_FX_LOOPED_OFFSETS", "i32,v3,v3->", shot.handle,
                mx + dx, my + dy, mz + dz, 0, 0, 0)
        end
    end
end

local sound = { live = {}, id = 0, state = nil, fresh = true, since = nil, loaded = {} }

vise.events.on("kzt.sound.state", function(message)
    if type(message) ~= "table" then
        return
    end
    sound.state = message.status
    for _, id in message.ended or {} do
        sound.live[id] = nil
    end
end)

function sound.load(name)
    if not sound.loaded[name] then
        sound.loaded[name] = true
        vise.events.emit("kzt.sound.load", { name = name })
    end
end

function sound.ears(x, y, z, yaw)
    vise.events.emit("kzt.sound.tick", { x = x, y = y, z = z, h = yaw, fresh = sound.fresh })
    sound.fresh = nil
end

function sound.check()
    sound.since = sound.since or clock
    if sound.told or sound.state == 1 or clock - sound.since < 6 then
        return
    end
    local why, short = "no sound output found", nil
    if sound.state == nil then
        why, short = "the module plugins/kzt_module.asi is not loaded. Restart the game, or install the mod again", "Gun sounds off: restart the game"
    elseif sound.state == 2 then
        why, short = "scripts/kzt_sounds/sounds.kzt not found. Copy the scripts folder of the download next to the packages folder", "Sounds not found: copy the scripts folder too"
    elseif sound.state == 3 then
        why, short = "scripts/kzt_sounds/sounds.kzt is damaged. Install the mod again", "Sounds damaged: install the mod again"
    elseif sound.state == 0 then
        why = "the sound file is still loading"
    end
    sound.told = true
    vise.log(TAG .. " NO GUN SOUNDS: " .. why .. ".")
    if short then
        say(short)
    end
end

local SHORT = {}
for _, son in { "pistolet", "ar15", "assaut", "smg9", "type9", "nipper", "w10", "pompe" } do
    SHORT[son] = son
end
SHORT.k17mcd, SHORT.vf5c = "pistolet", "smg9"
local function shortPath(son, place, variant)
    return string.format("court_%s_%s_%d", SHORT[son], place, variant)
end
local function soundPath(son, place, variant)
    return string.format("%s_%s_%d", son, place, variant)
end

local function warmSounds(son, count, place)
    for variant = 1, count do
        sound.load(soundPath(son, place, variant))
    end
end
local function warmTails(son)
    sound.load("pont_" .. son .. "_1")
    sound.load("pont_" .. son .. "_2")
end
local function warmShort(son, place)
    if SHORT[son] then
        sound.load(shortPath(son, place, 1))
        sound.load(shortPath(son, place, 2))
    end
end

local function placeOf(ped)
    if not config.echo then
        return "dehors"
    end
    local interior = call("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", ped) or 0
    local valid = call("INTERIOR::IS_VALID_INTERIOR", "i32->b", interior) == true
    return if valid then "dedans" else "dehors"
end

local ROOF_POINTS = { { 0, 0 }, { 3, 3 }, { -3, -3 }, { 3, -3 }, { -3, 3 } }
local roof = { heights = {}, step = 0, at = 0, tail = -1, ground = buffer.create(16), normal = buffer.create(16) }

local function watchRoof(px, py, pz)
    if clock < roof.at then
        return
    end
    roof.at = clock + 0.1
    roof.step = roof.step % #ROOF_POINTS + 1
    local point = ROOF_POINTS[roof.step]
    local found = call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b",
        px + point[1], py + point[2], pz + 30, roof.ground, roof.normal)
    local above = if found == true then buffer.readf32(roof.ground, 0) - pz else 0
    roof.heights[roof.step] = if above > 3 then above else 0
end

local function underRoof()
    local height = roof.heights[1] or 0
    if config.pont <= 0 or height == 0 then
        return 0, 0
    end
    local covered = 0
    for _, above in roof.heights do
        covered += if above > 0 then 1 else 0
    end
    if covered < 3 then
        return 0, 0
    end
    return (covered / 5) * math.clamp(1.2 - height / 45, 0.5, 1), height
end

local area = { reach = 150, wall = { 0, 0, 0, 0, 0, 0, 0, 0 }, step = 0, at = 0, till = -1, early = 0, late = 0, decay = 1,
    hit = buffer.create(16), pos = buffer.create(16), normal = buffer.create(16), entity = buffer.create(16),
    place = "dehors", placeAt = 0 }

function area.ray(ped, px, py, pz)
    area.step = area.step % 8 + 1
    local angle = (area.step - 1) * math.pi / 4
    local dx, dy = math.cos(angle), math.sin(angle)
    local x, y, z = px + dx * 0.4, py + dy * 0.4, pz + 0.6
    local shape = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32",
        x, y, z, px + dx * area.reach, py + dy * area.reach, z, 1, ped, 4)
    if not shape or shape == 0 then
        area.failed = (area.failed or 0) + 1
        return
    end
    local status = call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32",
        shape, area.hit, area.pos, area.normal, area.entity, false)
    if status ~= 2 then
        area.failed = (area.failed or 0) + 1
        return
    end
    area.failed = 0
    local distance = 0
    if buffer.readu32(area.hit, 0) ~= 0 and math.abs(buffer.readf32(area.normal, 8)) < 0.75 then
        local hx, hy, hz = buffer.readf32(area.pos, 0) - px, buffer.readf32(area.pos, 4) - py, buffer.readf32(area.pos, 8) - z
        distance = math.clamp(math.sqrt(hx * hx + hy * hy + hz * hz), 0.5, area.reach)
    end
    area.wall[area.step] = distance
end

function area.judge()
    local closed, hits, total, far = 0, 0, 0, 0
    for _, distance in area.wall do
        if distance > 0 then
            closed += math.clamp(1 - distance / 60, 0, 1) / 8
            far += math.clamp((distance - 15) / 25, 0, 1) * math.clamp(1.6 - distance / 95, 0, 1) / 8
            hits += 1
            total += math.min(distance, 60)
        end
    end
    local mean = if hits > 0 then total / hits else 60
    if area.place == "dedans" then
        local large = math.clamp((mean - 4) / 12, 0, 1)
        return 0.5 * large, 0.35 * large, 0.6 + 1.8 * large
    elseif underRoof() > 0 then
        return 0.8, 0.14 + 0.2 * closed, 1.6 + 1.2 * closed
    end
    return 1, 0.5 * closed ^ 1.8 + 0.11 * far, math.max(0.5 + 1.6 * closed * (0.6 + mean / 40), 1.5 * math.min(1, 3 * far))
end

function area.update(ped, px, py, pz)
    if config.zone <= 0 or clock > area.till or (area.failed or 0) > 20 then
        if area.on then
            area.on = false
            area.step = 0
            vise.events.emit("kzt.sound.zone", { early = 0, late = 0, decay = 1 })
        end
        return
    end
    if clock >= area.placeAt then
        area.placeAt, area.place = clock + 0.5, placeOf(ped)
    end
    local many = if area.on then (if clock >= area.at then 1 else 0) else 8
    if many == 0 then
        return
    end
    area.at = clock + 0.06
    for _ = 1, many do
        area.ray(ped, px, py, pz)
    end
    area.on = true
    area.early, area.late, area.decay = area.judge()
    local message = { early = area.early * config.zone, late = area.late * config.zone, decay = area.decay }
    for i, distance in area.wall do
        message["w" .. (i - 1)] = distance
    end
    vise.events.emit("kzt.sound.zone", message)
end

local MAX_VOICES = 32

local function countVoices()
    local total, others = 0, 0
    for id, voice in sound.live do
        if clock > voice.stopAt then
            sound.live[id] = nil
        else
            total += 1
            others += if voice.npc then 1 else 0
        end
    end
    return total, others
end

local function roomForNpc(distance)
    local total, others = countVoices()
    local allowed = if clock - lastShot < 1.5 then math.clamp(27 - (total - others), 4, 14) else 20
    return others < (if distance > 150 then allowed * 0.6 else allowed), others >= 5 or clock - lastShot < 1.5
end

local function playVoice(name, x, y, z, options, npc)
    if (countVoices()) >= MAX_VOICES or sound.state == nil or sound.state == 2 then
        return nil
    end
    sound.id += 1
    sound.live[sound.id] = { npc = npc, stopAt = clock + 15 }
    vise.events.emit("kzt.sound.play", { id = sound.id, name = name, x = x, y = y, z = z,
        volume = options.volume, near = options.near, far = options.far, echo = options.echo })
    return sound.id
end

local FAR = 1500
local function reachOf(distance)
    return 10 * (math.max(distance, 10) / 10) ^ 0.5
end

local typeOf = {}

local function playShot(ped, weapon, silenced, x, y, z, npc, busy, distance)
    local place = placeOf(ped)
    local cover, height = 0, 0
    if place == "dehors" and (not npc or (not busy and (distance or 99) < 40)) then
        cover, height = underRoof()
        if cover > 0 then
            place = "dedans"
        end
    end
    local son = if silenced then weapon.muet else weapon.son
    local info = if silenced then MUTED[son] else weapon
    local variant = math.random(1, info.variantes - 1)
    if variant >= (lastVariant[son] or info.variantes) then
        variant += 1
    end
    lastVariant[son] = variant
    local path = if busy and SHORT[son] then shortPath(son, place, math.random(1, 2)) else soundPath(son, place, variant)
    local volume = (if npc then config.pnj else config.volume) * (config.types[typeOf[weapon]] or 1)
        * (if silenced then config.muet else 1) * (info.gain or 1) * (0.92 + math.random() * 0.16)
    volume = math.min(volume, 4)
    local options = { volume = volume, near = if not npc then 15 elseif silenced then 10 else reachOf(distance or 10),
        far = if silenced then 80 elseif npc then FAR else 300,
        echo = (if silenced then 0.6 else 1) * (if npc then math.clamp(((distance or 20) / 20) ^ 0.25, 1, 2) else 1) }
    if not playVoice(path, x, y, z, options, npc == true) and sound.state == 1 then
        logOnce("failed " .. path, weapon.name .. ": sound refused, " .. path)
    end
    if cover > 0 and clock - roof.tail >= 0.2 and (countVoices()) < 28 then
        roof.tail = clock
        options.volume, options.echo = math.min(volume * cover * config.pont, 4), 0
        local tail = string.format("pont_%s_%d", son, math.random(1, 2))
        if not playVoice(tail, x, y, z, options, npc == true) and sound.state == 1 then
            logOnce("failed " .. tail, weapon.name .. ": sound refused, " .. tail)
        end
        logOnce("roof " .. math.round(height / 5), string.format("shot under a roof, %.0f m above, strength %.2f", height, cover))
    end
end

local function updateListener()
    local x, y, z = call("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
    local _, _, yaw = call("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
    if x and yaw then
        sound.ears(x, y, z, yaw)
    end
end

local function changeVolume(step)
    config.volume = math.clamp(math.round((config.volume + step) * 10) / 10, 0, 2)
    saveSoon()
    say(string.format("Shot volume: %d%%", math.round(config.volume * 100)))
end

local function setStyle(index)
    config.style = index
    saveSoon()
end

local function setEnabled(on)
    enabled = on
    flash = nil
end

local function setNight(on)
    night = on
    call("CLOCK::SET_CLOCK_TIME", "i32,i32,i32,b->", if on then 0 else 12, 0, 0, false)
    call("CLOCK::PAUSE_CLOCK", "b->", on)
end

local police = { ignore = vise.storage.get("police"), start = nil, again = 0, look = 0, calm = 0, hidden = nil, trace = nil,
    flags = { 18, 20, 22, 23, 25, 26, 27 } }

function police.hide(ped, on)
    police.hidden = if on then ped else nil
    for _, flag in police.flags do
        call("VISE::_LAW_SET_PED_FLAG", "h,i32,b->b", ped, flag, on)
    end
end

function police.watch(ped)
    local trace = police.trace
    if clock > trace.till or trace.lines >= 12 then
        police.trace = nil
        return
    end
    local parts = { tostring(call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped)) .. " stars" }
    for slot = 0, 2 do
        for _, old in { false, true } do
            local id = call("LAW::_GET_WANTED_INCIDENT_FOR_PED", "h,i32,b->i32", ped, slot, old)
            if type(id) == "number" and id >= 0 then
                table.insert(parts, string.format("search %d%s", slot + 1, if old then " pending" else " active"))
            end
        end
    end
    local text = table.concat(parts, ", ")
    if text ~= trace.text then
        trace.text = text
        trace.lines += 1
        vise.log(string.format("%s never wanted, after %.1f s: %s", TAG, clock - trace.from, text))
    end
end

function police.hunt(ped)
    for slot = 0, 2 do
        local id = call("LAW::_GET_WANTED_INCIDENT_FOR_PED", "h,i32,b->i32", ped, slot, false)
        if type(id) == "number" and id >= 0 then
            return true
        end
    end
    return false
end

function police.clear(ped)
    call("PLAYER::CLEAR_PLAYER_WANTED_LEVEL", "h->", ped)
end

local function setNeverWanted(on)
    police.ignore, police.again, police.look = on, 0, 0
    vise.storage.set("police", on)
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    ped = if ped and vise.native.handle_valid(ped) then ped else nil
    if ped and on then
        local stars, hunt = call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped), police.hunt(ped)
        police.hide(ped, true)
        call("PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", ped, 0)
        police.clear(ped)
        police.calm = clock + 3
        police.trace = { from = clock, till = clock + 20, lines = 0 }
        vise.log(string.format("%s never wanted: %s stars, search %s, all cleared", TAG, tostring(stars), if hunt then "active" else "none"))
    end
    call("PLAYER::SET_MAX_WANTED_LEVEL", "i32->", if on then 0 else 6)
    if ped then
        call("PLAYER::SET_POLICE_IGNORE_PLAYER", "h,b->", ped, on)
        call("PLAYER::SET_EVERYONE_IGNORE_PLAYER", "h,b->", ped, false)
        call("LAW::_SUPPRESS_WITNESS_REPORTS_FOR_PED", "h,b->", ped, on)
        if not on then
            police.hide(ped, false)
        end
    end
end

local function neverWanted()
    if police.ignore ~= nil then
        return police.ignore
    end
    if police.start == nil then
        police.start = call("VISE::_LAW_GET_MAX_WANTED", "->i32") == 0
    end
    return police.start
end

local function updatePolice(ped)
    if police.ignore == nil then
        return
    end
    if not police.ignore or clock >= police.again then
        police.again = clock + 2
        call("PLAYER::SET_POLICE_IGNORE_PLAYER", "h,b->", ped, police.ignore)
        call("LAW::_SUPPRESS_WITNESS_REPORTS_FOR_PED", "h,b->", ped, police.ignore)
    end
    call("PLAYER::SET_MAX_WANTED_LEVEL", "i32->", if police.ignore then 0 else 6)
    if police.ignore and police.hidden ~= ped then
        police.hide(ped, true)
    end
    if police.ignore and clock < police.calm then
        police.clear(ped)
    end
    if police.ignore and clock >= police.look then
        police.look = clock + 0.25
        local stars = call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped)
        local hunt = police.hunt(ped)
        if hunt or (type(stars) == "number" and stars > 0) then
            police.clear(ped)
        end
        if police.trace then
            police.watch(ped)
        end
        if hunt and clock > police.calm then
            logOnce("new search", "never wanted: a new search started, cleared")
        end
    end
end

local NPC_RANGE = 1000
local npcs = {}
local found = buffer.create(16)
local bare = {}
local missing = { since = nil, most = 0 }
local roster = { index = 0, count = 0, at = 0 }
local now = vise.time.clock

local laps = { at = 0, part = nil, worst = 0, quiet = 0, lines = 0 }
local function lap(part)
    local at = now()
    if at - laps.at > laps.worst then
        laps.part, laps.worst = part, at - laps.at
    end
    laps.at = at
end
local function endLaps()
    if laps.worst > 0.01 and laps.at > laps.quiet and laps.lines < 30 then
        laps.quiet, laps.lines = laps.at + 10, laps.lines + 1
        vise.log(string.format("%s [STUTTER] %.0f ms: %s", TAG, laps.worst * 1000, laps.part))
    end
    laps.part, laps.worst = nil, 0
end

local FAMILY = {
    [0x18D5FA97] = 0x5875B5DC,
    [0xBE5B8969] = 0xB0942FB7,
    [0xC6E9A5C5] = 0x9B877501,
    [0x33431399] = 0x2E40179C,
    [0x39D5C192] = 0x298D4E30,
    [0xDC8FB3E9] = 0x77080F3E,
    [0xB7BBD827] = 0xACBF3E81,
    [0x451B04BC] = 0xF2FB85F4,
}
local others = {}
local held = buffer.create(16)

local function gunOf(hash)
    if not hash or hash == 0 then
        return nil
    elseif WEAPONS[hash] then
        return WEAPONS[hash]
    elseif others[hash] == nil then
        local group = call("WEAPON::GET_WEAPONTYPE_GROUP", "u32->i32", hash) or 0
        group = bit32.band(group, 0xFFFFFFFF)
        others[hash] = WEAPONS[FAMILY[group] or 0] or false
    end
    return others[hash] or nil
end

local function npcGun(other)
    local weapon = gunOf(call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", other))
    if not weapon and call("WEAPON::GET_CURRENT_PED_WEAPON", "h,buf,i32,b->b", other, held, 0, false) == true then
        weapon = gunOf(buffer.readu32(held, 0))
    end
    return weapon
end

local function consider(ped, other, px, py, pz)
    local entry = npcs[other]
    if other == ped or not vise.native.handle_valid(other) then
        return false
    end
    local weapon = npcGun(other)
    local x, y, z
    if weapon then
        x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", other, true)
    end
    if not x then
        return false
    end
    local dx, dy, dz = x - px, y - py, z - pz
    local far = dx * dx + dy * dy + dz * dz
    if far < 0.04 or far > NPC_RANGE * NPC_RANGE then
        return false
    end
    if not entry then
        entry = { last = -10 }
        npcs[other] = entry
        warmSounds(weapon.son, weapon.variantes, "dehors")
    end
    entry.weapon, entry.check = weapon, clock + 1
    return true
end

local function closestPed(x, y, z, radius)
    if call("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", x, y, z, radius,
        true, true, found, false, true, true, true) == true then
        return buffer.readstring(found, 0, 16)
    end
    return nil
end

local function lookAround(ped, px, py, pz, probes)
    for i = 1, probes do
        local reach = 3 + math.random() * (if i % 3 == 0 then 700 else 157)
        local angle = math.random() * math.pi * 2
        local other = closestPed(px + math.cos(angle) * reach, py + math.sin(angle) * reach, pz, 8 + reach * 0.16)
        if other and not npcs[other] then
            consider(ped, other, px, py, pz)
        end
    end
end

local function askRoster()
    if clock >= roster.at and roster.index >= roster.count then
        roster.at = clock + 45
        roster.index = 0
        roster.count = call("VISE::_POOL_SNAPSHOT", "i32->i32", 0) or 0
    end
end

local function searchMissing(ped, px, py, pz)
    if clock - missing.since > 5 and ticks % 4 ~= 0 then
        return
    end
    lookAround(ped, px, py, pz, 14)
end

local function checkFighters(ped, px, py, pz)
    for _ = 1, 10 do
        if roster.index >= roster.count then
            break
        end
        local other = call("VISE::_POOL_SNAPSHOT_AT", "i32,i32->h", 0, roster.index)
        roster.index += 1
        if other and not npcs[other] and not consider(ped, other, px, py, pz)
            and call("PED::IS_PED_IN_COMBAT", "h,h->b", other, ped) == true then
            bare[other] = clock + 1
        end
    end
    if missing.since then
        searchMissing(ped, px, py, pz)
    end
    if ticks % 15 ~= 0 then
        return
    end
    local fighters = call("PED::COUNT_PEDS_IN_COMBAT_WITH_TARGET_WITHIN_RADIUS", "h,v3,f32,i32->i32",
        ped, px, py, pz, NPC_RANGE, 0) or 0
    local known = 0
    if fighters > 0 then
        for other in npcs do
            if call("PED::IS_PED_IN_COMBAT", "h,h->b", other, ped) == true then
                known += 1
            end
        end
        for other, check in bare do
            if npcs[other] then
                bare[other] = nil
            elseif clock < check then
                known += 1
            elseif call("PED::IS_PED_IN_COMBAT", "h,h->b", other, ped) ~= true or consider(ped, other, px, py, pz) then
                bare[other] = nil
            else
                bare[other] = clock + 1
                known += 1
            end
        end
    elseif next(bare) then
        bare = {}
    end
    if fighters <= known then
        missing.since = nil
        if fighters == 0 then
            missing.most = 0
        end
        return
    end
    if not missing.since or fighters > missing.most then
        missing.since = clock
    end
    missing.most = math.max(missing.most, fighters)
    if clock - missing.since > 3 then
        askRoster()
    end
end

local bullets = { list = 0x95871D8, most = 100, base = nil, seen = {}, at = 0, known = -10 }

local function hasFired(other, entry)
    local signal = call("PED::IS_PED_SHOOTING", "h->b", other) == true
    local burst = call("PED::_GET_NUM_ACTIVE_BULLET_BATCHES_FOR_PED", "h->u32", other) or 0
    local flying = call("PED::_GET_NUM_ACTIVE_BULLETS_FOR_PED", "h->u32", other) or 0
    local sure = signal or burst > 0 or flying > (entry.flying or 0)
    local guess = false
    if entry.bullet and not sure then
        local since = call("PED::TIME_SINCE_PED_LAST_SHOT", "h->f32", other)
        guess = since ~= nil and since > 0 and since < 1
    end
    entry.flying, entry.bullet = flying, nil
    entry.why = if signal then "signal" elseif sure then "own bullet" else "bullet nearby"
    if sure then
        bullets.known = clock
    end
    return sure or guess
end

bullets.lines, bullets.noted = 0, -10
function bullets.note(other, ped, entry, distance)
    if bullets.lines >= 40 or clock - bullets.noted < 3 then
        return
    end
    bullets.lines, bullets.noted = bullets.lines + 1, clock
    vise.log(string.format("%s shot by another character: %s, %.0f m, %s, fighting the player: %s", TAG, entry.weapon.name,
        distance, entry.why, tostring(call("PED::IS_PED_IN_COMBAT", "h,h->b", other, ped))))
end

local function address(b, offset)
    return buffer.readu32(b, offset) + buffer.readu32(b, offset + 4) * 4294967296
end

local function newBullets(skim)
    if bullets.base == nil then
        bullets.base = tonumber(call("VISE::_GAME_IMAGE_BASE", "->u64") or "") or false
    end
    local list = bullets.base and vise.memory.read(bullets.base + bullets.list, bullets.most * 8 + 4)
    local count = if list then math.clamp(buffer.readi32(list, bullets.most * 8), 0, bullets.most) else 0
    local seen, fresh, left = {}, {}, 1
    for i = 0, count - 1 do
        local at = address(list, i * 8)
        if at > 65536 and (skim or bullets.seen[at]) then
            seen[at] = true
        elseif at > 65536 and left > 0 then
            seen[at] = true
            left -= 1
            bullets.next = clock + 0.15
            local batch = vise.memory.read(at + 0x48, 0x1AC)
            local first = if batch and buffer.readi32(batch, 0x1A8) > 0 then address(batch, 0x128) else 0
            local path = if first > 65536 then vise.memory.read(first, 0x20) else nil
            if path then
                local x, y, z = buffer.readf32(path, 16), buffer.readf32(path, 20), buffer.readf32(path, 24)
                local ahead = math.abs(x - buffer.readf32(path, 0)) + math.abs(y - buffer.readf32(path, 4))
                    + math.abs(z - buffer.readf32(path, 8))
                if ahead > 0.1 or address(batch, 0) ~= 0 then
                    table.insert(fresh, { x = x, y = y, z = z })
                end
            end
        end
    end
    bullets.seen = seen
    return fresh
end

local function checkBullets(ped, px, py, pz)
    if clock - math.max(lastShot, bullets.known) < 0.6 then
        bullets.skim = true
        return
    end
    local near = call("MISC::IS_BULLET_IN_AREA", "v3,f32,b->b", px, py, pz, NPC_RANGE + 50, false) == true
    lap("any bullet around")
    if not near then
        bullets.skim = false
        if next(bullets.seen) then
            bullets.seen = {}
        end
        return
    end
    if not bullets.skim and clock < (bullets.next or 0) then
        return
    end
    local fresh = newBullets(bullets.skim)
    bullets.skim = false
    lap("reading bullets")
    for _, bullet in fresh do
        local dx, dy, dz = bullet.x - px, bullet.y - py, bullet.z - pz
        local far = math.sqrt(dx * dx + dy * dy + dz * dz)
        local other = nil
        if far < NPC_RANGE then
            other = closestPed(bullet.x, bullet.y, bullet.z, 2) or closestPed(bullet.x, bullet.y, bullet.z, 6)
        end
        local mine = other == ped or far < 2.5
        if other and not mine and (npcs[other] or consider(ped, other, px, py, pz)) then
            npcs[other].bullet = true
        elseif not mine and far < NPC_RANGE then
            askRoster()
        end
    end
end

local crowd = { mostLights = 4, lightRange = 60, mostSmokes = 3, smokeRange = 30, lights = {}, smokes = {}, frame = 0.04 }

function crowd.muzzle(other, weapon, x, y, z)
    local object = weaponObject(other)
    if object then
        if muzzleBones[weapon] == nil then
            muzzleBones[weapon] = false
            for _, name in MUZZLE_BONES do
                local index = boneIndex(object, name)
                if index >= 0 then
                    muzzleBones[weapon] = index
                    break
                end
            end
        end
        if muzzleBones[weapon] then
            local mx, my, mz = bonePosition(object, muzzleBones[weapon], x, y, z)
            if mx then
                return mx, my, mz
            end
        end
    end
    local hand = boneIndex(other, "SKEL_R_Hand")
    if hand >= 0 then
        return bonePosition(other, hand, x, y, z)
    end
    return nil
end

function crowd.shot(other, entry, silenced, x, y, z, distance)
    if distance < 300 then
        area.till = math.max(area.till, clock + 6)
    end
    if not config.tireurs or silenced or distance > crowd.lightRange or crowd.frame > 0.08 then
        return
    end
    local weapon = entry.weapon
    local light = config.flash > 0
    if light and #crowd.lights >= crowd.mostLights then
        local far = 1
        for i, one in crowd.lights do
            if one.distance > crowd.lights[far].distance then
                far = i
            end
        end
        if crowd.lights[far].distance > distance then
            table.remove(crowd.lights, far)
        else
            light = false
        end
    end
    local smoke = config.fumee > 0 and distance < crowd.smokeRange and #crowd.smokes < crowd.mostSmokes and clock - (entry.smoke or -10) > 0.9
        and crowd.frame < 0.06 and assetLoaded("core")
    if not light and not smoke then
        return
    end
    local cx, cy, cz = call("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
    local fx, fy, fz = cameraForward()
    if cx then
        local dx, dy, dz = x - cx, y - cy, z - cz
        if distance > 4 and dx * fx + dy * fy + dz * fz < 0.35 * math.sqrt(dx * dx + dy * dy + dz * dz) then
            return
        end
    end
    local mx, my, mz = crowd.muzzle(other, weapon, x, y, z)
    if not mx then
        return
    end
    if light then
        table.insert(crowd.lights, { weapon = weapon, startAt = clock, distance = distance, x = mx, y = my, z = mz })
    end
    if smoke then
        entry.smoke = clock
        local handle = startEffect("core", "ent_amb_smoke_cig", mx, my, mz, 0.8 * weapon.taille * (0.6 + 0.4 * config.fumee))
        if handle > 0 then
            call("GRAPHICS::SET_PARTICLE_FX_LOOPED_COLOUR", "i32,f32,f32,f32->", handle, 0.8, 0.8, 0.8)
            call("GRAPHICS::SET_PARTICLE_FX_LOOPED_ALPHA", "i32,f32->", handle, math.min(0.35 * config.fumee, 1))
            table.insert(crowd.smokes, { handle = handle, stopAt = clock + 0.45 })
        end
    end
end

function crowd.update()
    local style = STYLES[config.style]
    for i = #crowd.lights, 1, -1 do
        local one = crowd.lights[i]
        local left = 1 - (clock - one.startAt) / style.flash
        if left > 0 then
            local color = style.couleur
            drawLight(one.x, one.y, one.z, color[1], color[2], color[3], one.weapon.portee * style.portee,
                one.weapon.force * left * style.force * config.flash * 0.8)
        else
            table.remove(crowd.lights, i)
        end
    end
    for i = #crowd.smokes, 1, -1 do
        if clock >= crowd.smokes[i].stopAt then
            stopEffect(crowd.smokes[i].handle)
            table.remove(crowd.smokes, i)
        end
    end
end

local function updateNpcShots(ped, px, py, pz)
    if not enabled or config.pnj <= 0 then
        if next(npcs) then
            npcs = {}
        end
        return
    end
    lookAround(ped, px, py, pz, math.clamp(math.ceil((clock - bullets.at) * 400), 3, 16))
    bullets.at = clock
    lap("looking for other characters")
    checkFighters(ped, px, py, pz)
    lap("missing enemies")
    for other, entry in npcs do
        if clock >= entry.check and not consider(ped, other, px, py, pz) then
            npcs[other] = nil
        elseif hasFired(other, entry) and clock - entry.last >= entry.weapon.pause then
            local weapon = npcGun(other)
            local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", other, true)
            if weapon and x then
                entry.last, entry.weapon = clock, weapon
                local silenced = weapon.muet ~= nil
                    and call("WEAPON::_IS_PED_CURRENT_WEAPON_SILENCED", "h->b", other) == true
                local dx, dy, dz = x - px, y - py, z - pz
                local distance = math.sqrt(dx * dx + dy * dy + dz * dz)
                crowd.shot(other, entry, silenced, x, y, z, distance)
                local room, busy = roomForNpc(distance)
                if room then
                    lap("room for a sound")
                    playShot(other, weapon, silenced, x, y, z + 0.5, true, busy, distance)
                    bullets.note(other, ped, entry, distance)
                    lap("sound of another character")
                end
            end
        end
    end
    lap("listening to other characters")
    checkBullets(ped, px, py, pz)
end

local trip = nil
local outs = { ground = buffer.create(16), normal = buffer.create(16), water = buffer.create(16) }

local function aimStreaming(x, y, z)
    call("STREAMING::SET_FOCUS_POS_AND_VEL", "v3,v3->", x, y, z, 0, 0, 0)
    call("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", x, y, z)
end

local function putAt(who, x, y, z)
    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", who, x, y, z, false, false, false, 0)
    call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", who, 0, 0, 0)
end

local function endTrip(message)
    call("STREAMING::LOAD_SCENE_STOP", "->")
    call("STREAMING::CLEAR_FOCUS", "->")
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", trip.who, false)
    trip = nil
    say(message)
end

local function startTrip()
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if trip then
        return "Already teleporting"
    elseif not ped or not vise.native.handle_valid(ped)
        or call("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS", "->b") == true then
        return "Not possible right now"
    elseif call("MAP::IS_WAYPOINT_ACTIVE", "->b") ~= true then
        return "Set a marker on the map first"
    end
    local x, y = call("MAP::_GET_WAYPOINT_COORDS", "->v3")
    local car = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    local who = if car and vise.native.handle_valid(car) then car else ped
    local fromX, fromY, fromZ = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", who, true)
    if not x or not fromX then
        return "Not possible right now"
    end
    trip = { ped = ped, who = who, x = x, y = y, start = clock, phase = "search", samples = 0,
        lift = if who == ped then 0.6 else 1.2, from = { fromX, fromY, fromZ } }
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", who, true)
    aimStreaming(x, y, 200)
    if call("STREAMING::LOAD_SCENE_START_SPHERE", "v3,f32,i32->b", x, y, 200, 60, 0) ~= true then
        call("STREAMING::LOAD_SCENE_STOP", "->")
        trip.loaded = call("STREAMING::LOAD_SCENE_START_SPHERE", "v3,f32,i32->b", x, y, 200, 60, 0) ~= true
    end
    say("Teleporting...")
    return nil
end

local function landingHeight(x, y, lift)
    if call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", x, y, 1000, outs.ground, outs.normal) ~= true then
        return nil
    end
    local ground = buffer.readf32(outs.ground, 0)
    if ground ~= ground or ground < -150 or ground > 1000 then
        return nil
    end
    for _, from in { ground + 3, math.max(ground, 0) + 40 } do
        if call("WATER::GET_WATER_HEIGHT_NO_WAVES", "v3,buf->b", x, y, from, outs.water) == true then
            local water = buffer.readf32(outs.water, 0)
            if water > ground + 0.3 and water < ground + 80 and water > -20 and water < 300 then
                return water + 0.5
            end
        end
    end
    return (if ground < -0.5 then 0 else ground) + lift
end

local function updateTrip(ped)
    local time = clock - trip.start
    if ped ~= trip.ped or call("ENTITY::DOES_ENTITY_EXIST", "h->b", trip.who) == false then
        endTrip("Teleport cancelled")
        return
    end
    if trip.phase == "settle" then
        if clock - trip.landed > 0.3 then
            endTrip("Teleported")
        end
        return
    elseif trip.phase == "back" then
        call("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", trip.from[1], trip.from[2], trip.from[3])
        local ready = call("ENTITY::HAS_COLLISION_LOADED_AROUND_POSITION", "v3->b", trip.from[1], trip.from[2], trip.from[3])
        if (ready == true and clock - trip.landed > 1) or clock - trip.landed > 8 then
            endTrip("Could not load that place")
        end
        return
    end
    call("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", trip.x, trip.y, 1000)
    call("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", trip.x, trip.y, 25)
    if not trip.loaded then
        if call("STREAMING::IS_LOAD_SCENE_LOADED", "->b") ~= true and time < 2.5 then
            return
        end
        trip.loaded = true
    end
    local z = landingHeight(trip.x, trip.y, trip.lift)
    if not z then
        trip.samples = 0
        if time > 1.2 then
            local heights = { 40, 8, 140 }
            aimStreaming(trip.x, trip.y, heights[math.floor(time / 1.5) % 3 + 1])
        end
        if time > 6 and not trip.above then
            trip.above = true
            putAt(trip.who, trip.x, trip.y, 300)
        elseif time > 16 then
            trip.phase, trip.landed = "back", clock
            aimStreaming(trip.from[1], trip.from[2], trip.from[3])
            putAt(trip.who, trip.from[1], trip.from[2], trip.from[3])
        end
        return
    end
    if call("ENTITY::HAS_COLLISION_LOADED_AROUND_POSITION", "v3->b", trip.x, trip.y, z) == true then
        trip.samples += 1
    else
        trip.samples = 0
    end
    if trip.samples >= 3 or time > 10 then
        putAt(trip.who, trip.x, trip.y, z)
        trip.phase, trip.landed = "settle", clock
    end
end

local ARSENAL = {
    { name = "Pistols", guns = {
        { 0x362C337E, "Beretta 92FS", "pistol_military", 120 },
        { 0xB46F4EFE, "Beretta 93R", "pistol_military", 150 },
        { 0xA0F6D6A7, "Bersa Thunder 380", "pistol_civilian", 120 },
        { 0x63701876, "Colt M1911A1", "pistol_service", 120 },
        { 0x29EB8AE0, "Desert Eagle .50", "pistol_fiftycal", 120 },
        { 0x5875B5DC, "Glock 17", "pistol_polymer", 120 },
        { 0x58A6DAA2, "Glock 17 Switch", "pistol_polymer", 150 },
        { 0x9FCAD864, "Smith & Wesson M&P9", "pistol_tactical", 120 },
    } },
    { name = "Revolvers", guns = {
        { 0x63900E61, "Colt Python", "revolver_magnum", 90 },
        { 0xB0942FB7, "S&W Model 10", "revolver_civilian", 90 },
        { 0x796A1F2A, "S&W Model 29", "revolver_long", 90 },
        { 0x40C2BFB8, "S&W Model 642", "revolver_compact", 90 },
        { 0xA96D4140, "Taurus Raging Hunter", "revolver_heavy", 90 },
    } },
    { name = "SMGs", guns = {
        { 0x42A2194A, "B&T APC9K", "smg_combatpdw", 250 },
        { 0x3B209582, "B&T MP9", "smg_tactical", 250 },
        { 0x78F78BAD, "FN P90", "smg_assault", 250 },
        { 0x9B877501, "H&K MP5A3", "smg_compact", 250 },
        { 0xEDDA1BF8, "H&K MP5K", "smg_compact", 250 },
        { 0x5EA6E528, "IMI Uzi", "smg_heavy", 250 },
        { 0x241C85A2, "Ingram MAC-10", "smg_micro", 250 },
        { 0x817F229B, "Intratec TEC-9", "smg_machine", 250 },
    } },
    { name = "Shotguns", guns = {
        { 0xA4C51AAE, "Benelli M4", "shotgun_combat", 80 },
        { 0x218CBD7D, "Beretta A391 Short", "shotgun_semiauto", 80 },
        { 0x2E40179C, "Beretta A391 Xtrema2", "shotgun_semiauto", 80 },
        { 0x6EE185AC, "Beretta DT11", "shotgun_double", 80 },
        { 0xDD26FA33, "Beretta DT11 Sawed-Off", "shotgun_double", 80 },
        { 0x8A47693C, "Franchi SPAS-12", "shotgun_assault", 80 },
        { 0xF238661C, "Remington 870", "shotgun_pumpaction", 80 },
        { 0x73C0E6BD, "Remington 870 TAC-14", "shotgun_pumpaction", 80 },
        { 0x62315124, "Saiga-12K", "shotgun_auto", 80 },
        { 0x3A7F4DE1, "Stevens 311", "shotgun_sbs", 80 },
        { 0xF6A49C8C, "Stevens 311 Sawed-Off", "shotgun_sbs", 80 },
    } },
    { name = "Rifles", guns = {
        { 0x5DD5E66D, "AKM", "autorifle_assault", 240 },
        { 0x298D4E30, "Colt M4A1", "autorifle_carbine", 240 },
        { 0xD20C3144, "FN FAL", "autorifle_battle", 240 },
        { 0xB371B958, "H&K HK433", "autorifle_special", 240 },
        { 0x01B42DD9, "Micro Draco", "autorifle_assault", 240 },
        { 0xCF339C0D, "Mk 14 EBR", "tacrifle_marksman", 180 },
        { 0x5694B416, "Ruger 10/22", "tacrifle_sporting", 180 },
        { 0x77080F3E, "Ruger Mini-14", "tacrifle_hunting", 180 },
        { 0xE685E32F, "Ruger PC Carbine", "tacrifle_carbine", 180 },
        { 0x1CDD313E, "Springfield Hellion", "autorifle_bullpup", 240 },
        { 0xACBF3E81, "Springfield M1A", "tacrifle_marksman", 180 },
    } },
    { name = "Snipers", guns = {
        { 0xF6F083A9, "GM6 Lynx", "sniper_heavy", 60 },
        { 0x13A8DC79, "Remington 700", "sniper_country", 60 },
        { 0xC4E9D4ED, "Remington 700 AICS", "sniper_hunter", 60 },
        { 0x3DB03763, "Remington 700 PSS", "sniper_hunter", 60 },
        { 0x2F824957, "Remington MSR", "sniper_service", 60 },
    } },
    { name = "Heavy", guns = {
        { 0x9C7767FE, "Arras Bullhead", "launched_speargun", 20 },
        { 0xCECD88AB, "Arras Flasher", "special_flaregun", 25 },
        { 0xD1882243, "FN M249", "heavy_combatmg", 300 },
        { 0xF2FB85F4, "M60E6", "heavy_gpmg", 300 },
        { 0x1FEF3CBD, "M72 LAW", "launched_rpg", 20 },
        { 0x5DDF8E20, "M72 LAW (Homing)", "launched_rpg", 20 },
        { 0x9A605B86, "M79", "launched_compactgl", 20 },
        { 0x7115D13A, "Milkor MGL", "launched_grenade", 20 },
    } },
}
for _, family in ARSENAL do
    for _, gun in family.guns do
        if WEAPONS[gun[1]] then
            typeOf[WEAPONS[gun[1]]] = family.name
        end
    end
end
local armory = { family = 1, gun = 1, giving = nil }

local giveGun
do
    local function player()
        local ped = call("PLAYER::PLAYER_PED_ID", "->h")
        return if ped and vise.native.handle_valid(ped) then ped else nil
    end
    local function owns(ped, hash)
        return call("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", ped, hash, 0, false) == true
    end

    function giveGun(gun)
        local ped = player()
        if not ped then
            return
        end
        if not owns(ped, gun[1]) then
            local fine, taken = pcall(vise.native.call, "VISE::_GIVE_ITEM_TO_PED", "h,u32,i32,i32->i32", ped, gun[1], 1, 1)
            if not fine or taken ~= 1 then
                vise.log(TAG .. " weapon refused: " .. gun[2] .. ", " .. tostring(taken))
                say("The game refused the " .. gun[2])
                return
            end
        end
        armory.giving = { gun = gun, till = clock + 5, step = "own" }
    end

    local ticks = 0
    vise.on_tick(function()
        ticks += 1
        local job = armory.giving
        if not job or ticks % 5 ~= 0 then
            return
        end
        local ped, gun = player(), job.gun
        if not ped then
            armory.giving = nil
        elseif job.step == "own" and owns(ped, gun[1]) then
            call("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", ped, gun[1], true, 0, false, false, 4)
            local ammo = call("WEAPON::GET_PED_AMMO_TYPE_FROM_WEAPON", "h,u32->u32", ped, gun[1])
            if not ammo or ammo == 0 then
                ammo = call("WEAPON::_GET_DEFAULT_AMMO_TYPE_FOR_WEAPON", "u32->u32", gun[1])
            end
            if ammo and ammo ~= 0 then
                local left = call("WEAPON::GET_PED_AMMO_BY_TYPE", "h,u32->i32", ped, ammo) or 0
                if left < gun[4] then
                    call("WEAPON::SET_PED_AMMO_BY_TYPE", "h,u32,i32,u32->", ped, ammo, gun[4], 0xE5191663)
                end
            end
            job.step = "hold"
            job.till = clock + 4
        elseif job.step == "hold" and call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", ped) == gun[1] then
            call("WEAPON::_REFILL_AMMO_IN_CURRENT_PED_WEAPON", "h->b", ped)
            armory.giving = nil
            say(gun[2] .. " ready")
        elseif clock > job.till then
            armory.giving = nil
            vise.log(string.format("%s weapon not confirmed (%s): %s", TAG, job.step, gun[2]))
            say(if job.step == "own" then "The game did not give the " .. gun[2] else gun[2] .. " is in your weapon wheel")
        end
    end)
end

local powers = { ped = nil, god = false, ammo = 1, steady = false, car = nil, at = 0 }
local tell = say

local function setInvincible(ped, on)
    local tense = call("PED::IS_PED_USING_ACTION_MODE", "h->b", ped) == true
    call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", ped, on)
    if not on or (not tense and call("PED::IS_PED_USING_ACTION_MODE", "h->b", ped) == true) then
        call("PED::SET_PED_USING_ACTION_MODE", "h,b,i32->", ped, false, -1)
    end
end

local function fillFocus(ped)
    if call("PLAYER::IS_SPECIAL_ABILITY_ENABLED", "h,i32->b", ped, 0) ~= true then
        return false
    end
    local before = call("PLAYER::_GET_PLAYER_SPECIAL_ABILITY_METER", "h,i32->f32", ped, 0) or 0
    for _ = 1, 8 do
        call("PLAYER::_CHANGE_PED_SPECIAL_ABILITY_METER", "h,i32,f32,b,b->", ped, 0, 100, true, false)
        local after = call("PLAYER::_GET_PLAYER_SPECIAL_ABILITY_METER", "h,i32->f32", ped, 0) or 0
        if after <= before + 0.01 then
            break
        end
        before = after
    end
    return true
end

local SUPPLIES = { { hash = 0x2D06662E, name = "Zombix", most = 5 }, { hash = 0x11B52F05, name = "Adrenaline", most = 3 } }
local WAYS = { 0, 3, 2 }
local supply = nil

vise.events.on("kzt.bag.result", function(answer)
    if supply and type(answer) == "table" then
        supply.answer = answer
    end
end)

local function countSupply(ped, hash)
    local bag = call("INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED", "h->i32", ped)
    if not bag or bag == 0 or bag == -1 then
        return nil
    end
    local count = tonumber(call("INVENTORY::_INVENTORY_GET_ITEM_QUANTITY_WITH_ITEMID", "i32,u32,b->u64", bag, hash, false) or "")
    return if count and count < 1000 then count else 0
end

local function updateSupply(ped)
    local item = SUPPLIES[supply.item]
    if not item then
        tell(table.concat(supply.notes, ", "))
        for _, line in supply.tried do
            vise.log(TAG .. " " .. line)
        end
        vise.log(TAG .. " consumables: " .. table.concat(supply.notes, ", "))
        supply = nil
        return
    end
    local count = countSupply(ped, item.hash)
    local waited = clock - supply.at
    if supply.had and ((count == supply.had and waited < 1.5) or waited < 0.3) then
        return
    end
    if supply.had then
        table.insert(supply.tried, string.format("%s %s, %d -> %s", item.name, supply.taken, supply.had, tostring(count)))
        supply.had = nil
    end
    if count and count > 0 and count < item.most and not supply.filled then
        supply.filled, supply.answer = true, nil
        vise.events.emit("kzt.bag.fill", { hash = item.hash, most = item.most, have = count })
        local answer = supply.answer
        supply.at, supply.had = clock, count
        supply.taken = if answer then string.format("pack: answer %s, %s found in %s, %s items read", tostring(answer.code),
            tostring(answer.found), tostring(answer.packs), tostring(answer.seen)) else "pack: no answer from the module"
        return
    end
    if count ~= 0 or supply.way >= #WAYS then
        table.insert(supply.notes, string.format("%s %s/%d", item.name, tostring(count or "?"), item.most)
            .. (if count == 0 then " (pick one up first)" else ""))
        supply.item, supply.way, supply.filled = supply.item + 1, 0, nil
        return
    end
    supply.way += 1
    supply.at, supply.had = clock, count
    supply.taken = string.format("way %d: %s", WAYS[supply.way], tostring(call("VISE::_GIVE_ITEM_TO_PED", "h,u32,i32,i32->i32",
        ped, item.hash, item.most, WAYS[supply.way])))
end

local function currentCar(ped)
    if call("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", ped, false) ~= true then
        return nil
    end
    local car = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    return if car and vise.native.handle_valid(car) then car else nil
end

local function healCar(car)
    call("VEHICLE::SET_VEHICLE_ENGINE_HEALTH", "h,f32->", car, 1)
    call("VEHICLE::SET_VEHICLE_BODY_HEALTH", "h,f32->", car, 1)
    call("VEHICLE::SET_VEHICLE_PETROL_TANK_HEALTH", "h,f32->", car, 1)
end

local function protectCar(car, on)
    call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", car, on)
    call("VEHICLE::SET_VEHICLE_STRONG", "h,b->", car, on)
    call("VEHICLE::SET_VEHICLE_CAN_BE_VISIBLY_DAMAGED", "h,b->", car, not on)
    call("VEHICLE::_SET_VEHICLE_DEFORMATION_DISABLED", "h,b->", car, on)
    call("VEHICLE::_SHIELD_VEHICLE_PROOFS", "h,b->", car, not on)
end

local function fixTyres(car, all)
    local burst = false
    for tyre = 0, 7 do
        if all or call("VEHICLE::IS_VEHICLE_TYRE_BURST", "h,i32,b->b", car, tyre, false) == true then
            call("VEHICLE::SET_VEHICLE_TYRE_FIXED", "h,i32->", car, tyre)
            burst = true
        end
    end
    return burst
end

local mend = { car = nil, floor = 0, tries = 0, again = 0, ready = 0 }

function mend.fix(car, all)
    call("VEHICLE::SET_VEHICLE_FIXED", "h->", car)
    if all then
        fixTyres(car, true)
    end
    healCar(car)
    if config.blinde then
        protectCar(car, true)
    end
end

function mend.damage(car)
    local total = 0
    for _, part in { "GET_VEHICLE_ENGINE_HEALTH", "GET_VEHICLE_BODY_HEALTH", "GET_VEHICLE_PETROL_TANK_HEALTH" } do
        local health = call("VEHICLE::" .. part, "h->f32", car)
        if type(health) == "number" and health == health then
            total += math.clamp(1 - health, 0, 2)
        end
    end
    local level = call("VEHICLE::_GET_VEHICLE_BODY_DAMAGE_LEVEL", "h->f32", car)
    if type(level) == "number" and level == level then
        total += math.clamp(level, 0, 2)
    end
    local lost = call("VEHICLE::GET_VEHICLE_NUM_OF_BROKEN_OFF_PARTS", "h->i32", car)
    if type(lost) == "number" then
        total += math.clamp(lost, 0, 50)
    end
    for door = 0, 5 do
        if call("VEHICLE::IS_VEHICLE_DOOR_DAMAGED", "h,i32->b", car, door) == true then
            total += 1
        end
    end
    return total
end

function mend.update(ped)
    local car = config.repare and currentCar(ped)
    if not car then
        mend.car = nil
        return
    end
    if clock < mend.ready then
        return
    end
    if car ~= mend.car or clock >= mend.again then
        mend.car, mend.floor, mend.tries, mend.again = car, 0, 0, clock + 15
    end
    local burst = fixTyres(car, false)
    local damage = mend.damage(car)
    mend.floor = math.min(mend.floor, damage)
    if not burst and damage <= mend.floor + 0.005 then
        mend.tries = 0
        return
    end
    mend.fix(car, false)
    mend.ready = clock + 0.5
    mend.tries += 1
    logOnce("instant", string.format("instant repair: vehicle repaired, damage %.2f", damage))
    if mend.tries >= 5 then
        mend.floor, mend.tries = damage, 0
        logOnce("repair", string.format("instant repair: %.2f left that the game does not repair", damage))
    end
end

function mend.set(on)
    config.repare = on
    saveSoon()
    mend.car, mend.ready = nil, 0
    local ped = on and call("PLAYER::PLAYER_PED_ID", "->h")
    local car = ped and vise.native.handle_valid(ped) and currentCar(ped)
    if car then
        mend.fix(car, true)
    end
end

local function updateCar(ped)
    if powers.car and not vise.native.handle_valid(powers.car) then
        powers.car = nil
    end
    if not config.blinde then
        if powers.car then
            protectCar(powers.car, false)
            powers.car = nil
        end
        return
    end
    local car = currentCar(ped)
    if not car then
        return
    end
    if car ~= powers.car or call("ENTITY::GET_ENTITY_CAN_BE_DAMAGED", "h->b", car) == true then
        if powers.car and car ~= powers.car then
            protectCar(powers.car, false)
        end
        protectCar(car, true)
        healCar(car)
        powers.car = car
    end
    fixTyres(car, false)
end

local MINDS = { { key = 0x257E5BAC, name = "Jason" }, { key = 0x2FE5AF54, name = "Lucia" } }
local mind = { from = 10, at = 0, told = false }

local function readMinds()
    local list = {}
    for i, who in MINDS do
        local score = call("PLAYER::_GET_STORY_CHARACTER_TEMPERAMENT_VALUE", "i32->f32", who.key)
        local broken = call("PLAYER::_GET_STORY_CHARACTER_TEMPERAMENT_CONDITION", "u32->i32", who.key)
        if type(score) ~= "number" or score ~= score or score < -101 or score > 11 or type(broken) ~= "number" then
            return nil
        end
        list[i] = { score = score, broken = broken }
    end
    return list
end

local function describeMinds(list)
    local parts = {}
    for i, mood in list do
        local score = mood.score
        local level = if mood.broken == 3 then "Irredeemable" elseif score > -11 then "Professional"
            elseif score > -41 then "Hardened" elseif score > -71 then "Violent" else "Psycho"
        parts[i] = string.format("%s %s (%d)", MINDS[i].name, level, math.round(score))
    end
    return table.concat(parts, ", ")
end

local function calmMinds(now)
    for i, mood in now do
        if mood.broken ~= 0 then
            call("PLAYER::_SET_STORY_CHARACTER_TEMPERAMENT_CONDITION", "i32,i32->", MINDS[i].key, 0)
        end
        if math.abs(mood.score) > 0.05 then
            call("PLAYER::_SET_STORY_CHARACTER_TEMPERAMENT_VALUE", "u32,f32->", MINDS[i].key, 0)
        end
    end
end

local function setMental(on)
    config.mental = on
    saveSoon()
    if not on then
        return "Mental state follows the game again"
    end
    local now = readMinds()
    if not now then
        return "Not available right now"
    end
    vise.log(TAG .. " mental state reset, before: " .. describeMinds(now))
    calmMinds(now)
    return "Mental state reset to 0 and frozen"
end

local function updateMinds(ped)
    if not ped then
        mind.from = clock + 10
        return
    end
    if clock < mind.at or clock < mind.from then
        return
    end
    mind.at = clock + 1
    if mind.told and not config.mental then
        return
    end
    local now = readMinds()
    if not now then
        return
    end
    if not mind.told then
        mind.told = true
        vise.log(TAG .. " mental state: " .. describeMinds(now) .. (if config.mental then ", reset and frozen" else ""))
    end
    if config.mental then
        for i, mood in now do
            if math.abs(mood.score) > 0.05 or mood.broken ~= 0 then
                logOnce("mental " .. i, string.format("mental state of %s: %.1f reset to 0", MINDS[i].name, mood.score))
            end
        end
        calmMinds(now)
    end
end

local function setSteady(ped, on)
    call("PED::SET_PED_CAN_RAGDOLL", "h,b->", ped, not on)
    call("PED::SET_PED_CAN_RAGDOLL_FROM_PLAYER_IMPACT", "h,b->", ped, not on)
end

local stand = { ped = nil, bones = nil, riding = false, falling = 0, till = 0, at = 0, low = 0, tries = 0, pos = nil, up = 0, down = 0,
    ground = buffer.create(16), normal = buffer.create(16) }

function stand.height(ped)
    if stand.ped ~= ped then
        stand.ped, stand.bones = ped, {}
        for i, name in { "SKEL_Head", "SKEL_L_Foot", "SKEL_R_Foot", "SKEL_Pelvis" } do
            local index = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat(name))
            if type(index) ~= "number" or index < 0 then
                stand.bones = nil
                logOnce("bone", "no ragdoll: bone not found, " .. name)
                break
            end
            stand.bones[i] = index
        end
    end
    if not stand.bones then
        return nil
    end
    local z = {}
    for i, index in stand.bones do
        local _, _, bone = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, index)
        if type(bone) ~= "number" or bone ~= bone then
            return nil
        end
        z[i] = bone
    end
    local feet = math.min(z[2], z[3])
    return z[1] - feet, z[4] - feet
end

function stand.update(ped, px, py, pz, dt)
    local riding = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", ped, false) == true
    local falling = not riding and call("PED::IS_PED_FALLING", "h->b", ped) == true
    local ragdoll = not riding and call("PED::IS_PED_RAGDOLL", "h->b", ped) == true
    local last, speed = stand.pos, 0
    stand.pos = { px, py, pz }
    if last and dt > 0 then
        speed = math.sqrt((px - last[1]) ^ 2 + (py - last[2]) ^ 2) / dt
    end
    stand.falling = if falling then stand.falling + dt else 0
    if not riding and (stand.riding or ragdoll or stand.falling > 0.4 or (speed > 9 and speed < 60)) then
        if clock > stand.till then
            stand.tries, stand.low = 0, 0
        end
        stand.till, stand.up, stand.down = clock + 4, 0, 0
    end
    stand.riding = riding
    if riding or clock > stand.till or clock < stand.at or stand.tries >= 12 then
        return
    end
    local height, hips = stand.height(ped)
    if not height or height > 0.7 then
        stand.low, stand.down = 0, 0
        stand.up = if height and height > 1 and not falling and not ragdoll then stand.up + dt else 0
        if stand.up > (if speed < 3 then 0.5 else 1.2) then
            stand.till = 0
        end
        return
    end
    stand.up = 0
    stand.low += 1
    stand.down = if speed < 0.5 then stand.down + dt else 0
    if stand.low < 2 or (hips > 0.42 and stand.down < 1.2) or call("PED::IS_PED_SWIMMING", "h->b", ped) == true then
        return
    end
    if call("PED::IS_PED_GETTING_INTO_A_VEHICLE", "h->b", ped) == true then
        stand.till = 0
        return
    end
    if falling then
        local found = call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", px, py, pz + 1, stand.ground, stand.normal)
        if found ~= true or pz - buffer.readf32(stand.ground, 0) > 5 then
            return
        end
    end
    stand.tries += 1
    stand.at, stand.till, stand.low, stand.down = clock + 0.2, math.max(stand.till, clock + 1.5), 0, 0
    local loose = stand.tries % 3 == 0
    if loose then
        setSteady(ped, false)
    end
    call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, true)
    if loose then
        setSteady(ped, true)
    end
    logOnce("stand " .. stand.tries, string.format("no ragdoll: back up, try %d, head %.2f m and pelvis %.2f m above the feet%s", stand.tries, height, hips,
        if ragdoll then ", ragdoll" else ""))
end

local function refill()
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if not ped or not vise.native.handle_valid(ped) then
        return "Not available right now"
    end
    local most = call("PED::GET_PED_MAX_HEALTH", "h->i32", ped)
    if most and most > 0 then
        call("ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64,b,b->", ped, most, "0x0000000000000000", "0x0000000000000000",
            false, false)
    end
    call("PED::_RESTORE_PED_STAMINA", "h,f32->", ped, 1)
    local focus = fillFocus(ped)
    supply = supply or { item = 1, way = 0, at = clock, had = nil, notes = {}, tried = {} }
    return if focus then "Health, stamina and focus are full" else "Health and stamina are full"
end

local function updatePowers()
    if clock < powers.at then
        return
    end
    powers.at = clock + 0.25
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if not ped or not vise.native.handle_valid(ped) then
        updateMinds(nil)
        return
    end
    updateMinds(ped)
    local changed = ped ~= powers.ped
    if config.dieu and (changed or not powers.god or call("ENTITY::GET_ENTITY_CAN_BE_DAMAGED", "h->b", ped) == true) then
        setInvincible(ped, true)
    elseif powers.god and not config.dieu then
        setInvincible(ped, false)
    end
    if config.focus then
        local meter = call("PLAYER::_GET_PLAYER_SPECIAL_ABILITY_METER", "h,i32->f32", ped, 0)
        if meter and meter < 99.9 then
            fillFocus(ped)
        end
    end
    if config.balles ~= powers.ammo or (changed and config.balles > 1) then
        call("WEAPON::_SET_PED_INFINITE_AMMO_ALL", "h,b->", ped, config.balles > 1)
        call("WEAPON::_SET_PED_INFINITE_AMMO_CLIP", "h,b->", ped, config.balles == 3)
    end
    if config.debout or powers.steady then
        setSteady(ped, config.debout)
    end
    updateCar(ped)
    mend.update(ped)
    if supply then
        updateSupply(ped)
    end
    powers.ped, powers.god, powers.ammo, powers.steady = ped, config.dieu, config.balles, config.debout
end
vise.on_tick(updatePowers)

local SUPPRESSORS = {
    [0x63701876] = { 0x68553697, 0x91F589DF },
    [0x362C337E] = { 0x50C0E27C },
    [0x5875B5DC] = { 0x4CDD20B8, 0xA789560F },
    [0x9FCAD864] = { 0x2CFFE32A },
    [0xA0F6D6A7] = { 0xFAC599CF },
    [0x78F78BAD] = { 0xF9AC5A7E, 0x085E77E2 },
    [0x3B209582] = { 0xACC192B1 },
    [0x42A2194A] = { 0x7149C682 },
    [0x9B877501] = { 0x935A2D71, 0xE08CC7D5 },
    [0xEDDA1BF8] = { 0x935A2D71, 0xEE1562E6 },
    [0xF238661C] = { 0xEAAFF938 },
    [0xA4C51AAE] = { 0x44FB9C6F },
    [0xD20C3144] = { 0x45CB688C },
    [0x298D4E30] = { 0xF70AEB6B, 0xDCC9B6E9 },
    [0x1CDD313E] = { 0x31C13B2F },
    [0x01B42DD9] = { 0xAF9EDAC0 },
    [0x5DD5E66D] = { 0xAF9EDAC0, 0xBF1579AD },
    [0xB371B958] = { 0xD1B184C9 },
    [0xE685E32F] = { 0x4C2E6A8A },
    [0xCF339C0D] = { 0x047BB728 },
    [0x77080F3E] = { 0xD9554CCD },
    [0x5694B416] = { 0x2E809D09 },
    [0x2F824957] = { 0xC434F4E4 },
    [0x13A8DC79] = { 0xEEAD0309 },
    [0x3DB03763] = { 0x5CAB5062 },
    [0xC4E9D4ED] = { 0x5CAB5062 },
}

local names = { index = 1, set = {}, replaced = {}, pass = 0, at = 0, errors = 0, line = nil, lines = 0 }
do
    local GUNS = {
        { 0x63701876, 0x79ED8F18, "Colt M1911A1", "M1911A1", { "Duke 1922" }, {} },
        { 0x29EB8AE0, 0x83E01A9B, "Desert Eagle .50", "Desert Eagle .50", { "Fairview Kalinga .50", "Kalinga .50" },
            { 0x51D3A2E9, 0xA76F4BB5, 0x64572C77, 0x6FBD50AA, 0x9D09B5D0, 0xC89EE748 } },
        { 0xB46F4EFE, 0xBA57F42A, "Beretta 93R", "93R", { "Girardi ES18", "ES18" },
            { 0xAB657CD9, 0x0140D0B2 } },
        { 0x362C337E, 0x7A06F871, "Beretta 92FS", "92FS", { "Girardi ES9", "ES9" },
            { 0x026F10C5, 0xBFEEA3B8, 0x599A84FE, 0x74EB445D, 0xF823D5F4, 0xEE0F036A } },
        { 0x58A6DAA2, 0xA3A53E1C, "Glock 17 Switch", "Glock 17 Switch", { "Klose K17 MCD", "K17 MCD" },
            { 0x0EB9AEDE, 0x8DE7172D, 0x9E7557A0, 0x74778C93 } },
        { 0x5875B5DC, 0x857A5CD9, "Glock 17", "Glock 17", { "Klose K17", "K17" },
            { 0x4E1CCD51, 0x5CFCC989, 0x520E3438, 0xE0282DE9, 0x64C5A615, 0xDD5ED790, 0x818F19BC, 0xA77FB324, 0x97E22C2F, 0x8F13D93B, 0xC8DB537A, 0x4EAE3139 } },
        { 0x9FCAD864, 0x61608186, "Smith & Wesson M&P9", "M&P9", { "Schlamm DRX", "DRX" },
            { 0x20F85842, 0x34604045, 0xFA45F3CF, 0x16816ADD } },
        { 0xA0F6D6A7, 0xBD7738E4, "Bersa Thunder 380", "Thunder 380", { "Scorpio Nipper .38", "Nipper .38" },
            { 0x3A6BBCFC, 0x7717A659, 0x4B76ED28, 0xDF31255C, 0xB1AC303B, 0x58E6BD92, 0xE467D276, 0x7447B7D5, 0xF71DD6DE, 0x54E47A53 } },
        { 0x63900E61, 0x98FD64C0, "Colt Python", "Python", { "Duke Mustang .357", "Mustang .357" }, {} },
        { 0xB0942FB7, 0x29A36C83, "S&W Model 10", "Model 10", { "Hawk & Little .38", "H&L .38" }, {} },
        { 0x796A1F2A, 0x57F8C9B6, "S&W Model 29", "Model 29", { "Hawk & Little Morgan", "H&L Morgan", "Morgan" }, {} },
        { 0xA96D4140, 0x0905EDB5, "Taurus Raging Hunter", "Raging Hunter", { "Scorpio Akulus", "Akulus" },
            { 0x4B9FC780, 0xA97C49F0, 0xCFE4614A, 0xBAFF9B66 } },
        { 0x40C2BFB8, 0xF30B0622, "S&W Model 642", "Model 642", { "Wortham WCR1", "WCR1" },
            { 0x3761EB13, 0x7CE863FF } },
        { 0x78F78BAD, 0xE8200B5D, "FN P90", "P90", { "AdB PD-90", "PD-90" }, {} },
        { 0x5EA6E528, 0x24784CF6, "IMI Uzi", "Uzi", { "BZI Vatra", "Vatra" },
            { 0x0A9F3C6B, 0xB58E2471, 0x2734929A, 0x6824017A, 0x7AC01354, 0xCEC338F8, 0xC40F3EC4, 0x0F93457C } },
        { 0x3B209582, 0xF8633A63, "B&T MP9", "MP9", { "Deever Tech DSG", "DSG" },
            { 0x0BFAB262, 0x58BF7931, 0x21C5830F, 0xC3C4FD47 } },
        { 0x42A2194A, 0x457BFA09, "B&T APC9K", "APC9K", { "Schlamm DW-9", "DW-9" },
            { 0x53371ED1, 0x3AC06A8C, 0x879291FC, 0x06576CC9 } },
        { 0xEDDA1BF8, 0x7074FFEF, "H&K MP5K", "MP5K", { "Vom Feuer VF5C", "VF5C" },
            { 0xE2E00556, 0x8A9149C2 } },
        { 0x9B877501, 0x4BEF5D10, "H&K MP5A3", "MP5A3", { "Vom Feuer VF5", "VF5" },
            { 0x6856D78E, 0xDD07FFE8, 0x9DA186B7, 0xDF8802B7, 0xE0FB4976, 0xB58A25DF } },
        { 0x241C85A2, 0x243A8090, "Ingram MAC-10", "MAC-10", { "Wortham W-10", "W-10" },
            { 0x38065D83, 0x7ACD9424, 0x555E2464, 0xC4ED1317, 0x71500633, 0x07FE4103, 0x71CE2F14, 0x740B03B6, 0x7334A196, 0xCF165E5D, 0x9B775A81, 0xE45D49B8 } },
        { 0x817F229B, 0x7DA48F3F, "Intratec TEC-9", "TEC-9", { "Zhang Wu Type 9", "Type 9" },
            { 0x4C727943, 0x47CC8615, 0xF7D3F9B2, 0x285C3ACB, 0xFFB3151D, 0x686BAC50 } },
        { 0x73C0E6BD, 0x57B99612, "Remington 870 TAC-14", "870 TAC-14", { "Fortune & Son Gorse 425", "Gorse 425" },
            { 0x1EAC0CE3, 0x72CEBE1D, 0x6DBBEA37, 0x2A85801C, 0xF1652289, 0x6D470AD9 } },
        { 0xF238661C, 0x0CFB4649, "Remington 870", "Remington 870", { "Fortune & Son Moreland 850", "Moreland 850" },
            { 0xA0BB0FA6, 0xCA11ED5A, 0xA9D4522F, 0x8ACB903E, 0xFC3C459D, 0xD48FDF60 } },
        { 0x2E40179C, 0xDA8C5BF2, "Beretta A391 Xtrema2", "A391 Xtrema2", { "Girardi AZ1200", "AZ1200" },
            { 0xFE7650AC, 0x0EC4790A } },
        { 0xA4C51AAE, 0x90617EE6, "Benelli M4", "Benelli M4", { "Girardi Super400", "Super400" },
            { 0x0D6F81AE, 0x66EB7FCA, 0x4024A027, 0x9003BB49 } },
        { 0x218CBD7D, 0x1E83BCDB, "Beretta A391 Short", "A391 Short", { "Girardi Verro", "Verro" },
            { 0x92AC39DC, 0x4323321A } },
        { 0x8A47693C, 0x820C695B, "Franchi SPAS-12", "SPAS-12", { "Goodwin Comshot 12", "Comshot 12" },
            { 0xA634A68B, 0xD97F174F, 0xEC552A26, 0x69626461 } },
        { 0x62315124, 0xA4C79BDE, "Saiga-12K", "Saiga-12K", { "Kozlov KVGA-12", "KVGA-12" },
            { 0x79E5735B, 0x815A120D } },
        { 0x6EE185AC, 0x731A673B, "Beretta DT11", "DT11", { "Mason & Keen Longshot", "MK Longshot", "Longshot" },
            { 0xD93F5080, 0x2221D4FF } },
        { 0xDD26FA33, 0xAFA633BB, "Beretta DT11 Sawed-Off", "Sawed-Off DT11", { "Mason & Keen Shortstraw", "MK Shortstraw", "Shortstraw" },
            { 0xE6E3A4E2, 0x32E656B6 } },
        { 0x3A7F4DE1, 0xCF54BB17, "Stevens 311", "Stevens 311", { "Shrewsbury Drifter", "Drifter" },
            { 0x11A1B24A, 0x9437603B, 0x80CDCB78, 0xEFBB93B2 } },
        { 0xF6A49C8C, 0x07CF1F5A, "Stevens 311 Sawed-Off", "Sawed-Off 311", { "Shrewsbury Hobo", "Hobo" },
            { 0x8BE3AA44, 0xB3F04CC9, 0xD7979F08, 0x24E31DA7 } },
        { 0xD20C3144, 0xF6850EB5, "FN FAL", "FAL", { "AdB FRA", "FRA" },
            { 0xE2D331AF, 0xF58E7677 } },
        { 0x298D4E30, 0x54BE4720, "Colt M4A1", "M4A1", { "Duke 556" }, {} },
        { 0x1CDD313E, 0xEF095C0C, "Springfield Hellion", "Hellion", { "Hillinger Heathen", "Heathen" },
            { 0x1CDB2CBB, 0xAEA97691, 0x4CD636AC, 0x829972CE } },
        { 0x01B42DD9, 0xFE23E55B, "Micro Draco", "Micro Draco", { "Kozlov Hind", "Hind" },
            { 0xDAE3171D, 0x793DC87A } },
        { 0x5DD5E66D, 0xE1697765, "AKM", "AKM", { "Kozlov KZ-59", "KZ-59" },
            { 0x2C65966E, 0x8CB45D10, 0x619A96E0, 0x83499BA9, 0x6FF3DB61, 0x0590676E, 0xC487DB86, 0xBF44A364, 0xE4E24E72, 0xFF110BD9, 0xEC0BDC6A, 0x3AB8FF26 } },
        { 0xB371B958, 0xAC7C117B, "H&K HK433", "HK433", { "Vom Feuer VF-G1", "VF-G1" },
            { 0x9F65ABB0, 0xBF3D0DA2 } },
        { 0xE685E32F, 0xFA94B2A7, "Ruger PC Carbine", "PC Carbine", { "Hawk & Little Mediator", "H&L Mediator", "Mediator" },
            { 0x0616263A, 0xA582EDA9 } },
        { 0xCF339C0D, 0x260E29A8, "Mk 14 EBR", "Mk 14 EBR", { "Hillinger M306 TMR", "M306 TMR" },
            { 0xD6856F41, 0xDE9499F8 } },
        { 0xACBF3E81, 0xFE4F1686, "Springfield M1A", "M1A", { "Hillinger M306", "M306" }, {} },
        { 0x77080F3E, 0x7537DA1A, "Ruger Mini-14", "Mini-14", { "Wortham W-14", "W-14" },
            { 0x5E50E4E2, 0xE081080E, 0x6980D289, 0xFBBCA3E5 } },
        { 0x5694B416, 0x2B9F448B, "Ruger 10/22", "10/22", { "Wortham W-22", "W-22" },
            { 0x0CB1AC53, 0x504CCB81, 0xDBCADD80, 0x0B9536FA } },
        { 0xF6F083A9, 0x9A4E3D8B, "GM6 Lynx", "GM6 Lynx", { "Fairview FF-50", "FF-50" },
            { 0x811509A3, 0xDE566AD2 } },
        { 0x2F824957, 0xE41ED6A6, "Remington MSR", "MSR", { "Fairview FF-SR", "FF-SR" },
            { 0xE96513DC, 0x5C70B2F2 } },
        { 0x13A8DC79, 0x55230E04, "Remington 700", "Remington 700", { "Fortune & Son Laird 350", "Laird 350" },
            { 0x0369E5C7, 0x997D72BE, 0x50B817D4, 0x67B83350, 0x639CA278, 0x82536A08, 0x9D587F85, 0x9F363622, 0xB042CA80, 0x760FEC57 } },
        { 0x3DB03763, 0x062A5E7F, "Remington 700 PSS", "700 PSS", { "Shrewsbury SM-69", "SM-69" },
            { 0x1D0118BB, 0xCCA0A486, 0x73196453, 0x94411D8A, 0xD1F59B29, 0x8EB1F711, 0xF2ABAE5D, 0xB3C86F7F } },
        { 0xC4E9D4ED, 0x7B06C824, "Remington 700 AICS", "700 AICS", { "Shrewsbury SMS-01", "SMS-01" },
            { 0x9BA43839, 0x3405BD31, 0xF80BFC1E, 0xB19A9114 } },
        { 0xD1882243, 0xA1A410AF, "FN M249", "M249", { "AdB M350", "M350" }, {} },
        { 0xF2FB85F4, 0x331E81BD, "M60E6", "M60E6", { "Goodwin LMG 6", "LMG 6" },
            { 0x0DCC553C, 0x00000000, 0x9C1BF672, 0x00000000 } },
        { 0x7115D13A, 0xBC1A27DB, "Milkor MGL", "Milkor MGL", { "Deever Tech GLR40", "GLR40" }, {} },
        { 0x1FEF3CBD, 0x86F4CC1D, "M72 LAW", "M72 LAW", { "Hauners H-AT", "H-AT" }, {} },
        { 0x9A605B86, 0x901E5FDC, "M79", "M79", { "Hillinger Boomer", "Boomer" }, {} },
    }
    local list, out = {}, buffer.create(512)
    for _, gun in GUNS do
        table.insert(list, { label = gun[1], real = gun[3], find = gun[5], whole = true, base = true })
        table.insert(list, { label = gun[2], real = gun[3], find = gun[5], base = true })
    end
    for _, gun in GUNS do
        for i = 1, #gun[6], 2 do
            local special = gun[6][i]
            table.insert(list, { label = special, real = gun[4], find = gun[5] })
            if gun[6][i + 1] ~= 0 then
                table.insert(list, { label = gun[6][i + 1], real = gun[4], find = gun[5] })
            end
        end
    end

    local function plain(text)
        text = string.gsub(text, "\194\160", " ")
        text = string.gsub(text, "\226\128\175", " ")
        text = string.gsub(text, "\226\128[\144\145]", "-")
        return text
    end

    local function isLatin(lead)
        return lead ~= nil and ((lead >= 0xC3 and lead <= 0xCA) or lead == 0xE1 or (lead < 0x80 and string.find(string.char(lead), "%w") ~= nil))
    end

    local function locate(text, old)
        local pattern = string.gsub(string.gsub(old, "[^%w \128-\255]", "%%%0"), "%%?[ %-]", "[ %%-]?")
        local at = 1
        while true do
            local from, to = string.find(text, pattern, at)
            if not from then
                return nil
            end
            local before = from - 1
            while before > 0 and bit32.band(string.byte(text, before), 0xC0) == 0x80 do
                before -= 1
            end
            if not isLatin(if before > 0 then string.byte(text, before) else nil) and not isLatin(string.byte(text, to + 1)) then
                return from, to
            end
            at = from + 1
        end
    end

    local function renamed(entry, words)
        local seen = plain(words)
        if entry.base and string.find(seen, "[\206-\224\227-\239]") then
            return entry.real
        end
        for _, old in entry.find do
            local from, to = locate(seen, old)
            if not from and (#old >= 5 or string.find(old, "%d")) then
                from, to = locate(string.lower(seen), string.lower(old))
            end
            if from then
                return string.sub(seen, 1, from - 1) .. entry.real .. string.sub(seen, to + 1)
            end
        end
        return if entry.base then entry.real else nil
    end

    local function replace(entry)
        local ui = vise.gameui
        if not entry.base or not ui or not ui.text_override then
            return false
        end
        local signed = if entry.label >= 0x80000000 then entry.label - 0x100000000 else entry.label
        if call("HUD::DOES_TEXT_LABEL_EXIST", "i32->b", signed) ~= true then
            return false
        end
        local ok, done = pcall(ui.text_override, entry.label, entry.real)
        return ok and done == true
    end

    local function show(entry)
        if entry.replaced then
            return "shown"
        end
        local length = vise.native.call("VISE::_GET_TEXT_LABEL", "u32,buf,i32->i32", entry.label, out, 512) or 0
        if length <= 0 then
            if names.pass >= 1 and replace(entry) then
                entry.replaced = true
                names.replaced[entry.label] = true
                return "shown"
            end
            return "absent"
        end
        local words = buffer.readstring(out, 0, length)
        if words == entry.new then
            return "shown"
        end
        if words ~= entry.words then
            entry.words, entry.new, entry.text = words, renamed(entry, words), nil
            if entry.new then
                entry.text = buffer.create(#entry.new + 1)
                buffer.writestring(entry.text, 0, entry.new)
            end
        end
        if not entry.text then
            return "other"
        end
        if vise.native.call("VISE::_SET_TEXT_LABEL", "u32,buf->b", entry.label, entry.text) ~= true then
            return "absent"
        end
        names.set[entry.label] = true
        return "shown"
    end

    function names.hide()
        for label in names.set do
            vise.native.call("VISE::_CLEAR_TEXT_LABEL", "u32->b", label)
        end
        for label in names.replaced do
            pcall(vise.gameui.text_clear, label)
        end
        for _, entry in list do
            entry.replaced = nil
        end
        names.set, names.replaced = {}, {}
    end

    local function explain()
        local pack = ""
        local function note(text)
            if #pack + #text > 200 then
                vise.log(TAG .. " weapon names " .. pack)
                pack = ""
            end
            pack ..= (if pack == "" then "" else " | ") .. text
        end
        for _, entry in list do
            if entry.state == "other" then
                note(string.format("%s: '%s'", entry.real, tostring(entry.words)))
            elseif entry.state == "absent" then
                note(string.format("%s: missing %08X", entry.real, entry.label))
            end
        end
        if pack ~= "" then
            vise.log(TAG .. " weapon names " .. pack)
            names.explained = true
        end
    end

    vise.on_tick(function()
        if names.bad then
            return
        end
        local ok, why = pcall(function()
            if names.on ~= enabled then
                names.on = enabled
                names.index, names.pass, names.at = 1, 0, 0
                if not enabled then
                    names.hide()
                end
            end
            if not enabled or clock < names.at then
                return
            end
            for _ = 1, if names.pass < 2 then 30 else 4 do
                local entry = list[names.index]
                if not entry then
                    break
                end
                names.index += 1
                entry.state = show(entry)
            end
            if names.index > #list then
                names.pass += 1
                names.errors = 0
                local sum = { shown = 0, other = 0, absent = 0, replaced = 0 }
                for _, entry in list do
                    sum[entry.state] += 1
                    sum.replaced += if entry.replaced then 1 else 0
                end
                local line = string.format("%d shown (%d replaced), %d in other words, %d not ready",
                    sum.shown, sum.replaced, sum.other, sum.absent)
                if line ~= names.line and names.lines < 12 then
                    names.line = line
                    names.lines += 1
                    vise.log(string.format("%s real weapon names: %s, language %08X", TAG, line,
                        bit32.band(call("LOCALIZATION::GET_CURRENT_LANGUAGE", "->i32") or 0, 0xFFFFFFFF)))
                end
                if names.pass == 4 and not names.explained then
                    explain()
                end
                names.index, names.at = 1, clock + (if names.pass < 4 then 5 else 15)
            end
        end)
        if not ok then
            names.errors += 1
            names.index, names.at = 1, clock + 15
            if names.errors >= 4 then
                names.bad = true
                vise.log(TAG .. " real weapon names need a newer VISE: " .. tostring(why))
            end
        end
    end)
end

local suppressor = { wanted = {}, target = false, till = 0, held = nil, since = 0, tries = 0, checkAt = nil }

local function isSilenced(ped)
    return call("WEAPON::_IS_PED_CURRENT_WEAPON_SILENCED", "h->b", ped) == true
end

local function heldWeapon()
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if not ped or not vise.native.handle_valid(ped) then
        return nil
    end
    return ped, call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", ped) or 0, (weaponObject(ped))
end

local function fitSuppressor(object, list, on)
    if on then
        local request = buffer.create(0x30)
        buffer.writeu32(request, 0x08, 1)
        buffer.writeu32(request, 0x0C, 1)
        buffer.writeu32(request, 0x10, 4)
        buffer.writeu32(request, 0x28, list[1])
        return call("WEAPON::_ADD_WEAPON_OBJECT_COMPONENTS", "h,buf->b", object, request) == true
    end
    local done = false
    for _, mod in list do
        if call("WEAPON::_IS_WEAPON_MOD_ON_WEAPON_OBJECT", "h,u32->b", object, mod) == true then
            done = call("WEAPON::_REMOVE_WEAPON_OBJECT_COMPONENT", "h,u32->b", object, mod) == true or done
        end
    end
    return done
end

local function setSuppressor(on)
    local ped, hash, object = heldWeapon()
    if not ped or not object then
        say("Take a weapon in hand first")
        return
    end
    local list = SUPPRESSORS[hash]
    if not list then
        say("The game has no suppressor for this weapon")
        return
    end
    suppressor.wanted[hash] = on
    suppressor.target, suppressor.till, suppressor.checkAt = on, clock + 1, clock + 1
    fitSuppressor(object, list, on)
end

local function hasSuppressor()
    if clock < suppressor.till then
        return suppressor.target
    end
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    return ped ~= nil and vise.native.handle_valid(ped) and isSilenced(ped)
end

local function keepSuppressor()
    if next(suppressor.wanted) == nil then
        return
    end
    local ped, hash, object = heldWeapon()
    if not ped or not object then
        suppressor.held = nil
        return
    end
    if object ~= suppressor.held then
        suppressor.held, suppressor.since, suppressor.tries = object, clock, 0
    end
    local wanted = suppressor.wanted[hash]
    if suppressor.checkAt and clock > suppressor.checkAt then
        suppressor.checkAt = nil
        local silenced = isSilenced(ped)
        if wanted ~= nil and silenced ~= wanted then
            say(if wanted then "The game refused the suppressor" else "The game kept the suppressor")
        end
        return
    end
    if wanted ~= nil and not suppressor.checkAt and suppressor.tries < 3
        and clock - suppressor.since > 0.4 * (suppressor.tries + 1) and isSilenced(ped) ~= wanted then
        suppressor.tries += 1
        fitSuppressor(object, SUPPRESSORS[hash], wanted)
    end
end

do
    local ticks = 0
    vise.on_tick(function()
        ticks += 1
        if ticks % 6 == 0 then
            keepSuppressor()
        end
    end)
end

local UI = nil
do
    local ok, kit = pcall(require, "ui_kit")
    if ok and type(kit) == "table" then
        UI = kit
    else
        vise.log(TAG .. " menu unavailable: " .. tostring(kit))
    end
end

local menu = nil
local lockedKey = nil

local function keyIsDown(vk)
    return vise.input.is_key_down(vk) == true
end

local function firstKeyDown(first)
    for vk = first, 0xFE do
        if vk ~= 0x5B and vk ~= 0x5C and vk ~= 0xE7 and (vk < 0xC3 or vk > 0xDA) and keyIsDown(vk) then
            return vk
        end
    end
    return nil
end

local function setKey(id, vk)
    config.touches[id] = vk
    lockedKey = vk
    saveSoon()
end

local COUNT = 0.0015
local view = nil
local module = { x = 0, y = 0, heard = nil }

vise.events.on("kzt.mouse.move", function(move)
    if type(move) == "table" and type(move.x) == "number" and type(move.y) == "number" then
        module.x += move.x
        module.y += move.y
        module.heard = clock
        module.direct = if type(move.px) == "number" then move else nil
    end
end)

local function askModule()
    vise.events.emit("kzt.mouse.read", module.request and module.request() or { open = true })
    return module.heard ~= nil and clock - module.heard < 0.5
end

local function cursorGain(counts)
    return (0.63 + math.min(0.6, counts * 0.0525)) * config.pointeur
end

local function wrap(angle)
    return (angle + math.pi) % (2 * math.pi) - math.pi
end
local function offCount(angle)
    return math.abs(angle / COUNT - math.round(angle / COUNT))
end

local function readView()
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if not ped or not vise.native.handle_valid(ped) then
        return nil
    end
    local pitch, _, heading = call("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
    if type(heading) ~= "number" or type(pitch) ~= "number" then
        return nil
    end
    local beside = nil
    if call("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", ped, false) == true then
        beside = call("CAMERA::GET_GAMEPLAY_CAM_RELATIVE_HEADING", "->f32")
    end
    return { heading = heading, beside = beside, pitch = pitch }
end

local function releaseView()
    vise.events.emit("kzt.mouse.read", { open = false })
    module.x, module.y, module.heard, module.direct, module.lastX = 0, 0, nil, nil, nil
    view = nil
end

local function readMouse()
    if askModule() then
        local x, y = module.x, module.y
        module.x, module.y, view = 0, 0, nil
        local direct = module.direct
        if direct then
            menu.x, menu.y = direct.px / 100, direct.py / 100
            module.lastX, module.lastY = menu.x, menu.y
            return 0, 0, x ~= 0 or y ~= 0
        end
        module.lastX = nil
        local gain = cursorGain(math.sqrt(x * x + y * y))
        return x * gain, y * gain
    end
    local now = readView()
    if not now then
        view = nil
        return 0, 0
    end
    local last = view
    now.trust, now.world, now.near = 1, 0, 0
    view = now
    if not last then
        return 0, 0
    end
    for _, field in { "trust", "world", "near" } do
        now[field] = last[field]
    end

    local dx, dy = wrap(now.heading - last.heading), now.pitch - last.pitch
    if now.beside and last.beside then
        local besideX = wrap(now.beside - last.beside)
        now.world = now.world * 0.9 + offCount(dx)
        now.near = now.near * 0.9 + offCount(besideX)
        if now.near < now.world then
            dx = besideX
        end
    end
    local exact = offCount(dx) < 0.15
    if math.abs(dx) > COUNT * 2 then
        now.trust = now.trust * 0.95 + (if exact then 0.05 else 0)
    end
    if exact then
        dx = math.round(dx / COUNT) * COUNT
    elseif now.trust > 0.6 and math.abs(dx) < COUNT * 3 then
        dx = 0
    elseif math.abs(dx) < 0.0004 then
        dx = 0
    end
    if math.abs(dy) < 0.0008 then
        dy = 0
    end
    if dx == 0 and dy == 0 then
        return 0, 0
    end

    local gain = cursorGain(math.sqrt(dx * dx + dy * dy) / COUNT) / COUNT
    return -dx * gain, -dy * gain
end

local PAD_BUTTONS = {
    { id = "up", key = 0x26, name = "DPAD_UP", controls = { 0x911CB09E, 0x0DC15ADD, 0x6319DB71 }, repeats = true },
    { id = "down", key = 0x28, name = "DPAD_DOWN", controls = { 0x4403F97F, 0xB1DA5574, 0x05CA7C52 }, repeats = true },
    { id = "left", key = 0x25, name = "DPAD_LEFT", controls = { 0xAD7FCC5B, 0x1AF81D9E, 0xA65EBAB4 }, repeats = true },
    { id = "right", key = 0x27, name = "DPAD_RIGHT", controls = { 0x65F9EC5B, 0x82A9B758, 0xDEB34313 }, repeats = true },
    { id = "accept", key = 0x0D, name = "A", controls = { 0x43DBF61F, 0x37933367, 0xC7B5340A }, opens = true,
        closed = 0x8FFC75D6 },
    { id = "back", key = 0x08, name = "B", controls = { 0x308588E6, 0x22A3B800, 0x156F7119 } },
    { id = "l1", name = "LB", controls = { 0xCBD5B26E, 0xE624C062, 0xE885EF16 } },
    { id = "r1", key = 0x09, name = "RB", controls = { 0x110AD1D2, 0x91E9231C, 0x17BEC168 }, opens = true },
}
local padHeld = {}
local padPressed = {}
local padSeenByVise = false

local function buttonIsDown(button, open)
    if vise.input.pad_is_down(button.name) == true then
        padSeenByVise = true
        return true
    end
    if not open and button.closed and call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, button.closed) == true then
        return true
    end
    for _, control in button.controls do
        if call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, control) == true then
            return true
        end
    end
    return false
end

local function readPad(dt, open)
    table.clear(padPressed)
    local typing = open and (menu.keys or (menu.visible and not menu.pad and not module.heard))
    local trusted = menu.visible and menu.pad and not menu.keys
    for _, button in PAD_BUTTONS do
        local id = button.id
        local typed = typing and button.key ~= nil and keyIsDown(button.key)
        if typed or ((open or button.opens) and buttonIsDown(button, open)) then
            local held = padHeld[id]
            if not held then
                held = { time = 0, next = 0.38, typed = typed, fake = not typed and not trusted and firstKeyDown(0x01) ~= nil }
                padHeld[id] = held
                padPressed[id] = not held.fake
            elseif not held.fake then
                held.time += dt
                if button.repeats and held.time >= held.next then
                    padPressed[id] = true
                    held.next = held.time + 0.085
                end
            end
        else
            padHeld[id] = nil
        end
    end
end

local function padIsHeld(id)
    return padHeld[id] ~= nil and not padHeld[id].fake
end

local function openCombo()
    local r1, accept = padHeld.r1, padHeld.accept
    return r1 ~= nil and not r1.fake and not r1.typed and accept ~= nil and (accept.time == 0 or (r1.time == 0 and accept.time < 0.2))
end

local BLOCKED = {
    0x07CE1E61, 0xF84FA74F, 0x889A626F,
    0xAC4BD4F1, 0x972F8D1E, 0xD0842EDF, 0xF78D7337, 0x9469BE68,
    0x4CF871D0, 0x59E9DC49, 0x360F061B, 0x0F39B3D4, 0xE8342FF2, 0x580C4473,
    0xF8982F00, 0xF63A17F9, 0x26A18F47, 0x09A92B8B, 0xCEE12B50,
}
local ACTIONS = [[
ACCURATE_AIM AIM AMBIENT_INSPECT ATTACK CATCH CATCH_HOLD CELLPHONE_CANCEL CHARACTER_WHEEL CINEMATIC_CAM_EXIT
CONTEXT CONTEXT_A CONTEXT_B CONTEXT_LB CONTEXT_LT CONTEXT_RB CONTEXT_RT CONTEXT_SECONDARY CONTEXT_X CONTEXT_Y
COVER COVER_AIM DANCE DETONATE DIVE_ASCEND DRAW_WEAPON FRONTEND_ACCEPT FRONTEND_CANCEL FRONTEND_DOWN
FRONTEND_LB FRONTEND_LEFT FRONTEND_RB FRONTEND_RIGHT FRONTEND_RT FRONTEND_UP GAME_MENU_ACCEPT
GAME_MENU_CANCEL GAME_MENU_DOWN GAME_MENU_EXTRA_OPTION GAME_MENU_LEFT GAME_MENU_LS GAME_MENU_OPTION
GAME_MENU_RIGHT GAME_MENU_RS GAME_MENU_SELECT GAME_MENU_TAB_LEFT GAME_MENU_TAB_LEFT_SECONDARY
GAME_MENU_TAB_RIGHT GAME_MENU_TAB_RIGHT_SECONDARY GAME_MENU_UP HUD_SPECIAL INSPECT_ZOOM INTERACT_LOCKON
INTERACT_LOCKON_NEG INTERACT_LOCKON_STUDY_BINOCULARS MAP MELEE_ATTACK MELEE_ATTACK_COMBO MELEE_ATTACK_HEAVY
MELEE_ATTACK_LIGHT MELEE_BLOCK MELEE_COUNTER MELEE_GRAPPLE MELEE_GRAPPLE_ATTACK MELEE_GRAPPLE_ATTACK_LIGHT
MELEE_GRAPPLE_RELEASE NEXT_CAMERA OPEN_WHEEL_MENU PHONE PICKUP PREV_CAMERA QUICK_USE_ITEM_ALT RELOAD
REVEAL_HUD ROBBERY_INSPECT SCOPED_DETONATE SCRIPT_LB SCRIPT_LT SCRIPT_PAD_DOWN SCRIPT_PAD_LEFT
SCRIPT_PAD_RIGHT SCRIPT_PAD_UP SCRIPT_RB SCRIPT_RDOWN SCRIPT_RRIGHT SCRIPT_RS SCRIPT_RT SCRIPT_RUP
SELECT_RADAR_MODE SELECT_WEAPON SHOVE SNIPER_ZOOM SNIPER_ZOOM_IN_ONLY SNIPER_ZOOM_IN_SECONDARY
SNIPER_ZOOM_OUT_ONLY SNIPER_ZOOM_OUT_SECONDARY SPECIAL_ABILITY SWITCH_CAMERA SWITCH_CHARACTER TAG_TARGET
THROW_CANCEL TOGGLE_HOLSTER VEHICLE_MELEE VEH_AIM VEH_ATTACK VEH_CAR_ATTACK VEH_HANDBRAKE VEH_HEADLIGHT_NEXT
VEH_HELI_AIM VEH_HORN VEH_INDICATOR_LEFT VEH_INDICATOR_RIGHT VEH_PASSENGER_AIM VEH_PASSENGER_ATTACK
VEH_PLANE_AIM VEH_PLANE_ATTACK VEH_RAPPEL VEH_RELOAD VEH_TOGGLE_HOLSTER
]]
local BLOCKED_PAD = {
    0x8FFC75D6, 0xB2F377E8, 0xE30CD707, 0x7DCA9C75, 0xF6BB7378, 0x424BD2D2, 0xF1301666, 0x65D24C98, 0x22E0F7E7,
    0x9785CE13, 0x7F8D09B8,
}
for name in string.gmatch(ACTIONS, "%S+") do
    local control = vise.joaat("INPUT_" .. name)
    if not table.find(BLOCKED, control) and not table.find(BLOCKED_PAD, control) then
        table.insert(BLOCKED_PAD, control)
    end
end
local WHOLE_CLICKS = { 0x07CE1E61, 0xF84FA74F }
local WHOLE_BUTTONS = { 0x17BEC168, 0xE885EF16, 0xC7B5340A, 0x156F7119 }
local WHOLE_ARROWS = { 0x6319DB71, 0x05CA7C52, 0xA65EBAB4, 0xDEB34313 }
local WHOLE_KEYS = { 0xD9D0E1C0, 0xCEFD9220, 0xDB096B85, 0x06052D11, 0xE30CD707 }

local arrowsShareStick = 0

local function blockAll(controls, whole)
    for _, control in controls do
        call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, control, whole)
        call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 2, control, whole)
    end
end

local NEUTRAL = {
    up = { 0x4CF871D0, 0x6319DB71 },
    down = { 0x0F39B3D4, 0x972F8D1E, 0x05CA7C52 },
    left = { 0xA65EBAB4 }, right = { 0xDEB34313 },
    l1 = { 0xAC4BD4F1, 0xE885EF16 },
    r1 = { 0xB238FE0B, 0xDE794E3E, 0x17BEC168 },
    accept = { 0x8FFC75D6, 0xC7B5340A }, back = { 0x156F7119 },
}
local function neutraliseHeld()
    for id in padHeld do
        for _, control in NEUTRAL[id] do
            for _, group in { 0, 1, 2 } do
                call("PAD::_DEBOUNCE_CONTROL_ACTION", "i32,u32->", group, control)
            end
        end
    end
end

local function blockGame(pad, choosingKey)
    blockAll(BLOCKED, false)
    if pad or choosingKey then
        blockAll(BLOCKED_PAD, false)
    end
    if pad and (padSeenByVise or menu.keys) then
        neutraliseHeld()
    end
    if (pad and (padSeenByVise or menu.keys)) or choosingKey then
        blockAll(WHOLE_BUTTONS, true)
        if arrowsShareStick < 5 then
            blockAll(WHOLE_ARROWS, true)
            local x, y = vise.input.pad_axis("LX"), vise.input.pad_axis("LY")
            if math.abs(x) > 0.5 or math.abs(y) > 0.5 then
                local moveX = call("PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, 0x4D8FB4C1)
                local moveY = call("PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, 0xFDA83190)
                arrowsShareStick = if moveX == 0 and moveY == 0 then arrowsShareStick + 1 else 0
                if arrowsShareStick == 5 then
                end
            end
        end
    end
    if choosingKey then
        blockAll(WHOLE_KEYS, true)
    end
    if not pad then
        local ped = call("PLAYER::PLAYER_PED_ID", "->h")
        if ped and vise.native.handle_valid(ped)
            and call("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", ped, false) == false then
            blockAll(WHOLE_CLICKS, true)
        end
    end
end

if UI then
    local Draw = UI.draw

    local WIDTH, ROW, HEAD, FOOT = 600, 50, 142, 88
    local EDGE = 72
    local PAD = 30
    local TAB_GAP, TAB_SIZE = 27, 20
    local TRACK, TRACK_END = 180, 62
    local VIOLET, PINK = { 124, 58, 237 }, { 255, 72, 160 }
    local BLACK, WHITE, GREY = { 9, 7, 14 }, { 246, 243, 250 }, { 146, 139, 160 }

    local function leftEdge()
        return if config.cote == 2 then UI.width() - EDGE - WIDTH else EDGE
    end

    local function slider(label, field, least)
        return { kind = "slider", label = label, least = least or 0, get = function()
            return config[field]
        end, set = function(value)
            if value ~= config[field] then
                config[field] = value
                saveSoon()
            end
        end }
    end

    local styleNames = {}
    for _, entry in STYLES do
        table.insert(styleNames, entry.label)
    end
    local keyRows = {}
    for _, entry in KEY_ACTIONS do
        table.insert(keyRows, { kind = "key", label = entry.label, id = entry.id })
    end

    local familyNames = {}
    for _, family in ARSENAL do
        table.insert(familyNames, family.name)
    end
    local gunRow = { kind = "choice", label = "Weapon", get = function()
        return armory.gun
    end, set = function(index)
        armory.gun = index
    end }
    local function refreshGuns()
        gunRow.options = {}
        for _, gun in ARSENAL[armory.family].guns do
            table.insert(gunRow.options, gun[2])
        end
    end
    refreshGuns()

    local soundType = 1
    local function toggle(label, field)
        return { kind = "toggle", label = label, get = function()
            return config[field]
        end, set = function(on)
            config[field] = on
            saveSoon()
        end }
    end

    local TABS = {
        { name = "General", rows = {
            { kind = "toggle", label = "Mod enabled", get = function()
                return enabled
            end, set = setEnabled },
            toggle("God mode", "dieu"),
            toggle("Unlimited focus", "focus"),
            { kind = "action", label = "Refill health, stamina, focus, consumables", direct = true, run = refill },
            { kind = "choice", label = "Menu side", options = { "Left", "Right" }, get = function()
                return config.cote
            end, set = function(index)
                local before = leftEdge()
                config.cote = index
                menu.x += leftEdge() - before
                menu.moved = true
                saveSoon()
            end },
            slider("Cursor speed", "pointeur", 0.2),
            { kind = "action", label = "Reset to defaults", confirm = "Press again to reset", run = function()
                local before = leftEdge()
                resetConfig()
                menu.x += leftEdge() - before
                menu.moved = true
            end },
        } },
        { name = "Sound", rows = {
            slider("Shot volume", "volume"),
            slider("NPC shot volume", "pnj"),
            slider("Suppressor volume", "muet"),
            { kind = "choice", label = "Weapon type", options = familyNames, get = function()
                return soundType
            end, set = function(index)
                soundType = index
            end },
            { kind = "slider", name = function()
                return familyNames[soundType] .. " volume"
            end, least = 0, get = function()
                return config.types[familyNames[soundType]] or 1
            end, set = function(value)
                config.types[familyNames[soundType]] = value
                saveSoon()
            end },
            toggle("Indoor echo", "echo"),
            slider("Bridge echo", "pont"),
            slider("Area echo", "zone"),
        } },
        { name = "Effects", rows = {
            { kind = "choice", label = "Style", options = styleNames, get = function()
                return config.style
            end, set = setStyle },
            slider("Flash intensity", "flash"),
            slider("Smoke amount", "fumee"),
            toggle("NPC flash and smoke", "tireurs"),
            toggle("Pop-up messages", "bulles"),
        } },
        { name = "Weapons", rows = {
            { kind = "choice", label = "Category", options = familyNames, get = function()
                return armory.family
            end, set = function(index)
                armory.family, armory.gun = index, 1
            end },
            gunRow,
            { kind = "action", label = "Give weapon", direct = true, run = function()
                local gun = ARSENAL[armory.family].guns[armory.gun]
                giveGun(gun)
                return "Giving " .. gun[2]
            end },
            { kind = "toggle", label = "Suppressor on weapon in hand", get = hasSuppressor, set = setSuppressor },
            { kind = "choice", label = "Unlimited ammo", options = { "Off", "With reload", "No reload" }, get = function()
                return config.balles
            end, set = function(index)
                config.balles = index
                saveSoon()
            end },
        } },
        { name = "Keys", rows = keyRows },
        { name = "Extras", rows = {
            toggle("No ragdoll", "debout"),
            toggle("Vehicle god mode", "blinde"),
            { kind = "toggle", label = "Instant repair", get = function()
                return config.repare
            end, set = mend.set },
            { kind = "toggle", label = "Never wanted", get = neverWanted, set = setNeverWanted },
            { kind = "toggle", label = "Freeze mental state", get = function()
                return config.mental
            end, set = function(on)
                menu.message = setMental(on)
            end },
            { kind = "toggle", label = "Night time", get = function()
                return night
            end, set = setNight },
            { kind = "action", label = "Teleport to map marker", direct = true, run = function()
                local problem = startTrip()
                if not problem then
                    menu:hide()
                end
                return problem
            end },
        } },
    }

    menu = { visible = false, tab = 1, row = 0, time = 0, open = 0, closing = false, shown = 0, bar = 1, under = nil,
        asking = nil, capture = nil, message = nil, pad = false, x = nil, y = nil, tabHover = nil,
        drag = nil, clickHeld = true, tabBefore = 1, mouseAt = 0, nudge = 0 }
    function tell(text)
        if menu.visible and not menu.closing then
            menu.message = text
        else
            say(text)
        end
    end

    local function accent(t, alpha)
        return { VIOLET[1] + (PINK[1] - VIOLET[1]) * t, VIOLET[2] + (PINK[2] - VIOLET[2]) * t,
            VIOLET[3] + (PINK[3] - VIOLET[3]) * t, alpha or 1 }
    end
    local function wave(offset)
        return 0.5 + 0.5 * math.sin(menu.time * 1.6 - offset)
    end
    local function gradient(x, y, w, h, parts, alpha, spread)
        for i = 0, parts - 1 do
            local from, to = wave(i * spread / parts), wave((i + 1) * spread / parts)
            Draw.rect(x + w * i / parts, y, w / parts, h, accent(to, alpha))
            Draw.shape("fade_right", x + w * i / parts, y, w / parts, h, accent(from, alpha))
        end
    end
    local function label(text, x, middle, size, color, align, face)
        local cap = Draw.cap_height(size, face or "plain")
        return Draw.text(text, x, middle - cap / 2, { size = size, face = face or "plain", color = color,
            align = align, capline = true })
    end
    local function ease(value, target, dt, speed)
        return value + (target - value) * math.min(1, dt * speed)
    end

    local function place()
        local most = 0
        for _, tab in TABS do
            most = math.max(most, #tab.rows)
        end
        local h = HEAD + most * ROW + FOOT
        return leftEdge(), (UI.height() - h) / 2, h
    end
    local function trackLeft()
        return leftEdge() + WIDTH - PAD - TRACK_END - TRACK
    end

    function module.request()
        if not menu.visible or menu.closing or menu.pad or not menu.x then
            module.lastX = nil
            return nil
        end
        local x, y, h = place()
        local function rgb(color)
            return math.floor(color[1]) * 65536 + math.floor(color[2]) * 256 + math.floor(color[3])
        end
        local rows = TABS[menu.tab].rows
        local wish = { open = true, cursor = true, left = x + 6, right = x + WIDTH - 6, top = y + 6, bottom = y + h - 6,
            x = menu.x, y = menu.y, speed = config.pointeur, aspect = UI.width() / UI.height(),
            move = module.lastX ~= nil and (menu.x ~= module.lastX or menu.y ~= module.lastY),
            alpha = math.round(255 * (1 - (1 - menu.open) ^ 2)), color = rgb(accent(wave(0))) }
        if menu.open >= 1 then
            wish.rows, wish.rowY, wish.rowH, wish.rowX, wish.rowW = #rows, y + HEAD, ROW, x + 14, WIDTH - 28
            wish.band = rgb(accent(wave(1)))
            local busy = menu.drag or menu.capture
            if busy then
                for i, row in rows do
                    if row == busy or (menu.capture and row.id == menu.capture.id) then
                        wish.lock = i
                    end
                end
            end
            local at = x + PAD
            wish.tabs, wish.tabY = #TABS, y + 98
            for i, tab in TABS do
                local w = Draw.measure(tab.name, TAB_SIZE, "plain")
                wish["t" .. i], wish["w" .. i] = at, w
                at += w + TAB_GAP
            end
        end
        return wish
    end

    function menu:show(pad)
        if self.greet and self.greet(pad) then
            return
        end
        self.visible, self.closing, self.open = true, false, 0
        self.asking, self.capture, self.message, self.drag, self.tabHover = nil, nil, nil, nil, nil
        self.pad, self.keys, self.row = pad, false, if pad then 1 else 0
        self.bar, self.clickHeld, self.tabBefore = 1, true, self.tab
        self.mouseAt, self.nudge = self.time, 0
        module.x, module.y = 0, 0
        if not self.x then
            local x, y, h = place()
            self.x, self.y = x + WIDTH / 2, y + h / 2
        end
    end

    function menu:hide()
        self.closing, self.capture, self.drag, self.grand = true, nil, nil, nil
        releaseView()
    end

    function menu:select_tab(index)
        self.tab = (index - 1) % #TABS + 1
        self.row, self.bar, self.shown = if self.pad then 1 else 0, 1, 0
        self.asking, self.message, self.drag = nil, nil, nil
    end

    function menu:capture_key()
        local c = self.capture
        if padPressed.back or (keyIsDown(0x02) and not self.pad) then
            self.capture, self.message = nil, nil
            return
        end
        local vk = firstKeyDown(0x08)
        if not c.ready then
            c.ready = vk == nil
            return
        end
        if not vk then
            return
        end
        c.ready = false
        if vk == KEY_CLEAR and c.id ~= "menu" then
            setKey(c.id, 0)
            self.capture, self.message = nil, nil
            return
        end
        if RESERVED_KEYS[vk] then
            self.message = keyName(vk) .. " is used by the game"
            return
        end
        for _, entry in KEY_ACTIONS do
            if entry.id ~= c.id and config.touches[entry.id] == vk then
                self.message = keyName(vk) .. " is already used: " .. entry.label
                return
            end
        end
        setKey(c.id, vk)
        self.capture, self.message = nil, nil
    end

    function menu:change(row, direction)
        self.message = nil
        if row.kind == "toggle" then
            row.set(not row.get())
        elseif row.kind == "choice" then
            row.set((row.get() - 1 + (if direction == 0 then 1 else direction)) % #row.options + 1)
        elseif row.kind == "slider" and direction ~= 0 then
            row.set(math.clamp(math.round((row.get() + direction * 0.05) * 20) / 20, row.least, 2))
        elseif row.kind == "key" and direction == 0 then
            self.capture = { id = row.id, ready = false }
        elseif row.kind == "action" and direction == 0 and row.direct then
            self.message = row.run()
        elseif row.kind == "action" and direction == 0 then
            if self.asking == row then
                self.asking = nil
                row.run()
                self.message = "Defaults restored"
            else
                self.asking = row
            end
        end
    end

    function menu:use_pad()
        local rows = TABS[self.tab].rows
        if padPressed.r1 then
            self.tabBefore = self.tab
            self:select_tab(self.tab + 1)
        elseif padPressed.l1 then
            self:select_tab(self.tab - 1)
        end
        if padPressed.accept and padIsHeld("r1") then
            self.tab = self.tabBefore
            self:hide()
            return
        end
        if padPressed.back then
            self:hide()
            return
        end
        rows = TABS[self.tab].rows
        local step = if padPressed.down then 1 elseif padPressed.up then -1 else 0
        if step ~= 0 then
            self.row = (self.row - 1 + step) % #rows + 1
            self.asking, self.message = nil, nil
        end
        local direction = if padPressed.right then 1 elseif padPressed.left then -1 else 0
        if direction ~= 0 then
            self:change(rows[self.row], direction)
        elseif padPressed.accept then
            self:change(rows[self.row], 0)
        end
    end

    function menu:use_mouse(moveX, moveY)
        local x, y, h = place()
        local rows = TABS[self.tab].rows
        self.x = math.clamp(self.x + moveX, x + 6, x + WIDTH - 6)
        self.y = math.clamp(self.y + moveY, y + 6, y + h - 6)
        local click = keyIsDown(0x01)
        local pressed = click and not self.clickHeld
        local direct = module.direct
        if direct then
            pressed, click = direct.clicks > 0, direct.held == 1
            if pressed then
                self.x, self.y, direct.clicks = direct.cx / 100, direct.cy / 100, 0
                self.drag = nil
            end
        end
        self.clickHeld = click

        if self.drag then
            if click then
                local value = (self.x - trackLeft()) / TRACK * 2
                self.drag.set(math.clamp(math.round(value * 20) / 20, self.drag.least, 2))
                return
            end
            self.drag = nil
        end

        self.tabHover = nil
        if self.y > y + 74 and self.y < y + 124 then
            local at = x + PAD
            for i, tab in TABS do
                local w = Draw.measure(tab.name, TAB_SIZE, "plain")
                if self.x > at - TAB_GAP / 2 and self.x < at + w + TAB_GAP / 2 then
                    self.tabHover = i
                end
                at += w + TAB_GAP
            end
        end
        local index = math.floor((self.y - y - HEAD) / ROW) + 1
        if not rows[index] then
            index = 0
        end
        if index > 0 then
            self.bar = index
        end
        if index ~= self.row then
            if self.row == 0 then
                self.bar = index
            end
            self.row = index
            if self.asking and self.asking ~= rows[index] then
                self.asking = nil
            end
        end
        if not pressed then
            return
        end
        if self.tabHover then
            if self.tabHover ~= self.tab then
                self:select_tab(self.tabHover)
            end
        elseif index > 0 then
            local row = rows[index]
            if row.kind == "slider" then
                if math.abs(self.x - trackLeft() - TRACK / 2) < TRACK / 2 + 16 then
                    self.message = nil
                    self.drag = row
                    row.set(math.clamp(math.round((self.x - trackLeft()) / TRACK * 40) / 20, row.least, 2))
                end
            elseif row.kind == "choice" then
                local middle = leftEdge() + WIDTH - PAD - 26 - Draw.measure(row.options[row.get()], 21, "plain") / 2
                self:change(row, if self.x < middle and self.x > leftEdge() + WIDTH / 2 then -1 else 1)
            else
                self:change(row, 0)
            end
        end
    end

    function menu:update(dt)
        self.time += dt
        refreshGuns()
        self.open = math.clamp(self.open + (if self.closing then -dt / 0.12 elseif self.grand then dt / 0.45 else dt / 0.18), 0, 1)
        if self.closing then
            self.visible = self.open > 0
            return
        end
        self.shown = math.min(1, self.shown + dt / (if self.pad then 0.2 else 0.1))
        if self.row > 0 then
            self.bar = if self.pad then ease(self.bar, self.row, dt, 22) else self.row
        end
        if self.capture then
            if not self.pad then
                readMouse()
            end
            self:capture_key()
            self.clickHeld = keyIsDown(0x01)
            return
        end
        local moveX, moveY = 0, 0
        if self.pad then
            if askModule() then
                self.nudge = self.nudge * 0.8 + math.abs(module.x) + math.abs(module.y)
                module.x, module.y = 0, 0
            end
            for id, pressed in padPressed do
                if pressed and self.keys and not padHeld[id].typed then
                    self.keys = false
                end
            end
            if self.nudge > 6 or keyIsDown(0x01) then
                self.pad, self.keys, self.row, self.nudge, self.mouseAt = false, false, 0, 0, self.time
                self.clickHeld = true
            end
        else
            local moved
            moveX, moveY, moved = readMouse()
            if moved or moveX ~= 0 or moveY ~= 0 or keyIsDown(0x01) then
                self.mouseAt = self.time
            end
            for id, pressed in padPressed do
                local held = padHeld[id]
                if pressed and held.time == 0 and (held.typed or self.time - self.mouseAt > 0.6) then
                    self.pad, self.keys = true, held.typed
                    logOnce("takes over", (if held.typed then "the keyboard" else "the controller") .. " takes over in the menu, button " .. id)
                end
            end
            if self.pad then
                self.row, self.bar, self.drag, self.tabHover = math.max(self.row, 1), math.max(self.row, 1), nil, nil
            end
        end
        if self.pad then
            self:use_pad()
        else
            self:use_mouse(moveX, moveY)
            if module.direct and module.lastX and not self.moved then
                self.x, self.y = module.lastX, module.lastY
            end
            self.moved = nil
        end
    end

    local function drawValue(row, right, middle, selected)
        local color = if selected then WHITE else { 205, 198, 218, 1 }
        if row.kind == "toggle" then
            local on, w, h = row.get(), 46, 24
            local x, y = right - w, middle - h / 2
            local first, last = if on then accent(0) else { 52, 46, 66, 1 }, if on then accent(1) else { 52, 46, 66, 1 }
            Draw.shape("circle", x, y, h, h, first)
            Draw.shape("circle", x + w - h, y, h, h, last)
            Draw.rect(x + h / 2, y, w - h, h, last)
            if on then
                Draw.shape("fade_right", x + h / 2, y, w - h, h, first)
            end
            Draw.shape("circle", if on then x + w - h + 4 else x + 4, y + 4, h - 8, h - 8,
                if on then WHITE else GREY)
        elseif row.kind == "slider" then
            local h = 6
            local value = row.get()
            label(string.format("%d%%", math.round(value * 100)), right, middle, 21, color, "right")
            local x, y = right - TRACK_END - TRACK, middle - h / 2
            local fill = TRACK * value / 2
            local knob = if menu.drag == row then 20 else 16
            Draw.rect(x, y, TRACK, h, { 52, 46, 66, 1 })
            if fill > 0 then
                Draw.rect(x, y, fill, h, accent(1))
                Draw.shape("fade_right", x, y, fill, h, accent(0))
            end
            Draw.shape("circle", x + fill - knob / 2, middle - knob / 2, knob, knob, WHITE)
        elseif row.kind == "choice" then
            local arrow = if selected then accent(1) else { 90, 82, 108, 1 }
            Draw.shape("chevron_right", right - 12, middle - 9, 12, 18, arrow)
            local w = label(row.options[row.get()], right - 26, middle, 21, color, "right")
            Draw.shape("chevron_left", right - 26 - w - 26, middle - 9, 12, 18, arrow)
        elseif row.kind == "key" then
            local waiting = menu.capture ~= nil and menu.capture.id == row.id
            local text = if waiting then "Press a key" else keyName(config.touches[row.id])
            local w = math.max(48, Draw.measure(text, 19, "plain") + 26)
            Draw.rect(right - w, middle - 15, w, 30, if waiting then accent(wave(0), 0.9) else { 38, 33, 50, 1 })
            label(text, right - w / 2, middle, 19, if waiting then WHITE else color, "center")
        elseif row.kind == "action" then
            Draw.shape("chevron_right", right - 12, middle - 9, 12, 18, if selected then accent(1) else { 90, 82, 108, 1 })
        end
    end

    function menu:help()
        local xbox = vise.input.pad_type() == "xbox"
        if self.capture then
            local cancel = if not self.pad then "Right click  cancel" elseif self.keys then "Backspace  cancel" elseif xbox then "B  cancel" else "O  cancel"
            return cancel .. (if self.capture.id == "menu" then "" else "     Delete  no key")
        elseif self.keys then
            return "Arrows  move, change     Enter  select     Tab  category     " .. keyName(config.touches.menu) .. "  close"
        elseif self.pad then
            return if xbox then "LB RB  category     D-pad  move, change     A  select     B  close"
                else "L1 R1  category     Arrows  move, change     X  select     O  close"
        end
        return (if module.heard then "Click  select     Drag  adjust     " else "Mouse, or arrow keys and Enter     Tab  category     ")
            .. keyName(config.touches.menu) .. "  close"
    end

    function menu:draw()
        local show = 1 - (1 - self.open) ^ 2
        local x, y, h = place()
        x += (if config.cote == 2 then 1 else -1) * (if self.grand then -70 else 14) * (1 - show)
        local right = x + WIDTH - PAD
        Draw.set_alpha(show)
        Draw.shadow(x, y, WIDTH, h, 34, accent(wave(0), 0.3))
        Draw.round_rect(x, y, WIDTH, h, 14, { BLACK[1], BLACK[2], BLACK[3], 1 })

        local pen = x + PAD
        for i, letter in { "K", "Z", "T" } do
            pen += label(letter, pen, y + 40, 27, accent(wave(i * 0.9)), nil, "bold") + 1
        end
        label("Realistic Weapons", pen + 9, y + 40, 24, WHITE, nil, "bold")
        label(VERSION, right, y + 40, 18, GREY, "right")
        gradient(x + PAD, y + 68, WIDTH - PAD * 2, 2, 5, 1, 4)

        local at = x + PAD
        local lineX, lineW = 0, 0
        for i, tab in TABS do
            local active = i == self.tab
            local w = label(tab.name, at, y + 98, TAB_SIZE,
                if active then WHITE elseif i == self.tabHover then accent(0.75) else GREY, nil, "plain")
            if active then
                lineX, lineW = at, w
            end
            at += w + TAB_GAP
        end
        local under = self.under or { lineX - x, lineW }
        local quick = if self.pad then 14 else 30
        under[1], under[2] = ease(under[1], lineX - x, 1 / 30, quick), ease(under[2], lineW, 1 / 30, quick)
        self.under = under
        Draw.rect(x + under[1], y + 116, under[2], 2, accent(1))
        Draw.shape("fade_right", x + under[1], y + 116, under[2], 2, accent(0))

        local ease_in = 1 - (1 - self.shown) ^ 2
        local rows = TABS[self.tab].rows
        if self.row > 0 and not (module.direct and module.direct.band == 1 and not self.pad) then
            local top = y + HEAD + (math.clamp(self.bar, 1, #rows) - 1) * ROW
            Draw.rect(x + 14, top, WIDTH - 28, ROW, accent(0.25, 0.10))
            Draw.shape("fade_right", x + 14, top, WIDTH - 28, ROW, accent(wave(1), 0.34))
            Draw.rect(x + 14, top, 3, ROW, accent(wave(0)))
        end
        Draw.set_alpha(show * ease_in)
        for i, row in rows do
            local middle = y + HEAD + (i - 0.5) * ROW
            local selected = i == self.row
            local text = if self.asking == row then row.confirm elseif row.name then row.name() else row.label
            label(text, x + PAD + 12 * (1 - ease_in), middle, 22,
                if self.asking == row then accent(1) elseif selected then WHITE else { 205, 198, 218, 1 })
            drawValue(row, right, middle, selected)
        end
        Draw.set_alpha(show)

        label(self.message or self:help(), x + PAD, y + h - FOOT + 26, 17, if self.message then accent(1) else GREY)

        Draw.rect(x + PAD, y + h - 41, WIDTH - PAD * 2, 1, { 52, 46, 66, 1 })
        local before, link = "Report any bugs and suggestions on ", "fluxer.gg/3hHRFekd"
        local width = Draw.measure(before, 15, "plain")
        local start = x + (WIDTH - width - Draw.measure(link, 15, "bold")) / 2
        label(before, start, y + h - 21, 15, GREY)
        label(link, start + width, y + h - 21, 15, accent(0.4 + 0.6 * wave(0)), nil, "bold")

        if not self.pad and not module.direct then
            local size = if self.clickHeld then 10 else 13
            Draw.shape("circle", self.x - 14, self.y - 14, 28, 28, accent(wave(0), 0.35))
            Draw.shape("circle", self.x - size / 2 - 2, self.y - size / 2 - 2, size + 4, size + 4, { 9, 7, 14, 0.9 })
            Draw.shape("circle", self.x - size / 2, self.y - size / 2, size, size, WHITE)
        end
        Draw.set_alpha(1)
    end

    function menu:preparePopups()
        local toast = { text = nil, left = 0, show = 0 }
        function popup(text)
            toast.text, toast.left = text, 3
        end

        local function box(x, y, w, h, r)
            Draw.shadow(x, y, w, h, 20, accent(wave(0), 0.2))
            Draw.round_rect(x, y, w, h, r, { BLACK[1], BLACK[2], BLACK[3], 0.76 })
        end

        local intro = { age = 0, pad = false, opened = false }
        if vise.hot then
            local kept = vise.hot.take()
            if type(kept) == "table" and kept.greeted then
                intro = nil
            end
            vise.hot.keep(function()
                return { greeted = intro == nil or intro.age > 0 }
            end)
        end

        function menu.greet(pad)
            if not intro or intro.opened then
                return false
            elseif not config.bulles or intro.age > 0 then
                intro = nil
                return false
            end
            intro.age, intro.pad = 0.001, pad
            return true
        end

        local GLIDE, OPEN, DONE = 1.7, 2.25, 2.4
        local function outward(t)
            return 1 - (1 - math.clamp(t, 0, 1)) ^ 4
        end
        local function between(t)
            t = math.clamp(t, 0, 1)
            return t * t * t * (t * (t * 6 - 15) + 10)
        end

        local function drawIntro(dt)
            intro.age += math.min(dt, 0.05)
            local age = intro.age
            if age >= OPEN and not intro.opened then
                intro.opened = true
                menu:show(intro.pad)
                menu.grand = true
            end
            if age >= DONE then
                intro = nil
                return
            end
            local glide = between((age - GLIDE) / (DONE - GLIDE))
            local fade = between(age / 0.35) * (1 - between((age - GLIDE - 0.05) / 0.58))
            local scale = 1 - 0.2 * glide
            local signSize, size = 46 * scale, 40 * scale
            local name, enjoy = "Realistic Weapons 0.9.3.", "Enjoy"
            local sign = 0
            for _, letter in { "K", "Z", "T" } do
                sign += Draw.measure(letter, signSize, "bold") + 1
            end
            local nameW, enjoyW = Draw.measure(name, size, "bold"), Draw.measure(enjoy, size, "bold")
            local gap, side = 15 * scale, 46 * scale
            local inner = sign + gap * 2 + nameW + enjoyW
            local full, h = math.ceil((inner + side * 2) / 12) * 12, math.round(108 * scale / 6) * 6
            if glide > 0 then
                full, h = inner + side * 2, 108 * scale
            end
            local w = 60 + (full - 60) * outward(age / 0.75)
            local centre = UI.width() / 2 + (leftEdge() + WIDTH / 2 - UI.width() / 2) * glide
            local y = UI.height() / 2 - h / 2
            Draw.set_alpha(fade)
            box(centre - w / 2, y, w, h, 18 * scale)
            local pen, middle = centre - inner / 2, y + h / 2 - 7 * scale
            for i, letter in { "K", "Z", "T" } do
                local t = outward((age - 0.18 - i * 0.08) / 0.6)
                Draw.set_alpha(fade * t)
                pen += label(letter, pen, middle + 18 * (1 - t), signSize, accent(wave(i * 0.9)), nil, "bold") + 1
            end
            local t = outward((age - 0.45) / 0.7)
            Draw.set_alpha(fade * t)
            label(name, pen + gap + 26 * (1 - t), middle, size, WHITE, nil, "bold")
            t = outward((age - 0.7) / 0.7)
            Draw.set_alpha(fade * t)
            label(enjoy, pen + gap * 2 + nameW + 26 * (1 - t), middle, size, accent(1), nil, "bold")
            local line = inner * outward((age - 0.35) / 0.9)
            Draw.set_alpha(fade)
            gradient(centre - line / 2, y + h - 24 * scale, line, 2, 5, 1, 4)
            Draw.set_alpha(1)
        end

        local function drawToast(dt)
            toast.left -= dt
            toast.show = math.clamp(toast.show + (if toast.left > 0 then dt / 0.16 else -dt / 0.25), 0, 1)
            if toast.show <= 0 and toast.left <= 0 then
                toast.text = nil
                return
            end
            local show = 1 - (1 - toast.show) ^ 2
            local head, value = string.match(toast.text or "", "^([^:]+: )(.+)$")
            head = head or toast.text or ""
            local headW = Draw.measure(head, 22, "plain")
            local w = headW + (if value then Draw.measure(value, 22, "bold") else 0) + 56
            local h = 54
            local x = (UI.width() - w) / 2
            local y = UI.height() * 0.8 - h / 2 + 12 * (1 - show)
            Draw.set_alpha(show)
            local wide = math.ceil(w / 12) * 12
            box(math.round((UI.width() - wide) / 12) * 6, math.round(y / 3) * 3, wide, h, 12)
            label(head, x + 28, y + h / 2 - 2, 22, if value then { 205, 198, 218, 1 } else WHITE)
            if value then
                label(value, x + 28 + headW, y + h / 2 - 2, 22, accent(0.55 + 0.45 * wave(0)), nil, "bold")
            end
            local line = (w - 56) * math.clamp(toast.left / 3, 0, 1)
            if line > 1 then
                Draw.rect(x + 28, y + h - 11, line, 2, accent(1))
                Draw.shape("fade_right", x + 28, y + h - 11, line, 2, accent(0))
            end
            Draw.set_alpha(1)
        end

        UI.hud(function(dt)
            if menu.visible then
                menu:update(dt)
            else
                menu.time += dt
            end
            if menu.visible then
                menu:draw()
            end
            if intro and intro.age > 0 then
                drawIntro(dt)
            elseif toast.text then
                drawToast(dt)
            end
        end)
    end
    menu:preparePopups()
end

local function hotkey(id)
    local vk = config.touches[id]
    return vk > 0 and vise.input.just_pressed(vk) and vk ~= lockedKey
end

local blockUntil = 0

local function updateKeys(dt)
    if lockedKey and (lockedKey == 0 or not keyIsDown(lockedKey)) then
        lockedKey = nil
    end
    local menuKey, toggle, style, louder, quieter, nightKey =
        hotkey("menu"), hotkey("actif"), hotkey("style"), hotkey("plus"), hotkey("moins"), hotkey("nuit")

    if menu then
        local wasOpen = menu.visible and not menu.closing
        readPad(dt, wasOpen or clock < blockUntil)
        if menuKey and not menu.capture then
            if wasOpen then
                menu:hide()
            else
                menu:show(false)
            end
        elseif not wasOpen and openCombo() then
            menu:show(true)
            table.clear(padPressed)
        end
        if menu.visible and not menu.closing then
            blockUntil = clock + 0.25
        end
        if clock < blockUntil then
            blockGame(menu.pad, menu.capture ~= nil)
            for id in padHeld do
                if menu.pad and padIsHeld(id) then
                    blockUntil = math.max(blockUntil, clock + 0.1)
                end
            end
        end
        if menu.capture then
            return
        end
    end
    if toggle then
        setEnabled(not enabled)
        marker = { stopAt = clock + 1 }
        say(if enabled then "Realistic Weapons: on" else "Realistic Weapons: off")
    end
    if style then
        setStyle(config.style % #STYLES + 1)
        say("Style: " .. STYLES[config.style].label)
    end
    if louder then
        changeVolume(VOLUME_STEP)
    elseif quieter then
        changeVolume(-VOLUME_STEP)
    end
    if nightKey then
        setNight(not night)
        say(if night then "Midnight, clock paused" else "Noon, clock running")
    end
end

vise.on_tick(function(dt)
    updateKeys(dt)
    if UI then
        UI.tick(dt)
    end
    if saveAt and clock >= saveAt then
        saveAt = nil
        if not vise.storage.set("reglages", config) then
            logOnce("save", "settings not saved")
        end
    end
end)

local PARTS = {
    { key = "police", name = "police settings" },
    { key = "pnj", name = "shots of other characters" },
    { key = "tout", name = "sounds, lights and smoke of the player" },
}
local brake = { now = 0, last = nil, stage = 0, at = 0, rest = 0, found = 0, frames = 0, total = 0, ours = 0, off = {} }

local function paused(key)
    return (brake.off[key] or 0) > brake.now
end

local function clearFrames()
    brake.frames, brake.total, brake.ours = 0, 0, 0
end

local function describeSlowness()
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    local x, y, z = nil, nil, nil
    if ped and vise.native.handle_valid(ped) then
        x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    end
    if not x then
        return "player not found"
    end
    local tracked = 0
    for _ in npcs do
        tracked += 1
    end
    return string.format("player at %.0f %.0f, %s characters fighting them, %d tracked, %d sounds playing, %s stars, never wanted: %s", x, y,
        tostring(call("PED::COUNT_PEDS_IN_COMBAT_WITH_TARGET_WITHIN_RADIUS", "h,v3,f32,i32->i32", ped, x, y, z, NPC_RANGE, 0)),
        tracked, (countVoices()), tostring(call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped)), tostring(police.ignore))
end

local function nextStage()
    brake.stage += 1
    brake.at = brake.now
    clearFrames()
    if brake.stage <= #PARTS then
        brake.off[PARTS[brake.stage].key] = math.huge
        return
    end
    vise.log(TAG .. " [SLOW] still slow with our whole script off: the cause is elsewhere")
    brake.stage, brake.off = 0, {}
    brake.rest = brake.now + 60
end

local function watchFrames()
    local at = now()
    local length = if brake.last then at - brake.last else 0
    brake.last, brake.now = at, at
    if trip or length <= 0 or length > 5 then
        if brake.stage > 0 then
            brake.stage, brake.off = 0, {}
            vise.log(TAG .. " [SLOW] test stopped")
        end
        return clearFrames()
    end
    if brake.stage == 0 then
        if length < 0.125 or at < brake.rest then
            return clearFrames()
        end
        brake.frames += 1
        brake.total += length
        if brake.total > 2 and brake.frames >= 4 then
            vise.log(string.format("%s [SLOW] %.0f ms per frame, %.1f of it for our script; %s", TAG,
                brake.total / brake.frames * 1000, brake.ours / brake.frames * 1000, describeSlowness()))
            nextStage()
        end
        return
    end
    if at - brake.at < 0.7 then
        return clearFrames()
    end
    brake.frames += 1
    brake.total += length
    if brake.total < 2 or brake.frames < 4 then
        return
    end
    local part = PARTS[brake.stage]
    local mean = brake.total / brake.frames
    vise.log(string.format("%s [SLOW] without %s: %.0f ms per frame", TAG, part.name, mean * 1000))
    if mean >= 0.08 then
        return nextStage()
    end
    brake.found += 1
    local pause = if brake.found == 1 then 20 else 300
    vise.log(string.format("%s [SLOW] smooth again, off for %d s: %s", TAG, pause, part.name))
    brake.stage, brake.off = 0, { [part.key] = at + pause }
    clearFrames()
end

local function everyFrame(dt)
    clock += dt
    crowd.frame += (dt - crowd.frame) * 0.05

    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if not ped or not vise.native.handle_valid(ped) then
        return
    end
    local px, py, pz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if not px then
        return
    end

    if not warmedUp then
        warmedUp = true
        for _, asset in ASSETS do
            call("STREAMING::REQUEST_NAMED_PTFX_ASSET", "u32->", vise.joaat(asset))
        end
        for _, weapon in WEAPONS do
            warmShort(weapon.son, "dehors")
        end
    end

    ticks += 1
    if ticks % 20 == 0 then
        local held = WEAPONS[call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", ped) or 0]
        if held then
            area.till = clock + 6
            local place = placeOf(ped)
            local covered = place == "dehors" and underRoof() > 0
            if covered then
                place = "dedans"
                warmTails(held.son)
            end
            warmSounds(held.son, held.variantes, place)
            if held.muet and call("WEAPON::_IS_PED_CURRENT_WEAPON_SILENCED", "h->b", ped) == true then
                warmSounds(held.muet, MUTED[held.muet].variantes, place)
                if covered then
                    warmTails(held.muet)
                end
            end
        end
    end
    if config.debout then
        stand.update(ped, px, py, pz, dt)
        lap("no ragdoll")
    end
    updateListener()
    sound.check()
    lap("sounds")
    if config.pont > 0 then
        watchRoof(px, py, pz)
        lap("looking for a roof")
    end
    area.update(ped, px, py, pz)
    lap("looking for walls")

    if marker then
        if clock < marker.stopAt then
            local fx, fy = cameraForward()
            local r, g = if enabled then 0 else 255, if enabled then 255 else 0
            drawLight(px + fx * 2, py + fy * 2, pz, r, g, 0, 15, 500)
        else
            marker = nil
        end
    end
    startWaitingSmoke(ped, px, py, pz)
    updateShotEffects(ped, px, py, pz)
    lap("smoke")

    if enabled and call("PED::IS_PED_SHOOTING", "h->b", ped) then
        local hash = call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", ped)
        local weapon = hash and WEAPONS[hash]
        if weapon and clock - lastShot >= weapon.pause then
            lastShot = clock
            local x, y, z = muzzlePosition(ped, hash, weapon, px, py, pz)
            local silenced = weapon.muet ~= nil
                and call("WEAPON::_IS_PED_CURRENT_WEAPON_SILENCED", "h->b", ped) == true
            playShot(ped, weapon, silenced, x, y, z)
            startShotEffects(hash, weapon, x, y, z)
            local fx, fy, fz = cameraForward()
            flash = { weapon = weapon, startAt = clock, dim = if silenced then 0.12 else 1,
                x = x + fx * 0.3, y = y + fy * 0.3, z = z + fz * 0.3 }
        end
    end

    lap("player shot")
    if not paused("police") then
        updatePolice(ped)
    end
    lap("police")
    if not paused("pnj") then
        updateNpcShots(ped, px, py, pz)
        lap("who fired")
        crowd.update()
    end
    lap("lights of other characters")
    if trip then
        updateTrip(ped)
    end

    if flash then
        local style = STYLES[config.style]
        local left = 1 - (clock - flash.startAt) / style.flash
        if left > 0 then
            local color = style.couleur
            drawLight(flash.x, flash.y, flash.z, color[1], color[2], color[3],
                flash.weapon.portee * style.portee, flash.weapon.force * left * style.force * config.flash * flash.dim)
        else
            flash = nil
        end
    end
end

vise.on_tick(function(dt)
    watchFrames()
    if paused("tout") then
        clock += dt
    else
        laps.at = brake.now
        everyFrame(dt)
        endLaps()
    end
    brake.ours += now() - brake.now
end)

vise.on_unload(function(reason)
    if reason == "shutdown" then
        return
    end
    if trip then
        endTrip("Teleport cancelled")
    end
    for _, shot in shots do
        removeEffect(shot.handle)
    end
    for _, smoke in crowd.smokes do
        removeEffect(smoke.handle)
    end
    if night then
        call("CLOCK::PAUSE_CLOCK", "b->", false)
    end
    if not names.bad then
        pcall(names.hide)
    end
    if powers.car and vise.native.handle_valid(powers.car) then
        protectCar(powers.car, false)
    end
    local ped = powers.ped
    if ped and vise.native.handle_valid(ped) then
        if powers.god then
            setInvincible(ped, false)
        end
        if powers.steady then
            setSteady(ped, false)
        end
        if powers.ammo > 1 then
            call("WEAPON::_SET_PED_INFINITE_AMMO_ALL", "h,b->", ped, false)
            call("WEAPON::_SET_PED_INFINITE_AMMO_CLIP", "h,b->", ped, false)
        end
    end
end)

vise.log(TAG .. " loaded: KZT Realistic Weapons " .. VERSION .. ", v93, VISE "
    .. (if vise.version then tostring(vise.version().version) else "?") .. " (menu: " .. keyName(config.touches.menu) .. ")")
