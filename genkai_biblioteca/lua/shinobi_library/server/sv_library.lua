Library = Library or {}

util.AddNetworkString("Library_OpenMenu")
util.AddNetworkString("Library_SubmitBook")
util.AddNetworkString("Library_UpdateBook")
util.AddNetworkString("Library_ReviewBook")
util.AddNetworkString("Library_SendBooksClient")
util.AddNetworkString("Library_RateBook")
util.AddNetworkString("Library_VerifyAdmin")
util.AddNetworkString("Library_AdminSuccess")
util.AddNetworkString("Library_DeleteBook")
util.AddNetworkString("Library_AddView")
util.AddNetworkString("Library_ToggleBan")

-- ==========================================
-- FIX #7 (servidor): helpers UTF-8.
-- string.len / string.sub cuentan BYTES; en español (á, ñ, ó...) un
-- carácter puede ocupar 2 bytes, así que los límites se validan ahora
-- en CARACTERES reales y los recortes nunca parten un carácter a la mitad.
-- ==========================================
local function UTF8Len(s)
    return utf8.len(s or "") or string.len(s or "")
end

local function UTF8Truncate(s, maxChars)
    s = s or ""
    local n = utf8.len(s)
    if not n then return string.sub(s, 1, maxChars) end -- string inválido: fallback
    if n <= maxChars then return s end
    local offset = utf8.offset(s, maxChars + 1)
    return string.sub(s, 1, offset - 1)
end

local function InitDB()
    sql.Query([[
        CREATE TABLE IF NOT EXISTS shinobi_books (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            author_steamid TEXT,
            author_name TEXT,
            title TEXT,
            category TEXT,
            content TEXT,
            status INTEGER,
            reject_reason TEXT,
            date_created TEXT,
            cover_url TEXT,
            reviewer_steamid TEXT,
            reviewer_name TEXT
        )
    ]])

    local colCheck = sql.Query("SELECT cover_url FROM shinobi_books LIMIT 1")
    if colCheck == false then sql.Query("ALTER TABLE shinobi_books ADD COLUMN cover_url TEXT DEFAULT ''") end

    local colCheckViews = sql.Query("SELECT views FROM shinobi_books LIMIT 1")
    if colCheckViews == false then sql.Query("ALTER TABLE shinobi_books ADD COLUMN views INTEGER DEFAULT 0") end

    local colCheckReviewer = sql.Query("SELECT reviewer_steamid FROM shinobi_books LIMIT 1")
    if colCheckReviewer == false then
        sql.Query("ALTER TABLE shinobi_books ADD COLUMN reviewer_steamid TEXT DEFAULT ''")
        sql.Query("ALTER TABLE shinobi_books ADD COLUMN reviewer_name TEXT DEFAULT ''")
    end

    sql.Query([[
        CREATE TABLE IF NOT EXISTS shinobi_ratings (
            book_id INTEGER,
            steamid TEXT,
            rating INTEGER,
            PRIMARY KEY (book_id, steamid)
        )
    ]])

    sql.Query([[
        CREATE TABLE IF NOT EXISTS shinobi_banned_authors (
            steamid TEXT PRIMARY KEY
        )
    ]])
end
InitDB()

local function CanReview(ply)
    if Library.Config.AdminOverride and ply:IsSuperAdmin() then return true end
    local jobName = team.GetName(ply:Team())
    for _, job in pairs(Library.Config.ReviewerJobs or {}) do
        if jobName == job then return true end
    end
    return false
end

local ALLOWED_IMAGE_EXTENSIONS = { "png", "jpg", "jpeg", "webp" }

local function IsValidImageURL(url)
    if not string.match(url, "^https?://") then
        return false
    end

    local cleanUrl = string.match(url, "^[^%?#]+") or url
    local ext = string.match(cleanUrl, "%.([%a]+)$")
    if not ext then return false end
    ext = string.lower(ext)

    for _, allowed in ipairs(ALLOWED_IMAGE_EXTENSIONS) do
        if ext == allowed then return true end
    end
    return false
end

local function IsValidCoverURL(url)
    if url == "" then return true end -- portada opcional
    return IsValidImageURL(url)
end

-- ==========================================
-- FIX #2: validar TODAS las etiquetas [img] del contenido.
-- Antes solo se validaba la portada; cualquier autor podía meter
-- [img]https://su-servidor.com/track.png[/img] y el cliente de cada
-- lector hacía http.Fetch a esa URL, exponiendo su IP al autor
-- (IP logger). Ahora las URLs embebidas pasan por el mismo filtro
-- que la portada: http(s) obligatorio y extensión de imagen válida.
-- ==========================================
local function ValidateContentImages(content)
    for url in string.gmatch(content, "%[img%](.-)%[/img%]") do
        url = string.Trim(url)
        if url == "" or not IsValidImageURL(url) then
            return false, "Una imagen del contenido tiene una URL inválida. Deben ser http(s) y terminar en .png, .jpg, .jpeg o .webp."
        end
        if string.len(url) > (Library.Config.MaxCoverURLLength or 300) then
            return false, "Una imagen del contenido tiene una URL demasiado larga."
        end
    end
    return true
end

local function IsValidCategory(category)
    if category == "Sin etiquetas" then return true end

    local tags = string.Explode(", ", category)
    if #tags == 0 then return false, "Debes seleccionar al menos una etiqueta." end
    if #tags > (Library.Config.MaxTags or 3) then
        return false, "No puedes usar más de " .. (Library.Config.MaxTags or 3) .. " etiquetas."
    end

    for _, tag in ipairs(tags) do
        local found = false
        for _, validTag in ipairs(Library.Config.Tags or {}) do
            if tag == validTag then found = true break end
        end
        if not found then
            return false, "Etiqueta inválida: " .. tag
        end
    end
    return true
end

local function ValidateBookData(title, category, content, cover)
    -- FIX #7: límites medidos en caracteres reales (UTF-8), igual que
    -- los cuenta el jugador, no en bytes.
    if UTF8Len(title) <= 0 then
        return false, "El título no puede estar vacío."
    end
    if UTF8Len(title) > Library.Config.MaxTitleLength then
        return false, "El título supera el límite de " .. Library.Config.MaxTitleLength .. " caracteres."
    end
    if UTF8Len(category) > Library.Config.MaxCategoryLength then
        return false, "La categoría supera el límite de " .. Library.Config.MaxCategoryLength .. " caracteres."
    end
    local tagsOk, tagsReason = IsValidCategory(category)
    if not tagsOk then
        return false, tagsReason
    end
    if UTF8Len(content) <= 0 then
        return false, "El contenido no puede estar vacío."
    end
    if UTF8Len(content) > Library.Config.MaxContentLength then
        return false, "El contenido supera el límite de " .. Library.Config.MaxContentLength .. " caracteres."
    end
    if string.len(cover) > Library.Config.MaxCoverURLLength then
        return false, "La URL de portada es demasiado larga."
    end
    if not IsValidCoverURL(cover) then
        return false, "La URL de portada debe ser http(s) y terminar en .png, .jpg, .jpeg o .webp."
    end
    -- FIX #2: validar imágenes embebidas en el contenido
    local imgsOk, imgsReason = ValidateContentImages(content)
    if not imgsOk then
        return false, imgsReason
    end
    return true
end

local function CheckSubmitCooldown(ply)
    local nextAllowed = ply.NextLibrarySubmit or 0
    if CurTime() < nextAllowed then
        local remaining = math.ceil(nextAllowed - CurTime())
        if DarkRP then DarkRP.notify(ply, 1, 4, "Debes esperar " .. remaining .. "s antes de volver a enviar un libro.") end
        return false
    end
    ply.NextLibrarySubmit = CurTime() + (Library.Config.SubmitCooldown or 30)
    return true
end

net.Receive("Library_SubmitBook", function(len, ply)
    local title = net.ReadString()
    local category = net.ReadString()
    local content = net.ReadString()
    local cover = net.ReadString()

    if not CheckSubmitCooldown(ply) then return end

    local steamidCheck = sql.SQLStr(ply:SteamID())
    local isBanned = sql.Query("SELECT steamid FROM shinobi_banned_authors WHERE steamid = " .. steamidCheck)
    if isBanned and isBanned[1] then
        if DarkRP then DarkRP.notify(ply, 1, 4, "Estás baneado de la creación de libros.") end
        return
    end

    local ok, reason = ValidateBookData(title, category, content, cover)
    if not ok then
        if DarkRP then DarkRP.notify(ply, 1, 4, reason) end
        return
    end

    local activeCountResult = sql.Query(
        "SELECT COUNT(*) as cnt FROM shinobi_books WHERE author_steamid = " .. steamidCheck .. " AND status != 2"
    )
    local activeCount = activeCountResult and tonumber(activeCountResult[1].cnt) or 0
    if activeCount >= (Library.Config.MaxActiveBooksPerAuthor or 15) then
        if DarkRP then DarkRP.notify(ply, 1, 5, "Tienes demasiados libros sin publicar (" .. activeCount .. "). Termina o borra alguno antes de crear otro.") end
        return
    end

    title = sql.SQLStr(title)
    category = sql.SQLStr(category)
    content = sql.SQLStr(content)
    cover = sql.SQLStr(cover)
    local steamid = sql.SQLStr(ply:SteamID())
    local name = sql.SQLStr(ply:Nick())
    local date = sql.SQLStr(os.date("%Y-%m-%d %H:%M:%S"))

    local query = string.format([[
        INSERT INTO shinobi_books (author_steamid, author_name, title, category, content, cover_url, status, reject_reason, date_created)
        VALUES (%s, %s, %s, %s, %s, %s, 1, '', %s)
    ]], steamid, name, title, category, content, cover, date)

    sql.Query(query)
    if DarkRP then DarkRP.notify(ply, 0, 4, "Libro enviado a revisión.") end
end)

net.Receive("Library_UpdateBook", function(len, ply)
    -- FIX #4: 32 bits. Con 16 bits con signo el ID máximo era 32.767 y,
    -- como AUTOINCREMENT nunca reutiliza IDs, un servidor activo lo supera.
    local bookID = net.ReadInt(32)
    local title = net.ReadString()
    local category = net.ReadString()
    local content = net.ReadString()
    local cover = net.ReadString()

    if not CheckSubmitCooldown(ply) then return end

    local steamidRaw = sql.SQLStr(ply:SteamID())
    local isBanned = sql.Query("SELECT steamid FROM shinobi_banned_authors WHERE steamid = " .. steamidRaw)
    if isBanned and isBanned[1] then
        if DarkRP then DarkRP.notify(ply, 1, 4, "Estás baneado de la edición de libros.") end
        return
    end

    local ok, reason = ValidateBookData(title, category, content, cover)
    if not ok then
        if DarkRP then DarkRP.notify(ply, 1, 4, reason) end
        return
    end

    local check = sql.Query("SELECT * FROM shinobi_books WHERE id = " .. bookID .. " AND author_steamid = " .. steamidRaw)
    if not check or not check[1] then return end

    title = sql.SQLStr(title)
    category = sql.SQLStr(category)
    content = sql.SQLStr(content)
    cover = sql.SQLStr(cover)

    local query = string.format([[
        UPDATE shinobi_books SET title = %s, category = %s, content = %s, cover_url = %s, status = 1, reject_reason = '' WHERE id = %d
    ]], title, category, content, cover, bookID)
    sql.Query(query)
    if DarkRP then DarkRP.notify(ply, 0, 4, "Libro re-enviado a revisión.") end
end)

net.Receive("Library_ReviewBook", function(len, ply)
    if not CanReview(ply) then return end

    local bookID = net.ReadInt(32) -- FIX #4
    local newStatus = net.ReadInt(4)

    -- FIX #6: el motivo llegaba sin límite de longitud; un cliente
    -- modificado podía mandar megabytes y guardarlos en la BD. Se
    -- recorta a un máximo razonable (en caracteres UTF-8, sin partir
    -- ningún carácter por la mitad).
    local reason = UTF8Truncate(net.ReadString(), Library.Config.MaxRejectReasonLength or 500)

    if newStatus ~= 2 and newStatus ~= 3 then return end

    local check = sql.Query("SELECT status, title, author_steamid FROM shinobi_books WHERE id = " .. bookID)
    if not check or not check[1] then return end
    if tonumber(check[1].status) ~= 1 then return end

    local bookTitle = check[1].title
    local authorSteamID = check[1].author_steamid

    local escapedReason = sql.SQLStr(reason)
    local reviewerSteamID = sql.SQLStr(ply:SteamID())
    local reviewerName = sql.SQLStr(ply:Nick())
    sql.Query("UPDATE shinobi_books SET status = " .. newStatus .. ", reject_reason = " .. escapedReason ..
        ", reviewer_steamid = " .. reviewerSteamID .. ", reviewer_name = " .. reviewerName .. " WHERE id = " .. bookID)

    local author = player.GetBySteamID and player.GetBySteamID(authorSteamID) or nil
    if IsValid(author) then
        if newStatus == 2 then
            if DarkRP then DarkRP.notify(author, 0, 6, "¡Tu libro '" .. bookTitle .. "' fue aprobado y publicado!")
            else author:ChatPrint("[Biblioteca] ¡Tu libro '" .. bookTitle .. "' fue aprobado y publicado!") end
        elseif newStatus == 3 then
            if DarkRP then DarkRP.notify(author, 1, 6, "Tu libro '" .. bookTitle .. "' fue devuelto. Motivo: " .. reason)
            else author:ChatPrint("[Biblioteca] Tu libro '" .. bookTitle .. "' fue devuelto. Motivo: " .. reason) end
        end
    end
end)

net.Receive("Library_RateBook", function(len, ply)
    local bookID = net.ReadInt(32) -- FIX #4
    local rating = net.ReadInt(4)

    if rating < 1 or rating > 5 then return end

    local bookCheck = sql.Query("SELECT status FROM shinobi_books WHERE id = " .. bookID)
    if not bookCheck or not bookCheck[1] then return end
    if tonumber(bookCheck[1].status) ~= 2 then return end

    local steamid = sql.SQLStr(ply:SteamID())
    local check = sql.Query("SELECT * FROM shinobi_ratings WHERE book_id = " .. bookID .. " AND steamid = " .. steamid)
    if check and check[1] then return end
    sql.Query(string.format("INSERT INTO shinobi_ratings (book_id, steamid, rating) VALUES (%d, %s, %d)", bookID, steamid, rating))
end)

local function IsLibraryOwner(ply)
    local owners = Library.Config.OwnerSteamIDs or {}
    local steamID = ply:SteamID()
    local steamID64 = ply:SteamID64()
    for _, owner in ipairs(owners) do
        if owner ~= "" and (steamID == owner or steamID64 == owner) then
            return true
        end
    end
    return false
end

net.Receive("Library_VerifyAdmin", function(len, ply)
    if not IsLibraryOwner(ply) then
        if DarkRP then DarkRP.notify(ply, 1, 4, "No tienes permiso para acceder a este panel.") end
        return
    end

    ply.LibraryAdminUnlocked = true
    net.Start("Library_AdminSuccess")
    net.Send(ply)
end)

net.Receive("Library_DeleteBook", function(len, ply)
    if not IsLibraryOwner(ply) or not ply.LibraryAdminUnlocked then return end

    local bookID = net.ReadInt(32) -- FIX #4

    sql.Query("DELETE FROM shinobi_books WHERE id = " .. bookID)
    sql.Query("DELETE FROM shinobi_ratings WHERE book_id = " .. bookID)

    if DarkRP then DarkRP.notify(ply, 0, 5, "Libro eliminado permanentemente de la base de datos.") end
end)

net.Receive("Library_ToggleBan", function(len, ply)
    if not IsLibraryOwner(ply) or not ply.LibraryAdminUnlocked then return end

    local targetSteamID = net.ReadString()
    local banState = net.ReadBool()

    local safeID = sql.SQLStr(targetSteamID)
    if banState then
        sql.Query("INSERT OR IGNORE INTO shinobi_banned_authors (steamid) VALUES (" .. safeID .. ")")
        if DarkRP then DarkRP.notify(ply, 0, 4, "SteamID " .. targetSteamID .. " baneado de crear libros.") end
    else
        sql.Query("DELETE FROM shinobi_banned_authors WHERE steamid = " .. safeID)
        if DarkRP then DarkRP.notify(ply, 0, 4, "SteamID " .. targetSteamID .. " desbaneado.") end
    end
end)

local function CheckOpenCooldown(ply)
    local nextAllowed = ply.NextLibraryOpen or 0
    if CurTime() < nextAllowed then return false end
    ply.NextLibraryOpen = CurTime() + (Library.Config.OpenCooldown or 2)
    return true
end

-- ==========================================
-- FIX #1: envío por CHUNKS comprimidos.
-- Antes se usaba net.WriteTable con todos los libros (contenido completo
-- incluido) en UN solo mensaje. El límite de un mensaje net es ~64 KB y
-- net.WriteTable es muy ineficiente: con 2-3 libros largos el mensaje se
-- corta y el menú deja de abrir para todo el mundo.
--
-- Ahora: tabla -> JSON -> util.Compress -> se trocea en fragmentos de
-- 60 KB y se envían en mensajes separados. El cliente los reensambla,
-- descomprime y abre el menú. Escala a cientos de libros.
-- ==========================================
local NET_CHUNK_SIZE = 60000 -- bytes por mensaje, con margen bajo el límite de 64 KB

function Library.SendBooksToClient(ply)
    if not CheckOpenCooldown(ply) then return end

    local isBannedCheck = sql.Query("SELECT steamid FROM shinobi_banned_authors WHERE steamid = " .. sql.SQLStr(ply:SteamID()))
    local isBanned = (isBannedCheck and isBannedCheck[1]) and true or false

    local query = ""
    if IsLibraryOwner(ply) then
        query = "SELECT b.*, (SELECT AVG(rating) FROM shinobi_ratings WHERE book_id = b.id) as avg_rating FROM shinobi_books b"
    else
        query = "SELECT b.*, (SELECT AVG(rating) FROM shinobi_ratings WHERE book_id = b.id) as avg_rating FROM shinobi_books b WHERE b.status = 2"
        if CanReview(ply) then query = query .. " OR b.status = 1" end
        query = query .. " OR b.author_steamid = " .. sql.SQLStr(ply:SteamID())
    end

    local books = sql.Query(query) or {}

    local json = util.TableToJSON(books) or "[]"
    local compressed = util.Compress(json)
    if not compressed then return end

    local totalLen = string.len(compressed)
    local totalChunks = math.max(1, math.ceil(totalLen / NET_CHUNK_SIZE))

    for i = 1, totalChunks do
        local from = (i - 1) * NET_CHUNK_SIZE + 1
        local part = string.sub(compressed, from, from + NET_CHUNK_SIZE - 1)

        net.Start("Library_SendBooksClient")
        net.WriteUInt(i, 16)            -- índice de este fragmento
        net.WriteUInt(totalChunks, 16)  -- total de fragmentos
        net.WriteBool(isBanned)
        net.WriteUInt(string.len(part), 32)
        net.WriteData(part, string.len(part))
        net.Send(ply)
    end
end

-- ==========================================
-- SISTEMA DE VISITAS (Con Anti-Spam por sesión)
-- ==========================================
Library.SessionViews = Library.SessionViews or {}

net.Receive("Library_AddView", function(len, ply)
    local bookID = net.ReadInt(32) -- FIX #4
    local steamID = ply:SteamID()

    Library.SessionViews[steamID] = Library.SessionViews[steamID] or {}

    if Library.SessionViews[steamID][bookID] then return end
    Library.SessionViews[steamID][bookID] = true

    local check = sql.Query("SELECT status FROM shinobi_books WHERE id = " .. bookID)
    if check and check[1] and tonumber(check[1].status) == 2 then
        sql.Query("UPDATE shinobi_books SET views = COALESCE(views, 0) + 1 WHERE id = " .. bookID)
    end
end)
