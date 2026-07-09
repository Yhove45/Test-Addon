-- Declaramos las fuentes por seguridad, por si este script carga antes
surface.CreateFont("Genkai_ReaderBold", { font = "Noto Sans", size = 22, weight = 700, extended = true, antialias = true })
surface.CreateFont("Genkai_ReaderItalic", { font = "Noto Sans", size = 22, weight = 400, italic = true, extended = true, antialias = true })
surface.CreateFont("Genkai_ReaderUnderline", { font = "Noto Sans", size = 22, weight = 400, underline = true, extended = true, antialias = true })

function Library.InitTabMyBooks(sheet, books, isBanned)
    local tabMyBooks = vgui.Create("DPanel", sheet)
    tabMyBooks.Paint = function(self, w, h) draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.bg) end

    local myList = vgui.Create("DListView", tabMyBooks)
    myList:Dock(FILL)
    myList:DockMargin(5, 5, 5, 5)
    myList:SetDataHeight(28)
    myList:AddColumn("Título")
    myList:AddColumn("Etiquetas")
    myList:AddColumn("Estado")
    Library.StyleListView(myList, "Todavía no has publicado ningún libro.")

    local mySteamID = LocalPlayer():SteamID()
    for _, b in pairs(books) do
        if b.author_steamid == mySteamID then
            local statusStr, statusColor = Library.GetBookStatusInfo(b.status)

            local line = myList:AddLine(b.title, b.category, statusStr)
            line.bookData = b
            Library.StyleListViewLine(line)

            local statusLbl = line.Columns[3]
            if IsValid(statusLbl) then
                statusLbl:SetTextColor(statusColor)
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
    Library.StyleButton(btnEdit, "gold")
    
    if isBanned then
        btnEdit:SetText("Edición Bloqueada (Baneado)")
        btnEdit:SetEnabled(false)
        btnEdit.Paint = function(self, w, h)
            draw.RoundedBox(6, 0, 0, w, h, Color(50, 20, 20))
        end
    else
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
            editWin:SetSize(900, 700)
            editWin:Center()
            editWin:SetTitle("Editando: " .. book.title)
            editWin:MakePopup()
            editWin.Paint = function(self, w, h)
                draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.bg)
                draw.RoundedBox(0, 0, 0, w, 25, Library.UIColors.header)
                surface.SetDrawColor(Library.UIColors.outline)
                surface.DrawOutlinedRect(0, 0, w, h)
            end
            Library.StyleFrameChrome(editWin, "Genkai_TextBold")

            if status == 3 and book.reject_reason and book.reject_reason ~= "" then
                local reasonLbl = vgui.Create("DLabel", editWin)
                reasonLbl:Dock(TOP)
                reasonLbl:SetTall(40)
                reasonLbl:DockMargin(5, 5, 5, 5)
                reasonLbl:SetFont("Genkai_TextBold")
                reasonLbl:SetTextColor(Color(255, 100, 100))
                reasonLbl:SetWrap(true)
                reasonLbl:SetText("MOTIVO DEL RECHAZO: " .. book.reject_reason)
            end

            -- ==========================================
            -- NUEVO: el editor ya no tiene su propio panel de previsualización
            -- casero (el que parseaba BBCode a mano y se veía distinto al
            -- resto). Ocupa toda la ventana y usa el mismo botón
            -- "Vista previa en vivo" que abre la ventana REAL del lector
            -- (Library.OpenBookReader), igual que en "Escribir". Así se ve
            -- exactamente igual en todos los lugares donde se puede leer un
            -- libro: catálogo, revisión, escribir y aquí.
            -- ==========================================
            local editorPanel = vgui.Create("DPanel", editWin)
            editorPanel:Dock(FILL)
            editorPanel:DockMargin(5, 5, 5, 5)
            editorPanel.Paint = function() end

            local previewPages = { "" }
            local previewWindow = nil -- referencia a la ventana de "vista previa en vivo"
            local UpdateLivePreview -- forward-declarada: los botones de etiquetas (más abajo) la usan antes de que se asigne

            local wTitle = vgui.Create("DTextEntry", editorPanel)
            wTitle:Dock(TOP)
            wTitle:SetText(book.title)
            wTitle:DockMargin(0, 0, 0, 5)
            Library.StyleTextEntry(wTitle)

            local tagContainer = vgui.Create("DPanel", editorPanel)
            tagContainer:Dock(TOP)
            tagContainer:SetTall(130)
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
                btn:SetSize(115, 22)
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
            wCoverUrl:SetText(book.cover_url or "")
            wCoverUrl:SetPlaceholderText("URL de Portada")
            Library.StyleTextEntry(wCoverUrl)

            -- BARRA DE HERRAMIENTAS BBCODE EN VENTANA DE EDICIÓN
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
                    Derma_StringRequest("Insertar Imagen", "Pega el enlace directo:", "", function(url)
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
            wContent:SetMultiline(true)
            wContent:SetText(book.content)
            wContent:DockMargin(0, 0, 0, 5)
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
            wStats:SetText("Calculando métricas...")

            -- construye la tabla "book" con los datos actuales del borrador
            local function BuildDraftBook()
                local tagKeys = {}
                for k, v in pairs(selectedTags) do table.insert(tagKeys, k) end
                local category = table.concat(tagKeys, ", ")
                if category == "" then category = "Sin etiquetas" end

                return {
                    id = book.id,
                    title = wTitle:GetValue(),
                    content = wContent:GetValue(),
                    cover_url = wCoverUrl:GetValue(),
                    category = category,
                    author_name = LocalPlayer():Nick(),
                    date_created = book.date_created or os.date("%Y-%m-%d %H:%M:%S"),
                    views = book.views or 0
                }
            end

            local function BuildDraftInfoText(draftBook)
                local safeTags = string.Replace(draftBook.category or "", ", ", " - ")
                return "Autor: " .. draftBook.author_name .. "\n\nEtiquetas: " .. safeTags ..
                    "\n\nFecha: " .. draftBook.date_created .. "\n\n(Vista previa en vivo, no está publicado)"
            end

            -- Vista previa EN VIVO: abre la MISMA ventana que usará
            -- cualquier jugador (Library.OpenBookReader) y la mantiene
            -- refrescada mientras editas. Un segundo clic la cierra.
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
                previewWindow = Library.OpenBookReader({
                    windowPrefix = "Vista previa",
                    book = draftBook,
                    infoText = BuildDraftInfoText(draftBook)
                })
            end

            local btnSubmitUpdate = vgui.Create("DButton", wBottomButtons)
            btnSubmitUpdate:Dock(RIGHT)
            btnSubmitUpdate:SetWide(180)
            btnSubmitUpdate:SetText("Guardar y Re-enviar")
            Library.StyleButton(btnSubmitUpdate, "gold")
            
            btnSubmitUpdate.DoClick = function()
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

            -- Recalcula el número real de páginas (mismo sistema de bloques
            -- por altura que usa el lector) y refresca la vista previa en
            -- vivo si está abierta.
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

                local pgs = (chars == 0) and 0 or #previewPages
                wStats:SetText("Páginas: " .. pgs .. " | Palabras: " .. words .. " | Caracteres: " .. chars)
            end

            wCoverUrl.OnChange = function(self) UpdateLivePreview() end
            wTitle.OnChange = function(self) UpdateLivePreview() end

            wContent.OnChange(wContent)
        end
    end

    sheet:AddSheet("Mis Libros", tabMyBooks)
end