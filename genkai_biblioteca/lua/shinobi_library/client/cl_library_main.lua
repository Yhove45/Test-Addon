Library = Library or {}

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

function Library.OpenBookReader(opts)
    opts = opts or {}
    local book = opts.book or {}
    local width = opts.width or 800
    local height = opts.height or 600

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

    local safeTitle = string.Replace(book.title or "", "<", "")
    safeTitle = string.Replace(safeTitle, ">", "")
    local titleMarkup = markup.Parse("<font=Genkai_Title><colour=212,175,55,255><center>" .. safeTitle .. "</center></colour></font>", width - 270)

    local titleCanvas = vgui.Create("DPanel", rightPanel)
    titleCanvas:Dock(TOP)
    titleCanvas:SetTall(80)
    titleCanvas.Paint = function(self, w, h)
        titleMarkup:Draw(w / 2, h / 2, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local pages = Library.CreatePages(book.content or "", 900)
    local currentPage = 1

    local contentLbl = vgui.Create("DLabel", rightPanel)
    contentLbl:Dock(FILL)
    contentLbl:DockMargin(20, 10, 20, 10)
    contentLbl:SetWrap(true)
    contentLbl:SetFont("Genkai_Reader")
    contentLbl:SetTextColor(Library.UIColors.text)
    contentLbl:SetContentAlignment(7)
    contentLbl:SetText(pages[currentPage])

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
    pageIndicator:SetText("Página " .. currentPage .. " de " .. #pages)

    btnPrev.DoClick = function()
        if currentPage > 1 then
            currentPage = currentPage - 1
            contentLbl:SetText(pages[currentPage])
            pageIndicator:SetText("Página " .. currentPage .. " de " .. #pages)
        end
    end
    btnNext.DoClick = function()
        if currentPage < #pages then
            currentPage = currentPage + 1
            contentLbl:SetText(pages[currentPage])
            pageIndicator:SetText("Página " .. currentPage .. " de " .. #pages)
        end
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