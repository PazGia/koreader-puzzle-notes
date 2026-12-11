--[[--
Spanish text for the Original and random cases, whose English clues and hints
are built from fixed sentence templates (see murdoku_clues.lua / murdoku_gen.lua).
Each sentence is matched against those templates and written again in Spanish;
anything unknown stays in English.

Auto.overlay(flat) returns a table shaped like the site's Spanish files, so the
rest of the plugin treats it as one.
--]]

local Auto = {}

-- gender / number: m, f, mp, fp
local ROOMS = {
    ["Campfire"] = { "Fogata", "f" }, ["Lake"] = { "Lago", "m" }, ["Woods"] = { "Bosque", "m" },
    ["Hammock Grove"] = { "Arboleda de hamacas", "f" }, ["Parking Area"] = { "Zona de estacionamiento", "f" },
    ["Log Cabin"] = { "Cabaña de troncos", "f" }, ["Ranger Station"] = { "Puesto de guardaparques", "m" },
    ["Meadow"] = { "Prado", "m" }, ["Trail"] = { "Sendero", "m" },
    ["Graveyard"] = { "Cementerio", "m" }, ["Chapel"] = { "Capilla", "f" }, ["Crypt"] = { "Cripta", "f" },
    ["Bell Tower"] = { "Campanario", "m" }, ["Vicarage"] = { "Casa parroquial", "f" },
    ["Cloister Garden"] = { "Jardín del claustro", "m" }, ["Vestry"] = { "Sacristía", "f" },
    ["Lych Gate"] = { "Pórtico", "m" }, ["Old Yew Grove"] = { "Arboleda de tejos", "f" },
    ["Counter"] = { "Barra", "f" }, ["Booths"] = { "Reservados", "mp" }, ["Kitchen"] = { "Cocina", "f" },
    ["Parking Lot"] = { "Estacionamiento", "m" }, ["Restroom"] = { "Baño", "m" },
    ["Jukebox Corner"] = { "Rincón de la rockola", "m" }, ["Store Room"] = { "Depósito", "m" },
    ["Gas Station"] = { "Estación de servicio", "f" }, ["Back Alley"] = { "Callejón trasero", "m" },
    ["Barn"] = { "Granero", "m" }, ["Pigsty"] = { "Pocilga", "f" }, ["Farmhouse Kitchen"] = { "Cocina de la granja", "f" },
    ["Orchard"] = { "Huerto", "m" }, ["Pumpkin Patch"] = { "Zapallar", "m" }, ["Yard"] = { "Patio", "m" },
    ["Stable"] = { "Establo", "m" }, ["Tool Shed"] = { "Cobertizo de herramientas", "m" },
    ["Duck Pond"] = { "Estanque de patos", "m" },
    ["Rose Garden"] = { "Rosedal", "m" }, ["Lawn"] = { "Césped", "m" }, ["Greenhouse"] = { "Invernadero", "m" },
    ["Pond"] = { "Estanque", "m" }, ["Gazebo"] = { "Cenador", "m" }, ["Hedge Maze"] = { "Laberinto de setos", "m" },
    ["Potting Shed"] = { "Cobertizo de macetas", "m" }, ["Driveway"] = { "Entrada de autos", "f" },
    ["Dock"] = { "Muelle", "m" }, ["Tavern"] = { "Taberna", "f" }, ["Beach"] = { "Playa", "f" }, ["Cave"] = { "Cueva", "f" },
    ["Warehouse"] = { "Almacén", "m" }, ["Fish Market"] = { "Pescadería", "f" },
    ["Harbour Office"] = { "Oficina del puerto", "f" }, ["Shipyard"] = { "Astillero", "m" }, ["Lookout"] = { "Mirador", "m" },
    ["Lobby"] = { "Lobby", "m" }, ["Reception"] = { "Recepción", "f" }, ["Suite"] = { "Suite", "f" },
    ["Pool"] = { "Pileta", "f" }, ["Restaurant"] = { "Restaurante", "m" }, ["Bar"] = { "Bar", "m" },
    ["Car Park"] = { "Playa de estacionamiento", "f" }, ["Gym"] = { "Gimnasio", "m" }, ["Laundry"] = { "Lavadero", "m" },
    ["Lamp Room"] = { "Sala del faro", "f" }, ["Keeper's Cottage"] = { "Casa del farero", "f" },
    ["Boathouse"] = { "Cobertizo de botes", "m" }, ["Cliff Path"] = { "Sendero del acantilado", "m" },
    ["Jetty"] = { "Espigón", "m" }, ["Signal Hut"] = { "Cabina de señales", "f" }, ["Garden"] = { "Jardín", "m" },
    ["Library"] = { "Biblioteca", "f" }, ["Ballroom"] = { "Salón de baile", "m" },
    ["Conservatory"] = { "Galería vidriada", "f" }, ["Study"] = { "Estudio", "m" }, ["Dining Room"] = { "Comedor", "m" },
    ["Master Bedroom"] = { "Dormitorio principal", "m" }, ["Hall"] = { "Recibidor", "m" },
    ["Billiard Room"] = { "Sala de billar", "f" },
    ["Sculpture Hall"] = { "Sala de esculturas", "f" }, ["Painting Gallery"] = { "Galería de pinturas", "f" },
    ["Gift Shop"] = { "Tienda de regalos", "f" }, ["Vault"] = { "Bóveda", "f" }, ["Cafe"] = { "Café", "m" },
    ["Workshop"] = { "Taller", "m" }, ["Egyptian Room"] = { "Sala egipcia", "f" },
    ["Security Office"] = { "Oficina de seguridad", "f" },
    ["Classroom"] = { "Aula", "f" }, ["Art Room"] = { "Sala de arte", "f" }, ["Music Room"] = { "Sala de música", "f" },
    ["Playground"] = { "Patio de juegos", "m" }, ["Cafeteria"] = { "Cafetería", "f" },
    ["Principal's Office"] = { "Dirección", "f" }, ["Locker Hall"] = { "Pasillo de casilleros", "m" },
    ["Fireside Lounge"] = { "Sala de la chimenea", "f" }, ["Ski Room"] = { "Cuarto de esquí", "m" },
    ["Dining Hall"] = { "Salón comedor", "m" }, ["Bunk Room"] = { "Cuarto de literas", "m" }, ["Slope"] = { "Pista", "f" },
    ["Hot Tub"] = { "Jacuzzi", "m" }, ["Frozen Lake"] = { "Lago helado", "m" },
    ["Equipment Shop"] = { "Tienda de equipos", "f" },
    ["Platform"] = { "Andén", "m" }, ["Ticket Office"] = { "Boletería", "f" }, ["Waiting Room"] = { "Sala de espera", "f" },
    ["Station Cafe"] = { "Café de la estación", "m" }, ["Luggage Room"] = { "Consigna", "f" },
    ["Taxi Rank"] = { "Parada de taxis", "f" }, ["Signal Box"] = { "Garita de señales", "f" },
    ["Newsstand"] = { "Kiosco", "m" }, ["Footbridge"] = { "Pasarela", "f" },
    ["Stage"] = { "Escenario", "m" }, ["Dressing Room"] = { "Camarín", "m" }, ["Box Office"] = { "Taquilla", "f" },
    ["Foyer"] = { "Foyer", "m" }, ["Orchestra Pit"] = { "Foso de orquesta", "m" }, ["Prop Room"] = { "Sala de utilería", "f" },
    ["Balcony"] = { "Balcón", "m" }, ["Green Room"] = { "Sala verde", "f" },
}

local TITLES = {
    ["The Last Campfire"] = "La última fogata", ["Lost in the Pines"] = "Perdidos en los pinos",
    ["Ghost Stories"] = "Historias de fantasmas", ["Mosquito Season"] = "Temporada de mosquitos",
    ["Bear Country"] = "Tierra de osos", ["Canoe Trip"] = "Viaje en canoa",
    ["The Haunted Churchyard"] = "El cementerio embrujado", ["Midnight Mass"] = "Misa de medianoche",
    ["Grave Matters"] = "Asuntos funerarios", ["The Bell Tolls"] = "Doblan las campanas",
    ["Late Shift at the Diner"] = "Turno noche en el bar", ["Cold Coffee"] = "Café frío",
    ["Last Orders"] = "Último pedido", ["The Midnight Special"] = "El especial de medianoche",
    ["Trouble on the Farm"] = "Problemas en la granja", ["Harvest Moon"] = "Luna de cosecha",
    ["The Scarecrow Knows"] = "El espantapájaros lo sabe", ["Muddy Boots"] = "Botas embarradas",
    ["The Garden Party"] = "La fiesta en el jardín", ["Poison in the Punch"] = "Veneno en el ponche",
    ["A Thorny Problem"] = "Un problema espinoso", ["Tea for Two"] = "Té para dos",
    ["The Smugglers' Cove"] = "La cala de los contrabandistas", ["Low Tide"] = "Marea baja",
    ["The Captain's Chest"] = "El cofre del capitán", ["Rum and Rope"] = "Ron y soga",
    ["Fog in the Harbour"] = "Niebla en el puerto", ["Message in a Bottle"] = "Mensaje en una botella",
    ["Checkout Time"] = "Hora de salida", ["Do Not Disturb"] = "No molestar",
    ["Room Service"] = "Servicio a la habitación", ["The Penthouse Suite"] = "La suite del ático",
    ["The Haunted Lighthouse"] = "El faro embrujado", ["Storm at the Lighthouse"] = "Tormenta en el faro",
    ["The Keeper's Last Watch"] = "La última guardia del farero", ["Fog on the Rocks"] = "Niebla en las rocas",
    ["Midnight at the Manor"] = "Medianoche en la mansión", ["The Ballroom Affair"] = "El caso del salón de baile",
    ["A Will and a Way"] = "Un testamento y un camino", ["The Last Dinner Party"] = "La última cena",
    ["The Midnight Museum"] = "El museo de medianoche", ["A Missing Masterpiece"] = "Una obra maestra desaparecida",
    ["Night of the Mummy"] = "La noche de la momia", ["The Curator's Secret"] = "El secreto del curador",
    ["Detention"] = "Castigo", ["The Science Fair"] = "La feria de ciencias", ["Exam Day"] = "Día de examen",
    ["Reunion Night"] = "Noche de reencuentro", ["Snowed In"] = "Atrapados por la nieve",
    ["Avalanche Warning"] = "Alerta de avalancha", ["The Frozen Lake"] = "El lago helado", ["Black Run"] = "Pista negra",
    ["The Last Train"] = "El último tren", ["Platform Nine"] = "Andén nueve", ["Delayed Departure"] = "Salida demorada",
    ["The Night Express"] = "El expreso nocturno", ["Curtain Call"] = "Saludo final",
    ["Death of a Diva"] = "Muerte de una diva", ["The Final Act"] = "El acto final", ["Opening Night"] = "Noche de estreno",
}

-- English noun (as it appears in the clues) -> Spanish, gender
local NOUNS = {
    barrel = { "barril", "m" }, basket = { "canasta", "f" }, bed = { "cama", "f" }, bonsai = { "bonsái", "m" },
    boulder = { "roca", "f" }, box = { "caja", "f" }, cactus = { "cactus", "m" }, camera = { "cámara", "f" },
    car = { "auto", "m" }, carpet = { "alfombra", "f" }, chair = { "silla", "f" }, chest = { "cofre", "m" },
    column = { "columna", "f" }, cone = { "cono", "m" }, cow = { "vaca", "f" }, crate = { "cajón", "m" },
    ["drum set"] = { "batería", "f" }, easel = { "caballete", "m" }, fire = { "fuego", "m" },
    flowers = { "flores", "fp" }, ["gas pump"] = { "surtidor", "m" }, ["golf cart"] = { "carrito de golf", "m" },
    hammock = { "hamaca", "f" }, hay = { "heno", "m" }, horse = { "caballo", "m" }, lamppost = { "farola", "f" },
    locker = { "casillero", "m" }, piano = { "piano", "m" }, pig = { "cerdo", "m" }, plant = { "planta", "f" },
    puddle = { "charco", "m" }, pumpkin = { "zapallo", "m" }, ["punching bag"] = { "bolsa de boxeo", "f" },
    raft = { "balsa", "f" }, register = { "caja registradora", "f" }, rowboat = { "bote", "m" },
    sack = { "saco", "m" }, safe = { "caja fuerte", "f" }, shelf = { "estantería", "f" }, shrub = { "arbusto", "m" },
    sign = { "cartel", "m" }, speaker = { "parlante", "m" }, statue = { "estatua", "f" }, stump = { "tocón", "m" },
    table = { "mesa", "f" }, tombstone = { "lápida", "f" }, trashcan = { "tacho de basura", "m" },
    tree = { "árbol", "m" }, tv = { "televisor", "m" }, water = { "agua", "f" },
}
local NOUN_KEYS = {}
for k in pairs(NOUNS) do NOUN_KEYS[#NOUN_KEYS + 1] = k end
table.sort(NOUN_KEYS, function(a, b) return #a > #b or (#a == #b and a < b) end)

local ORD_F = { [0] = "primera", "segunda", "tercera", "cuarta", "quinta", "sexta", "séptima", "octava", "novena" }
local ORD_EN = { first = 0, second = 1, third = 2, fourth = 3, fifth = 4, sixth = 5, seventh = 6, eighth = 7, ninth = 8 }
local NUM_F = { one = "una", two = "dos", three = "tres", four = "cuatro", five = "cinco" }
local COMPASS = { north = "norte", south = "sur", east = "este", west = "oeste" }

local DEF = { m = "el", f = "la", mp = "los", fp = "las" }
local IND = { m = "un", f = "una", mp = "unos", fp = "unas" }

local function cap(s) return (s:gsub("^%l", string.upper)) end
local function plural(g) return g == "mp" or g == "fp" end

-- "a" + "el x" = "al x"; "de" + "el x" = "del x"
local function joinPrep(p, np)
    if np:match("^el ") then
        if p:match("a$") then return p .. "l " .. np:sub(4) end
        if p:match("de$") then return p:sub(1, -3) .. "del " .. np:sub(4) end
    end
    return p .. " " .. np
end

--------------------------------------------------------------------------------
-- Context: tokens for names, rooms, nouns, quotes and squares
--------------------------------------------------------------------------------
local function newCtx(flat)
    local ctx = { names = {}, rooms = {}, toks = {}, fem = {} }
    local i = 0
    while flat["char_name_" .. i] ~= nil do
        ctx.names[#ctx.names + 1] = (tostring(flat["char_name_" .. i]):gsub("^%s+", ""):gsub("%s+$", ""))
        ctx.fem[ctx.names[#ctx.names]] = tostring(flat["char_sex_" .. i]) == "1"
        i = i + 1
    end
    for k, v in pairs(flat) do
        local code = type(k) == "string" and k:match("^room_name_(%w+)$")
        if code and type(v) == "string" then ctx.rooms[#ctx.rooms + 1] = (v:gsub("^%s+", ""):gsub("%s+$", "")) end
    end
    table.sort(ctx.rooms, function(a, b) return #a > #b end)
    return ctx
end

local function tok(ctx, kind, value)
    ctx.toks[#ctx.toks + 1] = value
    return "{" .. kind .. #ctx.toks .. "}"
end

local function roomEs(name)
    local r = ROOMS[name]
    if not r then return nil end
    return r[1], r[2]
end

-- Replace names, rooms, nouns and squares by tokens so that only the fixed
-- English template words remain.
local function tokenize(ctx, s)
    -- quoted clues first: ("...") or (\"...\")
    s = s:gsub('"([^"]*)"', function(q) return tok(ctx, "Q", q) end)
    -- squares
    s = s:gsub("row (%d+), column (%d+)", function(r, c) return tok(ctx, "S", { r, c }) end)
    -- rooms: "the Room"
    for _, r in ipairs(ctx.rooms) do
        local es, g = roomEs(r)
        local pat = "the " .. r:gsub("%p", "%%%0")
        s = s:gsub(pat, function() return tok(ctx, "R", { en = r, es = es, g = g }) end)
    end
    -- names
    for _, n in ipairs(ctx.names) do
        s = s:gsub("%f[%a]" .. n:gsub("%p", "%%%0") .. "%f[%A]", function() return tok(ctx, "N", n) end)
    end
    -- nouns with their determiner
    for _, w in ipairs(NOUN_KEYS) do
        local nm = (w == "tv") and "TV" or w
        for _, det in ipairs({ "an", "a", "the", "some" }) do
            local pat = "%f[%a]" .. det .. " " .. nm:gsub("%p", "%%%0") .. "%f[%A]"
            s = s:gsub(pat, function() return tok(ctx, "O", { det = det, w = w }) end)
        end
    end
    return s
end

local function np(t)
    local n = NOUNS[t.w]
    local es, g = n[1], n[2]
    if t.w == "water" then return (t.det == "the" and "el agua" or "agua"), g end
    if t.det == "the" then return DEF[g] .. " " .. es, g end
    if t.det == "some" then
        if t.w == "hay" then return "algo de heno", g end
        return IND[g == "fp" and "fp" or g] .. " " .. es, g
    end
    return IND[g] .. " " .. es, g
end

local function roomNp(r) return DEF[r.g] .. " " .. r.es end

--------------------------------------------------------------------------------
-- Rendering of tokens
--------------------------------------------------------------------------------
local ON_ES = {
    ["on"] = "sobre", ["in"] = "en",
}

-- "{O}" with a position verb: on / in / sitting in / standing in
local function posPhrase(verb, o, fem)
    local n = np(o)
    if verb == "beside" then return joinPrep("junto a", n) end
    if verb == "on" then return "sobre " .. n end
    if verb == "in" then return "en " .. n end
    if verb == "sitting in" then return (fem and "sentada" or "sentado") .. " en " .. n end
    if verb == "standing in" then return (fem and "parada" or "parado") .. " en " .. n end
end

--------------------------------------------------------------------------------
-- Clue sentences
--------------------------------------------------------------------------------
local TOKP = "(%b{})"

local function T(ctx, t) return ctx.toks[tonumber(t:match("%d+"))] end
local function isR(t) return t:match("^{R") ~= nil end

-- rest = text after "He was " / "She was ", with tokens, no final period
local function clueRest(ctx, rest, fem, his)
    local r, n, o
    local function RN(t) return roomNp(T(ctx, t)) end
    local function NM(t) return T(ctx, t) end
    local function NP(t) return (np(T(ctx, t))) end
    local function pos(verb, t) return posPhrase(verb, T(ctx, t), fem) end
    local sola = fem and "sola" or "solo"

    -- the only person ...
    do
        local verb, ot = rest:match("^the only person (sitting in) " .. TOKP .. "$")
        if not verb then verb, ot = rest:match("^the only person (standing in) " .. TOKP .. "$") end
        if not verb then verb, ot = rest:match("^the only person (on) " .. TOKP .. "$") end
        if not verb then verb, ot = rest:match("^the only person (in) " .. TOKP .. "$") end
        if verb then return "Era la única persona " .. pos(verb, ot) end
        ot = rest:match("^the only person beside " .. TOKP .. "$")
        if ot then return "Era la única persona " .. joinPrep("junto a", NP(ot)) end
    end
    local m1, m2, m3
    m1, m2 = rest:match("^in " .. TOKP .. " or " .. TOKP .. "$")
    if m1 and isR(m1) and isR(m2) then return "Estaba en " .. RN(m1) .. " o en " .. RN(m2) end
    m1 = rest:match("^in " .. TOKP .. "$")
    if m1 and isR(m1) then return "Estaba en " .. RN(m1) end
    m1 = rest:match("^not in " .. TOKP .. "$")
    if m1 and isR(m1) then return "No estaba en " .. RN(m1) end
    m1, m2 = rest:match("^in " .. TOKP .. ", but not beside " .. TOKP .. "$")
    if m1 and isR(m1) then return "Estaba en " .. RN(m1) .. ", pero no " .. joinPrep("junto a", NP(m2)) end
    m1, m2 = rest:match("^beside " .. TOKP .. " in " .. TOKP .. "$")
    if m1 and isR(m2) then return "Estaba " .. joinPrep("junto a", NP(m1)) .. " en " .. RN(m2) end
    m1, m2 = rest:match("^beside " .. TOKP .. " and " .. TOKP .. "$")
    if m1 then return "Estaba " .. joinPrep("junto a", NP(m1)) .. " y " .. joinPrep("a", NP(m2)) end
    m1 = rest:match("^beside " .. TOKP .. "$")
    if m1 then return "Estaba " .. joinPrep("junto a", NP(m1)) end
    -- on / in / sitting in / standing in
    for _, verb in ipairs({ "sitting in", "standing in", "on", "in" }) do
        m1, m2 = rest:match("^" .. verb .. " " .. TOKP .. " in " .. TOKP .. "$")
        if m1 and m1:match("^{O") and isR(m2) then return "Estaba " .. pos(verb, m1) .. " en " .. RN(m2) end
        m1 = rest:match("^" .. verb .. " " .. TOKP .. "$")
        if m1 and m1:match("^{O") then return "Estaba " .. pos(verb, m1) end
        m1 = rest:match("^not " .. verb .. " " .. TOKP .. "$")
        if m1 and m1:match("^{O") then return "No estaba " .. pos(verb, m1) end
    end
    -- alone / with
    if rest == "alone" then return "Estaba " .. sola end
    m1 = rest:match("^alone in " .. TOKP .. "$")
    if m1 and isR(m1) then return "Estaba " .. sola .. " en " .. RN(m1) end
    m1 = rest:match("^alone with " .. TOKP .. "$")
    if m1 and m1:match("^{N") then return "Estaba a solas con " .. NM(m1) end
    if rest == "alone with a woman" then return "Estaba a solas con una mujer" end
    if rest == "alone with a man" then return "Estaba a solas con un hombre" end
    if rest == "alone with the murderer" then return "Estaba a solas con el asesino" end
    m1 = rest:match("^with " .. TOKP .. "$")
    if m1 and m1:match("^{N") then return "Estaba con " .. NM(m1) end
    m1 = rest:match("^not with " .. TOKP .. "$")
    if m1 and m1:match("^{N") then return "No estaba con " .. NM(m1) end
    if rest == "with a woman" then return "Estaba con una mujer" end
    if rest == "with a man" then return "Estaba con un hombre" end
    -- the only man / woman in the room
    m1 = rest:match("^the only woman in " .. TOKP .. "$")
    if m1 and isR(m1) then return "Era la única mujer en " .. RN(m1) end
    m1 = rest:match("^the only man in " .. TOKP .. "$")
    if m1 and isR(m1) then return "Era el único hombre en " .. RN(m1) end
    -- rows / columns / corner
    if rest == "in the top row" then return "Estaba en la fila superior" end
    if rest == "in the bottom row" then return "Estaba en la fila inferior" end
    local ord = rest:match("^in the (%a+) row$")
    if ord and ORD_EN[ord] then return "Estaba en la " .. ORD_F[ORD_EN[ord]] .. " fila" end
    if rest == "in the last column" then return "Estaba en la última columna" end
    ord = rest:match("^in the (%a+) column$")
    if ord and ORD_EN[ord] then return "Estaba en la " .. ORD_F[ORD_EN[ord]] .. " columna" end
    if rest == "in a corner of his area" or rest == "in a corner of her area" then
        return "Estaba en una esquina de su zona"
    end
    -- compass
    local dir
    dir, m1 = rest:match("^(%a+) of " .. TOKP .. "$")
    if dir and COMPASS[dir] and m1:match("^{N") then return "Estaba al " .. COMPASS[dir] .. " de " .. NM(m1) end
    local k, unit, d2
    k, unit, d2, m1 = rest:match("^exactly (%a+) (%a+) (%a+) of " .. TOKP .. "$")
    if k and NUM_F[k] and COMPASS[d2] and m1:match("^{N") then
        local u = (unit == "row" or unit == "rows") and (k == "one" and "fila" or "filas")
            or (k == "one" and "columna" or "columnas")
        local kk = NUM_F[k]
        if u:match("^columna") == nil and kk == "una" then kk = "una" end
        return "Estaba exactamente " .. kk .. " " .. u .. " al " .. COMPASS[d2] .. " de " .. NM(m1)
    end
    -- someone else
    local verb2, o2
    k, unit, d2, verb2, o2 = nil, nil, nil, nil, nil
    d2, verb2, o2 = rest:match("^exactly one row (%a+) of someone (%a+ ?%a*) " .. TOKP .. "$")
    if d2 and COMPASS[d2] and o2:match("^{O") then
        return "Estaba exactamente una fila al " .. COMPASS[d2] .. " de alguien " .. posPhrase(verb2, T(ctx, o2), false)
    end
    d2, o2 = rest:match("^exactly one row (%a+) of someone beside " .. TOKP .. "$")
    if d2 and COMPASS[d2] then
        return "Estaba exactamente una fila al " .. COMPASS[d2] .. " de alguien " .. joinPrep("junto a", NP(o2))
    end
    verb2, o2 = rest:match("^in the same area as someone else (%a+ ?%a*) " .. TOKP .. "$")
    if verb2 and o2:match("^{O") then
        return "Estaba en la misma zona que alguien más " .. posPhrase(verb2, T(ctx, o2), false)
    end
    o2 = rest:match("^in the same area as someone else beside " .. TOKP .. "$")
    if o2 then return "Estaba en la misma zona que alguien más " .. joinPrep("junto a", NP(o2)) end
    return nil
end

local function clueSentence(ctx, s)
    s = s:gsub("%.$", "")
    if s == "The Victim" then return "La víctima" end
    local fem, rest
    rest = s:match("^He was (.+)$")
    if rest then fem = false else rest = s:match("^She was (.+)$"); if rest then fem = true end end
    if rest then
        local out = clueRest(ctx, rest, fem)
        return out
    end
    -- Someone else in his area was ...
    local verb, o = s:match("^Someone else in %a+ area was (%a+ ?%a*) " .. TOKP .. "$")
    if verb and o:match("^{O") then return "Alguien más en su zona estaba " .. posPhrase(verb, T(ctx, o), false) end
    o = s:match("^Someone else in %a+ area was beside " .. TOKP .. "$")
    if o then return "Alguien más en su zona estaba " .. joinPrep("junto a", (np(T(ctx, o)))) end
    -- gender in the area
    local det, w = s:match("^There was (no other) (%a+) in %a+ area$")
    if not det then det, w = s:match("^There was (another) (%a+) in %a+ area$") end
    if not det then det, w = s:match("^There was (a) (%a+) in %a+ area$") end
    if not det then det, w = s:match("^There was (no) (%a+) in %a+ area$") end
    if det and (w == "woman" or w == "man") then
        local f = (w == "woman")
        local word = f and "mujer" or "hombre"
        if det == "no other" then return "No había " .. (f and "otra " or "otro ") .. word .. " en su zona" end
        if det == "another" then return "Había " .. (f and "otra " or "otro ") .. word .. " en su zona" end
        if det == "a" then return "Había " .. (f and "una " or "un ") .. word .. " en su zona" end
        return "No había " .. (f and "ninguna " or "ningún ") .. word .. " en su zona"
    end
    -- general clues
    if s == "There was no empty area" then return "No había ninguna zona vacía" end
    local ph
    ph = s:match("^No one was (.+)$")
    if not ph then
        local c, rest2 = s:match("^There w%a+ exactly (%a+) pe%a+ (.+)$")
        if c then ph = rest2; s = "N:" .. c end
    end
    if s:match("^No one was ") then
        local verb2, o2 = ph:match("^(%a+ ?%a*) " .. TOKP .. "$")
        if verb2 == "beside" then return "Nadie estaba " .. joinPrep("junto a", (np(T(ctx, o2)))) end
        if verb2 and o2 and o2:match("^{O") then return "Nadie estaba " .. posPhrase(verb2, T(ctx, o2), false) end
    elseif s:match("^N:") then
        local c = s:sub(3)
        local verb2, o2 = ph:match("^(%a+ ?%a*) " .. TOKP .. "$")
        local who = (c == "one") and "Había exactamente una persona " or ("Había exactamente " .. (NUM_F[c] or c) .. " personas ")
        if verb2 == "beside" then return who .. joinPrep("junto a", (np(T(ctx, o2)))) end
        if verb2 and o2 and o2:match("^{O") then return who .. posPhrase(verb2, T(ctx, o2), true) end
    end
    return nil
end

local function splitSentences(s)
    local out = {}
    local pos = 1
    while pos <= #s do
        local a, b = s:find("%.%s+", pos)
        if not a then out[#out + 1] = s:sub(pos); break end
        out[#out + 1] = s:sub(pos, a)
        pos = b + 1
    end
    return out
end

--- Spanish for a clue text (one or more sentences). Returns nil if any part is unknown.
function Auto.clue(ctx, text)
    local t = tokenize(ctx, text)
    local out = {}
    for _, s in ipairs(splitSentences(t)) do
        local es = clueSentence(ctx, s)
        if not es then return nil, s end
        out[#out + 1] = es .. "."
    end
    return table.concat(out, " ")
end

--------------------------------------------------------------------------------
-- Hints
--------------------------------------------------------------------------------
local function sq(ctx, t)
    local v = T(ctx, t)
    return "la fila " .. v[1] .. ", columna " .. v[2]
end

local function listEs(ctx, s)
    if s == "everyone placed so far" then return "todos los que ya están colocados" end
    local a, b = s:match("^" .. TOKP .. " and " .. TOKP .. "$")
    if a then return T(ctx, a) .. " y " .. T(ctx, b) end
    if s:match("^{N%d+}$") then return T(ctx, s) end
    local parts = {}
    local ok = true
    for piece in (s .. ","):gmatch("%s*([^,]+),") do parts[#parts + 1] = piece end
    for i, p in ipairs(parts) do
        local x, y = p:match("^" .. TOKP .. " and " .. TOKP .. "$")
        if x then parts[i] = T(ctx, x) .. " y " .. T(ctx, y)
        elseif p:match("^{N%d+}$") then parts[i] = T(ctx, p)
        else ok = false end
    end
    if ok then return table.concat(parts, ", ") end
    return nil
end

local clueEs, ownerEs

-- 'the general clue ("Q")', "{N}'s clue ("Q")", "the victim's clue (alone with the murderer)"
ownerEs = function(ctx, s)
    local q = s:match('^the general clue %(' .. TOKP .. '%)$')
    if q then return "la pista general (\"" .. (Auto.clue(ctx, T(ctx, q)) or T(ctx, q)) .. "\")" end
    local n, q2 = s:match("^" .. TOKP .. "'s clue %(" .. TOKP .. "%)$")
    if n then return "la pista de " .. T(ctx, n) .. " (\"" .. (Auto.clue(ctx, T(ctx, q2)) or T(ctx, q2)) .. "\")" end
    if s == "the victim's clue (alone with the murderer)" then return "la pista de la víctima (a solas con el asesino)" end
    if s == "a clue" then return "una pista" end
    return nil
end

local function whyEs(ctx, s)
    local n = s:match("^" .. TOKP .. " would have nowhere left to go$")
    if n then return T(ctx, n) .. " se quedaría sin lugar" end
    local k = s:match("^nobody could stand in row (%d+)$")
    if k then return "nadie podría estar en la fila " .. k end
    k = s:match("^nobody could stand in column (%d+)$")
    if k then return "nadie podría estar en la columna " .. k end
    local ow = s:match("^(.-) could not be true$")
    if ow then local o = ownerEs(ctx, ow); if o then return o .. " no podría ser cierta" end end
    local a, b = s:match("^" .. TOKP .. " and " .. TOKP .. " would have to share a row or column$")
    if a then return T(ctx, a) .. " y " .. T(ctx, b) .. " tendrían que compartir fila o columna" end
    if s == "that leads to a contradiction" then return "eso lleva a una contradicción" end
    return nil
end

local function companionEs(ctx, s)
    local verb, o, n = s:match("^the person (%a+ ?%a*) " .. TOKP .. " in " .. TOKP .. "'s area$")
    if verb and o:match("^{O") then
        return "la persona " .. (verb == "beside" and joinPrep("junto a", (np(T(ctx, o)))) or posPhrase(verb, T(ctx, o), true)) .. " en la zona de " .. T(ctx, n)
    end
    local o2, n2
    o2, n2 = s:match("^the person beside " .. TOKP .. " in " .. TOKP .. "'s area$")
    if o2 then return "la persona " .. joinPrep("junto a", (np(T(ctx, o2)))) .. " en la zona de " .. T(ctx, n2) end
    local v6, o6, d6, n6 = s:match("^the person (%a+ ?%a*) " .. TOKP .. " one row (%a+) of " .. TOKP .. "$")
    if v6 and o6:match("^{O") and COMPASS[d6] then
        return "la persona " .. posPhrase(v6, T(ctx, o6), true) .. " una fila al " .. COMPASS[d6] .. " de " .. T(ctx, n6)
    end
    local w, n3 = s:match("^the (%a+) in " .. TOKP .. "'s area$")
    if w == "woman" then return "la mujer en la zona de " .. T(ctx, n3) end
    if w == "man" then return "el hombre en la zona de " .. T(ctx, n3) end
    local n4 = s:match("^the murderer %(the one person alone with " .. TOKP .. "%)$")
    if n4 then return "el asesino (la única persona a solas con " .. T(ctx, n4) .. ")" end
    local n5 = s:match("^the other person in " .. TOKP .. "'s area$")
    if n5 then return "la otra persona en la zona de " .. T(ctx, n5) end
    return nil
end

local function qtail(ctx, s)
    -- ' (Q)' at the end of a clause
    local q = s:match('^ %(' .. TOKP .. '%)$')
    if q then return " (\"" .. (Auto.clue(ctx, T(ctx, q)) or T(ctx, q)) .. "\")" end
    return ""
end

local function qs(ctx, qt)
    return "\"" .. (Auto.clue(ctx, T(ctx, qt)) or T(ctx, qt)) .. "\""
end

local function lineEs(axis, k) return (axis == "row" and "fila " or "columna ") .. k end

local function hintSentence(ctx, s)
    local m1, m2, m3, m4
    -- closing sentences
    m1, m2 = s:match("^So (.+) must be at " .. TOKP .. "$")
    if m1 then
        local nm, l = m1:match("^" .. TOKP .. " %\((.-)%\)$")
        if nm then
            local label = (l == "the victim") and "la víctima" or l
            return "Entonces " .. T(ctx, nm) .. " (" .. label .. ") tiene que estar en " .. sq(ctx, m2)
        end
    end
    m1 = s:match("^So " .. TOKP .. " can't be there$")
    if m1 then return "Entonces " .. T(ctx, m1) .. " no puede estar ahí" end
    if s:match("^Cross out %a+ row and column$") then return "Tacha su fila y su columna" end
    m1, m2, m3, m4 = s:match("^" .. TOKP .. " is the only person in " .. TOKP .. " with " .. TOKP .. ", so " .. TOKP .. " is the murderer!$")
    if m1 and isR(m2) then
        local fem = ctx.fem[T(ctx, m4)]
        return T(ctx, m1) .. " es la única persona en " .. roomNp(T(ctx, m2)) .. " con " .. T(ctx, m3) .. ": ¡" .. T(ctx, m4) .. (fem and " es la asesina!" or " es el asesino!")
    end
    -- only one square ...
    m1, m2 = s:match("^Only one square fits both parts of " .. TOKP .. "'s clue %\(" .. TOKP .. "%\)$")
    if m1 then return "Una sola casilla cumple las dos partes de la pista de " .. T(ctx, m1) .. " (" .. qs(ctx, m2) .. ")" end
    m1, m2 = s:match("^Only one square fits " .. TOKP .. "'s clue %\(" .. TOKP .. "%\)$")
    if m1 then return "Una sola casilla cumple la pista de " .. T(ctx, m1) .. " (" .. qs(ctx, m2) .. ")" end
    m1 = s:match("^Only one square fits " .. TOKP .. "'s clue$")
    if m1 then return "Una sola casilla cumple la pista de " .. T(ctx, m1) end
    m1, m2 = s:match("^That leaves only one possible square for " .. TOKP .. " that fits %a+ clue %\(" .. TOKP .. "%\)$")
    if m1 then return "Eso deja una sola casilla posible para " .. T(ctx, m1) .. " que cumpla su pista (" .. qs(ctx, m2) .. ")" end
    m1 = s:match("^That leaves only one possible square for " .. TOKP .. "$")
    if m1 then return "Eso deja una sola casilla posible para " .. T(ctx, m1) end
    m1, m2, m3 = s:match("^With the rows and columns of (.-) crossed out, only one square is left for " .. TOKP .. " that fits %a+ clue %\(" .. TOKP .. "%\)$")
    if m1 then
        local l = listEs(ctx, m1)
        if l then return "Tachadas las filas y columnas de " .. l .. ", queda una sola casilla para " .. T(ctx, m2) .. " que cumpla su pista (" .. qs(ctx, m3) .. ")" end
    end
    m1, m2 = s:match("^With the rows and columns of (.-) crossed out, only one square is left for " .. TOKP .. "$")
    if m1 then
        local l = listEs(ctx, m1)
        if l then return "Tachadas las filas y columnas de " .. l .. ", queda una sola casilla para " .. T(ctx, m2) end
    end
    -- trials
    m1, m2, m3 = s:match("^Suppose " .. TOKP .. " were at " .. TOKP .. ": then (.+)$")
    if m1 then
        local why, tail = m3:match("^(.-)( %\(this takes a longer chain of steps%\))$")
        local w = whyEs(ctx, why or m3)
        if w then
            return "Supongamos que " .. T(ctx, m1) .. " estuviera en " .. sq(ctx, m2) .. ": entonces " .. w
                .. (tail and " (esto requiere una cadena de pasos más larga)" or "")
        end
    end
    m1, m2, m3 = s:match("^" .. TOKP .. " can't be at (.-): in each case (.+)$")
    if m1 then
        local w = whyEs(ctx, m3)
        local squares = {}
        for piece in (m2 .. ";"):gmatch("%s*([^;]+);") do
            local t = piece:match("^{S%d+}$")
            squares[#squares + 1] = t and sq(ctx, t) or piece
        end
        if w then return T(ctx, m1) .. " no puede estar en " .. table.concat(squares, "; ") .. ": en cada caso " .. w end
    end
    if s == "Testing the remaining squares the same way rules out a few more" then
        return "Probando las demás casillas de la misma forma se descartan unas cuantas más"
    end
    if s == "The same kind of reasoning rules out a few more squares" then
        return "El mismo tipo de razonamiento descarta algunas casillas más"
    end
    -- reasoning steps
    m1, m2 = s:match("^" .. TOKP .. " is now the only person who can still go in (%a+ %d+)$")
    if m1 then
        local ax, k = m2:match("^(%a+) (%d+)$")
        return T(ctx, m1) .. " es ahora la única persona que todavía puede estar en la " .. lineEs(ax, k)
    end
    m1, m2 = s:match("^All of " .. TOKP .. "'s squares are in (%a+ %d+), so nobody else can use it$")
    if m1 then
        local ax, k = m2:match("^(%a+) (%d+)$")
        return "Todas las casillas de " .. T(ctx, m1) .. " están en la " .. lineEs(ax, k) .. ", así que nadie más puede usarla"
    end
    m1, m2 = s:match("^Look at " .. TOKP .. ": every square %a+ could still use shares a row or column with " .. TOKP .. "$")
    if m1 then return "Mira a " .. T(ctx, m1) .. ": todas las casillas que todavía puede usar comparten fila o columna con " .. sq(ctx, m2) end
    m1, m2, m3 = s:match("^So nobody else can stand at " .. TOKP .. ", or " .. TOKP .. " would have nowhere to go$")
    if m1 then return "Por eso nadie más puede estar en " .. sq(ctx, m1) .. ", o " .. T(ctx, m2) .. " se quedaría sin lugar" end
    m1, m2 = s:match("^Only one square of (%a+ %d+) is still open to anyone %(" .. TOKP .. "%)$")
    if m1 then
        local ax, k = m1:match("^(%a+) (%d+)$")
        return "Una sola casilla de la " .. lineEs(ax, k) .. " sigue abierta para cualquiera (" .. sq(ctx, m2) .. ")"
    end
    m1 = s:match("^Someone must stand there, so nobody else can use (%a+ %d+)$")
    if m1 then
        local ax, k = m1:match("^(%a+) (%d+)$")
        return "Alguien tiene que estar ahí, así que nadie más puede usar la " .. lineEs(ax, k)
    end
    -- clue based reasoning
    m1, m2 = s:match("^Because of (.-), nobody else can be on those squares$")
    if m1 then local o = ownerEs(ctx, m1); if o then return "Por " .. o .. ", nadie más puede estar en esas casillas" end end
    if s == "The victim must share an area with exactly one other person" then
        return "La víctima tiene que compartir zona con exactamente otra persona"
    end
    m1, m2 = s:match("^Using (.-), some squares are ruled out for " .. TOKP .. "$")
    if m1 then local o = ownerEs(ctx, m1); if o then return "Con " .. o .. ", se descartan algunas casillas para " .. T(ctx, m2) end end
    m1, m2 = s:match("^" .. TOKP .. "'s own clue %\(" .. TOKP .. "%\) rules out more squares$")
    if m1 then return "La propia pista de " .. T(ctx, m1) .. " (" .. qs(ctx, m2) .. ") descarta más casillas" end
    m1, m2 = s:match("^(.-) needs (.-) on a square that does not share %a+ row or column; that rules out squares for (.+)$")
    if m1 then
        local o, c, l = ownerEs(ctx, m1), companionEs(ctx, m2), listEs(ctx, m3 or "")
        l = listEs(ctx, select(3, s:match("^(.-) needs (.-) on a square that does not share %a+ row or column; that rules out squares for (.+)$")))
        if o and c and l then return cap(o) .. " necesita a " .. c .. " en una casilla que no comparta su fila ni su columna; eso descarta casillas para " .. l end
    end
    m1, m2 = s:match("^(.-) needs a partner who does not share %a+ row or column; that rules out squares for (.+)$")
    if m1 then
        local o, l = ownerEs(ctx, m1), listEs(ctx, m2)
        if o and l then return cap(o) .. " necesita un compañero que no comparta su fila ni su columna; eso descarta casillas para " .. l end
    end
    m1, m2 = s:match("^(.-) can only hold if nobody shares a row or column; that rules out squares for (.+)$")
    if m1 then
        local o, l = ownerEs(ctx, m1), listEs(ctx, m2)
        if o and l then return cap(o) .. " solo puede cumplirse si nadie comparte fila ni columna; eso descarta casillas para " .. l end
    end
    m1, m2 = s:match("^The murderer must be in " .. TOKP .. "'s area without sharing %a+ row or column; that rules out squares for (.+)$")
    if m1 then
        local l = listEs(ctx, m2)
        if l then return "El asesino tiene que estar en la zona de " .. T(ctx, m1) .. " sin compartir su fila ni su columna; eso descarta casillas para " .. l end
    end
    m1, m2, m3 = s:match("^" .. TOKP .. " and " .. TOKP .. " can't share a row or column, so (.-) rules out more squares for (.+)$")
    if m1 then
        local o, l = ownerEs(ctx, m3), listEs(ctx, select(4, s:match("^" .. TOKP .. " and " .. TOKP .. " can't share a row or column, so (.-) rules out more squares for (.+)$")))
        if o and l then return T(ctx, m1) .. " y " .. T(ctx, m2) .. " no pueden compartir fila ni columna, así que " .. o .. " descarta más casillas para " .. l end
    end
    m1, m2 = s:match("^(.-) can only use (rows? .-|columns? .-) between them, so nobody else can be in those (%a+)$")
    local who, axl, rest2 = s:match("^(.-) can only use (.-) between them, so nobody else can be in those (%a+)$")
    if who then
        local l = listEs(ctx, who)
        local ax, nums = axl:match("^(%a+) (.+)$")
        if l and ax then
            nums = nums:gsub(" and ", " y ")
            return l .. " solo pueden usar las " .. (ax == "rows" and "filas " or "columnas ") .. nums .. " entre ellos, así que nadie más puede estar en esas " .. (ax == "rows" and "filas" or "columnas")
        end
    end
    -- witnesses
    local comp, who2, own2 = s:match("^Who can be (.-)%? Only " .. TOKP .. ", because nobody else can still reach a square that fits (.+)$")
    if comp then
        local who3, own3
        local c = companionEs(ctx, s:match("^Who can be (.-)%? Only") or "")
        local nm, ow = s:match("^Who can be .-%? Only " .. TOKP .. ", because nobody else can still reach a square that fits (.+)$")
        local o = ownerEs(ctx, ow)
        if c and o then return "¿Quién puede ser " .. c .. "? Solo " .. T(ctx, nm) .. ", porque nadie más puede todavía llegar a una casilla que cumpla " .. o end
    end
    m1 = s:match("^That rules out " .. TOKP .. "'s other squares$")
    if m1 then return "Eso descarta las otras casillas de " .. T(ctx, m1) end
    local c2, sqt, r2, c3 = s:match("^Where can (.-) stand%? Only at " .. TOKP .. ", so whoever it is stands there: nobody else can use row (%d+) or column (%d+)$")
    if c2 then
        local c = companionEs(ctx, c2)
        if c then return "¿Dónde puede estar " .. c .. "? Solo en " .. sq(ctx, sqt) .. ", así que quien sea está ahí: nadie más puede usar la fila " .. r2 .. " ni la columna " .. c3 end
    end
    return nil
end

--- Whole hint text in Spanish. Unknown sentences are kept in English.
function Auto.hint(ctx, text)
    local t = tokenize(ctx, text)
    local out, unknown = {}, nil
    for _, s in ipairs(splitSentences(t)) do
        local body = s:gsub("%.$", "")
        local excl = false
        local es = hintSentence(ctx, body)
        if not es then unknown = unknown or body; es = body end
        out[#out + 1] = es .. ((es:sub(-1) == "!") and "" or ".")
    end
    return table.concat(out, " "), unknown
end

--------------------------------------------------------------------------------
-- Overlay for a whole case
--------------------------------------------------------------------------------
--- Spanish title; random cases carry " · <date>" after the title.
function Auto.listTitle(t)
    t = tostring(t or "")
    local base, suffix = t:match("^(.-) · (.+)$")
    if base then return (TITLES[base] or base) .. " · " .. suffix end
    return TITLES[t] or t
end

function Auto.overlay(flat)
    local ctx = newCtx(flat)
    local o = {}
    local title = tostring(flat.title_en_ or "")
    o.title_es_ = Auto.listTitle(title)
    for k, v in pairs(flat) do
        local code = type(k) == "string" and k:match("^room_name_(%w+)$")
        if code and ROOMS[v] then o[k] = ROOMS[v][1] end
    end
    local i = 0
    while flat["char_quote_en_" .. i] ~= nil or flat["char_name_" .. i] ~= nil do
        local q = flat["char_quote_en_" .. i]
        if type(q) == "string" and q ~= "" then
            local es = Auto.clue(ctx, q)
            if es then o["char_quote_es_" .. i] = es end
        end
        i = i + 1
    end
    for n = 0, 20 do
        for _, field in ipairs({ "clue_custom_text" .. n, "general_clue_" .. n }) do
            local t = flat[field]
            if type(t) == "string" and t ~= "" then
                local es = Auto.clue(ctx, t)
                if es then o[field] = es end
            end
        end
    end
    for n = 1, 40 do
        local h = flat["player_hint_" .. n .. "_en"]
        if type(h) == "string" and h ~= "" then
            o["player_hint_" .. n .. "_es"] = (Auto.hint(ctx, h))
        end
    end
    return o
end

Auto.TITLES, Auto.ROOMS, Auto.NOUNS = TITLES, ROOMS, NOUNS
return Auto
