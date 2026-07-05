function Library.InitTabReview(sheet, books, frame)
    if not Library.CanReviewClient(LocalPlayer()) then return end

    local tabReview = vgui.Create("DPanel", sheet)
    tabReview.Paint = function(self, w, h) draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.bg) end

    local revList = vgui.Create("DListView", tabReview)
    revList:Dock(FILL)
    revList:DockMargin(5, 5, 5, 5)
    revList:AddColumn("Título")
    revList:AddColumn("Autor")
    revList:AddColumn("Categoría")
    revList:AddColumn("Fecha")
    revList:AddColumn("Estado")

    local btnReview = vgui.Create("DButton", tabReview)
    btnReview:Dock(BOTTOM)
    btnReview:SetTall(35)
    btnReview:DockMargin(5, 0, 5, 5)
    btnReview:SetText("Examinar Obra Seleccionada")
    
    for _, b in pairs(books) do
        if tonumber(b.status) == 1 then
            local line = revList:AddLine(b.title, b.author_name, b.category, (b.date_created or "N/A"), "Pendiente")
            line.bookData = b
        end
    end

    btnReview.DoClick = function()
        local selected = revList:GetLine(revList:GetSelectedLine())
        if not selected then return end
        local book = selected.bookData

        Library.OpenBookReader({
            windowPrefix = "Revisión",
            book = book,
            width = 850,
            height = 650,
            infoText = "Autor: " .. book.author_name .. "\n\nCategoría: " .. book.category .. "\n\nFecha: " .. (book.date_created or "N/A"),
            buildBottomActions = function(rightContainer, revWin)
                local actionPanel = vgui.Create("DPanel", rightContainer)
                actionPanel:Dock(BOTTOM)
                actionPanel:SetTall(80)
                actionPanel:DockMargin(0, 5, 0, 0)
                actionPanel.Paint = function(self, w, h) draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.panel) end

                local obsTxt = vgui.Create("DTextEntry", actionPanel)
                obsTxt:Dock(TOP)
                obsTxt:SetTall(30)
                obsTxt:DockMargin(5, 5, 5, 0)
                obsTxt:SetPlaceholderText("Observaciones (Obligatorio para rechazar o devolver)...")

                local btnPanel = vgui.Create("DPanel", actionPanel)
                btnPanel:Dock(FILL)
                btnPanel.Paint = function() end

                local bApp = vgui.Create("DButton", btnPanel)
                bApp:Dock(LEFT)
                bApp:SetWide(295)
                bApp:DockMargin(5, 5, 0, 5)
                bApp:SetText("✔ Aprobar y Publicar")
                bApp:SetTextColor(Color(50, 200, 50))
                bApp.DoClick = function()
                    net.Start("Library_ReviewBook")
                    net.WriteInt(tonumber(book.id), 16)
                    net.WriteInt(2, 4) -- Estado 2: Publicado
                    net.WriteString("")
                    net.SendToServer()
                    revWin:Close()
                    frame:Close()
                end

                local bDev = vgui.Create("DButton", btnPanel)
                bDev:Dock(RIGHT)
                bDev:SetWide(295)
                bDev:DockMargin(0, 5, 5, 5)
                bDev:SetText("✖ Devolver al Autor")
                bDev:SetTextColor(Color(200, 50, 50))
                bDev.DoClick = function()
                    local reason = obsTxt:GetValue()
                    if reason == "" then
                        chat.AddText(Color(255, 50, 50), "Debes escribir una observación para devolver el libro.")
                        return
                    end
                    net.Start("Library_ReviewBook")
                    net.WriteInt(tonumber(book.id), 16)
                    net.WriteInt(3, 4) -- Estado 3: Devuelto
                    net.WriteString(reason)
                    net.SendToServer()
                    revWin:Close()
                    frame:Close()
                end
            end
        })
    end
    sheet:AddSheet("🔍 Revisión", tabReview)
end