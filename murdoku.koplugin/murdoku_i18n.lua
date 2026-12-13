--[[--
Spanish for the plugin (the text murdoku.com shows at /play/?lang=es).

  local T = require("murdoku_i18n")
  T("Undo")            -> "Deshacer" when the language is Spanish
  T.lang()             -> "es" or "en"
  T.object("Chair")    -> "Silla"

Case texts (clues, room names, hints, titles) come from the site's own Spanish
files; this module only covers the plugin's buttons, messages and help.
--]]

local I = {}

local current
function I.lang()
    if not current then
        local ok, Store = pcall(require, "murdoku_store")
        current = ok and Store.getOption("language", "es") or "es"
        if current ~= "en" then current = "es" end
    end
    return current
end

function I.setLang(lang)
    current = lang == "en" and "en" or "es"
    local ok, Store = pcall(require, "murdoku_store")
    if ok then Store.setOption("language", current) end
end

function I.es() return I.lang() == "es" end

-- The site's Spanish is from Spain: here a car is an "auto".
function I.ar(text)
    return (text:gsub("%f[%a]([Cc])oche(s?)%f[%A]", function(c, s)
        return (c == "C" and "Auto" or "auto") .. s
    end))
end

-- letter before a row number: "F" de fila, "R" for row
function I.rowLetter() return I.es() and "F" or "R" end

local ES = {
    -- case list (main.lua)
    ["%d cases · %d solved"] = "%d casos · %d resueltos",
    ["%d failed – try again later."] = "%d fallaron. Probá de nuevo más tarde.",
    ["About Murdoku for KOReader"] = "Acerca de Murdoku para KOReader",
    ["About"] = "Acerca de",
    ["All cases are already downloaded."] = "Ya están descargados todos los casos.",
    ["All"] = "Todos",
    ["Cancel"] = "Cancelar",
    ["Cancelled."] = "Cancelado.",
    ["Checking for new cases…"] = "Buscando casos nuevos…",
    ["Couldn't download the case list."] = "No se pudo descargar la lista de casos.",
    ["Couldn't download this case."] = "No se pudo descargar este caso.",
    ["Couldn't save the new case."] = "No se pudo guardar el caso nuevo.",
    ["Delete"] = "Borrar",
    ["Difficulty"] = "Dificultad",
    ["Download all cases for offline play"] = "Descargar todos los casos para jugar sin conexión",
    ["Downloaded %d case(s)."] = "Se descargaron %d caso(s).",
    ["Downloading case %d of %d…\n%s\n\n(tap to stop)"] = "Descargando caso %d de %d…\n%s\n\n(tocá para detener)",
    ["Downloading case list…"] = "Descargando la lista de casos…",
    ["Downloading case…"] = "Descargando el caso…",
    ["Generate"] = "Crear",
    ["Made on this device by the plugin's own generator. Bigger boards can take a minute or two. Hard is limited to 6×6 (bigger hard cases are in the Originals)."] =
        "Lo crea el propio plugin en este dispositivo (en inglés). Los tableros grandes pueden tardar un minuto o dos. Difícil llega hasta 6×6 (los difíciles más grandes están en Originales).",
    ["Making a new %s case…%s\n\nTap to cancel."] = "Creando un caso %s…%s\n\nTocá para cancelar.",
    ["Murdoku cases"] = "Casos de Murdoku",
    ["Murdoku"] = "Murdoku",
    ["Name"] = "Nombre",
    ["New random case"] = "Caso aleatorio nuevo",
    ["New random case…"] = "Caso aleatorio nuevo…",
    ["Newest"] = "Más nuevos",
    ["No case found in time. Try again, or pick a smaller size or an easier difficulty."] =
        "No se encontró un caso a tiempo. Probá de nuevo, o elegí un tamaño más chico o una dificultad más fácil.",
    ["No cases match this filter – tap to show all"] = "Ningún caso coincide con el filtro. Tocá para ver todos",
    ["No cases yet – tap to download the case list"] = "Todavía no hay casos. Tocá para descargar la lista",
    ["Oldest"] = "Más viejos",
    ["Original"] = "Original",
    ["Originals"] = "Originales",
    ["Random case"] = "Caso aleatorio",
    ["Random"] = "Aleatorios",
    ["Refresh case list"] = "Actualizar la lista de casos",
    ["Show retired cases"] = "Mostrar casos retirados",
    ["Show my answers on solved cases"] = "Mostrar mi solución en resueltos",
    ["Show"] = "Mostrar",
    ["Size"] = "Tamaño",
    ["Solved"] = "Resueltos",
    ["Sorry, the generator failed:"] = "El generador falló:",
    ["Sort by"] = "Ordenar por",
    ["Source"] = "Origen",
    ["This case can't be played here: "] = "Este caso no se puede jugar acá: ",
    ["This case file is missing."] = "Falta el archivo de este caso.",
    ["Unsolved"] = "Sin resolver",
    ["Updating case list…"] = "Actualizando la lista de casos…",
    ["\n(attempt %d of %d)"] = "\n(intento %d de %d)",
    ["by "] = "por ",
    ["murdoku.com"] = "murdoku.com",
    ["retired"] = "retirado",
    ["offline"] = "sin conexión",
    ["  (latest)"] = "  (el más nuevo)",
    ["Language"] = "Idioma",
    ["Delete the random case \"%s\" and its progress?"] = "¿Borrar el caso aleatorio \"%s\" y su progreso?",
    ["Downloading the Spanish text…"] = "Descargando el texto en castellano…",
    ["Very easy"] = "Muy fácil", ["Easy"] = "Fácil", ["Medium"] = "Medio", ["Hard"] = "Difícil", ["Expert"] = "Experto",

    -- game screen (murdoku_game.lua)
    ["X: each tap crosses a square out (or back in)."] = "X: cada toque tacha una casilla (o la destacha).",
    ["Eraser: each tap clears a square."] = "Goma: cada toque borra una casilla.",
    ["Undo"] = "Deshacer",
    ["Hint"] = "Pista",
    ["Next page"] = "Página siguiente",
    ["Check"] = "Comprobar",
    ["Menu"] = "Menú",
    ["Case closed"] = "Caso cerrado",
    [": %s is the murderer!"] = ": ¡%s es el asesino!",
    ["X mode: tap squares to cross them out. Tap the X button again to stop."] =
        "Modo X: tocá casillas para tacharlas. Tocá el botón X de nuevo para salir.",
    ["Eraser: tap squares to clear them. Tap the eraser button again to stop."] =
        "Goma: tocá casillas para borrarlas. Tocá el botón de la goma de nuevo para salir.",
    ["General: "] = "General: ",
    ["Pick a suspect: tap a square for a note, hold it to place."] =
        "Elegí un sospechoso: tocá una casilla para anotar, mantené presionado para colocar.",
    ["%s: tap = note, hold = place."] = "%s: tocar = nota, mantener = colocar.",
    ["This case is closed. Use Restart case to play it again."] =
        "Este caso está cerrado. Usá Reiniciar caso para jugarlo de nuevo.",
    ["Nothing to undo."] = "No hay nada para deshacer.",
    ["You can't stand here."] = "Acá no se puede estar.",
    ["You can stand here."] = "Acá se puede estar.",
    ["This case has no solution data, so it can't be checked."] =
        "Este caso no trae la solución, así que no se puede comprobar.",
    ["Case closed!\n\n%s was alone with %s.\n%s is the murderer!\n\nTime: %s"] =
        "¡Caso cerrado!\n\n%s estaba a solas con %s.\n¡%s es el asesino!\n\nTiempo: %s",
    ["Everyone is placed, but something isn't right yet.\nTap Check to see who is misplaced."] =
        "Están todos colocados, pero algo no cierra.\nTocá Comprobar para ver quién está mal.",
    ["Place some suspects first."] = "Primero colocá algunos sospechosos.",
    ["So far so good: all %d placed suspects are in the right spot."] =
        "Vas bien: los %d sospechosos colocados están en su lugar.",
    ["General clues (apply to everyone)\n"] = "Pistas generales (valen para todos)\n",
    ["Areas: "] = "Zonas: ",
    ["All clues"] = "Todas las pistas",
    ["This case has no hints."] = "Este caso no tiene pistas de ayuda.",
    ["Hint %d/%d\n%s"] = "Ayuda %d/%d\n%s",
    ["Hints"] = "Ayudas",
    ["Reveal hint %d of %d?"] = "¿Mostrar la ayuda %d de %d?",
    ["Reveal"] = "Mostrar",
    ["Hint (%d/%d)"] = "Ayuda (%d/%d)",
    ["How to play"] = "Cómo jugar",
    ["Time: %s"] = "Tiempo: %s",
    ["Quick tips"] = "Consejos rápidos",
    ["Clear X marks & notes"] = "Borrar X y notas",
    ["Restart case"] = "Reiniciar caso",
    ["Clear the whole board and start this case again?"] = "¿Borrar todo el tablero y empezar este caso de nuevo?",
    ["Restart"] = "Reiniciar",
    ["Restart all cases"] = "Reiniciar todos",
    ["Restart all cases? Boards and times are cleared. Solved ticks are kept."] =
        "¿Reiniciar todos los casos? Se borran los tableros y los tiempos. Los tildes de resueltos quedan.",
    ["Reveal solution"] = "Mostrar la solución",
    ["Show the full solution? This fills in the board."] = "¿Mostrar la solución completa? Esto completa el tablero.",
    ["Rotate screen"] = "Girar pantalla",
    ["Back to cases"] = "Volver a los casos",
    ["%s%d×%d · %d suspects"] = "%s%d×%d · %d sospechosos",
    [" Tap here for all clues."] = " Tocá acá para ver todas las pistas.",
    [" – Clues"] = " – Pistas",
    [" (victim)"] = " (víctima)",
    [" (woman)"] = " (mujer)",
    [" (man)"] = " (hombre)",
    ["\n\nSome suspects share a row or column."] = "\n\nHay sospechosos que comparten fila o columna.",
    ["Highlight clue squares"] = "Resaltar casillas de la pista",
    ["Show area names"] = "Nombres zonas",
    ["Room floor patterns"] = "Pisos de cada sala",
    ["Auto X on row and column"] = "X automáticas en fila y columna",
    ["Warn on shared row"] = "Avisar fila repetida",

    -- cards (murdoku_cards.lua) and squares (murdoku_puzzle.lua)
    ["The victim"] = "La víctima",
    ["Woman"] = "Mujer",
    ["Man"] = "Hombre",
    ["  ·  placed at R%d C%d"] = "  ·  en F%d C%d",
    ["Not part of the scene"] = "Fuera de la escena",
    [" on a carpet"] = " sobre una alfombra",
    ["Carpet"] = "Alfombra",
    ["Empty floor"] = "Piso vacío",
    ["Placed here: "] = "Acá está: ",
    ["glasses"] = "anteojos", ["sunglasses"] = "anteojos de sol", ["moustache"] = "bigote",
    ["beard"] = "barba", ["turban"] = "turbante", ["hat"] = "sombrero",
}

-- Object names, for "hold a square" and for bolding clue words.
local OBJECTS_ES = {
    ["Anubis Symbol"] = "Símbolo de Anubis", ["Barrel"] = "Barril", ["Basket"] = "Canasta", ["Bear"] = "Oso",
    ["Bed"] = "Cama", ["Berries"] = "Bayas", ["Black Cat"] = "Gato negro", ["Block"] = "Bloque", ["Boar"] = "Jabalí",
    ["Boat"] = "Bote", ["Bones"] = "Huesos", ["Bonsai"] = "Bonsái", ["Boulder"] = "Roca", ["Bow"] = "Arco",
    ["Box"] = "Caja", ["Brig"] = "Bergantín", ["Buffalo"] = "Búfalo", ["Bus"] = "Colectivo", ["Cactus"] = "Cactus",
    ["Camel"] = "Camello", ["Camera"] = "Cámara", ["Cannon"] = "Cañón", ["Car"] = "Auto", ["Carpet"] = "Alfombra",
    ["Carriage"] = "Carruaje", ["Cat"] = "Gato", ["Catapult"] = "Catapulta", ["Chair"] = "Silla", ["Chest"] = "Cofre",
    ["Coal"] = "Carbón", ["Column"] = "Columna", ["Cone"] = "Cono", ["Cow"] = "Vaca", ["Crate"] = "Cajón",
    ["Crocodile"] = "Cocodrilo", ["Door"] = "Puerta", ["Drum Set"] = "Batería", ["Dynamite"] = "Dinamita",
    ["Easel"] = "Atril", ["Elephant"] = "Elefante", ["Fire"] = "Fuego", ["Fish"] = "Pez", ["Flag"] = "Bandera",
    ["Flowers"] = "Flores", ["Frigate"] = "Fragata", ["Galleon"] = "Galeón", ["Gas Pump"] = "Surtidor",
    ["Gold Vein"] = "Veta de oro", ["Golf Cart"] = "Carrito de golf", ["Grain"] = "Grano", ["Hammock"] = "Hamaca",
    ["Hay"] = "Heno", ["Horse"] = "Caballo", ["House"] = "Casa", ["Jar"] = "Frasco", ["Lamppost"] = "Farola",
    ["Lily Pad"] = "Nenúfar", ["Lilypad"] = "Nenúfar", ["Lion"] = "León", ["Locker"] = "Casillero",
    ["Mammoth"] = "Mamut", ["Mining Cart"] = "Vagoneta", ["Monkey"] = "Mono", ["Mud"] = "Barro",
    ["Obelisk"] = "Obelisco", ["Oil Slick"] = "Mancha de aceite", ["Old Register"] = "Caja registradora antigua",
    ["Ox"] = "Buey", ["Paint Spill"] = "Mancha de pintura", ["Painting"] = "Cuadro", ["Papyrus"] = "Papiro",
    ["Path"] = "Sendero", ["Penguin"] = "Pingüino", ["Piano"] = "Piano", ["Pig"] = "Cerdo", ["Plant"] = "Planta",
    ["Portable Toilet"] = "Baño químico", ["Present"] = "Regalo", ["Puddle"] = "Charco", ["Pumpkin"] = "Calabaza",
    ["Punching Bag"] = "Bolsa de boxeo", ["Pyro Fire"] = "Fuego pirotécnico", ["Ra Symbol"] = "Símbolo de Ra",
    ["Raft"] = "Balsa", ["Register"] = "Caja registradora", ["Rope"] = "Cuerda", ["Rowboat"] = "Bote de remos",
    ["Rubble"] = "Escombros", ["Sabertooth"] = "Tigre dientes de sable", ["Sack"] = "Bolsa", ["Safe"] = "Caja fuerte",
    ["Sand"] = "Arena", ["Sarcophagus"] = "Sarcófago", ["Shark"] = "Tiburón", ["Shelf"] = "Estantería",
    ["Shell"] = "Concha", ["Shrub"] = "Arbusto", ["Sign"] = "Cartel", ["Sloop"] = "Balandra", ["Something"] = "Algo",
    ["Speaker"] = "Parlante", ["Sphinx"] = "Esfinge", ["Statue"] = "Estatua", ["Stump"] = "Tocón", ["TV"] = "Televisor",
    ["Table"] = "Mesa", ["Teddy Bear"] = "Osito de peluche", ["Tee"] = "Tee de golf", ["Time Machine"] = "Máquina del tiempo",
    ["Tombstone"] = "Lápida", ["Tool"] = "Herramienta", ["Trashcan"] = "Tacho de basura", ["Treasure"] = "Tesoro",
    ["Tree"] = "Árbol", ["Void"] = "Vacío", ["Water"] = "Agua", ["Weapons Rack"] = "Armero", ["Weapons"] = "Armas",
    ["Window"] = "Ventana", ["Wolf"] = "Lobo",
}

-- Lower case without string.lower(), which can mangle UTF-8 bytes in some locales.
local ACCENT_LOWER = { ["Á"] = "á", ["É"] = "é", ["Í"] = "í", ["Ó"] = "ó", ["Ú"] = "ú", ["Ñ"] = "ñ" }
function I.lower(s)
    s = s:gsub("[A-Z]", function(c) return string.char(c:byte() + 32) end)
    return (s:gsub("\195[\129\137\141\147\154\145]", function(c) return ACCENT_LOWER[c] or c end))
end

function I.object(name)
    if I.es() and name then return OBJECTS_ES[name] or name end
    return name
end

-- Words to put in bold in Spanish clues (lower case), besides names, areas and objects.
I.CLUE_WORDS_ES = {
    "junto a", "al lado de", "al norte", "al sur", "al este", "al oeste", "norte", "sur", "este", "oeste",
    "noreste", "noroeste", "sureste", "suroeste", "sudeste", "sudoeste", "no", "ni", "solo", "sola", "solos",
    "a solas", "única", "único", "única persona", "único hombre", "única mujer", "esquina", "fila", "columna",
    "filas", "columnas", "exactamente", "nadie", "ninguna", "ninguno", "con", "hombre", "mujer", "hombres", "mujeres",
    "víctima", "asesino", "asesina", "misma", "mismo", "distinta", "distinto", "todos", "todas", "alfombra",
    "alfombras", "sentado", "sentada", "acostado", "acostada", "junto al", "animal", "animales", "visitante",
    "visitantes", "primera", "segunda", "tercera", "cuarta", "quinta", "sexta", "primer", "segundo", "tercer",
}

--- Every Spanish object name, lower case, plus simple plurals.
function I.objectWordsES()
    local out = {}
    for _, es in pairs(OBJECTS_ES) do
        local w = I.lower(es)
        table.insert(out, w)
        table.insert(out, w .. "s")
        table.insert(out, w .. "es")
    end
    return out
end

I.HOW_TO_PLAY_ES = [[
<h2>El objetivo</h2>
<p>Hubo un asesinato. Descubrí dónde estaba cada persona y vas a saber quién fue.</p>
<p>El asesino es la única persona que estaba <b>a solas con la víctima</b>: en la zona de la víctima hay exactamente dos personas, la víctima y el asesino.</p>

<h2>La cuadrícula</h2>
<ul>
<li>Cada <b>fila</b> tiene exactamente una persona, y cada <b>columna</b> también. Por eso, cuando colocás a alguien, el resto de su fila y su columna se tacha solo.</li>
<li>El mapa está dividido en <b>zonas</b> (salas, jardines, lagos…) por paredes gruesas. Cada zona tiene su propio piso, para distinguirlas de un vistazo.</li>
<li>Una zona puede quedar vacía, salvo que una pista general diga lo contrario ("Ninguna zona estaba vacía").</li>
<li>Las filas se numeran <b>R1, R2…</b> al costado y las columnas <b>C1, C2…</b> arriba.</li>
</ul>

<h2>Dónde puede estar la gente</h2>
<ul>
<li>Las <b>casillas oscuras</b> son obstáculos (mesas, árboles, estanterías…). Ahí no puede estar nadie.</li>
<li>Las <b>casillas claras</b> sirven: piso vacío, alfombras (el rectángulo con borde) y cosas sobre las que se puede estar parado, sentado o acostado (sillas, camas, autos, botes…). Mantené presionada una casilla para ver qué hay.</li>
<li>Las cosas grandes (un auto, una cama, un colectivo) ocupan dos casillas o más. Estar en cualquiera de ellas cuenta como estar sobre la cosa.</li>
</ul>

<h2>Cómo leer las pistas</h2>
<ul>
<li><b>"en la Cocina"</b>: en cualquier casilla de la Cocina.</li>
<li><b>"en una silla" / "en un auto"</b>: en la casilla de ese objeto.</li>
<li><b>"junto a" algo</b> (una mesa, una planta, un árbol, una persona…): justo a la izquierda, a la derecha, arriba o abajo de una de sus casillas, <b>y en la misma zona</b>. Las diagonales no cuentan, y lo que está del otro lado de una pared tampoco. Vale para todas las pistas con "junto a".
<ul><li class="ex">Ejemplo: la mesa está en R3 C3, en la Cocina. R3 C4 está junto a ella solo si R3 C4 también es de la Cocina.</li></ul></li>
<li><b>"al norte de Bella"</b>: en cualquier fila más arriba que la de Bella, en cualquier columna y zona. <b>Sur</b> = cualquier fila más abajo; <b>oeste</b> = cualquier columna a la izquierda; <b>este</b> = cualquier columna a la derecha.</li>
<li><b>"exactamente una fila al norte de Bella"</b>: en la fila justo arriba de la de Bella (en cualquier columna).</li>
<li><b>"en una esquina de su zona"</b>: su casilla tiene pared o borde del mapa en dos lados que se tocan, como arriba e izquierda. Las paredes entre zonas cuentan, no solo el borde del mapa.</li>
<li><b>"sola" / "solo"</b>: no había nadie más en su zona.</li>
<li><b>"a solas con Dan"</b>: exactamente dos personas en la zona, ella y Dan.</li>
<li><b>"con Dan"</b>: Dan está en la misma zona (puede haber otros).</li>
<li><b>"no estaba con Dan"</b>: Dan está en otra zona.</li>
<li><b>"la única persona sentada en una silla"</b>: nadie más, la víctima incluida, está en ninguna silla.</li>
<li><b>"Había una mujer en su zona"</b>: al menos <i>otra</i> persona de su zona es mujer.</li>
<li><b>"con una mujer" / "con un hombre"</b>: al menos <i>otra</i> persona de su zona es mujer (u hombre). La víctima cuenta.</li>
<li><b>"a solas con una mujer"</b>: exactamente dos personas en su zona, ella y una mujer.</li>
<li><b>"sola en el Jardín"</b>: estaba en el Jardín y no había nadie más.</li>
<li><b>"la única mujer en la Biblioteca"</b>: no hay otra mujer en la Biblioteca, la víctima incluida. Puede haber hombres.</li>
<li><b>"Otra persona de su zona estaba en una silla"</b>: alguien más de su zona (puede ser la víctima) está en una silla.</li>
<li><b>"junto a una mesa y una planta"</b>: junto a las dos.</li>
<li><b>"en la Cocina o en el Hall"</b>: en cualquiera de las dos.</li>
<li>Las <b>pistas generales</b> (arriba del tablero) valen para todos, la víctima incluida.</li>
</ul>

<h2>Controles</h2>
<ul>
<li><b>Tocá un sospechoso</b> para elegirlo. Las casillas que permite su pista se marcan en el tablero (lo podés apagar en el menú).</li>
<li>Con un sospechoso elegido, <b>tocá una casilla</b> para anotar una <b>nota</b> (una letra chica). Tocá de nuevo para sacarla.</li>
<li>Con un sospechoso elegido, <b>mantené presionada una casilla</b> para <b>colocarlo</b> ahí (una letra grande). El resto de su fila y columna se tacha solo y se deselecciona. Si lo sacás, se borran esas X automáticas; las tuyas quedan.</li>
<li>Sin nadie elegido, <b>tocá una casilla</b> para tacharla con una <b>X</b>, o tocá a una persona colocada para elegirla de nuevo (mantené otra casilla para moverla).</li>
<li><b>Deslizá</b> el dedo por una fila o columna para tacharla entera.</li>
<li><b>Mantené presionada</b> una casilla para ver qué hay, o un sospechoso para leer su pista completa.</li>
</ul>
<p>La barra debajo del tablero, de izquierda a derecha:</p>
<ul>
<li><b>X</b>: modo tachar. Cada toque tacha una casilla (o la destacha).</li>
<li><b>Goma</b>: cada toque borra una casilla: la persona, la X y las notas.</li>
<li><b>Deshacer</b>: vuelve atrás la última acción, sin límite.</li>
<li><b>Lamparita</b>: muestra la siguiente ayuda.</li>
<li><b>Comprobar</b>: te dice si las personas que colocaste están bien.</li>
<li><b>Menú</b>: ayudas, opciones, reiniciar, ver la solución, girar.</li>
</ul>

<h2>Consejos</h2>
<ul>
<li>Empezá por la pista que deja menos casillas posibles.</li>
<li>Poné X en cada casilla donde alguien no puede estar. Usá notas para las dos o tres casillas posibles de una persona.</li>
<li>Si una suposición deja a alguien sin lugar, la suposición estaba mal.</li>
<li>La pista de la víctima es siempre la misma: estaba a solas con el asesino. Muchas veces resuelve el último paso.</li>
</ul>

<h2>Acerca de Murdoku</h2>
<p>Murdoku es una creación de Manuel Garand. Jugá más casos y conseguí los libros en murdoku.com. Este plugin es un proyecto no oficial de fans y no está afiliado ni respaldado por Murdoku.</p>
]]

I.QUICK_TIPS_ES = [[
<h2>Consejos rápidos</h2>
<ul>
<li><b>Tocá un sospechoso</b> y después <b>tocá casillas</b> para anotar dónde podría estar.</li>
<li><b>Mantené presionada una casilla</b> para colocar ahí al sospechoso elegido.</li>
<li>Sin nadie elegido, un toque tacha la casilla.</li>
<li>Las <b>casillas oscuras</b> son obstáculos: ahí no puede estar nadie.</li>
<li>Mantené presionada una casilla o un sospechoso para ver los detalles.</li>
</ul>
<p>Las reglas completas están en Menú &gt; Cómo jugar.</p>
]]

setmetatable(I, {
    __call = function(_, s)
        if s ~= nil and I.es() then return ES[s] or s end
        return s
    end,
})

I.NAMES_AR = {
    ["Abigail"] = "Abril",
    ["Adalyn"] = "Adela",
    ["Addison"] = "Adriana",
    ["Alysson"] = "Alejandra",
    ["Amara"] = "Amanda",
    ["Anna"] = "Ana",
    ["Aubrey"] = "Araceli",
    ["Ayla"] = "Ailén",
    ["Aylin"] = "Ailín",
    ["Barbara"] = "Bárbara",
    ["Belah"] = "Belén",
    ["Bessie"] = "Berta",
    ["Blanche"] = "Blanca",
    ["Breta"] = "Berenice",
    ["Briana"] = "Brisa",
    ["Briar"] = "Bettina",
    ["Brie"] = "Brisa",
    ["Brittney"] = "Brenda",
    ["Brooke"] = "Belén",
    ["Burma"] = "Bruna",
    ["Béatrice"] = "Beatriz",
    ["Cadence"] = "Candela",
    ["Candice"] = "Candela",
    ["Carly"] = "Carla",
    ["Carol"] = "Carola",
    ["Carolyn"] = "Carolina",
    ["Chanel"] = "Chiara",
    ["Charlotte"] = "Carlota",
    ["Chloe"] = "Cloe",
    ["Christa"] = "Cristina",
    ["Claire"] = "Clara",
    ["Coralie"] = "Coral",
    ["Crystal"] = "Cristina",
    ["Cynthia"] = "Cintia",
    ["Dakota"] = "Daniela",
    ["Daksha"] = "Daiana",
    ["Damara"] = "Damiana",
    ["Dana"] = "Daiana",
    ["Danielle"] = "Daniela",
    ["Darla"] = "Dalia",
    ["Dawn"] = "Dalila",
    ["Deborah"] = "Débora",
    ["Delilah"] = "Dalila",
    ["Delphine"] = "Delfina",
    ["Denise"] = "Denisa",
    ["Diane"] = "Diana",
    ["Donna"] = "Dora",
    ["Dorothy"] = "Dorotea",
    ["Eda"] = "Elda",
    ["Edna"] = "Edith",
    ["Eileen"] = "Elena",
    ["Eira"] = "Elvira",
    ["Eirlys"] = "Eloísa",
    ["Eliza"] = "Elisa",
    ["Ella"] = "Elena",
    ["Elodie"] = "Elodia",
    ["Eloise"] = "Eloísa",
    ["Elyana"] = "Eliana",
    ["Elyse"] = "Elisa",
    ["Emelia"] = "Emilia",
    ["Enid"] = "Elvira",
    ["Estelle"] = "Estela",
    ["Esther"] = "Ester",
    ["Etta"] = "Elisa",
    ["Evangeline"] = "Evangelina",
    ["Everly"] = "Evelyn",
    ["Faith"] = "Fátima",
    ["Fawn"] = "Fabiola",
    ["Fern"] = "Fernanda",
    ["Figgy"] = "Fiorella",
    ["Fleur"] = "Flor",
    ["France"] = "Francia",
    ["Gabby"] = "Gabriela",
    ["Galina"] = "Gala",
    ["Genevieve"] = "Genoveva",
    ["Ginevra"] = "Ginebra",
    ["Ginny"] = "Georgina",
    ["Giovanna"] = "Giovana",
    ["Giulia"] = "Giuliana",
    ["Glenda"] = "Gladys",
    ["Gracie"] = "Graciela",
    ["Hana"] = "Hania",
    ["Hanako"] = "Hortensia",
    ["Hawa"] = "Haydée",
    ["Hedda"] = "Helga",
    ["Hedwig"] = "Herminia",
    ["Henriette"] = "Herminia",
    ["Hermine"] = "Herminia",
    ["Idonea"] = "Isidora",
    ["Idril"] = "Isabel",
    ["Iliana"] = "Ileana",
    ["Iona"] = "Ivana",
    ["Ivy"] = "Isabella",
    ["Jolly"] = "Josefina",
    ["Jana"] = "Juana",
    ["Kaiden"] = "Karen",
    ["Kathryn"] = "Karina",
    ["Kimberly"] = "Karina",
    ["Lyra"] = "Lara",
    ["Maeve"] = "Malena",
    ["Mona"] = "Mónica",
    ["Monica"] = "Mónica",
    ["Nancy"] = "Norma",
    ["Naomi"] = "Noemí",
    ["Nikita"] = "Nicole",
    ["Odelia"] = "Odilia",
    ["Vala"] = "Valentina",
    ["Vallie"] = "Valeria",
    ["Veronica"] = "Verónica",
    ["Vickie"] = "Victoria",
    ["Vicky"] = "Victoria",
    ["Vivi"] = "Viviana",
    ["Vivianna"] = "Viviana",
    ["Harper"] = "Helena",
    ["Aaron"] = "Aarón",
    ["Ace"] = "Aníbal",
    ["Adonis"] = "Adolfo",
    ["Al"] = "Aldo",
    ["Aldous"] = "Aldo",
    ["Alexander"] = "Alejandro",
    ["Alfred"] = "Alfredo",
    ["Alvin"] = "Alfonso",
    ["Anthony"] = "Antonio",
    ["Antoine"] = "Antonio",
    ["Antony"] = "Antonio",
    ["Arnold"] = "Arnaldo",
    ["Arthur"] = "Arturo",
    ["Ashton"] = "Agustín",
    ["August"] = "Augusto",
    ["Austin"] = "Agustín",
    ["Bashir"] = "Basilio",
    ["Bastian"] = "Bastián",
    ["Ben"] = "Benito",
    ["Benjamin"] = "Benjamín",
    ["Benton"] = "Benicio",
    ["Bill"] = "Braulio",
    ["Blaine"] = "Blas",
    ["Blake"] = "Blas",
    ["Bobby"] = "Beto",
    ["Briggs"] = "Bernardo",
    ["Brock"] = "Bruno",
    ["Bryan"] = "Brian",
    ["Bryson"] = "Braian",
    ["Calvin"] = "Camilo",
    ["Carl"] = "Carlos",
    ["Carson"] = "César",
    ["Carter"] = "Cristian",
    ["Cassius"] = "Casio",
    ["Casey"] = "Cristian",
    ["Chad"] = "Claudio",
    ["Charlie"] = "Carlos",
    ["Chris"] = "Cristian",
    ["Christopher"] = "Cristóbal",
    ["Clarence"] = "Clemente",
    ["Claude"] = "Claudio",
    ["Colby"] = "Cristóbal",
    ["Colton"] = "Ciro",
    ["Connor"] = "Conrado",
    ["Cornelius"] = "Cornelio",
    ["Craig"] = "Cristian",
    ["Curtis"] = "Camilo",
    ["Dallas"] = "Dardo",
    ["Dalton"] = "Damián",
    ["Darren"] = "Darío",
    ["Dean"] = "Diego",
    ["Denis"] = "Dionisio",
    ["Derek"] = "Demián",
    ["Dillard"] = "Dionisio",
    ["Don"] = "Donato",
    ["Drew"] = "Dante",
    ["Duke"] = "Duilio",
    ["Earl"] = "Ernesto",
    ["Edmund"] = "Edmundo",
    ["Elias"] = "Elías",
    ["Emeric"] = "Emerio",
    ["Emmett"] = "Emanuel",
    ["Ernie"] = "Ernesto",
    ["Etienne"] = "Esteban",
    ["Evan"] = "Evaristo",
    ["Everett"] = "Evaristo",
    ["Fabrice"] = "Fabricio",
    ["Felix"] = "Félix",
    ["Finlay"] = "Fidel",
    ["Finn"] = "Facundo",
    ["Francis"] = "Francisco",
    ["Frankie"] = "Franco",
    ["Franklin"] = "Francisco",
    ["Fred"] = "Federico",
    ["Friedrich"] = "Federico",
    ["Fritz"] = "Fermín",
    ["Garrett"] = "Gerardo",
    ["Gavin"] = "Gabriel",
    ["George"] = "Gustavo",
    ["Gerald"] = "Gerardo",
    ["Giancarlo"] = "Gian",
    ["Grady"] = "Gregorio",
    ["Graham"] = "Gonzalo",
    ["Grayson"] = "Germán",
    ["Greg"] = "Gregorio",
    ["Hank"] = "Héctor",
    ["Hans"] = "Hugo",
    ["Harrison"] = "Horacio",
    ["Harry"] = "Hernán",
    ["Hartley"] = "Hipólito",
    ["Hayden"] = "Heriberto",
    ["Hayes"] = "Hilario",
    ["Hector"] = "Héctor",
    ["Herman"] = "Hernán",
    ["Hilton"] = "Hilario",
    ["Holden"] = "Homero",
    ["Horatio"] = "Horacio",
    ["Howie"] = "Humberto",
    ["Hudson"] = "Humberto",
    ["Hugh"] = "Hugo",
    ["Huxley"] = "Hipólito",
    ["Igor"] = "Ignacio",
    ["Ira"] = "Isidro",
    ["Isaak"] = "Isaac",
    ["Isaiah"] = "Isaías",
    ["Ivan"] = "Iván",
    ["Jack"] = "Joaquín",
    ["James"] = "Jaime",
    ["Jared"] = "Javier",
    ["Jesse"] = "Jesús",
    ["Jim"] = "Jaime",
    ["Jimmy"] = "Jaime",
    ["Joe"] = "José",
    ["Johnny"] = "Juan",
    ["Kaleb"] = "Kevin",
    ["Keegan"] = "Kevin",
    ["Kent"] = "Kevin",
    ["Kobe"] = "Kevin",
    ["Langston"] = "Lautaro",
    ["Lars"] = "Lorenzo",
    ["Leroy"] = "Leandro",
    ["Liam"] = "Lisandro",
    ["Mason"] = "Mateo",
    ["Niko"] = "Nicolás",
    ["Santa"] = "Santiago",
    ["Vadim"] = "Valentín",
    ["Vasiliy"] = "Valentín",
    ["Victor"] = "Víctor",
    ["Vikram"] = "Víctor",
    ["Vin"] = "Vicente",
    ["Vincent"] = "Vicente",
    ["Vincenzo"] = "Vicente",
    ["Vinny"] = "Vicente",
    ["Vinson"] = "Vidal",
    ["Viper"] = "Vito",
    ["Viraj"] = "Valerio",
    ["Vlad"] = "Vladimiro",
    ["Vlimbo"] = "Valerio",
    ["Archie"] = "Agustín",
    ["Colin"] = "Camilo",
    ["Fiona"] = "Fiorella",
    ["Frank"] = "Francisco",
    ["Gwen"] = "Guillermina",
    ["Hazel"] = "Haydée",
    ["Holly"] = "Hortensia",
    ["Horace"] = "Horacio",
    ["Henry"] = "Héctor",
    ["Velma"] = "Vilma",
    ["Vaughn"] = "Valerio",
    ["Allison"] = "Alicia",
    ["Amir"] = "Amadeo",
    ["Angelo"] = "Adrián",
    ["Annie"] = "Ana",
    ["Archer"] = "Arturo",
    ["Avery"] = "Abel",
    ["Barry"] = "Bartolomé",
    ["Blaise"] = "Blas",
    ["Brandon"] = "Braian",
    ["Brigitte"] = "Brisa",
    ["Cameron"] = "Camilo",
    ["Catherine"] = "Catalina",
    ["Christian"] = "Cristóbal",
    ["Ciara"] = "Cintia",
    ["Clark"] = "Carlos",
    ["Clover"] = "Clarisa",
    ["Corinne"] = "Corina",
    ["Dale"] = "Daniel",
    ["Dalia"] = "Delfina",
    ["Damien"] = "Damián",
    ["Daphne"] = "Dafne",
    ["Darlene"] = "Daiana",
    ["Donovan"] = "Donato",
    ["Edison"] = "Emanuel",
    ["Ellie"] = "Elena",
    ["Ethan"] = "Esteban",
    ["Eve"] = "Eva",
    ["Fabian"] = "Fabián",
    ["Falcon"] = "Fausto",
    ["Felicia"] = "Felicitas",
    ["Flynn"] = "Franco",
    ["Harold"] = "Humberto",
    ["Helga"] = "Helena",
    ["Vada"] = "Vanina",
    ["Van"] = "Vito",
    ["Vasilisa"] = "Victoria",
    ["Vikrant"] = "Vicente",
    ["Vincenza"] = "Vilma",
    ["Vinita"] = "Virginia",
    ["Vishal"] = "Vidal",
    ["Agnes"] = "Agustina",
    ["Albert"] = "Alberto",
    ["Amber"] = "Abril",
    ["Amos"] = "Armando",
    ["Angus"] = "Andrés",
    ["Andy"] = "Andrés",
    ["Arlo"] = "Ariel",
    ["Barnaby"] = "Bautista",
    ["Basil"] = "Baltasar",
    ["Beatrix"] = "Beatriz",
    ["Bella"] = "Belén",
    ["Bert"] = "Bernardo",
    ["Bonnie"] = "Bárbara",
    ["Boris"] = "Benjamín",
    ["Brent"] = "Brian",
    ["Carissa"] = "Carolina",
    ["Cecily"] = "Cecilia",
    ["Cedric"] = "César",
    ["Clement"] = "Clemente",
    ["Conrad"] = "Claudio",
    ["Cyril"] = "Cristian",
    ["Dahlia"] = "Dalila",
    ["Daisy"] = "Daniela",
    ["Daryl"] = "Darío",
    ["Desmond"] = "Damián",
    ["Dexter"] = "Diego",
    ["Dinah"] = "Diana",
    ["Douglas"] = "Darío",
    ["Duncan"] = "Domingo",
    ["Edgar"] = "Edgardo",
    ["Edith"] = "Eugenia",
    ["Eleanor"] = "Eleonora",
    ["Elliot"] = "Emiliano",
    ["Emil"] = "Emilio",
    ["Erin"] = "Estela",
    ["Ernest"] = "Ernesto",
    ["Esme"] = "Esmeralda",
    ["Ezra"] = "Ezequiel",
    ["Faye"] = "Fabiana",
    ["Fergus"] = "Fernando",
    ["Florence"] = "Florencia",
    ["Floyd"] = "Facundo",
    ["Frederick"] = "Federico",
    ["Freya"] = "Francisca",
    ["Gemma"] = "Gimena",
    ["Gideon"] = "Gerónimo",
    ["Gilbert"] = "Gabriel",
    ["Gordon"] = "Gastón",
    ["Grace"] = "Graciela",
    ["Grant"] = "Germán",
    ["Gus"] = "Gustavo",
    ["Harriet"] = "Hilda",
    ["Harvey"] = "Hernán",
    ["Howard"] = "Horacio",
    ["Valentine"] = "Valentina",
    ["Valerie"] = "Valeria",
    ["Vanessa"] = "Vanesa",
    ["Vernon"] = "Valentín",
    ["Vince"] = "Vicente",
    ["Violet"] = "Violeta",
    ["Virgil"] = "Valentino",
    ["Vivian"] = "Viviana",
}

--- Swap English first names for Argentine ones, in every text of a case.
-- Only names of this case's own characters are touched; if the new name would
-- clash with another character of the case, the original is kept.
-- `tables` are the flattened case / Spanish overlay (modified in place).
function I.renameCase(flat, tables)
    local own, used = {}, {}
    local i = 0
    while flat["char_name_" .. i] ~= nil do
        local n = tostring(flat["char_name_" .. i]):gsub("^%s+", ""):gsub("%s+$", "")
        own[#own + 1] = n
        used[n] = true
        i = i + 1
    end
    local map = {}
    for _, n in ipairs(own) do
        local new = I.NAMES_AR[n]
        if new and not used[new] then map[n] = new; used[new] = true end
    end
    if next(map) == nil then return end
    local function fix(str)
        -- names with accents aren't a single %a+ word
        for n, new in pairs(map) do
            if n:find("[\128-\255]") then str = str:gsub(n, new) end
        end
        return (str:gsub("%a+", function(w) return map[w] end))
    end
    for _, t in ipairs(tables) do
        for k, v in pairs(t) do
            if type(v) == "string" then t[k] = fix(v) end
        end
    end
end

return I
