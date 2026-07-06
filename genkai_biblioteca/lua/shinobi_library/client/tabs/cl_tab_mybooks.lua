function Library.InitTabMyBooks(sheet, books)
    local tabMyBooks = vgui.Create("DPanel", sheet)
    tabMyBooks.Paint = function(self, w, h) draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.bg) end

    local myList = vgui.Create("DListView", tabMyBooks)
    myList:Dock(FILL)
    myList:DockMargin(5, 5, 5, 5)
    myList:SetDataHeight(28) -- NUEVO: filas más altas para respirar
    myList:AddColumn("Título")
    myList:AddColumn("Etiquetas")
    myList:AddColumn("Estado")
    Library.StyleListView(myList, "Todavía no has publicado ningún libro.") -- NUEVO: estilo Genkai + estado vacío

    local mySteamID = LocalPlayer():SteamID()
    for _, b in pairs(books) do
        if b.author_steamid == mySteamID then
            local statusStr, statusColor = Library.GetBookStatusInfo(b.status) -- NUEVO: color por estado

            local line = myList:AddLine(b.title, b.category, statusStr)
            line.bookData = b
            Library.StyleListViewLine(line) -- NUEVO: estilo Genkai por fila (zebra + selección)

            local statusLbl = line.Columns[3]
            if IsValid(statusLbl) then
                statusLbl:SetTextColor(statusColor) -- NUEVO: recolorea solo la columna Estado
                statusLbl:SetFont("Genkai_SmallBold")
            end
        end
    end

    local bottomPanel = vgui.Create("DPanel", tabMyBooks)
    bottomPanel:Dock(BOTTOM)
    bottomPanel:SetTall(40)
    bottomPanel.Paint = function() end

    local btnEdit = vgui.Create("DButton", bottomPanel)
    btnEdit:Dock(RIGHT)
    btnEdit:SetWide(200)
    btnEdit:DockMargin(5, 5, 5, 5)
    btnEdit:SetText("Editar Libro Seleccionado")
    Library.StyleButton(btnEdit, "gold") -- NUEVO: estilo Genkai
    
    btnEdit.DoClick = function()
        local selected = myList:GetLine(myList:GetSelectedLine())
        if not selected then return end
        local book = selected.bookData
        local status = tonumber(book.status)
        
        if status == 1 or status == 2 then
            chat.AddText(Color(255, 100, 100), "Solo puedes editar libros en estado Borrador o Devuelto.")
            return
        end

        local editWin = vgui.Create("DFrame")
        editWin:SetSize(800, 650) -- Un poco más alto para el grid de tags
        editWin:Center()
        editWin:SetTitle("Editando: " .. book.title)
        editWin:MakePopup()
        editWin.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.bg)
            draw.RoundedBox(0, 0, 0, w, 25, Library.UIColors.header)
            surface.SetDrawColor(Library.UIColors.outline)
            surface.DrawOutlinedRect(0, 0, w, h)
        end
        Library.StyleFrameChrome(editWin, "Genkai_TextBold") -- NUEVO: título y botón cerrar temáticos

        if status == 3 and book.reject_reason and book.reject_reason ~= "" then
            local reasonLbl = vgui.Create("DLabel", editWin)
            reasonLbl:Dock(TOP)
            reasonLbl:SetTall(40)
            reasonLbl:DockMargin(5, 5, 5, 5)
            reasonLbl:SetFont("Genkai_TextBold") -- CAMBIADO: fuente Genkai
            reasonLbl:SetTextColor(Color(255, 100, 100))
            reasonLbl:SetWrap(true)
            reasonLbl:SetText("MOTIVO DEL RECHAZO: " .. book.reject_reason)
        end

        local wTitle = vgui.Create("DTextEntry", editWin)
        wTitle:Dock(TOP)
        wTitle:SetText(book.title)
        wTitle:DockMargin(5, 5, 5, 0)
        Library.StyleTextEntry(wTitle) -- NUEVO: estilo Genkai
        wTitle.OnChange = function(self)
            local txt = self:GetValue()
            if string.len(txt) > 60 then
                self:SetText(string.sub(txt, 1, 60))
                self:SetCaretPos(60)
                surface.PlaySound("buttons/button11.wav")
            end
        end

        -- ==========================================
        -- RECONSTRUCCIÓN DE ETIQUETAS PREVIAS
        -- ==========================================
        local tagContainer = vgui.Create("DPanel", editWin)
        tagContainer:Dock(TOP)
        tagContainer:SetTall(90)
        tagContainer:DockMargin(5, 5, 5, 0)
        tagContainer.Paint = function(self, w, h) 
            draw.RoundedBox(4, 0, 0, w, h, Library.UIColors.panel) 
            draw.SimpleText("Selecciona hasta 3 etiquetas:", "Genkai_SmallBold", 5, 5, Library.UIColors.gold) -- CAMBIADO: fuente/color Genkai
        end

        local tagScroll = vgui.Create("DScrollPanel", tagContainer)
        tagScroll:Dock(FILL)
        tagScroll:DockMargin(5, 25, 5, 5)

        local tagLayout = vgui.Create("DIconLayout", tagScroll)
        tagLayout:Dock(FILL)
        tagLayout:SetSpaceX(5)
        tagLayout:SetSpaceY(5)

        -- Extraer las etiquetas que el libro ya tenía guardadas
        local currentTagsArray = string.Explode(", ", book.category or "")
        local selectedTags = {}
        local tagCount = 0
        
        for _, t in ipairs(currentTagsArray) do 
            if t ~= "" and t ~= "Sin etiquetas" then
                selectedTags[t] = true 
                tagCount = tagCount + 1
            end
        end

        for _, tag in pairs(Library.Config.Tags) do
            local btn = tagLayout:Add("DButton")
            btn:SetSize(120, 22)
            btn:SetText("")
            btn.IsSelected = selectedTags[tag] or false
            
            btn.Paint = function(self, w, h)
                local bgColor = Color(40, 40, 40)
                local txtColor = Color(150, 150, 150)
                if self.IsSelected then
                    bgColor = Color(50, 150, 255)
                    txtColor = Color(255, 255, 255)
                elseif self:IsHovered() then
                    bgColor = Color(60, 60, 60)
                    txtColor = Color(200, 200, 200)
                end
                draw.RoundedBox(8, 0, 0, w, h, bgColor)
                draw.SimpleText(tag, "Genkai_SmallBold", w/2, h/2, txtColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) -- CAMBIADO: fuente Genkai
            end
            
            btn.DoClick = function(self)
                if self.IsSelected then
                    self.IsSelected = false
                    selectedTags[tag] = nil
                    tagCount = tagCount - 1
                else
                    if tagCount >= 3 then 
                        surface.PlaySound("buttons/button11.wav")
                        return 
                    end
                    self.IsSelected = true
                    selectedTags[tag] = true
                    tagCount = tagCount + 1
                    surface.PlaySound("UI/buttonclick.wav")
                end
            end
        end

        local wCoverUrl = vgui.Create("DTextEntry", editWin)
        wCoverUrl:Dock(TOP)
        wCoverUrl:DockMargin(5, 5, 5, 0)
        wCoverUrl:SetText(book.cover_url or "")
        wCoverUrl:SetPlaceholderText("URL de Portada")
        Library.StyleTextEntry(wCoverUrl) -- NUEVO: estilo Genkai

        local wContent = vgui.Create("DTextEntry", editWin)
        wContent:Dock(FILL)
        wContent:SetMultiline(true)
        wContent:SetText(book.content)
        wContent:DockMargin(5, 5, 5, 5)
        Library.StyleTextEntry(wContent) -- NUEVO: estilo Genkai

        local wBottom = vgui.Create("DPanel", editWin)
        wBottom:Dock(BOTTOM)
        wBottom:SetTall(40)
        wBottom.Paint = function() end

        local btnSubmit = vgui.Create("DButton", wBottom)
        btnSubmit:Dock(RIGHT)
        btnSubmit:SetWide(180)
        btnSubmit:DockMargin(5, 5, 5, 5)
        btnSubmit:SetText("Guardar y Re-enviar")
        Library.StyleButton(btnSubmit, "gold") -- NUEVO: estilo Genkai
        
        btnSubmit.DoClick = function()
            local t = wTitle:GetValue() or ""
            local txt = wContent:GetValue() or ""
            local cvr = wCoverUrl:GetValue() or ""

            local tagKeys = {}
            for k, v in pairs(selectedTags) do table.insert(tagKeys, k) end
            local c = table.concat(tagKeys, ", ")
            if c == "" then c = "Sin etiquetas" end

            if t == "" or txt == "" then
                chat.AddText(Color(255, 0, 0), "El título y el contenido no pueden estar vacíos.")
                return
            end

            net.Start("Library_UpdateBook")
            net.WriteInt(tonumber(book.id), 16)
            net.WriteString(t)
            net.WriteString(c)
            net.WriteString(txt)
            net.WriteString(cvr)
            net.SendToServer()
            
            editWin:Close()
            local parent = sheet:GetParent()
            if IsValid(parent) then parent:Close() end
        end

        local btnPreview = vgui.Create("DButton", wBottom)
        btnPreview:Dock(RIGHT)
        btnPreview:SetWide(150)
        btnPreview:DockMargin(0, 5, 5, 5)
        btnPreview:SetText("Previsualizar")
        Library.StyleButton(btnPreview, "ghost") -- NUEVO: estilo Genkai
        btnPreview.DoClick = function()
            local t = wTitle:GetValue() or "Sin título"
            local txt = wContent:GetValue() or "Libro vacío."
            local cvr = wCoverUrl:GetValue() or ""
            
            local tagKeys = {}
            for k, v in pairs(selectedTags) do table.insert(tagKeys, k) end
            local c = table.concat(tagKeys, ", ")
            if c == "" then c = "Sin etiquetas" end

            Library.OpenBookReader({
                windowPrefix = "Previsualización",
                book = { title = t, content = txt, cover_url = cvr },
                infoText = "Autor: " .. LocalPlayer():Nick() .. "\n\nEtiquetas: " .. c .. "\n\nFecha: (Previa)\n\nValoración: (Previa)"
            })
        end
    end

    sheet:AddSheet("Mis Libros", tabMyBooks)
end