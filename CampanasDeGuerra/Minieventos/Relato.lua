-- ============================================================================
-- Campañas de Guerra 8.3 - El Relato: un pergamino que cuenta la historia al llegar a cada punto (CdG.Relato)
-- El texto se escribe letra a letra. Los mensajes hacen cola; clic para pasar al siguiente. También queda en el chat.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local Mail = CdG.Courier
local Tale = { queue = {} }
CdG.Relato = Tale

local f = CreateFrame("Button", "CdGRelato", UIParent)
f:SetWidth(440); f:SetHeight(110); f:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 230); f:SetFrameStrata("HIGH")
f:SetMovable(true); f:SetClampedToScreen(true); f:RegisterForDrag("LeftButton"); f:Hide()
CdG.Ornate(f, 0.96)
f.paper = f:CreateTexture(nil, "BORDER"); f.paper:SetTexture("Interface\\AchievementFrame\\UI-Achievement-Parchment-Horizontal"); f.paper:SetPoint("TOPLEFT", 9, -9); f.paper:SetPoint("BOTTOMRIGHT", -9, 9); f.paper:SetVertexColor(0.95, 0.88, 0.72)
f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetWidth(46); f.icon:SetHeight(46); f.icon:SetPoint("TOPLEFT", 22, -22); f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
local function ink(fs, r, g, b) fs:SetTextColor(r, g, b); fs:SetShadowColor(0, 0, 0, 0); return fs end
f.who = ink(CdG.Title(f, 16), 0.42, 0.10, 0.04); f.who:SetPoint("TOPLEFT", f.icon, "TOPRIGHT", 12, 0)
f.text = ink(CdG.Text(f, 13), 0.16, 0.09, 0.03); f.text:SetPoint("TOPLEFT", f.who, "BOTTOMLEFT", 0, -5); f.text:SetWidth(330); f.text:SetJustifyH("LEFT"); f.text:SetJustifyV("TOP")
f.more = ink(CdG.Text(f, 9), 0.40, 0.28, 0.16); f.more:SetPoint("BOTTOMRIGHT", -20, 15)
f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", function(s) s:StopMovingOrSizing(); local p, _, rp, x, y = s:GetPoint(); CdG.db.talepos = { p, rp, x, y } end)

-- primeros n caracteres sin partir una letra con tilde
local function first(s, n)
    local i, len = 1, #s
    while n > 0 and i <= len do local b = s:byte(i); i = i + (b >= 240 and 4 or b >= 224 and 3 or b >= 192 and 2 or 1); n = n - 1 end
    return s:sub(1, i - 1), i > len
end
Tale.First = first
local function nextOne()
    local q = table.remove(Tale.queue, 1)
    if not q then f:Hide() return end
    f.q, f.t, f.done, f.hold = q, 0, false, 0
    f.icon:SetTexture(q.icon); f.who:SetText(q.who)
    f.text:SetText(q.text); f:SetHeight(math.max(96, f.text:GetStringHeight() + 78)); f.text:SetText("")
    if not f.placed then f.placed = true; local p = CdG.db.talepos; if p then f:ClearAllPoints(); f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) end end
    f:SetScale(CdG.db.scale or 1); f:SetAlpha(1); f:Show()
    if CdG.db.sound then PlaySound("igQuestLogOpen") end
end
f:SetScript("OnUpdate", function(s, e)
    if s.done then
        s.hold = s.hold + e
        local stay = #Tale.queue > 0 and 3 or s.q.long and 14 or 7
        if s.hold > stay then if s.hold > stay + 0.5 then nextOne() else s:SetAlpha(1 - (s.hold - stay) * 2) end end
        return
    end
    s.t = s.t + e
    local text, all = first(s.q.text, math.floor(s.t * 55))
    s.text:SetText(text); s.done = all
    s.more:SetText(all and (#Tale.queue > 0 and "Clic: seguir leyendo" or "Clic: cerrar") or "")
end)
f:SetScript("OnClick", function(s) if s.done then nextOne() else s.t = 1e4 end end)

--- Cuenta algo: icono, quién habla, texto. long: se queda más rato.
function Tale.Say(icon, who, text, long)
    if not text or not CdG.db then return end
    CdG.Print("|cffd8c8a0" .. who .. ":|r |cffb8ab90" .. text .. "|r")
    if CdG.db.tales == false then return end
    while #Tale.queue > 3 do table.remove(Tale.queue, 1) end
    Tale.queue[#Tale.queue + 1] = { icon = icon, who = who, text = text, long = long }
    if not f:IsShown() then nextOne() end
end
function Tale.Clear() Tale.queue = {} end

-- ---------------------------------------------------------------------------
-- El Correo cuenta una historia por carta: seis relatos, repartidos entre sus sellos
-- ---------------------------------------------------------------------------
local I = "Interface\\Icons\\"
Tale.LETTERS = {
    { who = "La viuda del molinero", icon = I .. "INV_Misc_Flower_02", "Lleva esto deprisa. Mi marido partió al frente hace un año y ayer, por fin, llegó una carta suya.", "Un arriero te reconoce: «¿El molinero? Lo vi cruzar solo, de noche, en contra de la marcha.»", "En un poste, grabadas a cuchillo, sus iniciales y una flecha. Iba hacia el enemigo.", "Un desertor susurra: «No huía. Fue a buscar a su hermano, que lucha en el otro bando.»", "Dos capas colgadas de la misma rama, una azul y otra roja. Aquí durmieron juntos.", "El destinatario rompe el sello y ríe entre lágrimas: «Los dos viven. Dile que ponga dos platos más en la mesa.»" },
    { who = "Sargento Bravel", icon = I .. "INV_Sword_27", "No abras el sobre. Si te atrapan, cómetelo. No es una broma.", "El primer centinela te cuenta que otros tres correos salieron antes que tú. Ninguno llegó.", "Encuentras una bolsa de correo vacía, cortada con un tajo limpio.", "Las huellas de quien os espera son de botas del ejército. De tu ejército.", "Una flecha clavada en el camino con un papel: «Da la vuelta y vivirás.» Firmado: una mano gris.", "El capitán lee y palidece: «Hay un traidor, y conoce nuestras rutas. Has traído la única prueba.»" },
    { who = "Niño de los recados", icon = I .. "INV_Misc_Toy_07", "Es para mi hermana. Le he dibujado un dragón. ¡No lo dobles!", "La cocinera del campamento lo mira y te da pan para el camino. «Ese dragón parece una vaca», dice.", "Un orco viejo te corta el paso, ve el dibujo por el sobre roto... y se aparta. «Yo también tuve hijos.»", "La lluvia ha borrado una pata. Ahora es una vaca con alas.", "Una exploradora te dice que la compañía de la hermana se ha movido, pero sabe dónde encontrarla.", "La hermana lo clava en su escudo. «Con esto no me vencen.» Al día siguiente, todo el pelotón lleva una vaca con alas." },
    { who = "Archivera Ilden", icon = I .. "INV_Misc_Book_09", "Este mapa muestra un túnel bajo el frente. Es más viejo que la propia guerra.", "Donde el mapa marca una torre solo hay una piedra tallada. Muestra dos ejércitos dándose la mano.", "La segunda marca es un pozo. Desde el fondo llega aire, y una música muy lejana.", "Alguien ha limpiado hace poco el musgo de la tercera piedra. No eres el único que busca.", "La última inscripción dice: «Quien abra la puerta para la guerra, la cerrará para siempre.»", "El ingeniero estudia el mapa, te mira y lo acerca a la vela. «Di que se perdió por el camino.»" },
    { who = "Contable Tuercas", icon = I .. "INV_Misc_Coin_02", "Una factura. Alguien ha comprado mil flechas para los dos ejércitos con el mismo dinero.", "El flechero recuerda al comprador: «Pagó en oro nuevo y pidió recibo. ¿Quién pide recibo para algo así?»", "El oro lleva el cuño de una mano abierta. No pertenece a ningún reino.", "En la taberna alguien ya había pagado tu cena. Sobre la mesa, otra moneda con la mano.", "Encuentras el almacén: las flechas están ordenadas por bando y fecha. Las fechas son de la semana que viene.", "El intendente cierra la puerta con llave. «Alguien está escribiendo esta guerra. Y nosotros la peleamos.»" },
    { who = "Vieja del faro", icon = I .. "INV_Misc_Candle_01", "Cada noche enciendo la luz y cada noche alguien la apaga. Llévale esto al que vive al otro lado.", "Un pescador te avisa: «Al otro lado no vive nadie desde la inundación.»", "En el camino hay velas a medio consumir, una cada cien pasos. Todavía están calientes.", "Una voz te da las gracias. No hay nadie. Solo una vela más.", "La última vela no está encendida. Al acercarte con la carta, se enciende.", "Dejas la carta en una casa vacía. Al girarte, el sobre ya está abierto: «Puedes descansar, madre. Ya he visto la luz.»" },
}
--- Qué trozo toca en la parada i de n (nil si ya se contó).
function Tale.Piece(i, n) local a, b = math.floor((i - 1) / (n - 1) * 5 + 0.001) + 1, i > 1 and math.floor((i - 2) / (n - 1) * 5 + 0.001) + 1 or 0; if a ~= b then return a end end
function Mail.Tale(r, i)
    local s = Tale.LETTERS[CdG.Mini.Hash(r.tok .. r.f .. Mail.Stamp(2)) % #Tale.LETTERS + 1]
    local k = Tale.Piece(i, #r.route)
    if k then Tale.Say(s.icon, k == 1 and s.who or r.route[i].name, s[k], k == 6) end
end
