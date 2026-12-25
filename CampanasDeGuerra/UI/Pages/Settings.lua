-- ============================================================================
-- Campañas de Guerra 8 - Ajustes (sustituye al «Mando de control»)
-- Secciones a la izquierda; cada una en dos columnas. Todos los ajustes de antes,
-- en el mismo sitio y con el mismo nombre de clave en CampanasDB.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local C, rgba = CdG.C, CdG.rgba
local K, UI = CdG.K, CdG.UI
local Bars = CdG.Bars
local media = LibStub("LibSharedMedia-3.0")

local p = UI.Page({ key = "settings", group = "cuartel", order = 2, title = "Ajustes", icon = "Interface\\Icons\\INV_Misc_Gear_01",
    sub = "Reglas de la campaña, avisos, mapas, la bandera en el mundo, los campos de batalla y las barras." })

local NAVW = 190
local SECTIONS = {
    { "campaign", "Campaña y avisos", "Interface\\Icons\\Ability_Warrior_BattleShout", "Reglas de captura, sincronización con otros jugadores y avisos." },
    { "screen", "En pantalla", "Interface\\Icons\\INV_Misc_Spyglass_03", "Lo que se dibuja en el mapa del mundo, el minimapa y la pantalla, y la ventana del Cuartel." },
    { "maps", "Mapas", "Interface\\Icons\\INV_Misc_Map02", "Coordenadas, grupo, niebla e instancias en el mapa de campaña y en el de Blizzard." },
    { "marker", "Bandera y círculo", "Interface\\Icons\\INV_BannerPVP_01", "Señala en el mundo dónde está el punto de captura." },
    { "bgs", "Campos de batalla", "Interface\\Icons\\Achievement_BG_winWSG", "Temporizadores de cada campo de batalla y de las colas." },
    { "bars", "Barras", "Interface\\Icons\\INV_Misc_PocketWatch_01", "Aspecto de las barras de temporizador. Los cambios se ven al momento: pulsa Probar." },
    { "bgmap", "Mapa de campo", "Interface\\Icons\\Spell_Nature_FarSight", "El minimapa que se abre dentro de los campos de batalla y en Conquista del Invierno." },
    { "profile", "Perfil y datos", "Interface\\Icons\\INV_Misc_Gear_01", "Guardado por personaje y borrado de datos." },
}

local WHITE = { r = 1, g = 1, b = 1, a = 1 }
local function cdb() return CdG.db end
local function bdb() return Bars.DB() end
local function Look() Bars:Restyle(); CdG.DockUpdate() end
local COL

-- ---------------------------------------------------------------------------
-- Constructor de columnas
-- ---------------------------------------------------------------------------
local function Column(pane, x)
    local col = { p = pane, x = x, y = 0, controls = pane.controls }
    function col:Place(ctrl, h, keep)
        ctrl:ClearAllPoints()
        ctrl:SetPoint("TOPLEFT", self.p, "TOPLEFT", self.x, -self.y)
        if not keep then ctrl:SetWidth(COL) end
        self.y = self.y + (h or 28)
        table.insert(self.controls, ctrl)
        return ctrl
    end
    function col:Header(text)
        local h = CdG.Header(self.p, text)
        h:SetPoint("TOPLEFT", self.p, "TOPLEFT", self.x - 6, -self.y - 2); h:SetWidth(COL + 12)
        self.y = self.y + 26
        return h
    end
    function col:Toggle(label, key, after, tip)
        return self:Place(CdG.Toggle(self.p, label, function() return cdb()[key] end,
            function(v) cdb()[key] = v; if after then after(v) end; CdG.Changed() end, tip), 24)
    end
    function col:BToggle(label, key, after, tip)
        return self:Place(CdG.Toggle(self.p, label, function() return bdb()[key] end,
            function(v) bdb()[key] = v; if after then after(key) end end, tip), 24)
    end
    function col:Slider(label, a, b, s, get, set, fmt) return self:Place(CdG.Slider(self.p, label, a, b, s, get, set, fmt), 46) end
    function col:Cycle(label, list, get, set) return self:Place(CdG.Cycle(self.p, label, list, get, set), 30) end
    function col:Note(text, role, h)
        local n = CdG.Text(self.p, 10, role or "muted"); n:SetWidth(COL); n:SetJustifyH("LEFT")
        n:SetPoint("TOPLEFT", self.p, "TOPLEFT", self.x, -self.y)
        n:SetText(text)
        self.y = self.y + (h or 40)
        return n
    end
    function col:Button(text, icon, fn, red)
        local b = CdG.WarButton(self.p, text, icon, COL, 26)
        b:SetScript("OnClick", fn)
        if red then b:SetRed(true) end
        return self:Place(b, 32, true)
    end
    return col
end

-- ---------------------------------------------------------------------------
-- Secciones
-- ---------------------------------------------------------------------------
local BUILD = {}

BUILD.campaign = function(c1, c2)
    c1:Header("Captura")
    c1:Toggle("Campañas activadas", "enabled", function() CdG.UpdateCurrentFront() end)
    c1:Toggle("Exigir JcJ activado para capturar", "needpvp", nil, "Activa el JcJ (/pvp) para que tus capturas cuenten.")
    c1:Toggle("Exigir ir a pie (sin montura ni vuelo)", "needfoot")
    c1:Slider("Ritmo de captura (x tiempo)", 0.25, 2, 0.25, function() return cdb().speed end, function(v) cdb().speed = v end, "x%.2f")
    c1:Note("Normal: punto 2 min, capital 8 min, fortaleza 10 min, avanzada 5 min. Con x0,25 puedes probarlo todo en poco tiempo; para jugar con otros conviene que todos usen el mismo ritmo.", nil, 58)
    c1:Header("Sincronización")
    c1:Toggle("Sincronizar con otros jugadores", "sync", function(v) CdG.SetSync(v) end,
        "Canal oculto (ambos bandos en UltimoWoW), hermandad y grupo. Necesario para ver la guerra en tiempo real.")
    c1:Button("Pedir el estado ahora", "Interface\\Icons\\Spell_Arcane_PortalDalaran", function() CdG.RequestSync(); CdG.Print("Estado solicitado.") end)
    c1:Header("Recursos")
    c1:Note("|cffffcc55Minas|r: 1 moneda cada 20 s dentro, +2 al minar mineral. |cffffcc55Aserraderos|r: 10 de madera cada 10 s. Dona 500 para +1% de dominación. |cffffcc55Atacar|r y |cffffcc55Reforzar|r cuestan 25 monedas.", "text", 56)
    c2:Header("Avisos")
    c2:Toggle("Avisos en pantalla", "alerts")
    c2:Toggle("Sonidos", "sound")
    c2:Toggle("Mensajes en el chat", "chat")
    c2:Toggle("Avisar cuando un Némesis esté cerca", "nemesis")
    c2:Toggle("Avisos de hermandades (fortalezas)", "guildalerts")
    c2:Toggle("Rango, Némesis y recompensa en las fichas", "tooltip")
    c2:Header("Eventos de guerra")
    c2:Toggle("Avisar al empezar un evento", "eventalerts", nil, "Aviso en pantalla y en el chat cuando empieza un minievento de capital o una operación de mundo, y 5 minutos antes.")
    c2:Toggle("Avisos del Correo de Guerra", "mailalerts", nil, "Avisa cuando sale un correo, tuyo o enemigo, en el frente en el que estás o en el urgente.")
    c2:Toggle("Pergamino con la historia y las pistas", "tales", nil, "Al llegar a cada punto del Correo y de los minieventos. Sin él, el texto sale solo en el chat.")
    c2:Toggle("Marcador del evento en su ciudad o zona", "eventhud")
    c2:Toggle("Objetivos de eventos en los mapas", "eventpins", function() if CdG.UpdateMapPins then CdG.UpdateMapPins() end end)
    c2:Toggle("Avisos de la rotación de frentes", "rotalerts", nil, "Chat: frente que se abre, aviso 10 min antes, conquista, contraofensiva y resultado.")
    c2:Toggle("Abrir la Guía al entrar al juego", "guidelogin")
end

BUILD.screen = function(c1, c2)
    c1:Header("Mapa del mundo de Blizzard")
    c1:Toggle("Mostrar la campaña en el mapa", "markers", function() CdG.UpdateMapPins() end)
    c1:Cycle("Modo del mapa", { { "full", "Completo" }, { "compact", "Compacto" }, { "hidden", "Oculto" } },
        function() return cdb().mapmode end, function(v) cdb().mapmode = v; CdG.UpdateMapPins() end)
    c1:Toggle("Nombres y estado sobre los círculos", "labels", function() CdG.UpdateMapPins() end)
    c1:Toggle("Caminos entre puntos", "links", function() CdG.UpdateMapPins() end)
    c1:Toggle("Frentes y fortalezas en el mapa del continente", "continent", function() CdG.UpdateMapPins() end)
    c1:Slider("Opacidad de los círculos", 0.2, 1, 0.05, function() return cdb().mapalpha end, function(v) cdb().mapalpha = v; CdG.UpdateMapPins() end)
    c1:Header("Cuartel de Guerra")
    c1:Slider("Tamaño de la ventana", 0.5, 1.6, 0.05, function() return cdb().wtscale or 1 end, function(v) cdb().wtscale = v; UI.Place() end, "x%.2f")
    c1:Slider("Opacidad de la ventana", 0.3, 1, 0.05, function() return cdb().wtalpha or 1 end, function(v) cdb().wtalpha = v; UI.main:SetAlpha(v) end)
    if CdG.Letra then c1:Button("Letra y barras de todo el addon", "Interface\\Icons\\INV_Inscription_Tradeskill01", function(b) CdG.Letra:Popup(b, nil, false, "Letra y barras") end) end
    c2:Header("Minimapa y pantalla")
    c2:Toggle("Objetivos en el minimapa", "minimap")
    c2:Toggle("Círculo de captura a tamaño real en el minimapa", "minizone", nil, "El círculo mide lo mismo que la zona de captura: si tu flecha está dentro, estás capturando.")
    c2:Slider("Tamaño de los iconos del minimapa", 0.6, 2, 0.1, function() return cdb().minisize end, function(v) cdb().minisize = v end, "x%.1f")
    c2:Toggle("Marcador de captura al entrar en un círculo", "hud")
    c2:Toggle("Cuadro del frente al pisar un punto", "frontstatus", function() CdG.UpdateFrontStatus() end,
        "Escudos, retratos, enemigos cerca, control del frente y dominación del mes, mientras estás en un punto del frente.")
    c2:Toggle("Cuadro del frente también fuera de los puntos", "frontstatusall", function() CdG.UpdateFrontStatus() end, "Normalmente el cuadro del frente solo sale cuando pisas un punto.")
    c2:Header("Seguimiento de guerra")
    c2:Toggle("Mostrar el seguimiento de guerra", "pvptracker", function() CdG.DockUpdate() end,
        "Tu objetivo, las cuentas atrás y las barras de los campos de batalla en un marco. Lo que enseña se elige en «Campos y arenas».")
    c2:Slider("Escala del seguimiento", 0.6, 1.4, 0.05, function() return cdb().scale end, function(v) cdb().scale = v; CdG.DockUpdate() end)
    c2:Toggle("«Campos y arenas» con la tecla H", "pvpkey", nil, "Quítalo para que la tecla H abra la ventana JcJ de Blizzard de siempre.")
    c2:Toggle("Botón de «Campos y arenas» en el minimapa", "pvpbutton", function() CdG.UpdatePvPButton() end)
    c2:Button("Restablecer posiciones", "Interface\\Icons\\Ability_Rogue_Sprint", function()
        local d = cdb()
        d.hudpos, d.dockpos, d.evhudpos, d.routepos, d.wtpos, d.wtscale = nil, nil, nil, nil, nil, 1
        if CdG.EventHUD then CdG.EventHUD:ClearAllPoints(); CdG.EventHUD:SetPoint("TOP", UIParent, "TOP", 0, -210) end
        if CdG.HUD then CdG.HUD:ClearAllPoints(); CdG.HUD:SetPoint("TOP", UIParent, "TOP", 0, -120) end
        CdG.BarDock:ClearAllPoints(); CdG.BarDock:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 300, -200)
        UI.Place()
        CdG.Print("Posiciones restablecidas.")
    end)
end

BUILD.maps = function(c1, c2, pane)
    local function wm() CdG.ApplyBlizzardMap() end
    c1:Header("Los dos mapas")
    c1:Toggle("Coordenadas del cursor y tuyas", "coords")
    c1:Cycle("Decimales", { { 0, "45, 33" }, { 1, "45.2, 33.1" }, { 2, "45.21, 33.14" } }, function() return cdb().coorddec end, function(v) cdb().coorddec = v end)
    c1:Toggle("Compañeros con su color de clase", "groupicons", nil, "En banda llevan el número de subgrupo. Parpadean en rojo si combaten y se apagan si mueren.")
    c1:Toggle("Aliados con el addon en el mapa", "allies", nil, "Jugadores de tu bando que usan Campañas de Guerra (se actualizan cada 15 s).")
    c1:Slider("Tamaño de los compañeros", 8, 32, 1, function() return cdb().groupsize end, function(v) cdb().groupsize = v end)
    c1:Slider("Tamaño de tu flecha", 0.5, 2, 0.1, function() return cdb().arrowsize end, function(v) cdb().arrowsize = v; wm() end, "x%.1f")
    c1:Toggle("Mapa sin niebla", "nofog", function() CdG.RefreshFog() end)
    c1:Toggle("Teñir lo que no he explorado", "fogtint", function() CdG.RefreshFog() end)
    c1:Place(CdG.Swatch(c1.p, "Color de lo no explorado", function() return cdb().fogcolor or WHITE end, function() CdG.RefreshFog() end), 28)
    c2:Header("Mapa de Blizzard")
    c2:Toggle("Mejorar el mapa de Blizzard", "wm", wm, "Coordenadas, compañeros, niebla y ventana en el mapa del mundo de siempre.")
    c2:Toggle("En ventana, sin tapar la pantalla", "wmwindow", wm)
    c2:Toggle("Mover la ventana arrastrando el título", "wmmove", wm)
    c2:Toggle("Sin fondo negro a pantalla completa", "wmnoblack", wm)
    c2:Toggle("Ventana sin borde", "wmnoborder", wm)
    c2:Toggle("Ventana que deja pasar el ratón", "wmnomouse", wm, "Puedes jugar con el mapa abierto encima. Para hacer clic en el mapa, desmárcalo.")
    c2:Slider("Tamaño de la ventana", 0.6, 2, 0.05, function() return cdb().wmscale end, function(v) cdb().wmscale = v; wm() end, "x%.2f")
    c2:Slider("Opacidad de la ventana", 0, 1, 0.05, function() return cdb().wmalpha end, function(v) cdb().wmalpha = v; wm() end)
    c2:Slider("Tamaño de los iconos de misión", 0.5, 1.6, 0.1, function() return cdb().poiscale end, function(v) cdb().poiscale = v; wm() end, "x%.1f")
    local note = c2:Note("", "muted", 50)
    local mb = c2:Button("Opciones de Mapster", "Interface\\Icons\\INV_Misc_Map_01", function() UI.main:Hide(); CdG.OpenMapster() end)
    pane.Refresh = function()
        if CdG.Mapster() then
            note:SetText("|cffffcc55Mapster está activo|r: la ventana, el tamaño y la opacidad del mapa de Blizzard los lleva él. Campañas de Guerra solo cubre lo que tengas desactivado allí.")
            mb:Show()
        else note:SetText("Mapster no está activo: no hace falta, sus funciones están aquí."); mb:Hide() end
    end
end

BUILD.marker = function(c1, c2)
    c1:Header("En el mundo")
    c1:Toggle("Estandarte sobre el punto de captura", "flag", nil, "Con los colores de quien lo controla, su nombre y los metros que faltan.")
    c1:Toggle("Círculo en el suelo al acercarte", "ground")
    c1:Toggle("Estandartes de todos los puntos cercanos", "flagall", nil, "Si no, solo el siguiente objetivo y el punto más cercano.")
    c1:Slider("Tamaño del estandarte", 0.5, 2, 0.1, function() return cdb().flagsize end, function(v) cdb().flagsize = v end, "x%.1f")
    c1:Slider("Distancia de los puntos cercanos (metros)", 100, 1000, 50, function() return cdb().flagrange end, function(v) cdb().flagrange = v end)
    c2:Header("Ajustar a tu cámara")
    c2:Slider("Inclinación de la cámara (grados)", 0, 60, 1, function() return cdb().campitch end, function(v) cdb().campitch = v end)
    c2:Slider("Altura", -4, 8, 0.5, function() return cdb().camheight end, function(v) cdb().camheight = v end, "%.1f")
    c2:Slider("Distancia de la cámara", 0, 50, 1, function() return CdG.char and CdG.char.camdist or 12 end, function(v) if CdG.char then CdG.char.camdist = v end end)
    c2:Note("La 3.3.5 no deja a los addons dibujar en el mundo ni saber dónde mira la cámara, así que esto es |cffffcc55aproximado|r: cuadra con la cámara detrás de tu personaje y en terreno llano.\n\nPonte junto a un punto, aleja la cámara del todo y mueve la inclinación hasta que el círculo quede sobre el suelo. El círculo del |cffffcc55minimapa|r sí es exacto.", "text", 120)
end

BUILD.bgs = function(c1, c2)
    local function zone() CdG.Field.Leave(); CdG.Field.Check() end
    local function clocks() CdG.Field.Clocks() end
    c1:Header("Campos de batalla")
    c1:BToggle("Valle de Alterac", "av", zone)
    c1:BToggle("   Entregar los materiales solo", "avquest", nil, "Entrega chatarra, sangre, cristales y pieles al hablar con el PNJ. Con Mayús pulsado no lo hace.")
    c1:BToggle("Cuenca de Arathi", "ab", zone)
    c1:BToggle("Ojo de la Tormenta", "eots", zone)
    c1:BToggle("Isla de la Conquista", "ioc", zone)
    c1:BToggle("Garganta Grito de Guerra", "wsg", zone)
    c1:BToggle("Playa de los Ancestros (avisos de murallas)", "sota", zone)
    c1:BToggle("Conquista del Invierno", "winter", function() zone(); CdG.Field.Winter() end)
    c1:BToggle("Arenas (Visión de las Sombras)", "arena", zone)
    c1:Header("Ayudas dentro del campo")
    c1:BToggle("Tablero con todos los puntos", "board", CdG.DockUpdate, "Una tira de iconos con cada base, torre, cementerio, taller y puerta: de quién es, si está en disputa y cuánto queda. Clic en un icono: decirlo en el campo.")
    c1:BToggle("Cuántas bases faltan para ganar", "needs", CdG.DockUpdate, "En Arathi y Ojo: las bases que tenéis que mantener desde ahora para llegar antes que ellos.")
    c1:BToggle("Sanadores enemigos", "healers", CdG.DockUpdate, "Se deducen de lo que curan. /cdg sanadores los dice en el campo.")
    c1:BToggle("Botones de avisos rápidos", "callouts", CdG.Field.Callouts, "«Vienen 3 a Establos» con un clic, con el nombre del sitio en el que estás.")
    c2:Header("Colas")
    c2:BToggle("Tiempo para entrar", "port", clocks, "Barra con el tiempo para entrar al campo de batalla cuando te llaman.")
    c2:BToggle("Espera en la cola", "wait", clocks, "Barra con el tiempo estimado de espera en la cola.")
    c2:Header("Mover piezas de Blizzard")
    c2:Button("Marcador del campo", "Interface\\Icons\\INV_Misc_Note_01", function() CdG.Move("score") end)
    c2:Button("Barra de captura", "Interface\\Icons\\INV_BannerPVP_02", function() CdG.Move("capture") end)
    c2:Button("Asientos del vehículo", "Interface\\Icons\\INV_Misc_Key_03", function() CdG.Move("seat") end)
    c2:Button("Devolverlas a su sitio", "Interface\\Icons\\Ability_Rogue_Sprint", CdG.MoveReset)
    c2:Header("Valle de Alterac")
    c2:Button("Pedir los temporizadores", "Interface\\Icons\\Spell_Arcane_PortalDalaran", function()
        if not CdG.Field.AskTimers() then CdG.Print("Solo funciona dentro del Valle de Alterac.") end
    end)
    c2:Note("Las bases se leen de los iconos del mapa y el marcador de sus números: valen en cualquier idioma.")
end

BUILD.bars = function(c1, c2)
    local function sl(label, key, a, b, s, fmt)
        return c1:Slider(label, a, b, s, function() return bdb()[key] end, function(v) bdb()[key] = v; Look(key) end, fmt)
    end
    c1:Header("Tamaño")
    sl("Ancho", "width", 100, 500, 2)
    sl("Alto", "height", 8, 40, 1)
    sl("Espaciado", "spacing", 0, 10, 1)
    sl("Tamaño de letra", "fontsize", 6, 24, 1)
    sl("Opacidad del fondo", "bgalpha", 0, 1, 0.05)
    c1:Header("Texto e icono")
    local function list(kind) return function()
        local out = {}
        for _, n in ipairs(media:List(kind)) do out[#out + 1] = { n, n } end
        return out
    end end
    local function cyc(label, key, l) return c1:Cycle(label, l, function() return bdb()[key] end, function(v) bdb()[key] = v; Look(key) end) end
    cyc("Textura", "texture", list("statusbar"))
    cyc("Fuente", "font", list("font"))
    cyc("Contorno", "fontflags", { { "", "Sin contorno" }, { "OUTLINE", "Fino" }, { "THICKOUTLINE", "Grueso" } })
    cyc("Icono", "iconpos", { { "<-", "Izquierda" }, { "->", "Derecha" }, { "X", "Oculto" } })
    cyc("Posición del tiempo", "timepos", { { "<-", "Izquierda" }, { "->", "Derecha" } })
    c2:Header("Comportamiento")
    c2:BToggle("Borde", "border", Look)
    c2:BToggle("Rellenar en vez de vaciar", "fill", Look)
    c2:BToggle("Rellenar desde la derecha", "reverse", Look)
    c2:BToggle("Barras sueltas, fuera del seguimiento", "loosebars", Look, "Con su propia ancla, para ponerlas donde quieras.")
    c2:BToggle("   Sueltas: crecer hacia arriba", "mainup", Look)
    c2:BToggle("Barra fina (texto encima)", "altstyle", Look)
    c2:BToggle("Bloquear (ignorar el ratón)", "lockbar", Look)
    c2:Header("Colores")
    local function sw(label, key) return c2:Place(CdG.Swatch(c2.p, label, function() return bdb().colors[key] end, function() Look("colors") end), 24) end
    sw(FACTION_ALLIANCE, "alliance")
    sw(FACTION_HORDE, "horde")
    sw("Información", "info1")
    sw("Avisos", "info2")
    sw("Texto", "font")
    sw("Chispa", "spark")
    c2.y = c2.y + 8
    c2:Button("Probar las barras", "Interface\\Icons\\INV_Misc_PocketWatch_01", function() Bars:Test() end)
    c2:Button("Mover las barras sueltas", "Interface\\Icons\\Ability_Hunter_Pathfinding", function() if bdb().loosebars then Bars:ToggleAnchor() else CdG.Print("Activa antes «Barras sueltas»: ahora van dentro del seguimiento.") end end)
end

BUILD.bgmap = function(c1, c2)
    local function mm() CdG.FieldMap.Apply() end
    c1:Header("Mapa de campo")
    c1:BToggle("Mapa estrecho", "narrow", mm)
    c1:BToggle("Pegar el mapa estrecho a la izquierda", "narrowanchorleft", mm)
    c1:BToggle("Ocultar el borde", "hidemapborder", mm)
    c1:Slider("Escala del mapa", 0.5, 3, 0.05, function() return bdb().mapscale end, function(v) bdb().mapscale = v; mm() end)
    c1:Button("Restablecer posición", "Interface\\Icons\\Ability_Rogue_Sprint", function() CdG.FieldMap.Reset() end)
    c2:Note("Dentro de un campo de batalla o en Conquista del Invierno, Campañas de Guerra puede abrir un mapa pequeño del campo. Aquí eliges su forma, su tamaño y dónde se ancla.", "text", 60)
end

BUILD.profile = function(c1, c2)
    c1:Header("Ajustes")
    c1:Place(CdG.Toggle(c1.p, "Barras: ajustes por personaje (recarga)", function() return CampanasCharDB and true end, function()
        if CampanasCharDB then CampanasCharDB = nil else CampanasCharDB = CopyTable(Bars.DB()); CampanasCharDB.campaign, CampanasCharDB.chars, CampanasCharDB.fieldlog = nil, nil, nil end
        ReloadUI()
    end), 26)
    c1:Header("Acerca de")
    c1:Note("Campañas de Guerra lleva sus propios temporizadores de campos de batalla (colas, inicio del campo, bases y banderas) y un sistema propio de campañas del mundo abierto inspirado en las ideas de Overlord, con código propio para la 3.3.5.\n\nTu rango y tus estadísticas de toda la vida se guardan solo en este ordenador, por personaje.\n\n|cffffcc55Creado por Don Arequipa - Líder de la Comunidad Wargames.|r", "text", 150)
    c2:Header("Borrar datos")
    c2:Button("Borrar el estado de la campaña (Mayús)", "Interface\\Icons\\Spell_ChargeNegative", function()
        if not IsShiftKeyDown() then return CdG.Print("Mantén pulsado Mayús para confirmar.") end
        cdb().st, cdb().mines = {}, {}
        CdG.Changed(); CdG.Print("Estado de la campaña borrado. Pulsa Sincronizar para recibir el de los demás.")
    end, true)
    c2:Button("Restablecer TODO (Mayús + clic)", "Interface\\Icons\\Spell_Shadow_SacrificialShield", function()
        if IsShiftKeyDown() then CampanasDB = nil; ReloadUI() else CdG.Print("Mantén pulsado Mayús para confirmar.") end
    end, true)
    c2:Note("Borrar el estado quita quién tiene cada punto en tu copia; tu rango y tus estadísticas no se tocan. Restablecer todo borra también la clasificación, los ajustes y el Salón de la Fama de este ordenador.", nil, 60)
end

-- ---------------------------------------------------------------------------
function p:build(f)
    self.sec = self.sec or "campaign"
    local nav = CreateFrame("Frame", nil, f); nav:SetPoint("TOPLEFT"); nav:SetPoint("BOTTOMLEFT"); nav:SetWidth(NAVW)
    CdG.Inset(nav, 0.6)
    self.navBtns = {}
    for i, s in ipairs(SECTIONS) do
        local b = CdG.WarButton(nav, s[2], s[3], NAVW - 16, 30)
        b:SetPoint("TOP", 0, -8 - (i - 1) * 34)
        b.key = s[1]
        b:SetScript("OnClick", function(me) self:ShowSection(me.key) end)
        self.navBtns[i] = b
    end
    local hint = CdG.Text(nav, 10, "muted"); hint:SetPoint("BOTTOMLEFT", 10, 10); hint:SetPoint("RIGHT", -10, 0); hint:SetJustifyH("LEFT")
    hint:SetText("Barras: clic derecho = menú, Mayús+clic = /decir, Ctrl+clic = campo de batalla.")
    local body = CreateFrame("Frame", nil, f); body:SetPoint("TOPLEFT", NAVW + 10, 0); body:SetPoint("BOTTOMRIGHT")
    CdG.Inset(body, 0.55)
    self.secTitle = CdG.Title(body, 20); self.secTitle:SetPoint("TOPLEFT", 18, -14)
    self.secDesc = CdG.Text(body, 11, "muted"); self.secDesc:SetPoint("TOPLEFT", self.secTitle, "BOTTOMLEFT", 0, -3)
    local BW = UI.CW - NAVW - 10
    COL = math.floor((BW - 36 - 30) / 2)
    self.panes = {}
    for _, s in ipairs(SECTIONS) do
        local pane = CreateFrame("Frame", nil, body)
        pane:SetPoint("TOPLEFT", 18, -60); pane:SetPoint("BOTTOMRIGHT", -18, 12)
        pane.controls = {}
        pane:Hide()
        BUILD[s[1]](Column(pane, 6), Column(pane, COL + 30), pane)
        self.panes[s[1]] = pane
    end
end

function p:ShowSection(key)
    if not self.panes[key] then key = "campaign" end
    self.sec = key
    for k, pane in pairs(self.panes) do if k == key then pane:Show() else pane:Hide() end end
    for _, b in ipairs(self.navBtns) do b:SetRed(b.key == key) end
    for _, s in ipairs(SECTIONS) do if s[1] == key then self.secTitle:SetText(s[2]); self.secDesc:SetText(s[4]) end end
    local pane = self.panes[key]
    for _, c in ipairs(pane.controls) do if c.Refresh then c:Refresh() end end
    if pane.Refresh then pane:Refresh() end
end

local OLD = { map = "screen", summary = "campaign", fronts = "campaign" }
function p:open(sec) self:ShowSection(OLD[sec or ""] or sec or self.sec) end
function CdG.OpenCommand(sec) UI.Open("settings", sec) end
function CdG.ToggleCommand() UI.Toggle("settings") end
function CdG.RefreshCommand() if UI.current == p then UI.Refresh() end end
