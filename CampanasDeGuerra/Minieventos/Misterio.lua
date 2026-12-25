-- ============================================================================
-- Campañas de Guerra 8.3 - Casos de la Mano Gris: un misterio nuevo cada semana (CdG.Myst)
-- Doce historias, veinte sospechosos (salen ocho) y datos sorteados cada vez: aunque vuelva una historia, el caso es otro.
-- Cada minievento conseguido y la primera carta entregada dan una pista. Al acertar, el culpable huye: «La Captura».
-- Todo sale de la semana, así que es igual para todos los jugadores sin mandar nada.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local Mini = CdG.Mini
local floor = math.floor
local Myst = { GLORY = 120, COINS = 25, CATCH_GLORY = 180, CATCH_COINS = 35, WEEK = 604800, EPOCH = 345600 + 4 * 3600 }
CdG.Myst = Myst
local I = "Interface\\Icons\\"

Myst.CASES = {
    { name = "La Mano Gris", icon = I .. "INV_Gauntlets_04", intro = "Alguien vende los planes de batalla a los dos bandos. Cada venta va firmada con la huella de una mano gris.", ending = "«Me pagaban los dos, y los dos perdían. Yo caigo, pero la Mano nunca tiene un solo dueño.»" },
    { name = "El tren que no llegó", icon = I .. "INV_Gizmo_RocketBoot_01", intro = "Un convoy con la paga de mil soldados entró en un túnel y no salió. Los carros aparecieron al otro lado, vacíos y limpios.", ending = "«Nadie mira el techo de un túnel. La paga nunca se movió: la colgamos.»" },
    { name = "La campana muda", icon = I .. "INV_Misc_Bell_01", intro = "La noche del ataque, la campana de alarma no sonó. Alguien le había quitado el badajo.", ending = "«Solo quería que durmieran una noche entera. No sabía que venían.»" },
    { name = "El retrato robado", icon = I .. "INV_Misc_Note_05", intro = "Ha desaparecido el retrato de un general muerto. En su lugar han dejado otro idéntico, pero con los ojos cerrados.", ending = "«En el lienzo está pintado dónde lo enterraron. No era un héroe. Lo iban a contar todo.»" },
    { name = "Veneno en la fiesta", icon = I .. "INV_Drink_05", intro = "En el banquete de la tregua, los dos embajadores bebieron de la misma copa. Los dos cayeron, y la tregua con ellos.", ending = "«Una tregua arruina a quien vende espadas. Solo dormirán tres días.»" },
    { name = "El fantasma del campamento", icon = I .. "Spell_Shadow_Twilight", intro = "Cada noche un soldado muerto pasa lista, y al que nombra lo trasladan al día siguiente. Los fantasmas no firman traslados.", ending = "«Con una sábana y una lista vacié media guarnición. El miedo obedece mejor que la tropa.»" },
    { name = "Siete llaves", icon = I .. "INV_Misc_Key_14", intro = "La cámara del tesoro tiene siete llaves y siete guardianes. Se abrió sin forzarla, y los siete aún tienen la suya.", ending = "«Siete guardianes, un solo cerrajero. Nadie pregunta por quien hace las llaves.»" },
    { name = "La cosecha gris", icon = I .. "INV_Misc_Food_Wheat_01", intro = "El trigo amanece cubierto de ceniza, siempre en campos cuyos dueños se negaron a vender.", ending = "«Compré medio valle por una bolsa de monedas y otra de ceniza. Era un buen negocio.»" },
    { name = "El mensajero de cera", icon = I .. "INV_Misc_Candle_02", intro = "Un correo juró haber entregado su carta. Quien la recibió era un muñeco de cera con uniforme de capitán.", ending = "«Hice once capitanes de cera. Dieron órdenes durante un mes y nadie notó la diferencia.»" },
    { name = "La partida de ajedrez", icon = I .. "INV_Misc_Dice_01", intro = "Cada batalla de este mes copia una partida jugada hace cien años. Falta una jugada, y es un sacrificio.", ending = "«Tenía el tablero más grande del mundo. ¿Quién no habría jugado?»" },
    { name = "El barco sin nombre", icon = I .. "INV_Misc_Fish_Turtle_02", intro = "Un barco atraca de noche, descarga cajas y se va. En el puerto nadie lo ha visto, y todos tienen botas nuevas.", ending = "«Un par de botas por cabeza: eso cuesta un puerto entero. En las cajas viajaban desertores, camino de casa.»" },
    { name = "La última página", icon = I .. "INV_Misc_Book_11", intro = "El diario de guerra del Alto Mando ya está escrito hasta el mes que viene. Alguien ha arrancado la última página.", ending = "«Escribir la historia antes de que pase solo tiene un truco: hacer que pase. La última página dice que me atrapas.»" },
}
Myst.PEOPLE = {
    { "Marla Vientogris", "cartógrafa", "INV_Misc_Map_01", "Vende mapas a quien pague." }, { "Orgun Tresdientes", "cocinero de campaña", "INV_Misc_Food_15", "Oye todo lo que se habla en la cola del rancho." },
    { "Hermano Celio", "capellán", "Spell_Holy_HolyBolt", "Nadie recuerda en qué abadía juró sus votos." }, { "Zekka Chispa", "ingeniera goblin", "INV_Gizmo_02", "Debía dinero a medio puerto, y de pronto ya no." },
    { "Sir Aldous Penacho", "oficial retirado", "INV_Helmet_06", "Nunca le pagaron la pensión." }, { "Nishara", "herbolaria", "INV_Misc_Herb_07", "Recoge flores donde se va a combatir, siempre un día antes." },
    { "Botho el Largo", "carretero", "Ability_Mount_RidingHorse", "Engrasa las ruedas de noche para que nadie lo oiga salir." }, { "Vael Sombrío", "bibliotecario", "INV_Misc_Book_09", "Copia despachos militares «para la historia»." },
    { "Dama Corvina", "tahúr", "INV_Misc_Dice_02", "Nunca pierde dos partidas seguidas." }, { "Grumm Piedranegra", "herrero", "Trade_BlackSmithing", "Forja para los dos bandos y no lo esconde." },
    { "Lirio Pesquera", "pescadora", "Trade_Fishing", "Su barca vuelve siempre vacía y ella, siempre contenta." }, { "Doctor Hollín", "cirujano", "INV_Misc_Bandage_15", "Cobra por curar y cobra más por callar." },
    { "Tamsin la Muda", "titiritera", "INV_Misc_Toy_07", "Sus títeres dicen lo que ella no puede." }, { "Kragh Unojo", "vigía", "INV_Misc_Spyglass_03", "Es el mejor vigía del frente. Con un solo ojo." },
    { "Perla Dorada", "banquera", "INV_Misc_Coin_02", "Sabe lo que gana cada general, y lo que debe." }, { "Ulric Campanas", "sacristán", "INV_Misc_Bell_01", "Tiene llave de todas las torres." },
    { "Yolma", "adivina", "INV_Misc_Orb_01", "Acierta siempre, pero solo las desgracias." }, { "Fendrel Hojarrota", "cazador furtivo", "INV_Weapon_Bow_07", "Conoce los caminos que no salen en los mapas." },
    { "Capitana Salmuera", "contrabandista", "INV_Misc_Fish_Turtle_02", "Dice que se ha retirado. Lo dice mucho." }, { "Pipo Tuercas", "relojero", "INV_Misc_PocketWatch_01", "Sus relojes van siempre cinco minutos adelantados." },
}
Myst.TRAITS = { "mano", "paso", "olor", "tinta", "voz" }
Myst.LABEL = { mano = "Mano", paso = "Andar", olor = "Olor", tinta = "Tinta", voz = "Voz" }
local VALUES = { mano = { "zurda", "diestra" }, paso = { "cojo", "sigiloso" }, olor = { "tabaco", "menta", "aceite" }, tinta = { "roja", "azul" }, voz = { "ronca", "suave" } }
-- cuatro maneras de contar cada dato
local SAY = {
    zurda = { "La nota está corrida hacia la derecha: la escribió una mano zurda.", "El nudo está hecho del revés, como los hacen los zurdos.", "El guardia jura que le pagaron con la mano izquierda.", "La cerradura está arañada por el lado izquierdo: mano zurda." },
    diestra = { "La letra se inclina a la derecha, firme: mano diestra.", "El corte del sello va de izquierda a derecha. Mano diestra.", "El tintero estaba a la derecha de la mesa. Mano diestra.", "El guante perdido es de la mano derecha, y es el más gastado." },
    cojo = { "Junto a las huellas hay marcas de bastón. Cojea.", "Una bota pisa hondo y la otra apenas roza: cojea.", "El posadero oyó subir la escalera a alguien que arrastraba un pie.", "En el barro, un pie siempre queda más atrás que el otro. Cojea." },
    sigiloso = { "Las hojas secas del suelo están enteras: anda con sigilo.", "Los perros no ladraron. Quien vino no hizo ni un ruido.", "Pasó a dos pasos del centinela y nadie oyó nada.", "El suelo cruje con solo mirarlo, y esa noche no crujió." },
    tabaco = { "El sobre huele a tabaco de pipa.", "Hay ceniza de pipa en el alféizar.", "Entre las páginas, una hebra de tabaco.", "La cortina aún huele a tabaco." },
    menta = { "La capa que dejó atrás huele a menta fresca.", "Alguien masticó hojas de menta mientras esperaba aquí.", "El pañuelo olvidado huele a menta.", "Entre los tablones hay un caramelo de menta a medio comer." },
    aceite = { "Los dedos dejaron manchas de aceite en el papel.", "El picaporte resbala: aceite, y del bueno.", "Hay gotas de aceite en todo el camino.", "El gato del almacén tiene el lomo manchado de aceite." },
    roja = { "Firma con tinta roja.", "En la papelera, un secante manchado de rojo.", "Compró tinta roja en el mercado, y pagó de más.", "Hay una huella de pulgar en tinta roja." },
    azul = { "Firma con tinta azul.", "En la papelera, un secante manchado de azul.", "Compró tinta azul en el mercado, y pagó de más.", "Hay una huella de pulgar en tinta azul." },
    ronca = { "El niño de los recados dice que tenía la voz ronca.", "Tras la puerta se oía una voz áspera, como de lija.", "«Hablaba como con arena en la garganta», cuenta el barquero.", "Carraspeó tres veces antes de dar la contraseña. Voz ronca." },
    suave = { "El niño de los recados dice que tenía la voz suave.", "Tras la puerta se oía una voz muy dulce. Demasiado.", "«Hablaba tan bajito que tuve que acercarme», cuenta el barquero.", "Dio la contraseña en un susurro, con una voz muy suave." },
}

function Myst.Week(t) return floor(((t or time()) - Myst.EPOCH) / Myst.WEEK) end
function Myst.Ends(w) return ((w or Myst.Week()) + 1) * Myst.WEEK + Myst.EPOCH end
local function shuffle(n, seed) local t = {}; for i = 1, n do t[i] = i end for i = n, 2, -1 do local j = floor(Mini.Rnd(seed, i) * i) + 1; t[i], t[j] = t[j], t[i] end return t end
local cases = {}
--- El caso de una semana: { name, intro, ending, list = 8 sospechosos con sus datos, who = índice del culpable }
function Myst.Case(w)
    w = w or Myst.Week()
    local c = cases[w]; if c then return c end
    local base, seed = Myst.CASES[w % #Myst.CASES + 1], Mini.Hash("caso" .. w)
    c = { w = w, name = base.name, icon = base.icon, intro = base.intro, ending = base.ending, list = {}, who = floor(Mini.Rnd(seed, 999) * 8) + 1 }
    local people, mix = shuffle(#Myst.PEOPLE, seed), shuffle(48, seed + 17)
    for i = 1, 8 do
        local q, m = Myst.PEOPLE[people[i]], mix[i] - 1
        local s = { name = q[1], job = q[2], icon = I .. q[3], bio = q[4] }
        for _, tr in ipairs(Myst.TRAITS) do local v = VALUES[tr]; s[tr] = v[m % #v + 1]; m = floor(m / #v) end
        c.list[i] = s
    end
    cases[w] = c
    return c
end
function Myst.Sources() local t = {}; for _, e in ipairs(Mini.list) do if not e.hidden then t[#t + 1] = e.key end end t[#t + 1] = "correo"; return t end
--- Lo que da cada fuente esa semana: dato, valor y la frase que lo cuenta.
function Myst.Clue(key, w)
    local pos = 1; for i, k in ipairs(Myst.Sources()) do if k == key then pos = i end end
    local c = Myst.Case(w)
    local tr = Myst.TRAITS[(pos - 1 + w) % 5 + 1]
    local v = c.list[c.who][tr]
    return tr, v, SAY[v][floor((pos - 1) / 5) % 4 + 1]
end
--- Cuaderno del caso de esta semana. Los casos cerrados quedan en el archivo.
function Myst.Book()
    local ch, w = CdG.char, Myst.Week()
    local b = ch.myst
    if not b or b.w ~= w then
        local old = b and b.archive or {}
        if b and b.w and not b.solved and next(b.clues) then local c = Myst.Case(b.w); table.insert(old, 1, { w = b.w, name = c.name, who = c.list[c.who].name }) end
        while #old > 12 do table.remove(old) end
        b = { w = w, clues = {}, archive = old, total = b and b.total or 0 }; ch.myst = b
    end
    return b
end
function Myst.Known()
    local b, t, n = Myst.Book(), {}, 0
    for key in pairs(b.clues) do local tr, v = Myst.Clue(key, b.w); if not t[tr] then n = n + 1 end t[tr] = v end
    return t, n
end
function Myst.Fits(s, known) for tr, v in pairs(known) do if s[tr] ~= v then return false, tr end end return true end
--- Apunta la pista de un minievento; devuelve su texto si es nueva.
function Myst.Find(key)
    local b = Myst.Book(); if b.clues[key] or b.solved then return end
    b.clues[key] = true
    return (select(3, Myst.Clue(key, b.w)))
end
--- Acusa a un sospechoso. Una acusación al día.
function Myst.Accuse(i)
    local b = Myst.Book(); local c = Myst.Case(b.w); local s = c.list[i]; if not s then return end
    if b.solved then return CdG.Print("Este caso ya está resuelto.") end
    local _, n = Myst.Known()
    if n < 3 then return CdG.Print("Necesitas al menos tres datos distintos para acusar a alguien.") end
    if b.day == date("%Y%m%d") then return CdG.Print("Hoy ya has acusado a alguien. Vuelve mañana con más pruebas.") end
    if i == c.who then
        b.solved = true; b.total = b.total + 1
        table.insert(b.archive, 1, { w = b.w, name = c.name, who = s.name, mine = true })
        CdG.Courier.PayOut(Myst.GLORY, Myst.COINS)
        CdG.Courier.Shout("¡Caso resuelto! Pero huye...", nil, "QUESTCOMPLETED")
        CdG.Relato.Say(s.icon, s.name, "«Muy listo. Pero para encerrarme, primero tendrás que alcanzarme.» Ve a una zona de frente y pulsa «La captura».", true)
        CdG.Print(("Era |cffffcc55%s|r: +%d de gloria, +%d monedas. Queda atraparlo."):format(s.name, Myst.GLORY, Myst.COINS))
        CdG.Log(CdG.myName .. " resolvió el caso «" .. c.name .. "»")
    else
        b.day = date("%Y%m%d"); b.wrong = b.wrong or {}; b.wrong[i] = true
        CdG.Relato.Say(s.icon, s.name, "«¿Yo? Esa noche estaba en la taberna, y tengo doce testigos. Quien lo hizo se estará riendo de ti.»", true)
        CdG.Print("No era " .. s.name .. ". Mañana podrás acusar a otra persona.")
    end
    CdG.Changed()
end
