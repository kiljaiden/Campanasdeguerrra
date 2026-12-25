-- ============================================================================
-- Campañas de Guerra - Imagen de una zona (las 12 losetas del mapa del mundo, sin niebla)
-- La usan el mapa de campaña, la ficha de los frentes y el mapa de Blizzard (MapTools).
-- ============================================================================
local CdG = CdG
local MEDIA = CdG.MEDIA

function CdG.ZoneImage(parent, w, h, host)
    local f = CreateFrame("Frame", nil, parent)
    f:SetWidth(w); f:SetHeight(h)
    f.tiles = {}
    local tw, th = w * 256 / 1002, h * 256 / 668
    for row = 0, host and -1 or 2 do
        for col = 0, 3 do
            local t = f:CreateTexture(nil, "BORDER")
            local cw = col == 3 and (1002 - 768) / 256 or 1
            local ch = row == 2 and (668 - 512) / 256 or 1
            t:SetWidth(tw * cw); t:SetHeight(th * ch)
            t:SetPoint("TOPLEFT", col * tw, -row * th)
            t:SetTexCoord(0, cw, 0, ch)
            table.insert(f.tiles, t)
        end
    end
    f.dots = {}
    f.overlays = {}
    f.sx, f.sy = w / 1002, h / 668
    f.missing = CdG.Text(f, 12, "muted"); f.missing:SetPoint("CENTER"); f.missing:Hide()
    -- (6.0) sin niebla de guerra: se dibujan todas las capas "exploradas" del mapa (OverlaysGen.lua)
    function f:DrawOverlays(map)
        local list = CdG.OVERLAYS and CdG.OVERLAYS[map]
        local used = 0
        -- lo que aún no has explorado se puede teñir (solo se sabe del mapa que tiene abierto el juego)
        local tint, seen = CdG.db and CdG.db.fogtint and CdG.db.fogcolor, nil
        if tint and map and GetMapInfo() == map then
            seen = {}
            for i = 1, GetNumMapOverlays() do
                local n = GetMapOverlayInfo(i)
                if n and n ~= "" then seen[n:match("([^\\]+)$"):lower()] = true end
            end
        end
        if list then
            local base = "Interface\\WorldMap\\" .. map .. "\\"
            for i = 1, #list, 5 do
                local name, tw, th, ox, oy = list[i], list[i + 1], list[i + 2], list[i + 3], list[i + 4]
                local nw, nh = math.ceil(tw / 256), math.ceil(th / 256)
                for j = 1, nh do
                    local ph, fh = 256, 256
                    if j == nh then
                        ph = th % 256; if ph == 0 then ph = 256 end
                        fh = 16; while fh < ph do fh = fh * 2 end
                    end
                    for k = 1, nw do
                        local pw, fw = 256, 256
                        if k == nw then
                            pw = tw % 256; if pw == 0 then pw = 256 end
                            fw = 16; while fw < pw do fw = fw * 2 end
                        end
                        used = used + 1
                        local t = self.overlays[used]
                        if not t then t = (host or self):CreateTexture(nil, host and "BORDER" or "ARTWORK"); self.overlays[used] = t end
                        if seen and not seen[name:lower()] then t:SetVertexColor(tint.r, tint.g, tint.b, tint.a or 1) else t:SetVertexColor(1, 1, 1, 1) end
                        t:SetTexture(base .. name .. ((j - 1) * nw + k))
                        t:SetTexCoord(0, pw / fw, 0, ph / fh)
                        t:SetWidth(pw * self.sx); t:SetHeight(ph * self.sy)
                        t:ClearAllPoints()
                        t:SetPoint("TOPLEFT", self, "TOPLEFT", (ox + 256 * (k - 1)) * self.sx, -(oy + 256 * (j - 1)) * self.sy)
                        t:Show()
                    end
                end
            end
        end
        for i = used + 1, #self.overlays do self.overlays[i]:Hide() end
    end
    function f:SetMap(map, floor)
        local key = map .. (floor or 0)
        if self.map == key then return end
        self.map = key
        -- las ciudades por niveles (Dalaran) usan "<mapa>1_<n>"
        local prefix = (floor and floor > 0 and map .. floor .. "_") or (CdG.MAP_TILES and CdG.MAP_TILES[map]) or map
        for i, t in ipairs(self.tiles) do t:SetTexture("Interface\\WorldMap\\" .. map .. "\\" .. prefix .. i) end
        self:DrawOverlays((not CdG.db or CdG.db.nofog ~= false) and not (floor and floor > 0) and map or nil)
    end
    function f:Dot(i)
        local d = self.dots[i]
        if not d then
            d = self:CreateTexture(nil, "OVERLAY"); d:SetTexture(MEDIA .. "dot")
            self.dots[i] = d
        end
        return d
    end
    function f:ClearDots() for _, d in ipairs(self.dots) do d:Hide() end end
    return f
end

