Library.VotedBooks = Library.VotedBooks or {}

local function OpenReadWindow(book)
    local avg = tonumber(book.avg_rating)
    local ratingStr = avg and string.format("%.1f/5", avg) or "Sin calificar"
    local safeTags = string.Replace(book.category or "", ", ", " - ")
    local infoText = "Autor: " .. book.author_name .. "\n\nEtiquetas: " .. safeTags ..
        "\n\nFecha: " .. (book.date_created or "") .. "\n\nValoración: " .. ratingStr

    Library.OpenBookReader({
        windowPrefix = "Leyendo",
        book = book,
        infoText = infoText,
        buildLeftExtra = function(leftPanel)
            local botLeftPanel = vgui.Create("DPanel", leftPanel)
            botLeftPanel:Dock(BOTTOM)
            -- OCULTO: el botón de favoritos aún no está implementado (era un botón
            -- muerto con "En desarrollo"). Le quitamos el alto que ocupaba para que
            -- el panel de valorar suba y no quede un hueco vacío. Para reactivarlo,
            -- descomenta el bloque de btnFav de más abajo y vuelve a subir SetTall a 80.
            botLeftPanel:SetTall(50)
            botLeftPanel:DockMargin(10, 5, 10, 10)
            botLeftPanel.Paint = function() end

            --[[ EN DESARROLLO: descomentar cuando el sistema de favoritos exista de verdad.
            local btnFav = vgui.Create("DButton", botLeftPanel)
            btnFav:Dock(TOP)
            btnFav:SetTall(25)
            btnFav:DockMargin(0, 0, 0, 10)
            btnFav:SetText("⭐ Agregar a favoritos")
            btnFav.DoClick = function()
                chat.AddText(Color(255, 215, 0), "Añadido a favoritos (En desarrollo).")
            end
            ]]

            local ratePanel = vgui.Create("DPanel", botLeftPanel)
            ratePanel:Dock(FILL)
            ratePanel.Paint = function(self, w, h)
                draw.RoundedBox(4, 0, 0, w, h, Color(40, 40, 40, 255))
                draw.SimpleText("Valorar obra:", "DermaDefault", w/2, 6, Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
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
                    local bgColor = Color(60, 60, 60)
                    local txtColor = Color(200, 200, 200)
                    if self:GetDisabled() then
                        bgColor = Color(30, 30, 30)
                        txtColor = Color(100, 100, 100)
                    elseif self:IsHovered() then
                        bgColor = Color(80, 80, 80)
                        txtColor = Color(255, 215, 0)
                    end
                    draw.RoundedBox(4, 0, 0, w, h, bgColor)
                    draw.SimpleText(i .. " ★", "DermaDefaultBold", w/2, h/2, txtColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    return true
                end

                btn.DoClick = function()
                    net.Start("Library_RateBook")
                    net.WriteInt(tonumber(book.id), 16)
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

function Library.InitTabCatalog(sheet, books)
    local tabCatalog = vgui.Create("DPanel", sheet)
    tabCatalog.Paint = function(self, w, h) draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.bg) end

    local catPanel = vgui.Create("DPanel", tabCatalog)
    catPanel:Dock(LEFT)
    catPanel:SetWide(250)
    catPanel:DockMargin(5, 5, 5, 5)
    catPanel.Paint = function(self, w, h) draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.panel) end

    local catTitle = vgui.Create("DLabel", catPanel)
    catTitle:Dock(TOP)
    catTitle:SetText("  Filtrar por Etiqueta")
    catTitle:SetFont("DermaDefaultBold")
    catTitle:SetTall(30)

    local tagList = vgui.Create("DListView", catPanel)
    tagList:Dock(FILL)
    tagList:AddColumn("Etiqueta")
    tagList:AddColumn("Libros"):SetFixedWidth(50)
    
    local tagCounts = {}
    for _, b in pairs(books) do
        if tonumber(b.status) == 2 then
            for _, tag in pairs(Library.Config.Tags) do
                if string.find(b.category or "", tag, 1, true) then
                    tagCounts[tag] = (tagCounts[tag] or 0) + 1
                end
            end
        end
    end
    for _, c in pairs(Library.Config.Tags) do
        if (tagCounts[c] or 0) > 0 then
            tagList:AddLine(c, tagCounts[c])
        end
    end

    local btnClearCat = vgui.Create("DButton", catPanel)
    btnClearCat:Dock(BOTTOM)
    btnClearCat:SetTall(30)
    btnClearCat:SetText("Ver Todos los Libros")

    local rightPanel = vgui.Create("DPanel", tabCatalog)
    rightPanel:Dock(FILL)
    rightPanel:DockMargin(0, 5, 5, 5)
    rightPanel.Paint = function() end

    local filterBar = vgui.Create("DPanel", rightPanel)
    filterBar:Dock(TOP)
    filterBar:SetTall(30)
    filterBar.Paint = function() end

    local searchBar = vgui.Create("DTextEntry", filterBar)
    searchBar:Dock(LEFT)
    searchBar:SetWide(200)
    searchBar:SetPlaceholderText("Buscar título o autor...")

    local sortCombo = vgui.Create("DComboBox", filterBar)
    sortCombo:Dock(RIGHT)
    sortCombo:SetWide(150)
    sortCombo:SetValue("Más recientes")
    sortCombo:AddChoice("Más recientes")
    sortCombo:AddChoice("Más valorados")

    local scrollBooks = vgui.Create("DScrollPanel", rightPanel)
    scrollBooks:Dock(FILL)
    scrollBooks:DockMargin(0, 5, 0, 0)

    local gridLayout = vgui.Create("DIconLayout", scrollBooks)
    gridLayout:Dock(FILL)
    gridLayout:SetSpaceX(15) 
    gridLayout:SetSpaceY(15) 

    local activeTag = nil

    local function RefreshGrid()
        gridLayout:Clear()
        local searchText = string.lower(searchBar:GetValue() or "")
        local sortMode = sortCombo:GetValue()
        local displayBooks = {}
        
        for _, b in pairs(books) do
            if tonumber(b.status) == 2 then
                local match = true
                if activeTag and not string.find(b.category or "", activeTag, 1, true) then match = false end
                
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

        if sortMode == "Más valorados" then
            table.sort(displayBooks, function(a, b)
                local ar = tonumber(a.avg_rating) or 0
                local br = tonumber(b.avg_rating) or 0
                if ar == br then return (tonumber(a.id) or 0) > (tonumber(b.id) or 0) end
                return ar > br
            end)
        else
            table.sort(displayBooks, function(a, b) return (tonumber(a.id) or 0) > (tonumber(b.id) or 0) end)
        end

        for _, book in ipairs(displayBooks) do
            local card = gridLayout:Add("DButton")
            card:SetSize(215, 320) 
            card:SetText("")
            
            local cover = vgui.Create("DImage", card)
            cover:Dock(TOP)
            -- REDUCIDO A 175 para dar mucho más espacio a las etiquetas abajo
            cover:SetTall(175) 
            cover:DockMargin(5, 5, 5, 0)
            Library.LoadWebImage(cover, book.cover_url)

            local safeTitle = string.Replace(book.title or "", "<", "")
            safeTitle = string.Replace(safeTitle, ">", "")
            local titleMarkup = markup.Parse("<font=DermaDefaultBold><colour=240,240,240,255><center>" .. safeTitle .. "</center></colour></font>", 195)

            local safeAuthor = string.Replace(book.author_name or "", "<", "")
            safeAuthor = string.Replace(safeAuthor, ">", "")
            local authorMarkup = markup.Parse("<font=DermaDefault><colour=170,170,170,255><center>" .. safeAuthor .. "</center></colour></font>", 195)

            -- LAS ETIQUETAS AHORA USAN MARKUP PARA SALTAR DE LÍNEA AUTOMÁTICAMENTE
            local safeTags = string.Replace(book.category or "", "<", "")
            safeTags = string.Replace(safeTags, ">", "")
            safeTags = string.Replace(safeTags, ", ", " - ") -- Soporte a libros viejos
            -- Width de 160 asegura que no choquen con la estrella de valoración
            local tagsMarkup = markup.Parse("<font=DermaDefault><colour=140,140,140,255>" .. safeTags .. "</colour></font>", 160)

            local avg = tonumber(book.avg_rating)
            local ratingDisplay = avg and string.format("%.1f", avg) or "-"
            
            card.Paint = function(self, w, h)
                draw.RoundedBox(4, 0, 0, w, h, Library.UIColors.panel)
                if self:IsHovered() then 
                    draw.RoundedBox(4, 0, 0, w, h, Color(85, 85, 85, 255)) 
                end
                
                local titleHeight = titleMarkup:GetHeight()
                local authorHeight = authorMarkup:GetHeight()
                local spacing = 2
                local totalBlockHeight = titleHeight + spacing + authorHeight
                
                -- Centro vertical dinámico en el área disponible para título y autor
                local startY = 225 - (totalBlockHeight / 2)
                
                titleMarkup:Draw(w/2, startY, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
                authorMarkup:Draw(w/2, startY + titleHeight + spacing, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
                
                -- Dibujar etiquetas desde abajo hacia arriba (por si ocupan 1, 2 o 3 líneas)
                local tagsH = tagsMarkup:GetHeight()
                local tagsY = 310 - tagsH
                tagsMarkup:Draw(10, tagsY, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                
                -- Valoración fija en la esquina inferior derecha
                draw.SimpleText("★ " .. ratingDisplay, "DermaDefaultBold", w - 10, 310 - 14, Color(255, 215, 0), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            end
            
            card.DoClick = function() OpenReadWindow(book) end
        end
    end

    searchBar.OnChange = function() RefreshGrid() end
    sortCombo.OnSelect = function() RefreshGrid() end

    tagList.OnRowSelected = function(lst, index, pnl)
        activeTag = pnl:GetColumnText(1)
        RefreshGrid()
    end

    btnClearCat.DoClick = function()
        tagList:ClearSelection()
        activeTag = nil
        searchBar:SetValue("")
        RefreshGrid()
    end

    RefreshGrid()

    sheet:AddSheet("📚 Catálogo", tabCatalog)
end