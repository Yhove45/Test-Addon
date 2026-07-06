function Library.InitTabWrite(sheet, frame)
    local tabWrite = vgui.Create("DPanel", sheet)
    tabWrite.Paint = function(self, w, h) draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.bg) end

    local wTitle = vgui.Create("DTextEntry", tabWrite)
    wTitle:Dock(TOP)
    wTitle:DockMargin(5, 5, 5, 0)
    wTitle:SetPlaceholderText("Título del libro (Máximo 60 caracteres)")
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
    -- SISTEMA DE ETIQUETAS (MÁS ALTO PARA VER TODAS)
    -- ==========================================
    local tagContainer = vgui.Create("DPanel", tabWrite)
    tagContainer:Dock(TOP)
    tagContainer:SetTall(150) -- AUMENTADO DE 90 A 150 PÍXELES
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

    local selectedTags = {} 
    local tagCount = 0

    for _, tag in pairs(Library.Config.Tags) do
        local btn = tagLayout:Add("DButton")
        btn:SetSize(120, 22)
        btn:SetText("")
        btn.IsSelected = false
        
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

    local wCoverUrl = vgui.Create("DTextEntry", tabWrite)
    wCoverUrl:Dock(TOP)
    wCoverUrl:DockMargin(5, 5, 5, 0)
    wCoverUrl:SetPlaceholderText("URL de la Portada (Opcional - Ej: https://i.imgur.com/imagen.jpg)")
    Library.StyleTextEntry(wCoverUrl) -- NUEVO: estilo Genkai

    local wContent = vgui.Create("DTextEntry", tabWrite)
    wContent:Dock(FILL)
    wContent:DockMargin(5, 5, 5, 5)
    wContent:SetMultiline(true)
    Library.StyleTextEntry(wContent) -- NUEVO: estilo Genkai

    local wBottom = vgui.Create("DPanel", tabWrite)
    wBottom:Dock(BOTTOM)
    wBottom:SetTall(30)
    wBottom:DockMargin(5, 0, 5, 5)
    wBottom.Paint = function() end

    local wStats = vgui.Create("DLabel", wBottom)
    wStats:Dock(LEFT)
    wStats:SetWide(300)
    wStats:SetFont("Genkai_SmallBold") -- NUEVO: fuente Genkai
    wStats:SetTextColor(Library.UIColors.text) -- NUEVO: color Genkai
    wStats:SetText("Páginas: 0 | Palabras: 0 | Caracteres: 0")
    
    wContent.OnChange = function(self)
        local txt = self:GetValue()
        local chars = string.len(txt)
        local words = 0
        for w in string.gmatch(txt, "%S+") do words = words + 1 end
        local pgs = math.ceil(chars / 900)
        if chars == 0 then words = 0 pgs = 0 end
        wStats:SetText("Páginas: " .. pgs .. " | Palabras: " .. words .. " | Caracteres: " .. chars)
    end

    local btnSubmit = vgui.Create("DButton", wBottom)
    btnSubmit:Dock(RIGHT)
    btnSubmit:SetWide(150)
    btnSubmit:SetText("Enviar a revisión")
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
            chat.AddText(Color(255, 0, 0), "El título y el contenido son obligatorios.")
            return
        end

        net.Start("Library_SubmitBook")
        net.WriteString(t)
        net.WriteString(c)
        net.WriteString(txt)
        net.WriteString(cvr)
        net.SendToServer()
        
        frame:Close()
    end

    local btnPreview = vgui.Create("DButton", wBottom)
    btnPreview:Dock(RIGHT)
    btnPreview:SetWide(150)
    btnPreview:DockMargin(0, 0, 5, 0)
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
            infoText = "Autor: " .. LocalPlayer():Nick() .. "\n\nEtiquetas: " .. c .. "\n\nFecha: Hoy\n\nValoración: (Previa)"
        })
    end

    sheet:AddSheet("Escribir", tabWrite)
end