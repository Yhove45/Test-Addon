surface.CreateFont("Genkai_ReaderBold", { font = "Noto Sans", size = 22, weight = 700, extended = true, antialias = true })
surface.CreateFont("Genkai_ReaderItalic", { font = "Noto Sans", size = 22, weight = 400, italic = true, extended = true, antialias = true })
surface.CreateFont("Genkai_ReaderUnderline", { font = "Noto Sans", size = 22, weight = 400, underline = true, extended = true, antialias = true })

function Library.InitTabWrite(sheet, frame, isBanned)
    local tabWrite = vgui.Create("DPanel", sheet)
    tabWrite.Paint = function(self, w, h) draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.bg) end

    if isBanned then
        local banLbl = vgui.Create("DLabel", tabWrite)
        banLbl:Dock(FILL)
        banLbl:SetContentAlignment(5)
        banLbl:SetFont("Genkai_Title")
        banLbl:SetTextColor(Color(255, 80, 80))
        banLbl:SetText("🚫 ACCESO DENEGADO 🚫\n\nHas sido baneado de la creación de libros.")
        sheet:AddSheet("Escribir", tabWrite)
        return
    end

    local editorPanel = vgui.Create("DPanel", tabWrite)
    editorPanel:Dock(LEFT)
    editorPanel:SetWide(500)
    editorPanel:DockMargin(5, 5, 5, 5)
    editorPanel.Paint = function() end

    local previewPanel = vgui.Create("DPanel", tabWrite)
    previewPanel:Dock(FILL)
    previewPanel:DockMargin(5, 5, 10, 5)
    previewPanel.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Library.UIColors.panel)
        surface.SetDrawColor(Library.UIColors.outline)
        surface.DrawOutlinedRect(0, 0, w, h)
    end

    local pLeft = vgui.Create("DPanel", previewPanel)
    pLeft:Dock(LEFT)
    pLeft:SetWide(200)
    pLeft:DockMargin(5, 5, 5, 5)
    pLeft.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(25, 24, 20, 255))
        surface.SetDrawColor(Library.UIColors.outline)
        surface.DrawOutlinedRect(0, 0, w, h)
    end

    local pCover = vgui.Create("DImage", pLeft)
    pCover:Dock(TOP)
    pCover:SetTall(260)
    pCover:DockMargin(10, 10, 10, 10)
    pCover:SetImage("materials/gui/noicon.png")

    local pInfo = vgui.Create("DLabel", pLeft)
    pInfo:Dock(FILL)
    pInfo:DockMargin(10, 10, 10, 10)
    pInfo:SetContentAlignment(7)
    pInfo:SetWrap(true)
    pInfo:SetFont("Genkai_Text")
    pInfo:SetTextColor(Library.UIColors.text)

    local pRight = vgui.Create("DPanel", previewPanel)
    pRight:Dock(FILL)
    pRight.Paint = function() end

    local pCanvas = vgui.Create("DScrollPanel", pRight)
    pCanvas:Dock(FILL)
    pCanvas:DockMargin(15, 15, 15, 15)
    Library.StyleScrollbar(pCanvas)

    local UpdateLivePreview

    local selectedTags = {} 
    local tagCount = 0

    local wTitle = vgui.Create("DTextEntry", editorPanel)
    wTitle:Dock(TOP)
    wTitle:DockMargin(0, 0, 0, 5)
    wTitle:SetPlaceholderText("Título del libro (Máximo 60 caracteres)")
    Library.StyleTextEntry(wTitle)

    local tagContainer = vgui.Create("DPanel", editorPanel)
    tagContainer:Dock(TOP)
    tagContainer:SetTall(150)
    tagContainer:DockMargin(0, 0, 0, 5)
    tagContainer.Paint = function(self, w, h) 
        draw.RoundedBox(4, 0, 0, w, h, Library.UIColors.panel) 
        draw.SimpleText("Selecciona hasta 3 etiquetas:", "Genkai_SmallBold", 5, 5, Library.UIColors.gold)
    end

    local tagScroll = vgui.Create("DScrollPanel", tagContainer)
    tagScroll:Dock(FILL)
    tagScroll:DockMargin(5, 25, 5, 5)
    Library.StyleScrollbar(tagScroll)

    local tagLayout = vgui.Create("DIconLayout", tagScroll)
    tagLayout:Dock(FILL)
    tagLayout:SetSpaceX(5)
    tagLayout:SetSpaceY(5)

    for _, tag in pairs(Library.Config.Tags) do
        local btn = tagLayout:Add("DButton")
        btn:SetSize(115, 22)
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
            draw.SimpleText(tag, "Genkai_SmallBold", w/2, h/2, txtColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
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
            UpdateLivePreview(false)
        end
    end

    local wCoverUrl = vgui.Create("DTextEntry", editorPanel)
    wCoverUrl:Dock(TOP)
    wCoverUrl:DockMargin(0, 0, 0, 5)
    wCoverUrl:SetPlaceholderText("URL de la Portada (Opcional - Ej: https://i.imgur.com/imagen.jpg)")
    Library.StyleTextEntry(wCoverUrl)

    local toolbar = vgui.Create("DPanel", editorPanel)
    toolbar:Dock(TOP)
    toolbar:SetTall(32)
    toolbar:DockMargin(0, 0, 0, 5)
    toolbar.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Library.UIColors.panel)
        surface.SetDrawColor(Library.UIColors.outline)
        surface.DrawOutlinedRect(0, 0, w, h)
    end

    local toolbarLayout = vgui.Create("DIconLayout", toolbar)
    toolbarLayout:Dock(FILL)
    toolbarLayout:DockMargin(4, 5, 4, 4)
    toolbarLayout:SetSpaceX(4)

    local wContent

    local function InsertBBCode(tagOpen, tagClose, defaultText)
        if not IsValid(wContent) then return end
        local txt = wContent:GetValue()
        local caret = wContent:GetCaretPos()
        defaultText = defaultText or ""
        local before = string.sub(txt, 1, caret)
        local after = string.sub(txt, caret + 1)
        wContent:SetText(before .. tagOpen .. defaultText .. tagClose .. after)
        wContent:SetCaretPos(caret + string.len(tagOpen) + string.len(defaultText))
        wContent:RequestFocus()
        wContent:OnChange()
    end

    local function OpenColorMenu(btn)
        local menu = DermaMenu()
        local colors = {
            { name = "Rojo Sharingan", hex = "#ff4040" },
            { name = "Azul Chakra", hex = "#4040ff" },
            { name = "Verde Médico", hex = "#40ff40" },
            { name = "Dorado Genkai", hex = "#d4af37" },
            { name = "Gris Oscuro", hex = "#888888" },
            { name = "Blanco", hex = "#ffffff" }
        }
        for _, c in ipairs(colors) do
            menu:AddOption(c.name, function()
                InsertBBCode("[color=" .. c.hex .. "]", "[/color]", "texto")
            end):SetIcon("icon16/color_swatch.png")
        end
        menu:Open()
    end

    local tools = {
        { n = "B", t = "Negrita", a = function() InsertBBCode("[b]", "[/b]", "texto") end },
        { n = "I", t = "Cursiva", a = function() InsertBBCode("[i]", "[/i]", "texto") end },
        { n = "U", t = "Subrayado", a = function() InsertBBCode("[u]", "[/u]", "texto") end },
        { n = "• Lista", t = "Insertar Lista", a = function() InsertBBCode("[list]\nElemento 1\nElemento 2\n", "\n[/list]", "") end },
        { n = "🖼 Imagen", t = "Insertar Imagen por URL", a = function()
            Derma_StringRequest("Insertar Imagen", "Pega el enlace directo (.png, .jpg):", "", function(url)
                if url and url ~= "" then InsertBBCode("[img]" .. url, "[/img]", "") end
            end)
        end },
        { n = "🎨 Color", t = "Texto Coloreado", a = function(btn) OpenColorMenu(btn) end }
    }

    for _, v in ipairs(tools) do
        local b = toolbarLayout:Add("DButton")
        b:SetSize(math.max(26, surface.GetTextSize(v.n) + 12), 22)
        b:SetText(v.n)
        b:SetTooltip(v.t)
        Library.StyleButton(b, "ghost")
        b.DoClick = function() v.a(b) end
    end

    local comboTitle = toolbarLayout:Add("DComboBox")
    comboTitle:SetSize(80, 22)
    comboTitle:SetValue("Título ▼")
    comboTitle:AddChoice("Texto Normal", "")
    comboTitle:AddChoice("Título Grande", "[h1]")
    comboTitle:AddChoice("Subtítulo", "[h2]")
    comboTitle.OnSelect = function(self, idx, val, data)
        if data ~= "" then InsertBBCode(data, string.gsub(data, "%[", "[/"), "Título") end
        self:SetValue("Título ▼")
    end

    local comboAlign = toolbarLayout:Add("DComboBox")
    comboAlign:SetSize(80, 22)
    comboAlign:SetValue("Alinear ▼")
    comboAlign:AddChoice("Izquierda", "[align=left]")
    comboAlign:AddChoice("Centro", "[align=center]")
    comboAlign:AddChoice("Derecha", "[align=right]")
    comboAlign.OnSelect = function(self, idx, val, data)
        InsertBBCode(data, "[/align]", "texto")
        self:SetValue("Alinear ▼")
    end

    local function StyleComboMenu(cmb)
        cmb.DoClick = function(s)
            if s:IsMenuOpen() then return s:CloseMenu() end s:OpenMenu()
            if IsValid(s.Menu) then
                s.Menu.Paint = function(p,w,h) draw.RoundedBox(4,0,0,w,h,Color(20,20,20)) surface.SetDrawColor(212,175,55) surface.DrawOutlinedRect(0,0,w,h) end
                for _, pnl in pairs(s.Menu:GetCanvas():GetChildren()) do
                    pnl:SetTextColor(Library.UIColors.text) pnl:SetFont("Genkai_SmallBold")
                    pnl.Paint = function(b,w,h) if b:IsHovered() then draw.RoundedBox(0,0,0,w,h,Color(50,50,50)) end end
                end
            end
        end
    end
    StyleComboMenu(comboTitle)
    StyleComboMenu(comboAlign)

    wContent = vgui.Create("DTextEntry", editorPanel)
    wContent:Dock(FILL)
    wContent:DockMargin(0, 0, 0, 5)
    wContent:SetMultiline(true)
    Library.StyleTextEntry(wContent)

    local wBottom = vgui.Create("DPanel", editorPanel)
    wBottom:Dock(BOTTOM)
    wBottom:SetTall(30)
    wBottom.Paint = function() end

    local wStats = vgui.Create("DLabel", wBottom)
    wStats:Dock(LEFT)
    wStats:SetWide(300)
    wStats:SetFont("Genkai_SmallBold")
    wStats:SetTextColor(Library.UIColors.text)
    wStats:SetText("Páginas: 0 | Palabras: 0 | Caracteres: 0")
    
    wContent.OnChange = function(self)
        local txt = self:GetValue()
        local chars = string.len(txt)
        local words = 0
        for w in string.gmatch(txt, "%S+") do words = words + 1 end
        local pgs = math.ceil(chars / 900)
        if chars == 0 then words = 0 pgs = 0 end
        wStats:SetText("Páginas: " .. pgs .. " | Palabras: " .. words .. " | Caracteres: " .. chars)
        UpdateLivePreview(false)
    end
    
    wCoverUrl.OnChange = function(self) UpdateLivePreview(false) end
    wCoverUrl.OnEnter = function(self) UpdateLivePreview(true) end
    wCoverUrl.OnLoseFocus = function(self) UpdateLivePreview(true) end
    wTitle.OnChange = function(self)
        local txt = self:GetValue()
        if string.len(txt) > 60 then
            self:SetText(string.sub(txt, 1, 60))
            self:SetCaretPos(60)
            surface.PlaySound("buttons/button11.wav")
        end
        UpdateLivePreview(false)
    end

    local btnSubmit = vgui.Create("DButton", wBottom)
    btnSubmit:Dock(RIGHT)
    btnSubmit:SetWide(150)
    btnSubmit:SetText("Enviar a revisión")
    Library.StyleButton(btnSubmit, "gold")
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

    UpdateLivePreview = function(updateImage)
        pCanvas:Clear()

        local titleText = wTitle:GetValue()
        if titleText == "" then titleText = "Sin Título" end
        
        local mainTitle = pCanvas:Add("DLabel")
        mainTitle:SetText(titleText)
        mainTitle:SetFont("Genkai_Title")
        mainTitle:SetTextColor(Library.UIColors.gold)
        mainTitle:SetContentAlignment(5)
        mainTitle:Dock(TOP)
        mainTitle:DockMargin(0, 0, 0, 15)
        mainTitle:SizeToContents()

        local rawContent = wContent:GetValue()
        if rawContent == "" then rawContent = "El contenido con formato aparecerá aquí..." end

        -- SANITIZACIÓN CRÍTICA PARA GMOD: Evita que crashee si el jugador escribe "<" o ">"
        rawContent = string.Replace(rawContent, "<", "＜")
        rawContent = string.Replace(rawContent, ">", "＞")

        local pointer = 1
        while pointer <= string.len(rawContent) do
            local imgStart, imgEnd, imgUrl = string.find(rawContent, "%[img%](.-)%[/img%]", pointer)
            local listStart, listEnd, listBody = string.find(rawContent, "%[list%](.-)%[/list%]", pointer)
            local h1Start, h1End, h1Body = string.find(rawContent, "%[h1%](.-)%[/h1%]", pointer)
            local h2Start, h2End, h2Body = string.find(rawContent, "%[h2%](.-)%[/h2%]", pointer)

            local nextTagStart = math.huge
            local tagType, tEnd, tBody

            if imgStart and imgStart < nextTagStart then nextTagStart = imgStart; tagType = "img"; tEnd = imgEnd; tBody = imgUrl end
            if listStart and listStart < nextTagStart then nextTagStart = listStart; tagType = "list"; tEnd = listEnd; tBody = listBody end
            if h1Start and h1Start < nextTagStart then nextTagStart = h1Start; tagType = "h1"; tEnd = h1End; tBody = h1Body end
            if h2Start and h2Start < nextTagStart then nextTagStart = h2Start; tagType = "h2"; tEnd = h2End; tBody = h2Body end

            if nextTagStart > pointer then
                local segment = string.sub(rawContent, pointer, nextTagStart == math.huge and string.len(rawContent) or (nextTagStart - 1))
                if string.Trim(segment) ~= "" then
                    local bbText = segment
                    
                    bbText = string.gsub(bbText, "%[b%](.-)%[/b%]", "<font=Genkai_ReaderBold>%1</font>")
                    bbText = string.gsub(bbText, "%[i%](.-)%[/i%]", "<font=Genkai_ReaderItalic>%1</font>")
                    bbText = string.gsub(bbText, "%[u%](.-)%[/u%]", "<font=Genkai_ReaderUnderline>%1</font>")
                    bbText = string.gsub(bbText, "%[color=(#%x+)%](.-)%[/color%]", function(hex, txt)
                        local r = tonumber(string.sub(hex, 2, 3), 16) or 255
                        local g = tonumber(string.sub(hex, 4, 5), 16) or 255
                        local b = tonumber(string.sub(hex, 6, 7), 16) or 255
                        return string.format("<colour=%d,%d,%d,255>%s</colour>", r, g, b, txt)
                    end)

                    local align = string.match(bbText, "%[align=(%a+)%]") or "left"
                    bbText = string.gsub(bbText, "%[align=.-%]", "")
                    bbText = string.gsub(bbText, "%[/align%]", "")
                    
                    local maxW = pCanvas:GetWide()
                    if maxW < 10 then maxW = 400 end
                    maxW = maxW - 30

                    local parsed = markup.Parse("<font=Genkai_Reader><colour=244,228,188,255>" .. bbText .. "</colour></font>", maxW)
                    if parsed then
                        local lbl = pCanvas:Add("DPanel")
                        lbl:Dock(TOP)
                        lbl:DockMargin(0, 0, 0, 8)
                        lbl:SetTall(parsed:GetHeight())
                        lbl.Paint = function(self, w, h)
                            local x = 0
                            local alignEnum = TEXT_ALIGN_LEFT
                            if align == "center" then x = w/2; alignEnum = TEXT_ALIGN_CENTER end
                            if align == "right" then x = w; alignEnum = TEXT_ALIGN_RIGHT end
                            parsed:Draw(x, 0, alignEnum, TEXT_ALIGN_TOP)
                        end
                    end
                end
                if nextTagStart == math.huge then break end
            end

            if tagType == "img" then
                local img = pCanvas:Add("DImage")
                img:Dock(TOP)
                img:SetTall(200)
                img:DockMargin(20, 10, 20, 15)
                Library.LoadWebImage(img, tBody)
            elseif tagType == "h1" or tagType == "h2" then
                local h = pCanvas:Add("DLabel")
                h:SetText(tBody)
                h:SetFont(tagType == "h1" and "Genkai_Header" or "Genkai_TextBold")
                h:SetTextColor(Library.UIColors.gold)
                h:Dock(TOP)
                h:DockMargin(0, 10, 0, 8)
                h:SizeToContents()
            elseif tagType == "list" then
                local lines = string.Explode("\n", tBody)
                for _, line in ipairs(lines) do
                    local cleanLine = string.Trim(line)
                    if cleanLine ~= "" then
                        local liText = cleanLine
                        liText = string.gsub(liText, "%[b%](.-)%[/b%]", "<font=Genkai_ReaderBold>%1</font>")
                        liText = string.gsub(liText, "%[i%](.-)%[/i%]", "<font=Genkai_ReaderItalic>%1</font>")
                        liText = string.gsub(liText, "%[u%](.-)%[/u%]", "<font=Genkai_ReaderUnderline>%1</font>")
                        liText = string.gsub(liText, "%[color=(#%x+)%](.-)%[/color%]", function(hex, txt)
                            local r = tonumber(string.sub(hex, 2, 3), 16) or 255
                            local g = tonumber(string.sub(hex, 4, 5), 16) or 255
                            local b = tonumber(string.sub(hex, 6, 7), 16) or 255
                            return string.format("<colour=%d,%d,%d,255>%s</colour>", r, g, b, txt)
                        end)

                        local maxW = pCanvas:GetWide()
                        if maxW < 10 then maxW = 400 end
                        local parsed = markup.Parse("<font=Genkai_Reader><colour=244,228,188,255> • " .. liText .. "</colour></font>", maxW - 40)
                        if parsed then
                            local li = pCanvas:Add("DPanel")
                            li:Dock(TOP)
                            li:DockMargin(15, 2, 0, 2)
                            li:SetTall(parsed:GetHeight())
                            li.Paint = function(self, w, h)
                                parsed:Draw(0, 0, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                            end
                        end
                    end
                end
            end
            pointer = tEnd + 1
        end

        if updateImage then
            Library.LoadWebImage(pCover, wCoverUrl:GetValue())
        end

        local tagKeys = {}
        for k, v in pairs(selectedTags) do table.insert(tagKeys, k) end
        local c = table.concat(tagKeys, ", ")
        if c == "" then c = "Sin etiquetas" end

        pInfo:SetText("Autor: " .. LocalPlayer():Nick() .. "\n\nEtiquetas: " .. c .. "\n\nFecha: Hoy\n\nEstado: Borrador")
    end

    timer.Simple(0.1, function() if IsValid(wContent) then UpdateLivePreview(true) end end)

    sheet:AddSheet("Escribir", tabWrite)
end