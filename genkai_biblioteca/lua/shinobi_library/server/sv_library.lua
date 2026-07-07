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
util.AddNetworkString("Library_AddView") -- Añadido mensaje de vistas
util.AddNetworkString("Library_ToggleBan") -- NUEVO: Baneo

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

    -- Columna de visitas
    local colCheckViews = sql.Query("SELECT views FROM shinobi_books LIMIT 1")
    if colCheckViews == false then sql.Query("ALTER TABLE shinobi_books ADD COLUMN views INTEGER DEFAULT 0") end

    -- NUEVO: migración para instalaciones existentes que no tenían las columnas de
    -- revisor. Sin esto, la pestaña Admin mostraba siempre "N/A" en Revisor/SteamID
    -- Revisor porque las columnas ni existían en la tabla.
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

    -- NUEVO: Tabla de baneos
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

local function IsValidCoverURL(url)
    if url == "" then return true end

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
        return false, "El contenido supera el límite de " .. Library.Config.MaxContentLength .. " caracteres."
    end
    if string.len(cover) > Library.Config.MaxCoverURLLength then
        return false, "La URL de portada es demasiado larga."
    end
    if not IsValidCoverURL(cover) then
        return false, "La URL de portada debe ser http(s) y terminar en .png, .jpg, .jpeg o .webp."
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

    -- NUEVO: Comprobar baneo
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
    local bookID = net.ReadInt(16)
    local title = net.ReadString()
    local category = net.ReadString()
    local content = net.ReadString()
    local cover = net.ReadString()

    if not CheckSubmitCooldown(ply) then return end

    -- NUEVO: Comprobar baneo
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

    local bookID = net.ReadInt(16)
    local newStatus = net.ReadInt(4)
    local reason = net.ReadString()

    if newStatus ~= 2 and newStatus ~= 3 then return end

    local check = sql.Query("SELECT status, title, author_steamid FROM shinobi_books WHERE id = " .. bookID)
    if not check or not check[1] then return end
    if tonumber(check[1].status) ~= 1 then return end

    local bookTitle = check[1].title
    local authorSteamID = check[1].author_steamid

    local escapedReason = sql.SQLStr(reason)
    -- NUEVO: guardamos quién revisó el libro (SteamID y nombre) para que la
    -- pestaña Admin pueda mostrarlo y permitir abrir su perfil de Steam.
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
    local bookID = net.ReadInt(16)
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
    
    local bookID = net.ReadInt(16)
    
    sql.Query("DELETE FROM shinobi_books WHERE id = " .. bookID)
    sql.Query("DELETE FROM shinobi_ratings WHERE book_id = " .. bookID)
    
    if DarkRP then DarkRP.notify(ply, 0, 5, "Libro eliminado permanentemente de la base de datos.") end
end)

-- NUEVO: Sistema de Baneos del servidor
net.Receive("Library_ToggleBan", function(len, ply)
    if not IsLibraryOwner(ply) or not ply.LibraryAdminUnlocked then return end
    
    local targetSteamID = net.ReadString()
    local banState = net.ReadBool() -- true para banear, false para desbanear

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

function Library.SendBooksToClient(ply)
    if not CheckOpenCooldown(ply) then return end

    -- NUEVO: Verificar baneo al abrir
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
    net.Start("Library_SendBooksClient")
    net.WriteTable(books)
    net.WriteBool(isBanned) -- Enviamos el estado
    net.Send(ply)
end

-- ==========================================
-- SISTEMA DE VISITAS (Con Anti-Spam por sesión)
-- ==========================================
Library.SessionViews = Library.SessionViews or {}

net.Receive("Library_AddView", function(len, ply)
    local bookID = net.ReadInt(16)
    local steamID = ply:SteamID()

    Library.SessionViews[steamID] = Library.SessionViews[steamID] or {}

    if Library.SessionViews[steamID][bookID] then return end
    Library.SessionViews[steamID][bookID] = true

    local check = sql.Query("SELECT status FROM shinobi_books WHERE id = " .. bookID)
    if check and check[1] and tonumber(check[1].status) == 2 then
        sql.Query("UPDATE shinobi_books SET views = COALESCE(views, 0) + 1 WHERE id = " .. bookID)
    end
end)