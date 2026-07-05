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
            cover_url TEXT
        )
    ]])
    
    local colCheck = sql.Query("SELECT cover_url FROM shinobi_books LIMIT 1")
    if colCheck == false then sql.Query("ALTER TABLE shinobi_books ADD COLUMN cover_url TEXT DEFAULT ''") end

    sql.Query([[
        CREATE TABLE IF NOT EXISTS shinobi_ratings (
            book_id INTEGER,
            steamid TEXT,
            rating INTEGER,
            PRIMARY KEY (book_id, steamid)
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

-- NUEVO: valida (sin confiar en el cliente) que título/categoría/contenido/portada
-- no excedan los límites configurados. Devuelve true si es válido, o false + motivo.
local ALLOWED_IMAGE_EXTENSIONS = { "png", "jpg", "jpeg", "webp" }

local function IsValidCoverURL(url)
    if url == "" then return true end -- portada opcional

    -- Debe empezar por http:// o https://
    if not string.match(url, "^https?://") then
        return false
    end

    -- Debe terminar en una extensión de imagen permitida (ignorando querystrings tipo ?x=1)
    local cleanUrl = string.match(url, "^[^%?#]+") or url
    local ext = string.match(cleanUrl, "%.([%a]+)$")
    if not ext then return false end
    ext = string.lower(ext)

    for _, allowed in ipairs(ALLOWED_IMAGE_EXTENSIONS) do
        if ext == allowed then return true end
    end
    return false
end

-- NUEVO: valida que la categoría (etiquetas separadas por ", ") no traiga más
-- etiquetas de las permitidas ni etiquetas inventadas que no estén en Library.Config.Tags.
-- Esto antes solo se respetaba en la UI (máx. 3 botones), no en el servidor.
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
    if string.len(title) <= 0 then
        return false, "El título no puede estar vacío."
    end
    if string.len(title) > Library.Config.MaxTitleLength then
        return false, "El título supera el límite de " .. Library.Config.MaxTitleLength .. " caracteres."
    end
    if string.len(category) > Library.Config.MaxCategoryLength then
        return false, "La categoría supera el límite de " .. Library.Config.MaxCategoryLength .. " caracteres."
    end
    local tagsOk, tagsReason = IsValidCategory(category)
    if not tagsOk then
        return false, tagsReason
    end
    if string.len(content) <= 0 then
        return false, "El contenido no puede estar vacío."
    end
    if string.len(content) > Library.Config.MaxContentLength then
        return false, "El contenido supera el límite de " .. Library.Config.MaxContentLength .. " caracteres (" .. Library.Config.MaxPages .. " páginas aprox.)."
    end
    if string.len(cover) > Library.Config.MaxCoverURLLength then
        return false, "La URL de portada es demasiado larga."
    end
    if not IsValidCoverURL(cover) then
        return false, "La URL de portada debe ser http(s) y terminar en .png, .jpg, .jpeg o .webp."
    end
    return true
end

-- NUEVO: comprueba y aplica el cooldown anti-flood de envío/edición de libros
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

    local ok, reason = ValidateBookData(title, category, content, cover)
    if not ok then
        if DarkRP then DarkRP.notify(ply, 1, 4, reason) end
        return
    end

    -- NUEVO: límite de libros "activos" (Borrador, Pendiente o Devuelto) por autor.
    -- Los ya Publicados (estado 2) no cuentan, así que esto no limita cuánto puede
    -- publicar un escritor a lo largo del tiempo, solo evita que acumule spam sin revisar.
    local steamidCheck = sql.SQLStr(ply:SteamID())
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
    local bookID = net.ReadInt(16)
    local title = net.ReadString()
    local category = net.ReadString()
    local content = net.ReadString()
    local cover = net.ReadString()

    if not CheckSubmitCooldown(ply) then return end

    local ok, reason = ValidateBookData(title, category, content, cover)
    if not ok then
        if DarkRP then DarkRP.notify(ply, 1, 4, reason) end
        return
    end

    local steamidRaw = sql.SQLStr(ply:SteamID())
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

    local bookID = net.ReadInt(16)
    local newStatus = net.ReadInt(4)
    local reason = net.ReadString()

    -- NUEVO: solo se permite aprobar (2) o devolver (3) un libro. Cualquier otro
    -- valor (incluido spam de un cliente modificado) se ignora.
    if newStatus ~= 2 and newStatus ~= 3 then return end

    -- NUEVO: el libro debe existir y estar realmente en estado "Pendiente" (1).
    -- Esto evita que se pueda "revisar" un libro ya publicado, en borrador o devuelto.
    local check = sql.Query("SELECT status, title, author_steamid FROM shinobi_books WHERE id = " .. bookID)
    if not check or not check[1] then return end
    if tonumber(check[1].status) ~= 1 then return end

    local bookTitle = check[1].title
    local authorSteamID = check[1].author_steamid

    local escapedReason = sql.SQLStr(reason)
    sql.Query("UPDATE shinobi_books SET status = " .. newStatus .. ", reject_reason = " .. escapedReason .. " WHERE id = " .. bookID)

    -- NUEVO: avisamos al autor si está conectado, para que no tenga que entrar a
    -- revisar "Mis Libros" a ciegas cada vez que quiera saber si se lo aprobaron.
    local author = player.GetBySteamID and player.GetBySteamID(authorSteamID) or nil
    if IsValid(author) then
        if newStatus == 2 then
            if DarkRP then
                DarkRP.notify(author, 0, 6, "¡Tu libro '" .. bookTitle .. "' fue aprobado y publicado!")
            else
                author:ChatPrint("[Biblioteca] ¡Tu libro '" .. bookTitle .. "' fue aprobado y publicado!")
            end
        elseif newStatus == 3 then
            if DarkRP then
                DarkRP.notify(author, 1, 6, "Tu libro '" .. bookTitle .. "' fue devuelto. Motivo: " .. reason)
            else
                author:ChatPrint("[Biblioteca] Tu libro '" .. bookTitle .. "' fue devuelto. Motivo: " .. reason)
            end
        end
    end
end)

net.Receive("Library_RateBook", function(len, ply)
    local bookID = net.ReadInt(16)
    local rating = net.ReadInt(4)

    -- NUEVO: la puntuación solo puede ser un valor entre 1 y 5 (los únicos que
    -- ofrece la UI). Rechazamos cualquier otro valor que mande un cliente modificado.
    if rating < 1 or rating > 5 then return end

    -- NUEVO: solo se puede valorar un libro que exista y esté publicado (estado 2).
    local bookCheck = sql.Query("SELECT status FROM shinobi_books WHERE id = " .. bookID)
    if not bookCheck or not bookCheck[1] then return end
    if tonumber(bookCheck[1].status) ~= 2 then return end

    local steamid = sql.SQLStr(ply:SteamID())
    local check = sql.Query("SELECT * FROM shinobi_ratings WHERE book_id = " .. bookID .. " AND steamid = " .. steamid)
    if check and check[1] then return end
    sql.Query(string.format("INSERT INTO shinobi_ratings (book_id, steamid, rating) VALUES (%d, %s, %d)", bookID, steamid, rating))
end)

-- ==========================================
-- SISTEMA DE ADMINISTRACIÓN
-- ==========================================
-- NUEVO: comprueba si el jugador es uno de los dueños configurados del addon,
-- aceptando tanto STEAM_0:X:XXXXXXXX como el SteamID64 de 17 dígitos.
-- Si Library.Config.OwnerSteamIDs está vacía (por defecto), nadie tiene acceso por esta vía.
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
    -- Solo el dueño configurado (por SteamID) y que ya haya desbloqueado la sesión puede borrar
    if not IsLibraryOwner(ply) or not ply.LibraryAdminUnlocked then return end
    
    local bookID = net.ReadInt(16)
    
    sql.Query("DELETE FROM shinobi_books WHERE id = " .. bookID)
    sql.Query("DELETE FROM shinobi_ratings WHERE book_id = " .. bookID) -- Borramos también sus valoraciones
    
    if DarkRP then DarkRP.notify(ply, 0, 5, "Libro eliminado permanentemente de la base de datos.") end
end)

-- NUEVO: comprueba y aplica el cooldown anti-flood al abrir la biblioteca (uso del NPC).
-- Evita que spamear +use dispare una consulta SQL y un net.WriteTable por cada golpe.
local function CheckOpenCooldown(ply)
    local nextAllowed = ply.NextLibraryOpen or 0
    if CurTime() < nextAllowed then return false end
    ply.NextLibraryOpen = CurTime() + (Library.Config.OpenCooldown or 2)
    return true
end

function Library.SendBooksToClient(ply)
    if not CheckOpenCooldown(ply) then return end

    -- Solo el dueño configurado (por SteamID) recibe TODA la base de datos para moderarla
    local query = ""
    if IsLibraryOwner(ply) then
        query = "SELECT b.*, (SELECT AVG(rating) FROM shinobi_ratings WHERE book_id = b.id) as avg_rating FROM shinobi_books b"
    else
        query = "SELECT b.*, (SELECT AVG(rating) FROM shinobi_ratings WHERE book_id = b.id) as avg_rating FROM shinobi_books b WHERE b.status = 2"
        if CanReview(ply) then query = query .. " OR b.status = 1" end
        query = query .. " OR b.author_steamid = " .. sql.SQLStr(ply:SteamID())
    end

    local books = sql.Query(query) or {}
    net.Start("Library_SendBooksClient")
    net.WriteTable(books)
    net.Send(ply)
end