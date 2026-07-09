Library = Library or {}
Library.Config = Library.Config or {}

-- NUEVO: tamaño por defecto de la ventana del lector (Library.OpenBookReader),
-- expuesto como config para que otras partes (como el contador de páginas
-- del editor) puedan calcular la MISMA paginación que verá un jugador leyendo
-- el libro desde el catálogo, sin duplicar estos números.
Library.Config.ReaderDefaultWidth = Library.Config.ReaderDefaultWidth or 800
Library.Config.ReaderDefaultHeight = Library.Config.ReaderDefaultHeight or 600

-- ==========================================
-- 1. PALETA DE COLORES GENKAI
-- ==========================================
Library.UIColors = {
    bg = Color(10, 9, 7, 245),          -- Fondo oscuro
    panel = Color(18, 17, 15, 255),     -- Negro de base / paneles
    header = Color(10, 9, 7, 255),      -- Fondo oscuro superior
    text = Color(244, 228, 188, 255),   -- Crema (texto suave)
    outline = Color(212, 175, 55, 255), -- Dorado principal
    gold = Color(212, 175, 55, 255)     -- Dorado puro para detalles
}

-- ==========================================
-- 2. FUENTES GENKAI (Requieren estar en resource/fonts/ si son .ttf)
-- ==========================================
surface.CreateFont("Genkai_Title", { font = "Noto Serif JP", size = 32, weight = 700, extended = true, antialias = true })
surface.CreateFont("Genkai_Header", { font = "Noto Sans", size = 24, weight = 900, extended = true, antialias = true })
surface.CreateFont("Genkai_Text", { font = "Noto Sans", size = 18, weight = 400, extended = true, antialias = true })
surface.CreateFont("Genkai_TextBold", { font = "Noto Sans", size = 18, weight = 700, extended = true, antialias = true })
surface.CreateFont("Genkai_Reader", { font = "Noto Sans", size = 22, weight = 400, extended = true, antialias = true })
surface.CreateFont("Genkai_SmallBold", { font = "Noto Sans", size = 16, weight = 700, extended = true, antialias = true })

-- NUEVO: fuentes usadas por el parser BBCode del lector (negrita, cursiva,
-- subrayado). Se declaran también aquí para que Library.OpenBookReader no
-- dependa del orden de carga de cl_tab_write.lua / cl_tab_mybooks.lua.
surface.CreateFont("Genkai_ReaderBold", { font = "Noto Sans", size = 22, weight = 700, extended = true, antialias = true })
surface.CreateFont("Genkai_ReaderItalic", { font = "Noto Sans", size = 22, weight = 400, italic = true, extended = true, antialias = true })
surface.CreateFont("Genkai_ReaderUnderline", { font = "Noto Sans", size = 22, weight = 400, underline = true, extended = true, antialias = true })

function Library.StyleFrameChrome(frame, titleFont)
    if not IsValid(frame) then return end

    if frame.lblTitle then
        frame.lblTitle:SetFont(titleFont or "Genkai_TextBold")
        frame.lblTitle:SetTextColor(Library.UIColors.gold)
    end

    -- NUEVO: Ocultar y deshabilitar los botones de Minimizar y Maximizar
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

    -- NUEVO: Oculta la barra blanca fea y la pinta estilo Genkai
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

function Library.CreatePages(text, limit)
    local pages = {}
    while string.len(text) > 0 do
        if string.len(text) <= limit then
            table.insert(pages, text)
            text = ""
        else
            local chunk = string.sub(text, 1, limit)
            local lastSpace = string.find(string.reverse(chunk), " ")
            if lastSpace then
                chunk = string.sub(text, 1, limit - lastSpace)
                text = string.sub(text, limit - lastSpace + 2)
            else
                text = string.sub(text, limit + 1)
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
-- NUEVO SISTEMA DE PAGINACIÓN POR BLOQUES
-- ==========================================
-- Library.CreatePages (arriba) parte el texto por CANTIDAD DE CARACTERES,
-- ignorando que las etiquetas BBCode (títulos, listas, imágenes) ocupan
-- mucha más altura visual que texto normal. Eso causaba que una "página"
-- de 900 caracteres, ya formateada, no cupiera en la ventana y apareciera
-- un scroll interno en vez de pasar a la página siguiente.
--
-- Esta sección reemplaza esa lógica SOLO para el lector real
-- (Library.OpenBookReader): en vez de cortar por caracteres, arma una
-- lista de "bloques" (párrafo, título, imagen, ítem de lista) con su
-- altura real, y los reparte en páginas que sí caben en la ventana.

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
-- wrapWidth / maxHeight son el ancho y el alto útil real que va a tener el
-- área de lectura, usados tanto para el word-wrap como para partir un
-- párrafo demasiado largo en varios bloques más chicos.
function Library.BuildBookBlocks(rawText, wrapWidth, maxHeight)
    rawText = rawText or ""
    wrapWidth = math.max(wrapWidth or 400, 100)
    maxHeight = math.max(maxHeight or 300, 100)

    local blocks = {}

    -- NUEVO: busca el prefijo MÁS GRANDE de "segment" cuya altura renderizada
    -- todavía entra en maxHeight (búsqueda binaria por caracteres), en vez
    -- de partir a ciegas por la mitad. Así cada bloque se llena hasta el
    -- límite real en vez de quedar con la mitad del texto "sobrando" espacio
    -- y la otra mitad recibiendo el resto sin necesidad.
    local function FindFittingPrefixLength(segment)
        local lo, hi, best = 1, string.len(segment), 0
        while lo <= hi do
            local mid = math.floor((lo + hi) / 2)
            local candidate = Library_ApplyInlineTags(string.sub(segment, 1, mid))
            local parsed = markup.Parse("<font=Genkai_Reader><colour=244,228,188,255>" .. candidate .. "</colour></font>", wrapWidth)
            local h = parsed and (parsed:GetHeight() + 8) or 0
            if h <= maxHeight then
                best = mid
                lo = mid + 1
            else
                hi = mid - 1
            end
        end
        return math.max(best, 1)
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
        -- en bloques del tamaño MÁXIMO que sí entra, uno tras otro, en vez
        -- de partirlo a la mitad. Si hay un espacio cerca del corte, corta
        -- ahí para no partir una palabra por la mitad.
        local remaining = segment
        while string.len(remaining) > 0 do
            local cut = FindFittingPrefixLength(remaining)
            if cut < string.len(remaining) then
                local lastSpace = string.find(string.reverse(string.sub(remaining, 1, cut)), " ")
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
        -- NUEVO: [align] ahora es su propio bloque, igual que h1/h2/list/img,
        -- en vez de quedar mezclado con el texto de al lado. Antes, si dos
        -- bloques [align=right] y [align=center] quedaban seguidos sin nada
        -- entre medio, se juntaban en un solo segmento de texto y solo se
        -- usaba la PRIMERA alineación encontrada para los dos.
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

-- Reparte los bloques en páginas que quepan en maxHeight, sin necesidad
-- de scroll: agrega bloques a la página actual mientras entren; si el
-- siguiente bloque ya no cabe, empieza una página nueva.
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

-- Renderiza una página (lista de bloques ya parseados) dentro de un
-- DScrollPanel. El scroll queda solo como red de seguridad ante algún
-- cálculo de altura ligeramente impreciso; en condiciones normales el
-- contenido de una página entera cabe sin necesitar scrollear.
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

    -- NUEVO: ancho y alto útiles reales del área de lectura, calculados a
    -- partir del tamaño de la ventana (no del ancho/alto de los paneles en
    -- el primer frame, que puede ser 0 antes de que se acomoden). Con esto
    -- se arma la paginación por bloques en vez de por caracteres.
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

    -- ==========================================
    -- NUEVO: Actualización en vivo sin cerrar la ventana.
    -- Permite que, por ejemplo, el editor de "Escribir" mantenga esta
    -- MISMA ventana (la que verá cualquier jugador) abierta y la vaya
    -- refrescando en cada tecla, en vez de abrir/cerrar una nueva cada vez.
    -- Mantiene la página actual si sigue existiendo tras el cambio.
    -- ==========================================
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

net.Receive("Library_SendBooksClient", function()
    local books = net.ReadTable()
    local isBanned = net.ReadBool()
    Library.OpenLibraryMenu(books, isBanned)
end)