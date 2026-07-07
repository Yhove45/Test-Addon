-- ==============================================================================
-- PESTAÑA ADMIN (Rediseño Premium Genkai)
-- ==============================================================================

Library.AdminSessionActive = false

-- Escucha si el servidor aceptó la verificación
net.Receive("Library_AdminSuccess", function()
    Library.AdminSessionActive = true
    surface.PlaySound("buttons/button9.wav")
end)

function Library.InitTabAdmin(sheet, books, frame)
    local me = LocalPlayer()
    local owners = Library.Config.OwnerSteamIDs or {}

    local hasAccess = false
    if me:IsSuperAdmin() then hasAccess = true end
    for _, owner in ipairs(owners) do
        if owner ~= "" and (me:SteamID() == owner or me:SteamID64() == owner) then
            hasAccess = true
            break
        end
    end

    if not hasAccess then return end

    Library.AdminSessionActive = false

    local tabAdmin = vgui.Create("DPanel", sheet)
    tabAdmin.Paint = function(self, w, h) draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.bg) end

    -- ==========================================
    -- ESTADO 1: PANTALLA DE VERIFICACIÓN
    -- ==========================================
    local authPanel = vgui.Create("DPanel", tabAdmin)
    authPanel:Dock(FILL)
    authPanel.Paint = function() end

    local lockIcon = vgui.Create("DLabel", authPanel)
    lockIcon:Dock(TOP)
    lockIcon:DockMargin(0, 100, 0, 10)
    lockIcon:SetTall(40)
    lockIcon:SetContentAlignment(5)
    lockIcon:SetFont("Genkai_Title")
    lockIcon:SetTextColor(Color(212, 80, 80))
    lockIcon:SetText("| ACCESO RESTRINGIDO |")
    
    local subtitle = vgui.Create("DLabel", authPanel)
    subtitle:Dock(TOP)
    subtitle:DockMargin(0, 0, 0, 30)
    subtitle:SetTall(60)
    subtitle:SetContentAlignment(5)
    subtitle:SetFont("Genkai_Text")
    subtitle:SetTextColor(Library.UIColors.text)
    subtitle:SetText("El acceso a este panel está restringido por SteamID.\nHaz clic para verificar tu identidad ante el servidor.")

    local btnLogin = vgui.Create("DButton", authPanel)
    btnLogin:SetSize(350, 45)
    btnLogin:SetText("Verificar identidad")
    btnLogin:SetFont("Genkai_TextBold")
    btnLogin:SetTextColor(Color(0,0,0))
    btnLogin.Paint = function(self, w, h)
        local bg = self:IsHovered() and Color(255, 255, 255) or Library.UIColors.gold
        draw.RoundedBox(6, 0, 0, w, h, bg)
    end
    btnLogin.DoClick = function()
        net.Start("Library_VerifyAdmin")
        net.SendToServer()
    end
    authPanel.PerformLayout = function(self, w, h)
        btnLogin:SetPos((w - btnLogin:GetWide()) / 2, 220)
    end

    -- ==========================================
    -- ESTADO 2: PANEL DE CONTROL DESBLOQUEADO
    -- ==========================================
    local controlPanel = vgui.Create("DPanel", tabAdmin)
    controlPanel:Dock(FILL)
    controlPanel:SetVisible(false)
    controlPanel.Paint = function() end

    -- Posiciones de columnas centralizadas en una sola tabla para que el header y
    -- cada fila usen siempre los mismos valores. Incluye "SteamID Autor".
    local COLS = {
        { label = "ID",             x = 20  },
        { label = "Título",         x = 70  },
        { label = "Autor",          x = 320 },
        { label = "SteamID Autor",  x = 480 },
        { label = "Estado",         x = 650 },
        { label = "Revisor",        x = 800 },
        { label = "SteamID Revisor",x = 950 },
    }

    -- Encabezado estilizado
    local header = vgui.Create("DPanel", controlPanel)
    header:Dock(TOP)
    header:SetTall(35)
    header:DockMargin(10, 10, 10, 0)
    header.Paint = function(self, w, h)
        draw.RoundedBoxEx(6, 0, 0, w, h, Library.UIColors.gold, true, true, false, false)
        for _, col in ipairs(COLS) do
            draw.SimpleText(col.label, "Genkai_SmallBold", col.x, h/2, Color(0,0,0), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    -- Declaramos banInput aquí para poder llamarlo en el scroll
    local banInput 

    -- Lista personalizada
    local scroll = vgui.Create("DScrollPanel", controlPanel)
    scroll:Dock(FILL)
    scroll:DockMargin(10, 0, 10, 10)
    Library.StyleScrollbar(scroll)
    
    local selectedBookID = nil

    for _, b in pairs(books) do
        local row = scroll:Add("DButton")
        row:Dock(TOP)
        row:SetTall(35)
        row:DockMargin(0, 0, 0, 2)
        row:SetText("")
        -- Aviso de que los SteamID de autor/revisor son clicables con el botón derecho.
        row:SetTooltip("Click izq. para seleccionar / Click derecho sobre un SteamID para abrir su perfil")
        
        local statStr = "En Revisión"
        local statCol = Color(200, 200, 100)
        if tonumber(b.status) == 2 then statStr = "Publicado"; statCol = Color(100, 200, 100)
        elseif tonumber(b.status) == 3 then statStr = "Rechazado"; statCol = Color(200, 100, 100) end

        row.Paint = function(self, w, h)
            local isSel = (selectedBookID == tonumber(b.id))
            draw.RoundedBox(0, 0, 0, w, h, isSel and Color(212, 175, 55, 40) or Color(30, 30, 30, 150))

            draw.SimpleText(b.id, "Genkai_SmallBold", COLS[1].x, h/2, Library.UIColors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(string.sub(b.title or "", 1, 24), "Genkai_SmallBold", COLS[2].x, h/2, Library.UIColors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(string.sub(b.author_name or "", 1, 15), "Genkai_SmallBold", COLS[3].x, h/2, Color(150, 150, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(b.author_steamid or "N/A", "Genkai_SmallBold", COLS[4].x, h/2, Color(180, 200, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(statStr, "Genkai_SmallBold", COLS[5].x, h/2, statCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(b.reviewer_name or "N/A", "Genkai_SmallBold", COLS[6].x, h/2, Color(200, 200, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(b.reviewer_steamid or "N/A", "Genkai_SmallBold", COLS[7].x, h/2, Color(120, 120, 120), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        row.OnMousePressed = function(self, keyCode)
            if keyCode == MOUSE_RIGHT then
                local mx = select(1, self:CursorPos())
                local steamidToOpen = nil

                if mx >= COLS[4].x and mx < COLS[5].x and b.author_steamid and b.author_steamid ~= "" then
                    steamidToOpen = b.author_steamid
                elseif mx >= COLS[7].x and b.reviewer_steamid and b.reviewer_steamid ~= "" then
                    steamidToOpen = b.reviewer_steamid
                end

                if steamidToOpen then
                    local sid64 = util.SteamIDTo64(steamidToOpen)
                    if sid64 and sid64 ~= "0" then
                        gui.OpenURL("https://steamcommunity.com/profiles/" .. sid64)
                        surface.PlaySound("UI/buttonclick.wav")
                    end
                end
                return
            end
            
            -- Click izquierdo selecciona la fila e inserta el SteamID en el input
            selectedBookID = tonumber(b.id)
            if b.author_steamid and IsValid(banInput) then
                banInput:SetValue(b.author_steamid)
            end
            surface.PlaySound("UI/buttonclick.wav")
        end
    end

    -- ==========================================
    -- NUEVO: PANEL DE BANEO DE AUTORES
    -- ==========================================
    local banPanel = vgui.Create("DPanel", controlPanel)
    banPanel:Dock(BOTTOM)
    banPanel:SetTall(50)
    banPanel:DockMargin(10, 0, 10, 5)
    banPanel.Paint = function(self, w, h)
        draw.RoundedBox(6, 0, 0, w, h, Color(30, 30, 30, 200))
    end

    banInput = vgui.Create("DTextEntry", banPanel)
    banInput:Dock(LEFT)
    banInput:SetWide(220)
    banInput:DockMargin(10, 10, 10, 10)
    banInput:SetPlaceholderText("SteamID del infractor...")
    Library.StyleTextEntry(banInput)

    local btnBan = vgui.Create("DButton", banPanel)
    btnBan:Dock(LEFT)
    btnBan:SetWide(100)
    btnBan:DockMargin(0, 10, 5, 10)
    btnBan:SetText("Banear")
    Library.StyleButton(btnBan, "danger")
    btnBan.DoClick = function()
        local sid = banInput:GetValue()
        if sid == "" then return end
        net.Start("Library_ToggleBan")
        net.WriteString(sid)
        net.WriteBool(true)
        net.SendToServer()
        surface.PlaySound("buttons/button14.wav")
    end

    local btnUnban = vgui.Create("DButton", banPanel)
    btnUnban:Dock(LEFT)
    btnUnban:SetWide(100)
    btnUnban:DockMargin(0, 10, 10, 10)
    btnUnban:SetText("Desbanear")
    Library.StyleButton(btnUnban, "success")
    btnUnban.DoClick = function()
        local sid = banInput:GetValue()
        if sid == "" then return end
        net.Start("Library_ToggleBan")
        net.WriteString(sid)
        net.WriteBool(false)
        net.SendToServer()
        surface.PlaySound("buttons/button9.wav")
    end

    local btnDelete = vgui.Create("DButton", controlPanel)
    btnDelete:Dock(BOTTOM)
    btnDelete:SetTall(40)
    btnDelete:DockMargin(10, 5, 10, 10)
    btnDelete:SetText("ELIMINAR LIBRO SELECCIONADO")
    btnDelete:SetFont("Genkai_TextBold")
    btnDelete:SetTextColor(Color(255, 255, 255))
    btnDelete.Paint = function(self, w, h)
        draw.RoundedBox(6, 0, 0, w, h, self:IsHovered() and Color(150, 40, 40) or Color(80, 20, 20))
    end
    btnDelete.DoClick = function()
        if not selectedBookID then return end
        net.Start("Library_DeleteBook")
        net.WriteInt(selectedBookID, 16)
        net.SendToServer()
        frame:Close()
    end

    tabAdmin.Think = function()
        if Library.AdminSessionActive and not controlPanel:IsVisible() then
            authPanel:SetVisible(false)
            controlPanel:SetVisible(true)
        end
    end

    sheet:AddSheet("Admin", tabAdmin, "icon16/shield.png")
end