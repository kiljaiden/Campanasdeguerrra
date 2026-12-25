-- ============================================================================
-- Campañas de Guerra 8.1 - Qué dice el campo de batalla (CdG.Hear)
-- Casi todo se lee sin palabras (iconos del mapa, números del marcador, id de los PNJ, nombres del marcador final).
-- Para lo demás basta con trozos de frase, en minúsculas (o un patrón si empieza por ^ o %), del cliente en español y en inglés.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local WORDS = {
    pick = { "ha cogido la bandera", "ha recogido la bandera", "ha tomado la bandera", "picked up by", "has taken the flag" },
    drop = { "dejado caer", "ha soltado", "dropped" },
    cap = { "ha capturado", "captured the" },
    assault = { "ha asaltado", "has assaulted" },
    safe = { "ha defendido", "ha tomado", "reclama", "has defended", "has taken", "claims the" },
    begun = { "ha comenzado", "has begun" },
    keepA = { "fortaleza de la alianza", "alliance keep" },
    keepH = { "fortaleza de la horda", "horde keep" },
    goblin = { "goblin" },
    siege = { "bombas de seforio", "seaforium bombs", "%f[%a]rota%f[%A]", "it's broken" },
    siegeHalf = { "a medias", "casi estoy", "halfway" },
    upgrade = { "^mejora", "^upgrade to" },
}
--- ¿Dice el texto alguna de las frases de esa clase?
function CdG.Hear(kind, text)
    text = strlower(text or "")
    for _, w in ipairs(WORDS[kind]) do if text:find(w, 1, not w:find("^[%^%%]")) then return true end end
    return false
end
-- «faltan N»: primero lo escrito con letras, luego con cifras
local SPOKEN = { { "cuarenta y cinco segundos", 46 }, { "forty five seconds", 46 }, { "treinta segundos", 31 }, { "thirty seconds", 31 }, { "quince segundos", 16 }, { "fifteen seconds", 16 },
    { "dos minutos", 122 }, { "two minutes", 122 }, { "un minuto", 62 }, { "one minute", 62 } }
--- Segundos hasta que se abran las puertas, según el aviso del campo.
function CdG.HearCountdown(text)
    text = strlower(text or "")
    for _, x in ipairs(SPOKEN) do if text:find(x[1], 1, true) then return x[2] end end
    local n = tonumber(text:match("(%d+) segundo") or text:match("(%d+) second")); if n and n <= 60 then return n + 1 + (n == 60 and 1 or 0) end
    n = tonumber(text:match("(%d+) minuto") or text:match("(%d+) minute")); if n and n <= 2 then return n * 60 + 2 end
end
