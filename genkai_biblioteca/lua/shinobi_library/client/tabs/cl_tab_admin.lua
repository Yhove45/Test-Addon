Library.AdminSessionActive = false

-- Escucha si el servidor aceptó la verificación
net.Receive("Library_AdminSuccess", function()
    Library.AdminSessionActive = true
    surface.PlaySound("buttons/button9.wav")
end)

function Library.InitTabAdmin(sheet, books, frame)
    local me = LocalPlayer()
    local owners = Library.Config.OwnerSteamIDs or {}

    -- PERMISO: Te deja entrar si tu SteamID está en la lista O si eres SuperAdmin (ideal para pruebas locales)
    local hasAccess = false
    if me:IsSuperAdmin() then hasAccess = true end
    for _, owner in ipairs(owners) do
        if owner ~= "" and (me:SteamID() == owner or me:SteamID64() == owner) then
            hasAccess = true
            break
        end
    end

    if not hasAccess then return end

    -- Aseguramos que CADA VEZ que se abre la biblioteca, el panel empiece bloqueado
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
    lockIcon:SetContentAlignment(5)
    lockIcon:SetFont("DermaLarge")
    lockIcon:SetTextColor(Color(255, 100, 100))
    lockIcon:SetText("[ ACCESO RESTRINGIDO ]")

    local subtitle = vgui.Create("DLabel", authPanel)
    subtitle:Dock(TOP)
    subtitle:DockMargin(0, 0, 0, 30)
    subtitle:SetContentAlignment(5)
    subtitle:SetText("El acceso a este panel está restringido por SteamID.\nHaz clic para verificar tu identidad ante el servidor.")

    local btnLogin = vgui.Create("DButton", authPanel)
    btnLogin:SetSize(350, 45)
    btnLogin:SetText("Verificar identidad")
    btnLogin:SetFont("DermaDefaultBold")
    btnLogin.DoClick = function()
        net.Start("Library_VerifyAdmin")
        net.SendToServer()
    end

    -- Centrado dinámico del botón de verificación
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

    local adminList = vgui.Create("DListView", controlPanel)
    adminList:Dock(FILL)
    adminList:DockMargin(5, 5, 5, 5)
    adminList:AddColumn("ID"):SetFixedWidth(40)
    adminList:AddColumn("Título")
    adminList:AddColumn("Autor")
    adminList:AddColumn("SteamID") 
    adminList:AddColumn("Estado"):SetFixedWidth(100)

    for _, b in pairs(books) do
        local st = "Desconocido"
        if tonumber(b.status) == 0 then st = "Borrador"
        elseif tonumber(b.status) == 1 then st = "Pendiente"
        elseif tonumber(b.status) == 2 then st = "Publicado"
        elseif tonumber(b.status) == 3 then st = "Devuelto" end
        
        local line = adminList:AddLine(b.id, b.title, b.author_name, b.author_steamid, st)
        line.bookData = b
    end

    local botPanel = vgui.Create("DPanel", controlPanel)
    botPanel:Dock(BOTTOM)
    botPanel:SetTall(40)
    botPanel.Paint = function() end

    local btnDelete = vgui.Create("DButton", botPanel)
    btnDelete:Dock(RIGHT)
    btnDelete:SetWide(250)
    btnDelete:DockMargin(5, 5, 5, 5)
    btnDelete:SetText("Eliminar Libro Seleccionado")
    btnDelete:SetTextColor(Color(255, 50, 50))
    
    btnDelete.DoClick = function()
        local selectedLine = adminList:GetSelectedLine()
        if not selectedLine then return end
        
        local selected = adminList:GetLine(selectedLine)
        if not selected then return end
        local book = selected.bookData

        Derma_Query("¿Estás seguro de que deseas eliminar permanentemente '" .. book.title .. "'?\n\nEsta acción NO se puede deshacer.", "Confirmar Eliminación",
            "Eliminar", function()
                net.Start("Library_DeleteBook")
                net.WriteInt(tonumber(book.id), 16)
                net.SendToServer()
                frame:Close()
            end,
            "Cancelar", function() end
        )
    end

    -- Lógica de transición de estados por sesión activa
    tabAdmin.Think = function()
        if Library.AdminSessionActive and not controlPanel:IsVisible() then
            authPanel:SetVisible(false)
            controlPanel:SetVisible(true)
        end
    end

    sheet:AddSheet("Admin", tabAdmin)
end