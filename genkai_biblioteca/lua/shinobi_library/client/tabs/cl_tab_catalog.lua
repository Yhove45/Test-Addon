-- ==============================================================================
-- VARIABLES Y ESTADO LOCAL (Sin tocar la BD del servidor)
-- ==============================================================================
Library.VotedBooks = Library.VotedBooks or {}
Library.LocalState = Library.LocalState or { favs = {}, read = {} }

local function SaveLocalState()
    file.Write("genkai_library_state.txt", util.TableToJSON(Library.LocalState))
end

local function LoadLocalState()
    if file.Exists("genkai_library_state.txt", "DATA") then
        local data = util.JSONToTable(file.Read("genkai_library_state.txt", "DATA"))
        if data then Library.LocalState = data end
    end
end
LoadLocalState()

-- ==============================================================================
-- FUENTES ADICIONALES PARA LA UI MODERNA
-- FIX #8: antes este archivo redefinía "Genkai_SmallBold" a tamaño 14,
-- pisando la definición de cl_library_main.lua (tamaño 16) y haciendo que
-- TODA la UI (admin, revisión, mis libros...) se dibujara a 14 según el
-- orden de carga. Ahora el catálogo usa su propia fuente "Genkai_Tiny"
-- (14) y Genkai_SmallBold conserva su tamaño 16 en el resto del addon.
-- ==============================================================================
surface.CreateFont("Genkai_Tiny", { font = "Noto Sans", size = 14, weight = 700, antialias = true })
surface.CreateFont("Genkai_TitleSmall", { font = "Noto Serif JP", size = 20, weight = 700, antialias = true })

-- ==============================================================================
-- COMPONENTES REUTILIZABLES (Custom Derma)
-- ==============================================================================

-- 1. BOTÓN DE CATEGORÍA LATERAL
local PNL_CategoryBtn = {}
function PNL_CategoryBtn:Init()
    self:SetText("")
    self:SetTall(35)
    self:Dock(TOP)
    self:DockMargin(0, 0, 0, 5)
    self.HoverLerp = 0
    self.IsActive = false
    self.Label = "Categoría"
    self.Count = 0
    self.IconMat = nil
end
function PNL_CategoryBtn:Setup(label, iconPath, count, onClick)
    self.Label = label
    self.IconMat = iconPath and Material(iconPath) or nil
    self.Count = count
    self.DoClick = onClick
end
function PNL_CategoryBtn:Paint(w, h)
    self.HoverLerp = Lerp(FrameTime() * 10, self.HoverLerp, (self:IsHovered() or self.IsActive) and 1 or 0)

    draw.RoundedBox(6, 0, 0, w, h, Color(30, 30, 30, 150))
    draw.RoundedBox(6, 0, 0, w, h, Color(212, 175, 55, 30 * self.HoverLerp))

    if self.HoverLerp > 0.01 then
        draw.RoundedBox(0, 0, 4, 3, h - 8, Color(212, 175, 55, 255 * self.HoverLerp))
    end

    local textX = 15

    if self.IconMat then
        surface.SetDrawColor(255, 255, 255, (self:IsHovered() or self.IsActive) and 255 or 150)
        surface.SetMaterial(self.IconMat)
        surface.DrawTexturedRect(12, h/2 - 8, 16, 16)
        textX = 35
    end

    local txtColor = LerpVector(self.HoverLerp, Vector(180,180,180), Vector(244, 228, 188))
    draw.SimpleText(self.Label, "Genkai_TextBold", textX, h/2, Color(txtColor.x, txtColor.y, txtColor.z), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    if self.Count > 0 then
        draw.SimpleText(self.Count, "Genkai_Tiny", w - 15, h/2, Color(100, 100, 100), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end
vgui.Register("LibraryCategoryButton", PNL_CategoryBtn, "DButton")

-- 2. TARJETA DE LIBRO MODERNA
local PNL_BookCard = {}
function PNL_BookCard:Init()
    self:SetText("")
    self.HoverScale = 0
    self.BookData = {}
    self.TitleLines = {}
    self.PageCount = 0

    self.Cover = vgui.Create("DImage", self)

    self.BtnFav = vgui.Create("DButton", self)
    self.BtnFav:SetText("")
    self.BtnFav:SetSize(32, 32)
    self.BtnFav.Paint = function(s, w, h)
        local isFav = Library.LocalState.favs[self.BookData.id]

        draw.RoundedBox(6, 0, 0, w, h, Color(10, 9, 7, 230))

        if isFav then
            draw.SimpleText("★", "Genkai_TitleSmall", w/2, h/2 - 1, Library.UIColors.gold, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText("☆", "Genkai_TitleSmall", w/2, h/2 - 1, Color(200, 200, 200, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        if s:IsHovered() then
            draw.RoundedBox(6, 0, 0, w, h, Color(255, 255, 255, 15))
        end
    end
    self.BtnFav.DoClick = function()
        Library.LocalState.favs[self.BookData.id] = not Library.LocalState.favs[self.BookData.id]
        SaveLocalState()
        surface.PlaySound("UI/buttonclick.wav")
    end
end

function PNL_BookCard:Setup(book)
    self.BookData = book
    Library.LoadWebImage(self.Cover, book.cover_url)

    -- FIX #10: número de páginas REAL (mismo sistema de bloques por altura
    -- que el lector), cacheado por libro. Antes: math.ceil(len/900), que
    -- mostraba un número distinto al que veía el jugador al leer.
    self.PageCount = Library.GetRealPageCount(book)

    local safeTitle = string.Replace(book.title or "Sin título", "<", "")
    safeTitle = string.Replace(safeTitle, ">", "")

    surface.SetFont("Genkai_TextBold")
    local maxW = 185

    -- FIX #7: el troceo de palabras demasiado largas iteraba con
    -- string.sub(word, i, i) por BYTES, partiendo caracteres UTF-8
    -- (á, ñ, kanji...) por la mitad. Ahora se itera por caracteres
    -- reales con utf8.codes.
    self.TitleLines = {}
    local words = string.Explode(" ", safeTitle)
    local currentLine = ""

    for _, word in ipairs(words) do
        if surface.GetTextSize(word) > maxW then
            local ok = pcall(function()
                for _, code in utf8.codes(word) do
                    local char = utf8.char(code)
                    if surface.GetTextSize(currentLine .. char) > maxW then
                        table.insert(self.TitleLines, currentLine)
                        currentLine = char
                    else
                        currentLine = currentLine .. char
                    end
                end
            end)
            if not ok then
                -- String con bytes inválidos: fallback al comportamiento por bytes
                for i = 1, string.len(word) do
                    local char = string.sub(word, i, i)
                    if surface.GetTextSize(currentLine .. char) > maxW then
                        table.insert(self.TitleLines, currentLine)
                        currentLine = char
                    else
                        currentLine = currentLine .. char
                    end
                end
            end
        else
            local testLine = currentLine == "" and word or (currentLine .. " " .. word)
            if surface.GetTextSize(testLine) > maxW then
                table.insert(self.TitleLines, currentLine)
                currentLine = word
            else
                currentLine = testLine
            end
        end
    end
    if currentLine ~= "" then table.insert(self.TitleLines, currentLine) end

    if #self.TitleLines > 3 then
        local lastLine = self.TitleLines[3]
        local lastLen = Library.UTF8Len(lastLine)
        if lastLen > 3 then
            -- FIX #7: quitar los 3 ÚLTIMOS CARACTERES (no bytes) antes de "..."
            self.TitleLines[3] = Library.UTF8Truncate(lastLine, lastLen - 3) .. "..."
        else
            self.TitleLines[3] = lastLine .. "..."
        end
        while #self.TitleLines > 3 do table.remove(self.TitleLines) end
    end
end

function PNL_BookCard:PerformLayout(w, h)
    local pad = 8 - (8 * self.HoverScale)
    self.Cover:SetPos(pad, pad)
    self.Cover:SetSize(w - pad*2, (w - pad*2) * 1.3)
    self.BtnFav:SetPos(w - 40 - pad, pad + 8)
end

function PNL_BookCard:Paint(w, h)
    local hovered = self:IsHovered() or self:IsChildHovered()
    self.HoverScale = Lerp(FrameTime() * 12, self.HoverScale, hovered and 1 or 0)

    self:PerformLayout(w, h)

    local pad = 8 - (8 * self.HoverScale)
    local iw, ih = w - pad*2, h - pad*2
    local cx, cy = pad, pad

    draw.RoundedBox(8, cx+2, cy+2, iw, ih, Color(0, 0, 0, 150))
    draw.RoundedBox(8, cx, cy, iw, ih, Library.UIColors.panel)

    if self.HoverScale > 0.05 then
        surface.SetDrawColor(Color(212, 175, 55, 255 * self.HoverScale))
        surface.DrawOutlinedRect(cx, cy, iw, ih, 2)
    end

    local textY = cy + (iw * 1.3) + 10
    local lineSpacing = 20
    local titleHeight = #self.TitleLines * lineSpacing

    for i, line in ipairs(self.TitleLines) do
        draw.SimpleText(line, "Genkai_TextBold", w/2, textY + (i - 1) * lineSpacing, Library.UIColors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    end

    draw.SimpleText(self.BookData.author_name or "Anónimo", "Genkai_Tiny", w/2, textY + titleHeight + 2, Color(150, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

    local avg = tonumber(self.BookData.avg_rating)
    local ratingStr = avg and string.format("%.1f ★", avg) or "- ★"
    draw.SimpleText(ratingStr, "Genkai_Tiny", cx + 10, ih + cy - 25, Library.UIColors.gold, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    local views = tonumber(self.BookData.views) or 0
    draw.SimpleText(views .. " vistas", "Genkai_Tiny", cx + iw - 10, ih + cy - 25, Color(150, 150, 150), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

    -- FIX #10: páginas reales (calculadas en Setup con el sistema del lector)
    draw.SimpleText(self.PageCount .. " págs", "Genkai_Tiny", w/2, ih + cy - 25, Color(100, 100, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end
vgui.Register("LibraryBookCard", PNL_BookCard, "DButton")

-- ==============================================================================
-- FUNCIÓN LECTURA
-- ==============================================================================
local function OpenReadWindow(book)
    Library.LocalState.read[book.id] = true
    SaveLocalState()

    net.Start("Library_AddView")
    net.WriteInt(tonumber(book.id), 32) -- FIX #4: 32 bits
    net.SendToServer()

    book.views = (tonumber(book.views) or 0) + 1

    local safeTags = string.Replace(book.category or "", ", ", " - ")
    local infoText = "Autor: " .. book.author_name .. "\n\nEtiquetas: " .. safeTags ..
        "\n\nFecha: " .. (book.date_created or "")

    Library.OpenBookReader({
        windowPrefix = "Leyendo",
        book = book,
        infoText = infoText,
        buildLeftExtra = function(leftPanel)
            local botLeftPanel = vgui.Create("DPanel", leftPanel)
            botLeftPanel:Dock(BOTTOM)
            botLeftPanel:SetTall(50)
            botLeftPanel:DockMargin(10, 5, 10, 10)
            botLeftPanel.Paint = function() end

            local ratePanel = vgui.Create("DPanel", botLeftPanel)
            ratePanel:Dock(FILL)
            ratePanel.Paint = function(self, w, h)
                draw.RoundedBox(4, 0, 0, w, h, Color(25, 25, 25, 255))
                draw.SimpleText("Valorar obra:", "Genkai_Tiny", w/2, 6, Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            local starsContainer = vgui.Create("DPanel", ratePanel)
            starsContainer:Dock(BOTTOM)
            starsContainer:SetTall(24)
            starsContainer:DockMargin(0, 0, 0, 5)
            starsContainer.Paint = function() end
            starsContainer:DockPadding(15, 0, 0, 0)

            local starButtons = {}
            for i = 1, 5 do
                local btn = vgui.Create("DButton", starsContainer)
                btn:SetWide(30)
                btn:Dock(LEFT)
                btn:DockMargin(2, 0, 2, 0)
                btn:SetText("")

                if Library.VotedBooks[book.id] then btn:SetDisabled(true) end

                btn.Paint = function(self, w, h)
                    local bgColor = Color(40, 40, 40)
                    local txtColor = Color(100, 100, 100)
                    if self:GetDisabled() then
                        bgColor = Color(20, 20, 20)
                    elseif self:IsHovered() then
                        bgColor = Library.UIColors.gold
                        txtColor = Color(0, 0, 0)
                    end
                    draw.RoundedBox(4, 0, 0, w, h, bgColor)
                    draw.SimpleText(i .. " ★", "Genkai_Tiny", w/2, h/2, txtColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    return true
                end

                btn.DoClick = function()
                    net.Start("Library_RateBook")
                    net.WriteInt(tonumber(book.id), 32) -- FIX #4: 32 bits
                    net.WriteInt(i, 4)
                    net.SendToServer()
                    Library.VotedBooks[book.id] = true
                    for _, b in pairs(starButtons) do b:SetDisabled(true) end
                    surface.PlaySound("buttons/button14.wav")
                end
                table.insert(starButtons, btn)
            end
        end
    })
end

-- ==============================================================================
-- PESTAÑA CATÁLOGO
-- ==============================================================================
function Library.InitTabCatalog(sheet, books)
    local tabCatalog = vgui.Create("DPanel", sheet)
    tabCatalog.Paint = function(self, w, h) draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.bg) end

    tabCatalog:SetAlpha(0)
    tabCatalog:AlphaTo(255, 0.3, 0)

    local totalBooks = 0
    local authorsSet = {}
    local catCounts = {}

    for _, b in pairs(books) do
        if tonumber(b.status) == 2 then
            totalBooks = totalBooks + 1
            authorsSet[b.author_steamid] = true
            for _, tag in pairs(Library.Config.Tags) do
                if string.find(b.category or "", tag, 1, true) then
                    catCounts[tag] = (catCounts[tag] or 0) + 1
                end
            end
        end
    end
    local totalAuthors = table.Count(authorsSet)

    local topPanel = vgui.Create("DPanel", tabCatalog)
    topPanel:Dock(TOP)
    topPanel:SetTall(60)
    topPanel:DockMargin(10, 10, 10, 10)
    topPanel.Paint = function(self, w, h)
        draw.RoundedBox(8, 0, 0, w, h, Library.UIColors.panel)
        draw.SimpleText("Biblioteca 心惑 Genkai", "Genkai_Title", 20, h/2, Library.UIColors.gold, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(totalBooks .. " Libros  |  " .. totalAuthors .. " Autores", "Genkai_TextBold", 350, h/2, Color(150, 150, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local searchBar = vgui.Create("DTextEntry", topPanel)
    searchBar:Dock(RIGHT)
    searchBar:SetWide(250)
    searchBar:DockMargin(10, 15, 20, 15)
    searchBar:SetFont("Genkai_Text")
    searchBar.Paint = function(self, w, h)
        local bgColor = (self:IsHovered() or self:HasFocus()) and Color(40, 40, 40) or Color(30, 30, 30)
        draw.RoundedBox(6, 0, 0, w, h, bgColor)

        self:DrawTextEntryText(Library.UIColors.text, Library.UIColors.gold, Color(255, 255, 255))
        if self:GetValue() == "" and not self:HasFocus() then
            draw.SimpleText("Buscar obra o autor...", "Genkai_Text", 10, h/2, Color(100, 100, 100), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    local sortCombo = vgui.Create("DComboBox", topPanel)
    sortCombo:Dock(RIGHT)
    sortCombo:SetWide(150)
    sortCombo:DockMargin(0, 15, 0, 15)
    sortCombo:SetValue("Más recientes")
    sortCombo:AddChoice("Más recientes")
    sortCombo:AddChoice("Más valorados")
    sortCombo:AddChoice("Más vistos")
    sortCombo:SetFont("Genkai_Tiny")
    sortCombo:SetTextColor(Library.UIColors.text)

    sortCombo.Paint = function(self, w, h)
        if IsValid(self.DropButton) then self.DropButton:SetVisible(false) end

        local bgColor = (self:IsHovered() or self:IsMenuOpen()) and Color(40, 40, 40) or Color(30, 30, 30)
        draw.RoundedBox(6, 0, 0, w, h, bgColor)

        draw.SimpleText("▼", "Genkai_Tiny", w - 15, h/2, Color(150, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    sortCombo.DoClick = function(self)
        if self:IsMenuOpen() then return self:CloseMenu() end
        self:OpenMenu()

        if IsValid(self.Menu) then
            self.Menu.Paint = function(pnl, w, h)
                draw.RoundedBox(4, 0, 0, w, h, Color(20, 20, 20))
                surface.SetDrawColor(212, 175, 55, 255)
                surface.DrawOutlinedRect(0, 0, w, h)
            end

            for _, pnl in pairs(self.Menu:GetCanvas():GetChildren()) do
                pnl:SetTextColor(Library.UIColors.text)
                pnl:SetFont("Genkai_Tiny")
                pnl.Paint = function(btn, w, h)
                    if btn:IsHovered() then
                        draw.RoundedBox(0, 0, 0, w, h, Color(50, 50, 50))
                    end
                end
            end
        end
    end

    local sidePanel = vgui.Create("DPanel", tabCatalog)
    sidePanel:Dock(LEFT)
    sidePanel:SetWide(220)
    sidePanel:DockMargin(10, 0, 10, 10)
    sidePanel.Paint = function(self, w, h) draw.RoundedBox(8, 0, 0, w, h, Library.UIColors.panel) end

    local sideScroll = vgui.Create("DScrollPanel", sidePanel)
    sideScroll:Dock(FILL)
    sideScroll:DockMargin(10, 10, 10, 10)
    Library.StyleScrollbar(sideScroll)

    local activeTag = nil
    local activeFilter = "all"

    local filterButtons = {}
    local function SelectFilter(btn, tag, filterType)
        for _, b in ipairs(filterButtons) do b.IsActive = false end
        btn.IsActive = true
        activeTag = tag
        activeFilter = filterType
        if tabCatalog.RefreshGrid then tabCatalog.RefreshGrid() end
    end

    local function CreateCatBtn(label, icon, count, tag, filterType)
        local btn = vgui.Create("LibraryCategoryButton", sideScroll)
        btn:Setup(label, icon, count, function(self) SelectFilter(self, tag, filterType) end)
        table.insert(filterButtons, btn)
        return btn
    end

    local lbl1 = vgui.Create("DLabel", sideScroll)
    lbl1:Dock(TOP) lbl1:SetText("COLECCIÓN") lbl1:SetFont("Genkai_Tiny") lbl1:SetTextColor(Library.UIColors.gold) lbl1:DockMargin(5,0,0,5)

    local btnAll = CreateCatBtn("Todo", "icon16/book.png", totalBooks, nil, "all")
    btnAll.IsActive = true

    CreateCatBtn("Favoritos", "icon16/star.png", 0, nil, "fav")
    CreateCatBtn("Leídos", "icon16/tick.png", 0, nil, "read")
    CreateCatBtn("Sin leer", "icon16/book_next.png", 0, nil, "unread")

    local lbl2 = vgui.Create("DLabel", sideScroll)
    lbl2:Dock(TOP) lbl2:SetText("CATEGORÍAS") lbl2:SetFont("Genkai_Tiny") lbl2:SetTextColor(Library.UIColors.gold) lbl2:DockMargin(5,15,0,5)

    for _, c in pairs(Library.Config.Tags) do
        if (catCounts[c] or 0) > 0 then
            CreateCatBtn(c, nil, catCounts[c], c, "tag")
        end
    end

    local contentPanel = vgui.Create("DPanel", tabCatalog)
    contentPanel:Dock(FILL)
    contentPanel:DockMargin(0, 0, 10, 10)
    contentPanel.Paint = function() end

    local scrollBooks = vgui.Create("DScrollPanel", contentPanel)
    scrollBooks:Dock(FILL)
    Library.StyleScrollbar(scrollBooks)

    local gridLayout = vgui.Create("DIconLayout", scrollBooks)
    gridLayout:Dock(FILL)
    gridLayout:SetSpaceX(15)
    gridLayout:SetSpaceY(15)

    tabCatalog.RefreshGrid = function()
        gridLayout:Clear()
        local searchText = string.lower(searchBar:GetValue() or "")
        local sortMode = sortCombo:GetValue()
        local displayBooks = {}

        for _, b in pairs(books) do
            if tonumber(b.status) == 2 then
                local match = true

                if activeFilter == "fav" and not Library.LocalState.favs[b.id] then match = false end
                if activeFilter == "read" and not Library.LocalState.read[b.id] then match = false end
                if activeFilter == "unread" and Library.LocalState.read[b.id] then match = false end
                if activeFilter == "tag" and not string.find(b.category or "", activeTag, 1, true) then match = false end

                if match and searchText ~= "" then
                    local title = string.lower(b.title or "")
                    local author = string.lower(b.author_name or "")
                    if not (string.find(title, searchText, 1, true) or string.find(author, searchText, 1, true)) then
                        match = false
                    end
                end

                if match then table.insert(displayBooks, b) end
            end
        end

        if string.find(sortMode, "Más valorados") then
            table.sort(displayBooks, function(a, b)
                local ar = tonumber(a.avg_rating) or 0
                local br = tonumber(b.avg_rating) or 0
                if ar == br then return (tonumber(a.id) or 0) > (tonumber(b.id) or 0) end
                return ar > br
            end)
        elseif string.find(sortMode, "Más vistos") then
            table.sort(displayBooks, function(a, b)
                local av = tonumber(a.views) or 0
                local bv = tonumber(b.views) or 0
                if av == bv then return (tonumber(a.id) or 0) > (tonumber(b.id) or 0) end
                return av > bv
            end)
        else
            table.sort(displayBooks, function(a, b) return (tonumber(a.id) or 0) > (tonumber(b.id) or 0) end)
        end

        for i, book in ipairs(displayBooks) do
            local card = gridLayout:Add("LibraryBookCard")
            card:SetSize(212, 395)
            card:Setup(book)
            card.DoClick = function() OpenReadWindow(book) end

            card:SetAlpha(0)
            card:AlphaTo(255, 0.3, i * 0.05)
        end
    end

    searchBar.OnChange = function() tabCatalog.RefreshGrid() end
    sortCombo.OnSelect = function() tabCatalog.RefreshGrid() end

    tabCatalog.RefreshGrid()

    sheet:AddSheet("Catálogo", tabCatalog)
end
