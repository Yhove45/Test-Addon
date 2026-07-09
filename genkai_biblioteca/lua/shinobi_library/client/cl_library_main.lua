Library = Library or {}
Library.Config = Library.Config or {}

-- Tamaño por defecto de la ventana del lector (Library.OpenBookReader),
-- expuesto como config para que otras partes (como el contador de páginas
-- del editor) puedan calcular la MISMA paginación que verá un jugador.
Library.Config.ReaderDefaultWidth = Library.Config.ReaderDefaultWidth or 800
Library.Config.ReaderDefaultHeight = Library.Config.ReaderDefaultHeight or 600

-- ==========================================
-- 1. PALETA DE COLORES GENKAI
-- ==========================================
Library.UIColors = {
    bg = Color(10, 9, 7, 245),
    panel = Color(18, 17, 15, 255),
    header = Color(10, 9, 7, 255),
    text = Color(244, 228, 188, 255),
    outline = Color(212, 175, 55, 255),
    gold = Color(212, 175, 55, 255)
}

-- ==========================================
-- 2. FUENTES GENKAI
-- FIX #8: "Genkai_SmallBold" estaba definida aquí a tamaño 16 y luego
-- cl_tab_catalog.lua la REDEFINÍA a tamaño 14, pisando esta según el
-- orden de carga (toda la UI acababa en 14). Ahora esta es la ÚNICA
-- definición de Genkai_SmallBold (16); el catálogo usa su propia
-- fuente pequeña "Genkai_Tiny" (14).
-- ==========================================
surface.CreateFont("Genkai_Title", { font = "Noto Serif JP", size = 32, weight = 700, extended = true, antialias = true })
surface.CreateFont("Genkai_Header", { font = "Noto Sans", size = 24, weight = 900, extended = true, antialias = true })
surface.CreateFont("Genkai_Text", { font = "Noto Sans", size = 18, weight = 400, extended = true, antialias = true })
surface.CreateFont("Genkai_TextBold", { font = "Noto Sans", size = 18, weight = 700, extended = true, antialias = true })
surface.CreateFont("Genkai_Reader", { font = "Noto Sans", size = 22, weight = 400, extended = true, antialias = true })
surface.CreateFont("Genkai_SmallBold", { font = "Noto Sans", size = 16, weight = 700, extended = true, antialias = true })

-- Fuentes usadas por el parser BBCode del lector.
surface.CreateFont("Genkai_ReaderBold", { font = "Noto Sans", size = 22, weight = 700, extended = true, antialias = true })
surface.CreateFont("Genkai_ReaderItalic", { font = "Noto Sans", size = 22, weight = 400, italic = true, extended = true, antialias = true })
surface.CreateFont("Genkai_ReaderUnderline", { font = "Noto Sans", size = 22, weight = 400, underline = true, extended = true, antialias = true })

-- ==========================================
-- FIX #7: helpers UTF-8 compartidos.
-- string.sub / string.len trabajan en BYTES. En español, un carácter
-- acentuado ocupa 2 bytes: cortar por bytes puede partir un carácter a
-- la mitad y mostrar texto corrupto (�). Estos helpers cortan siempre
-- en límites de carácter válidos.
-- ==========================================
function Library.UTF8Len(s)
    return utf8.len(s or "") or string.len(s or "")
end

-- Recorta "s" a como máximo maxChars CARACTERES, sin partir ninguno.
function Library.UTF8Truncate(s, maxChars)
    s = s or ""
    local n = utf8.len(s)
    if not n then return string.sub(s, 1, maxChars) end -- string inválido: fallback
    if n <= maxChars then return s end
    local offset = utf8.offset(s, maxChars + 1)
    return string.sub(s, 1, offset - 1)
end

-- Devuelve la longitud EN BYTES del prefijo de "s" que contiene nChars
-- caracteres (para usar con string.sub de forma segura).
function Library.UTF8PrefixBytes(s, nChars)
    s = s or ""
    if not utf8.len(s) then return math.min(nChars, string.len(s)) end
    local offset = utf8.offset(s, nChars + 1)
    return offset and (offset - 1) or string.len(s)
end

function Library.StyleFrameChrome(frame, titleFont)
    if not IsValid(frame) then return end

    if frame.lblTitle then
        frame.lblTitle:SetFont(titleFont or "Genkai_TextBold")
        frame.lblTitle:SetTextColor(Library.UIColors.gold)
    end

    if IsValid(frame.btnMinim) then
        frame.btnMinim:SetVisible(false)
        frame.btnMinim:SetEnabled(false)
    end
    if IsValid(frame.btnMaxim) then
        frame.btnMaxim:SetVisible(false)
        frame.btnMaxim:SetEnabled(false)
    end

    if frame.btnClose then
        frame.btnClose.Paint = function(self, w, h)
            local hovered = self:IsHovered()
            local bg = hovered and Color(120, 35, 30, 255) or Color(0, 0, 0, 0)
            draw.RoundedBox(4, 2, 2, w - 4, h - 4, bg)

            surface.SetDrawColor(hovered and Color(255, 255, 255, 255) or Library.UIColors.gold)
            surface.DrawLine(w / 2 - 5, h / 2 - 5, w / 2 + 5, h / 2 + 5)
            surface.DrawLine(w / 2 + 5, h / 2 - 5, w / 2 - 5, h / 2 + 5)
        end
    end
end

-- ==========================================
-- 2.1 HELPERS DE ESTILO GENKAI
-- ==========================================

function Library.StyleTextEntry(entry)
    if not IsValid(entry) then return end

    entry:SetFont("Genkai_Text")
    entry:SetCursorColor(Library.UIColors.gold)
    entry:SetTextColor(Library.UIColors.text)
    entry:SetDrawBackground(false)

    entry.Paint = function(self, w, h)
        local bg = self:HasFocus() and Color(35, 33, 28, 255) or Library.UIColors.panel
        draw.RoundedBox(4, 0, 0, w, h, bg)

        surface.SetDrawColor(self:HasFocus() and Library.UIColors.gold or Color(60, 55, 45, 255))
        surface.DrawOutlinedRect(0, 0, w, h)

        self:DrawTextEntryText(Library.UIColors.text, Library.UIColors.gold, Color(255, 255, 255))

        if self:GetValue() == "" and not self:HasFocus() and (self:GetPlaceholderText() or "") ~= "" then
            local tall = self:GetTall()
            local isMultiline = tall > 30
            draw.SimpleText(
                self:GetPlaceholderText(),
                "Genkai_Text",
                8,
                isMultiline and 8 or (h / 2),
                Color(120, 110, 90),
                TEXT_ALIGN_LEFT,
                isMultiline and TEXT_ALIGN_TOP or TEXT_ALIGN_CENTER
            )
        end
    end
end

function Library.StyleButton(btn, kind)
    if not IsValid(btn) then return end
    kind = kind or "gold"

    btn:SetFont("Genkai_TextBold")

    local textCol = (kind == "gold") and Color(10, 9, 7) or Color(244, 228, 188)
    btn:SetTextColor(textCol)

    btn.Paint = function(self, w, h)
        local base, hover = Library.UIColors.gold, Color(255, 255, 255)

        if kind == "danger" then
            base, hover = Color(80, 20, 20), Color(150, 40, 40)
        elseif kind == "success" then
            base, hover = Color(20, 80, 30), Color(40, 150, 60)
        elseif kind == "ghost" then
            base, hover = Color(30, 30, 30), Color(45, 45, 45)
        end

        local col = self:IsHovered() and hover or base
        draw.RoundedBox(6, 0, 0, w, h, col)

        if self:IsDown() then
            draw.RoundedBox(6, 0, 0, w, h, Color(0, 0, 0, 40))
        end

        surface.SetDrawColor(Library.UIColors.outline.r, Library.UIColors.outline.g, Library.UIColors.outline.b, 40)
        surface.DrawOutlinedRect(0, 0, w, h)
    end
end

function Library.StyleListView(listView, emptyText)
    if not IsValid(listView) then return end

    listView.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Library.UIColors.panel)
        surface.SetDrawColor(Library.UIColors.outline)
        surface.DrawOutlinedRect(0, 0, w, h)

        if emptyText and emptyText ~= "" then
            local lines = self.GetLines and self:GetLines() or nil
            local hasRows = lines and table.Count(lines) > 0
            if not hasRows then
                draw.SimpleText(emptyText, "Genkai_TextBold", w / 2, h / 2, Color(120, 110, 95), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end
    end

    local vbar = listView.VBar
    if IsValid(vbar) then
        vbar:SetHideButtons(true)
        vbar.Paint = function(self, w, h) draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.panel) end
        vbar.btnGrip.Paint = function(self, w, h)
            local clr = self:IsHovered() and Library.UIColors.gold or Color(212, 175, 55, 100)
            draw.RoundedBox(4, 4, 0, w - 8, h, clr)
        end
        vbar.btnUp.Paint = function() return true end
        vbar.btnDown.Paint = function() return true end
    end

    for _, column in pairs(listView.Columns or {}) do
        if IsValid(column) then
            column.Paint = function() return true end

            local btn = column.Header
            if IsValid(btn) then
                btn:SetFont("Genkai_SmallBold")
                btn:SetTextColor(Library.UIColors.gold)
                btn.Paint = function(self, w, h)
                    draw.RoundedBox(0, 0, 0, w, h, Color(25, 24, 20, 255))
                    surface.SetDrawColor(Library.UIColors.outline)
                    surface.DrawLine(0, h - 1, w, h - 1)
                end
            end
        end
    end
end

function Library.StyleScrollbar(panel)
    if not IsValid(panel) then return end

    local vbar = panel:GetVBar()
    if not IsValid(vbar) then return end

    vbar:SetHideButtons(true)

    vbar.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.panel)
    end

    vbar.btnGrip.Paint = function(self, w, h)
        local hover = self:IsHovered()
        local clr = hover and Library.UIColors.gold or Color(212, 175, 55, 100)
        draw.RoundedBox(4, 4, 0, w - 8, h, clr)
    end

    vbar.btnUp.Paint = function() return true end
    vbar.btnDown.Paint = function() return true end
end

function Library.StyleListViewLine(line)
    if not IsValid(line) then return end

    line.Paint = function(self, w, h)
        local isSelected = self.GetSelected and self:GetSelected()
        local isAlt = self.GetAltLine and self:GetAltLine()

        local bg
        if isSelected then
            bg = Color(212, 175, 55, 45)
        elseif isAlt then
            bg = Color(30, 28, 24, 255)
        else
            bg = Color(16, 15, 13, 255)
        end
        draw.RoundedBox(0, 0, 0, w, h, bg)

        if self:IsHovered() and not isSelected then
            draw.RoundedBox(0, 0, 0, w, h, Color(212, 175, 55, 18))
        end

        if isSelected then
            draw.RoundedBox(0, 2, 2, 3, h - 4, Library.UIColors.gold)
        end

        surface.SetDrawColor(35, 33, 28, 255)
        surface.DrawLine(0, h - 1, w, h - 1)
    end

    for _, lbl in pairs(line.Columns or {}) do
        if IsValid(lbl) then
            lbl:SetFont("Genkai_Text")
            lbl:SetTextColor(Library.UIColors.text)
        end
    end
end

function Library.GetBookStatusInfo(status)
    status = tonumber(status)
    if status == 0 then return "Borrador", Color(210, 200, 120)
    elseif status == 1 then return "Pendiente", Color(130, 180, 255)
    elseif status == 2 then return "Publicado", Color(120, 220, 130)
    elseif status == 3 then return "Devuelto", Color(230, 110, 100)
    end
    return "Desconocido", Color(150, 150, 150)
end

function Library.CanReviewClient(ply)
    if Library.Config.AdminOverride and ply:IsSuperAdmin() then return true end
    local jobName = team.GetName(ply:Team())
    for _, job in pairs(Library.Config.ReviewerJobs or {}) do
        if jobName == job then return true end
    end
    return false
end

-- DEPRECADO: paginación antigua por cantidad de caracteres. Se mantiene
-- por compatibilidad, pero el lector real usa el sistema de bloques de
-- más abajo. FIX #7: ahora corta por CARACTERES UTF-8, no por bytes.
function Library.CreatePages(text, limit)
    local pages = {}
    text = text or ""
    while Library.UTF8Len(text) > 0 do
        if Library.UTF8Len(text) <= limit then
            table.insert(pages, text)
            text = ""
        else
            local cutBytes = Library.UTF8PrefixBytes(text, limit)
            local chunk = string.sub(text, 1, cutBytes)
            -- El espacio es ASCII (1 byte), así que buscar/cortar alrededor
            -- de él por bytes no puede partir un carácter multibyte.
            local lastSpace = string.find(string.reverse(chunk), " ", 1, true)
            if lastSpace and lastSpace < cutBytes then
                chunk = string.sub(text, 1, cutBytes - lastSpace)
                text = string.sub(text, cutBytes - lastSpace + 2)
            else
                text = string.sub(text, cutBytes + 1)
            end
            table.insert(pages, chunk)
        end
    end
    if #pages == 0 then table.insert(pages, "Página en blanco.") end
    return pages
end

function Library.LoadWebImage(imgPanel, url)
    if not url or url == "" then
        imgPanel:SetImage("materials/gui/noicon.png")
        return
    end

    local safeName = util.CRC(url)
    local filepath = "shinobi_covers/" .. safeName .. ".png"

    if not file.Exists("shinobi_covers", "DATA") then file.CreateDir("shinobi_covers") end

    if file.Exists(filepath, "DATA") then
        imgPanel:SetMaterial(Material("data/" .. filepath, "smooth noclamp"))
    else
        imgPanel:SetImage("materials/gui/noicon.png")
        http.Fetch(url, function(body, len, head, code)
            if code == 200 and IsValid(imgPanel) then
                file.Write(filepath, body)
                imgPanel:SetMaterial(Material("data/" .. filepath, "smooth noclamp"))
            end
        end)
    end
end

-- ==========================================
-- SISTEMA DE PAGINACIÓN POR BLOQUES
-- ==========================================

local function Library_ApplyInlineTags(text)
    text = string.gsub(text, "%[b%](.-)%[/b%]", "<font=Genkai_ReaderBold>%1</font>")
    text = string.gsub(text, "%[i%](.-)%[/i%]", "<font=Genkai_ReaderItalic>%1</font>")
    text = string.gsub(text, "%[u%](.-)%[/u%]", "<font=Genkai_ReaderUnderline>%1</font>")
    text = string.gsub(text, "%[color=(#%x+)%](.-)%[/color%]", function(hex, txt)
        local r = tonumber(string.sub(hex, 2, 3), 16) or 255
        local g = tonumber(string.sub(hex, 4, 5), 16) or 255
        local b = tonumber(string.sub(hex, 6, 7), 16) or 255
        return string.format("<colour=%d,%d,%d,255>%s</colour>", r, g, b, txt)
    end)
    return text
end

-- Construye la lista de bloques del libro COMPLETO (no de una sola página).
function Library.BuildBookBlocks(rawText, wrapWidth, maxHeight)
    rawText = rawText or ""

    -- ==========================================
    -- FIX #3: escape de markup CENTRALIZADO aquí.
    -- Antes, el escape de "<" y ">" solo lo hacía la vista previa del
    -- editor; cuando un jugador leía un libro publicado desde el
    -- catálogo, el contenido crudo llegaba a markup.Parse sin escapar,
    -- así que un autor podía escribir literalmente <font=Genkai_Title>
    -- o <colour=...> y manipular/romper el render en el cliente de
    -- todos los lectores. Al escapar SIEMPRE en este punto (el único
    -- lugar donde el contenido entra al parser), cualquier ruta de
    -- lectura queda protegida: catálogo, revisión, mis libros y las
    -- vistas previas.
    -- ==========================================
    rawText = string.Replace(rawText, "<", "＜")
    rawText = string.Replace(rawText, ">", "＞")

    wrapWidth = math.max(wrapWidth or 400, 100)
    maxHeight = math.max(maxHeight or 300, 100)

    local blocks = {}

    -- Busca el prefijo MÁS GRANDE de "segment" cuya altura renderizada
    -- todavía entra en maxHeight.
    -- FIX #7: la búsqueda binaria ahora itera sobre CARACTERES UTF-8 y
    -- devuelve la longitud del corte EN BYTES alineada a un límite de
    -- carácter, para que string.sub nunca parta un acento/kanji.
    local function FindFittingPrefixBytes(segment)
        local totalChars = Library.UTF8Len(segment)
        local lo, hi, bestChars = 1, totalChars, 1

        while lo <= hi do
            local mid = math.floor((lo + hi) / 2)
            local midBytes = Library.UTF8PrefixBytes(segment, mid)
            local candidate = Library_ApplyInlineTags(string.sub(segment, 1, midBytes))
            local parsed = markup.Parse("<font=Genkai_Reader><colour=244,228,188,255>" .. candidate .. "</colour></font>", wrapWidth)
            local h = parsed and (parsed:GetHeight() + 8) or 0
            if h <= maxHeight then
                bestChars = mid
                lo = mid + 1
            else
                hi = mid - 1
            end
        end

        return math.max(Library.UTF8PrefixBytes(segment, bestChars), 1)
    end

    local function addParagraph(segment, align)
        segment = string.Trim(segment or "")
        if segment == "" then return end

        local bbText = Library_ApplyInlineTags(segment)
        local parsed = markup.Parse("<font=Genkai_Reader><colour=244,228,188,255>" .. bbText .. "</colour></font>", wrapWidth)
        if not parsed then return end

        local h = parsed:GetHeight() + 8

        if h <= maxHeight then
            table.insert(blocks, { type = "text", markup = parsed, height = h, align = align or "left" })
            return
        end

        -- El párrafo por sí solo no entra en una página: lo vamos llenando
        -- en bloques del tamaño MÁXIMO que sí entra. "cut" está en bytes,
        -- pero siempre alineado a un límite de carácter UTF-8 (FIX #7).
        local remaining = segment
        while string.len(remaining) > 0 do
            local cut = FindFittingPrefixBytes(remaining)
            if cut < string.len(remaining) then
                -- El espacio es ASCII: buscar el último espacio por bytes es
                -- seguro y el nuevo corte sigue cayendo en límite de carácter.
                local lastSpace = string.find(string.reverse(string.sub(remaining, 1, cut)), " ", 1, true)
                if lastSpace and lastSpace < (cut - 10) then
                    cut = cut - lastSpace
                end
            end

            local prefix = string.sub(remaining, 1, cut)
            local prefixBB = Library_ApplyInlineTags(prefix)
            local prefixParsed = markup.Parse("<font=Genkai_Reader><colour=244,228,188,255>" .. prefixBB .. "</colour></font>", wrapWidth)
            if prefixParsed then
                table.insert(blocks, { type = "text", markup = prefixParsed, height = prefixParsed:GetHeight() + 8, align = align or "left" })
            end

            remaining = string.sub(remaining, cut + 1)
        end
    end

    local function addList(listBody)
        local lines = string.Explode("\n", listBody)
        for _, line in ipairs(lines) do
            local cleanLine = string.Trim(line)
            if cleanLine ~= "" then
                local liText = Library_ApplyInlineTags(cleanLine)
                local parsed = markup.Parse("<font=Genkai_Reader><colour=244,228,188,255> • " .. liText .. "</colour></font>", wrapWidth - 40)
                if parsed then
                    table.insert(blocks, { type = "listitem", markup = parsed, height = parsed:GetHeight() + 4 })
                end
            end
        end
    end

    local pointer = 1
    while pointer <= string.len(rawText) do
        local imgStart, imgEnd, imgUrl = string.find(rawText, "%[img%](.-)%[/img%]", pointer)
        local listStart, listEnd, listBody = string.find(rawText, "%[list%](.-)%[/list%]", pointer)
        local h1Start, h1End, h1Body = string.find(rawText, "%[h1%](.-)%[/h1%]", pointer)
        local h2Start, h2End, h2Body = string.find(rawText, "%[h2%](.-)%[/h2%]", pointer)
        local alignStart, alignEnd, alignVal, alignBody = string.find(rawText, "%[align=(%a+)%](.-)%[/align%]", pointer)

        local nextTagStart, tagType, tEnd, tBody, tExtra = math.huge, nil, nil, nil, nil

        if imgStart and imgStart < nextTagStart then nextTagStart, tagType, tEnd, tBody = imgStart, "img", imgEnd, imgUrl end
        if listStart and listStart < nextTagStart then nextTagStart, tagType, tEnd, tBody = listStart, "list", listEnd, listBody end
        if h1Start and h1Start < nextTagStart then nextTagStart, tagType, tEnd, tBody = h1Start, "h1", h1End, h1Body end
        if h2Start and h2Start < nextTagStart then nextTagStart, tagType, tEnd, tBody = h2Start, "h2", h2End, h2Body end
        if alignStart and alignStart < nextTagStart then nextTagStart, tagType, tEnd, tBody, tExtra = alignStart, "align", alignEnd, alignBody, alignVal end

        if nextTagStart > pointer then
            local segment = string.sub(rawText, pointer, nextTagStart == math.huge and string.len(rawText) or (nextTagStart - 1))
            addParagraph(segment, "left")
            if nextTagStart == math.huge then break end
        end

        if tagType == "img" then
            table.insert(blocks, { type = "img", url = tBody, height = 225 })
        elseif tagType == "h1" then
            table.insert(blocks, { type = "header", text = tBody, font = "Genkai_Header", height = 46 })
        elseif tagType == "h2" then
            table.insert(blocks, { type = "header", text = tBody, font = "Genkai_TextBold", height = 38 })
        elseif tagType == "align" then
            addParagraph(tBody, tExtra)
        elseif tagType == "list" then
            addList(tBody)
        end

        pointer = tEnd + 1
    end

    if #blocks == 0 then
        local parsed = markup.Parse("<font=Genkai_Reader><colour=244,228,188,255>Página en blanco.</colour></font>", wrapWidth)
        table.insert(blocks, { type = "text", markup = parsed, height = parsed:GetHeight() + 8, align = "left" })
    end

    return blocks
end

-- Reparte los bloques en páginas que quepan en maxHeight.
function Library.PaginateBlocks(blocks, maxHeight)
    maxHeight = math.max(maxHeight or 300, 100)

    local pages = {}
    local current = {}
    local currentHeight = 0

    for _, blk in ipairs(blocks) do
        if #current > 0 and (currentHeight + blk.height) > maxHeight then
            table.insert(pages, current)
            current = {}
            currentHeight = 0
        end
        table.insert(current, blk)
        currentHeight = currentHeight + blk.height
    end

    if #current > 0 then table.insert(pages, current) end
    if #pages == 0 then table.insert(pages, {}) end

    return pages
end

-- ==========================================
-- FIX #10: contador de páginas REAL compartido.
-- Las tarjetas del catálogo estimaban páginas con math.ceil(len/900),
-- que es exactamente el sistema viejo por caracteres y no coincidía
-- con lo que veía el jugador al abrir el libro. Esta función calcula
-- el número de páginas con el MISMO sistema de bloques del lector,
-- usando el tamaño por defecto de la ventana, y lo cachea por libro
-- (id + longitud del contenido) porque markup.Parse es caro y el
-- catálogo puede tener muchas tarjetas.
-- ==========================================
Library.PageCountCache = Library.PageCountCache or {}

function Library.GetRealPageCount(book)
    book = book or {}
    local content = book.content or ""
    local cacheKey = tostring(book.id or "?") .. "_" .. string.len(content)

    if Library.PageCountCache[cacheKey] then
        return Library.PageCountCache[cacheKey]
    end

    local wrapWidth = math.max((Library.Config.ReaderDefaultWidth or 800) - 280, 200)
    local maxContentHeight = math.max((Library.Config.ReaderDefaultHeight or 600) - 180, 150)

    local blocks = Library.BuildBookBlocks(content, wrapWidth, maxContentHeight)
    local pages = Library.PaginateBlocks(blocks, maxContentHeight)

    Library.PageCountCache[cacheKey] = #pages
    return #pages
end

-- Renderiza una página (lista de bloques ya parseados) dentro de un
-- DScrollPanel.
function Library.RenderBlocksToCanvas(canvas, blockList)
    if not IsValid(canvas) then return end
    canvas:Clear()

    for _, blk in ipairs(blockList or {}) do
        if blk.type == "text" then
            local align = blk.align or "left"
            local pnl = canvas:Add("DPanel")
            pnl:Dock(TOP)
            pnl:DockMargin(0, 0, 0, 8)
            pnl:SetTall(blk.markup:GetHeight())
            pnl.Paint = function(self, w, h)
                local x, alignEnum = 0, TEXT_ALIGN_LEFT
                if align == "center" then x = w / 2; alignEnum = TEXT_ALIGN_CENTER end
                if align == "right" then x = w; alignEnum = TEXT_ALIGN_RIGHT end
                blk.markup:Draw(x, 0, alignEnum, TEXT_ALIGN_TOP)
            end
        elseif blk.type == "img" then
            local img = canvas:Add("DImage")
            img:Dock(TOP)
            img:SetTall(200)
            img:DockMargin(20, 10, 20, 15)
            Library.LoadWebImage(img, blk.url)
        elseif blk.type == "header" then
            local h = canvas:Add("DLabel")
            h:SetText(blk.text)
            h:SetFont(blk.font)
            h:SetTextColor(Library.UIColors.gold)
            h:Dock(TOP)
            h:DockMargin(0, 10, 0, 8)
            h:SizeToContents()
        elseif blk.type == "listitem" then
            local li = canvas:Add("DPanel")
            li:Dock(TOP)
            li:DockMargin(15, 2, 0, 2)
            li:SetTall(blk.markup:GetHeight())
            li.Paint = function(self, w, h)
                blk.markup:Draw(0, 0, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            end
        end
    end
end

function Library.OpenBookReader(opts)
    opts = opts or {}
    local book = opts.book or {}
    local width = opts.width or Library.Config.ReaderDefaultWidth or 800
    local height = opts.height or Library.Config.ReaderDefaultHeight or 600

    local rFrame = vgui.Create("DFrame")
    rFrame:SetSize(width, height)
    rFrame:Center()
    rFrame:SetTitle((opts.windowPrefix or "Leyendo") .. ": " .. (book.title or ""))
    rFrame:MakePopup()
    rFrame.Paint = function(self, w, h) draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.bg) end
    Library.StyleFrameChrome(rFrame, "Genkai_TextBold")

    local leftPanel = vgui.Create("DPanel", rFrame)
    leftPanel:Dock(LEFT)
    leftPanel:SetWide(220)
    leftPanel:DockMargin(5, 5, 5, 5)
    leftPanel.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.panel)
        surface.SetDrawColor(Library.UIColors.outline)
        surface.DrawOutlinedRect(0, 0, w, h)
    end

    local cover = vgui.Create("DImage", leftPanel)
    cover:Dock(TOP)
    cover:SetTall(200)
    cover:DockMargin(10, 10, 10, 10)
    Library.LoadWebImage(cover, book.cover_url)

    local infoLabel = vgui.Create("DLabel", leftPanel)
    infoLabel:Dock(FILL)
    infoLabel:DockMargin(10, 10, 10, 10)
    infoLabel:SetContentAlignment(7)
    infoLabel:SetWrap(true)
    infoLabel:SetFont("Genkai_Text")
    infoLabel:SetTextColor(Library.UIColors.text)
    infoLabel:SetText(opts.infoText or ("Autor: " .. (book.author_name or "")))

    if opts.buildLeftExtra then
        opts.buildLeftExtra(leftPanel)
    end

    local rightContainer = vgui.Create("DPanel", rFrame)
    rightContainer:Dock(FILL)
    rightContainer:DockMargin(0, 5, 5, 5)
    rightContainer.Paint = function() end

    if opts.buildBottomActions then
        opts.buildBottomActions(rightContainer, rFrame)
    end

    local rightPanel = vgui.Create("DPanel", rightContainer)
    rightPanel:Dock(FILL)
    rightPanel.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.panel)
        surface.SetDrawColor(Library.UIColors.outline)
        surface.DrawOutlinedRect(0, 0, w, h)
    end

    local titleMarkup

    local function BuildTitleMarkup()
        local safeTitle = string.Replace(book.title or "", "<", "＜")
        safeTitle = string.Replace(safeTitle, ">", "＞")
        local wrapW = rightPanel:GetWide()
        if wrapW < 10 then wrapW = width - 270 end
        titleMarkup = markup.Parse("<font=Genkai_Title><colour=212,175,55,255><center>" .. safeTitle .. "</center></colour></font>", wrapW)
    end
    BuildTitleMarkup()

    local titleCanvas = vgui.Create("DPanel", rightPanel)
    titleCanvas:Dock(TOP)
    titleCanvas:SetTall(80)
    titleCanvas.Paint = function(self, w, h)
        if titleMarkup then
            titleMarkup:Draw(w / 2, h / 2, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    local wrapWidth = math.max(width - 280, 200)
    local maxContentHeight = math.max(height - 180, 150)

    local pages = {}
    local currentPage = 1

    local function RebuildPages()
        local blocks = Library.BuildBookBlocks(book.content or "", wrapWidth, maxContentHeight)
        pages = Library.PaginateBlocks(blocks, maxContentHeight)
    end
    RebuildPages()

    local contentCanvas = vgui.Create("DScrollPanel", rightPanel)
    contentCanvas:Dock(FILL)
    contentCanvas:DockMargin(20, 10, 20, 10)
    Library.StyleScrollbar(contentCanvas)

    local bottomControls = vgui.Create("DPanel", rightPanel)
    bottomControls:Dock(BOTTOM)
    bottomControls:SetTall(40)
    bottomControls.Paint = function() end

    local btnPrev = vgui.Create("DButton", bottomControls)
    btnPrev:Dock(LEFT)
    btnPrev:SetWide(100)
    btnPrev:SetText("Anterior")
    btnPrev:SetFont("Genkai_TextBold")
    btnPrev:SetTextColor(Library.UIColors.text)
    btnPrev.Paint = function(self, w, h) draw.RoundedBox(4, 0, 0, w, h, Library.UIColors.bg) end

    local btnNext = vgui.Create("DButton", bottomControls)
    btnNext:Dock(RIGHT)
    btnNext:SetWide(100)
    btnNext:SetText("Siguiente")
    btnNext:SetFont("Genkai_TextBold")
    btnNext:SetTextColor(Library.UIColors.text)
    btnNext.Paint = function(self, w, h) draw.RoundedBox(4, 0, 0, w, h, Library.UIColors.bg) end

    local pageIndicator = vgui.Create("DLabel", bottomControls)
    pageIndicator:Dock(FILL)
    pageIndicator:SetContentAlignment(5)
    pageIndicator:SetFont("Genkai_TextBold")
    pageIndicator:SetTextColor(Library.UIColors.gold)

    local function RefreshPageDisplay()
        if currentPage > #pages then currentPage = #pages end
        if currentPage < 1 then currentPage = 1 end
        Library.RenderBlocksToCanvas(contentCanvas, pages[currentPage])
        pageIndicator:SetText("Página " .. currentPage .. " de " .. #pages)
    end
    RefreshPageDisplay()

    btnPrev.DoClick = function()
        if currentPage > 1 then
            currentPage = currentPage - 1
            RefreshPageDisplay()
        end
    end
    btnNext.DoClick = function()
        if currentPage < #pages then
            currentPage = currentPage + 1
            RefreshPageDisplay()
        end
    end

    -- Actualización en vivo sin cerrar la ventana (usada por los editores).
    function rFrame.RefreshBook(newBook, newInfoText)
        if not IsValid(rFrame) then return end

        book = newBook or book

        rFrame:SetTitle((opts.windowPrefix or "Leyendo") .. ": " .. (book.title or ""))

        Library.LoadWebImage(cover, book.cover_url)

        if IsValid(infoLabel) then
            infoLabel:SetText(newInfoText or opts.infoText or ("Autor: " .. (book.author_name or "")))
        end

        BuildTitleMarkup()
        RebuildPages()
        RefreshPageDisplay()
    end

    return rFrame
end

function Library.OpenLibraryMenu(books, isBanned)
    if IsValid(Library.MainFrame) then Library.MainFrame:Remove() end

    Library.MainFrame = vgui.Create("DFrame")
    local frame = Library.MainFrame

    frame:SetSize(1200, 800)
    frame:Center()
    frame:SetTitle("Biblioteca 心惑 Genkai")
    frame:MakePopup()

    frame.btnMaxim:SetVisible(false)
    frame.btnMaxim:SetEnabled(false)
    frame.btnMinim:SetVisible(false)
    frame.btnMinim:SetEnabled(false)

    Library.StyleFrameChrome(frame, "Genkai_Header")

    frame.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.bg)
        draw.RoundedBox(0, 0, 0, w, 25, Library.UIColors.header)
        surface.SetDrawColor(Library.UIColors.outline)
        surface.DrawOutlinedRect(0, 0, w, h)
    end

    local playerInfo = vgui.Create("DLabel", frame)
    playerInfo:SetPos(frame:GetWide() - 380, 4)
    playerInfo:SetSize(320, 20)
    playerInfo:SetContentAlignment(6)
    playerInfo:SetFont("Genkai_TextBold")
    playerInfo:SetTextColor(Library.UIColors.gold)
    playerInfo:SetText(LocalPlayer():Nick() .. " | " .. team.GetName(LocalPlayer():Team()))

    local sheet = vgui.Create("DPropertySheet", frame)
    sheet:Dock(FILL)

    sheet.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Color(0, 0, 0, 0))
    end

    local oldAddSheet = sheet.AddSheet
    sheet.AddSheet = function(self, label, panel, material, NoStretchX, NoStretchY, Tooltip)
        local sheetData = oldAddSheet(self, label, panel, material, NoStretchX, NoStretchY, Tooltip)
        local tab = sheetData.Tab

        tab:SetFont("Genkai_TextBold")
        tab:SizeToContents()
        tab:SetTall(38)
        tab:SetWide(tab:GetWide() + 24)

        tab.Paint = function(s, w, h)
            local isActive = self:GetActiveTab() == s
            local isHovered = s:IsHovered()

            local bgColor = isActive and Color(35, 35, 35) or Color(20, 20, 20)
            if isHovered and not isActive then bgColor = Color(45, 45, 45) end

            draw.RoundedBoxEx(6, 0, 0, w, h, bgColor, true, true, false, false)

            if isActive then
                draw.RoundedBox(0, 0, h - 2, w, 2, Library.UIColors.gold)
            end
        end

        tab.UpdateColours = function(s, skin)
            if self:GetActiveTab() == s then
                s:SetTextColor(Library.UIColors.gold)
            elseif s:IsHovered() then
                s:SetTextColor(Color(255, 255, 255))
            else
                s:SetTextColor(Color(150, 150, 150))
            end
        end

        return sheetData
    end

    Library.InitTabCatalog(sheet, books)
    Library.InitTabWrite(sheet, frame, isBanned)
    Library.InitTabReview(sheet, books, frame)
    Library.InitTabMyBooks(sheet, books, isBanned)
    if Library.InitTabAdmin then Library.InitTabAdmin(sheet, books, frame) end
end

-- ==========================================
-- FIX #1: recepción por CHUNKS comprimidos.
-- El servidor ya no envía net.WriteTable (que reventaba el límite de
-- ~64 KB con 2-3 libros largos); ahora manda el JSON comprimido en
-- fragmentos numerados. Aquí se acumulan, y al llegar el último se
-- reensamblan, se descomprimen y se abre el menú.
-- ==========================================
local booksRxBuffer = {}

net.Receive("Library_SendBooksClient", function()
    local chunkIndex = net.ReadUInt(16)
    local totalChunks = net.ReadUInt(16)
    local isBanned = net.ReadBool()
    local dataLen = net.ReadUInt(32)
    local data = net.ReadData(dataLen)

    -- Si empieza una transmisión nueva, descartamos restos de una anterior
    -- que pudiera haber quedado incompleta.
    if chunkIndex == 1 then booksRxBuffer = {} end
    booksRxBuffer[chunkIndex] = data

    -- ¿Ya llegaron todos los fragmentos?
    for i = 1, totalChunks do
        if not booksRxBuffer[i] then return end
    end

    local parts = {}
    for i = 1, totalChunks do
        parts[i] = booksRxBuffer[i]
    end
    booksRxBuffer = {}

    local json = util.Decompress(table.concat(parts))
    if not json then
        print("[Biblioteca Shinobi] Error: no se pudo descomprimir la lista de libros.")
        return
    end

    local books = util.JSONToTable(json) or {}

    -- FIX #10: los libros pueden haber cambiado; invalidamos la caché de
    -- páginas para que las tarjetas recalculen con el contenido nuevo.
    -- (La clave incluye la longitud del contenido, pero limpiar aquí evita
    -- que la caché crezca sin límite entre aperturas.)
    Library.PageCountCache = {}

    Library.OpenLibraryMenu(books, isBanned)
end)
