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

    -- ==========================================
    -- NUEVO: el editor ahora ocupa todo el ancho de la pestaña. El panel
    -- de previsualización embebida (portada + título + páginas a la
    -- derecha) se eliminó porque ya no es necesario: el botón
    -- "Vista previa en vivo" abre la ventana REAL del lector
    -- (Library.OpenBookReader) y la mantiene sincronizada mientras
    -- escribes, lo cual es más fiable que una réplica visual aparte.
    -- ==========================================
    local editorPanel = vgui.Create("DPanel", tabWrite)
    editorPanel:Dock(FILL)
    editorPanel:DockMargin(5, 5, 5, 5)
    editorPanel.Paint = function() end

    local previewPages = { "" }
    local currentPreviewPage = 1
    local previewWindow = nil -- referencia a la ventana de "vista previa en vivo" (Library.OpenBookReader real)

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
            UpdateLivePreview()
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
    wBottom:SetTall(65)
    wBottom.Paint = function() end

    local wBottomButtons = vgui.Create("DPanel", wBottom)
    wBottomButtons:Dock(BOTTOM)
    wBottomButtons:SetTall(30)
    wBottomButtons.Paint = function() end

    local wStats = vgui.Create("DLabel", wBottom)
    wStats:Dock(TOP)
    wStats:SetTall(25)
    wStats:SetFont("Genkai_SmallBold")
    wStats:SetTextColor(Library.UIColors.text)
    wStats:SetText("Páginas: 0 | Palabras: 0 | Caracteres: 0")

    -- ==========================================
    -- construye la tabla "book" con los datos actuales del borrador,
    -- reutilizada tanto para abrir la ventana en vivo como para
    -- refrescarla cada vez que cambias algo.
    -- ==========================================
    local function BuildDraftBook()
        local tagKeys = {}
        for k, v in pairs(selectedTags) do table.insert(tagKeys, k) end
        local category = table.concat(tagKeys, ", ")
        if category == "" then category = "Sin etiquetas" end

        return {
            id = "preview",
            title = wTitle:GetValue(),
            content = wContent:GetValue(),
            cover_url = wCoverUrl:GetValue(),
            category = category,
            author_name = LocalPlayer():Nick(),
            date_created = os.date("%Y-%m-%d %H:%M:%S"),
            views = 0
        }
    end

    local function BuildDraftInfoText(draftBook)
        local safeTags = string.Replace(draftBook.category or "", ", ", " - ")
        return "Autor: " .. draftBook.author_name .. "\n\nEtiquetas: " .. safeTags ..
            "\n\nFecha: " .. draftBook.date_created .. "\n\n(Vista previa en vivo, no está publicado)"
    end

    -- ==========================================
    -- Vista previa EN VIVO. Abre la MISMA ventana que usará cualquier
    -- jugador (Library.OpenBookReader, 800x600 por defecto, igual que
    -- al leer desde el catálogo) y la deja abierta. Mientras escribes,
    -- esa ventana se refresca sola (ver UpdateLivePreview más abajo).
    -- Un segundo clic la cierra.
    -- ==========================================
    local btnPreviewReal = vgui.Create("DButton", wBottomButtons)
    btnPreviewReal:Dock(RIGHT)
    btnPreviewReal:SetWide(160)
    btnPreviewReal:DockMargin(0, 0, 5, 0)
    btnPreviewReal:SetText("👁 Vista previa en vivo")
    Library.StyleButton(btnPreviewReal, "ghost")
    btnPreviewReal.DoClick = function()
        if IsValid(previewWindow) then
            previewWindow:Close()
            previewWindow = nil
            return
        end

        local draftBook = BuildDraftBook()
        if draftBook.title == "" and draftBook.content == "" then
            chat.AddText(Color(255, 200, 100), "Escribe algo primero para poder previsualizarlo.")
            return
        end

        previewWindow = Library.OpenBookReader({
            windowPrefix = "Vista previa",
            book = draftBook,
            infoText = BuildDraftInfoText(draftBook)
        })
    end

    local btnSubmit = vgui.Create("DButton", wBottomButtons)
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

    -- ==========================================
    -- UpdateLivePreview ahora solo se encarga de:
    -- 1) recalcular las páginas reales con el mismo sistema de bloques
    --    por altura que usa Library.OpenBookReader (para que el contador
    --    "Páginas: X" de las estadísticas coincida con lo que vería un
    --    jugador leyendo el libro, en vez de una estimación por
    --    caracteres que no tenía en cuenta títulos, listas o imágenes)
    -- 2) si la ventana de "vista previa en vivo" está abierta,
    --    refrescarla con los datos actuales (RefreshBook), usando la
    --    MISMA función que ve el jugador al leer.
    -- ==========================================
    UpdateLivePreview = function()
        local rawContent = wContent:GetValue()
        rawContent = string.Replace(rawContent, "<", "＜")
        rawContent = string.Replace(rawContent, ">", "＞")

        local wrapWidth = math.max((Library.Config.ReaderDefaultWidth or 800) - 280, 200)
        local maxContentHeight = math.max((Library.Config.ReaderDefaultHeight or 600) - 180, 150)
        local blocks = Library.BuildBookBlocks(rawContent, wrapWidth, maxContentHeight)
        previewPages = Library.PaginateBlocks(blocks, maxContentHeight)

        if IsValid(previewWindow) and previewWindow.RefreshBook then
            local draftBook = BuildDraftBook()
            previewWindow.RefreshBook(draftBook, BuildDraftInfoText(draftBook))
        end
    end

    wContent.OnChange = function(self)
        local txt = self:GetValue()
        local chars = string.len(txt)
        local words = 0
        for w in string.gmatch(txt, "%S+") do words = words + 1 end
        if chars == 0 then words = 0 end

        UpdateLivePreview()

        -- El número de páginas mostrado aquí coincide EXACTAMENTE con el
        -- número real de páginas que generará Library.CreatePages (el
        -- mismo sistema que usa el lector).
        local pgs = (chars == 0) and 0 or #previewPages
        wStats:SetText("Páginas: " .. pgs .. " | Palabras: " .. words .. " | Caracteres: " .. chars)
    end

    wCoverUrl.OnChange = function(self) UpdateLivePreview() end
    wTitle.OnChange = function(self)
        local txt = self:GetValue()
        if string.len(txt) > 60 then
            self:SetText(string.sub(txt, 1, 60))
            self:SetCaretPos(60)
            surface.PlaySound("buttons/button11.wav")
        end
        UpdateLivePreview()
    end

    UpdateLivePreview()

    sheet:AddSheet("Escribir", tabWrite)
end