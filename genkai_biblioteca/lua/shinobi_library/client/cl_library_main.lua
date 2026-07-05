Library = Library or {}

Library.UIColors = {
    bg = Color(50, 50, 50, 255),
    panel = Color(65, 65, 65, 255),
    header = Color(40, 40, 40, 255),
    text = Color(240, 240, 240, 255),
    outline = Color(30, 30, 30, 255)
}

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
            -- Lo que queda cabe entero en una página: la añadimos completa y terminamos.
            table.insert(pages, text)
            text = ""
        else
            local chunk = string.sub(text, 1, limit)
            local lastSpace = string.find(string.reverse(chunk), " ")
            if lastSpace then
                -- Cortamos por el último espacio para no partir una palabra a la mitad.
                chunk = string.sub(text, 1, limit - lastSpace)
                text = string.sub(text, limit - lastSpace + 2)
            else
                -- CORREGIDO: no había ningún espacio en todo el bloque (palabra/URL muy larga
                -- o texto sin espacios). Antes esto provocaba que se descartara silenciosamente
                -- el resto del contenido; ahora cortamos por caracteres y seguimos paginando.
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

-- NUEVO: ventana de lectura reutilizable.
-- Antes esta misma ventana (portada, info, título, paginación, anterior/siguiente)
-- estaba copiada y pegada en cl_tab_catalog, cl_tab_write (previsualización),
-- cl_tab_mybooks (previsualización) y cl_tab_review. Ahora vive en un solo sitio,
-- así que un arreglo o cambio visual futuro solo hay que hacerlo aquí.
--
-- opts = {
--   windowPrefix   = "Leyendo" / "Revisión" / "Previsualización" (texto antes de ": <título>")
--   book           = { title, content, cover_url, author_name, category, date_created }
--   infoText       = texto ya armado para el panel izquierdo (Autor/Categoría/Fecha/etc.)
--   width, height  = tamaño de la ventana (por defecto 800x600)
--   buildLeftExtra = function(leftPanel) -- opcional, para añadir botones extra abajo a la
--                    izquierda (ej: favoritos + estrellas de valoración en el catálogo)
--   buildBottomActions = function(rightContainer, readerFrame) -- opcional, para añadir una
--                    barra de acciones (ej: aprobar/devolver en la pestaña de Revisión).
--                    Si se define, la zona de lectura se reduce para dejarle espacio.
-- }
-- Devuelve el DFrame creado.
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

    -- ==========================================
    -- PANEL IZQUIERDO: Portada e Información
    -- ==========================================
    local leftPanel = vgui.Create("DPanel", rFrame)
    leftPanel:Dock(LEFT)
    leftPanel:SetWide(220)
    leftPanel:DockMargin(5, 5, 5, 5)
    leftPanel.Paint = function(self, w, h) draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.panel) end

    local cover = vgui.Create("DImage", leftPanel)
    cover:Dock(TOP)
    cover:SetTall(200)
    cover:DockMargin(10, 10, 10, 10)
    Library.LoadWebImage(cover, book.cover_url)

    local infoLabel = vgui.Create("DLabel", leftPanel)
    infoLabel:Dock(TOP)
    infoLabel:DockMargin(10, 0, 10, 10)
    infoLabel:SetTall(100)
    infoLabel:SetWrap(true)
    infoLabel:SetText(opts.infoText or ("Autor: " .. (book.author_name or "")))

    if opts.buildLeftExtra then
        opts.buildLeftExtra(leftPanel)
    end

    -- ==========================================
    -- CONTENEDOR DERECHO: Lectura (y acciones opcionales)
    -- ==========================================
    local rightContainer = vgui.Create("DPanel", rFrame)
    rightContainer:Dock(FILL)
    rightContainer:DockMargin(0, 5, 5, 5)
    rightContainer.Paint = function() end

    if opts.buildBottomActions then
        opts.buildBottomActions(rightContainer, rFrame)
    end

    local rightPanel = vgui.Create("DPanel", rightContainer)
    rightPanel:Dock(FILL)
    rightPanel.Paint = function(self, w, h) draw.RoundedBox(0, 0, 0, w, h, Color(220, 220, 210)) end

    local safeTitle = string.Replace(book.title or "", "<", "")
    safeTitle = string.Replace(safeTitle, ">", "")
    local titleMarkup = markup.Parse("<font=DermaLarge><colour=0,0,0,255><center>" .. safeTitle .. "</center></colour></font>", width - 270)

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
    contentLbl:SetFont("Trebuchet24")
    contentLbl:SetTextColor(Color(20, 20, 20))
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

    local btnNext = vgui.Create("DButton", bottomControls)
    btnNext:Dock(RIGHT)
    btnNext:SetWide(100)
    btnNext:SetText("Siguiente")

    local pageIndicator = vgui.Create("DLabel", bottomControls)
    pageIndicator:Dock(FILL)
    pageIndicator:SetContentAlignment(5)
    pageIndicator:SetTextColor(Color(0, 0, 0))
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

function Library.OpenLibraryMenu(books)
    if IsValid(Library.MainFrame) then Library.MainFrame:Remove() end

    Library.MainFrame = vgui.Create("DFrame")
    local frame = Library.MainFrame
    
    -- NUEVO TAMAÑO MÁS GRANDE PARA LA BIBLIOTECA
    frame:SetSize(1200, 800)
    frame:Center()
    frame:SetTitle("Biblioteca Shinobi")
    frame:MakePopup()

    -- NUEVO: quitamos minimizar/maximizar (no hacen nada útil aquí), solo dejamos cerrar
    frame.btnMaxim:SetVisible(false)
    frame.btnMaxim:SetEnabled(false)
    frame.btnMinim:SetVisible(false)
    frame.btnMinim:SetEnabled(false)

    frame.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.bg)
        draw.RoundedBox(0, 0, 0, w, 25, Library.UIColors.header)
        surface.SetDrawColor(Library.UIColors.outline)
        surface.DrawOutlinedRect(0, 0, w, h)
    end

    local playerInfo = vgui.Create("DLabel", frame)
    playerInfo:SetPos(frame:GetWide() - 300, 5)
    playerInfo:SetSize(290, 15)
    playerInfo:SetContentAlignment(6)
    playerInfo:SetText(LocalPlayer():Nick() .. " | " .. team.GetName(LocalPlayer():Team()))

    local sheet = vgui.Create("DPropertySheet", frame)
    sheet:Dock(FILL)

    Library.InitTabCatalog(sheet, books)
    Library.InitTabWrite(sheet, frame)
    Library.InitTabReview(sheet, books, frame)
    Library.InitTabMyBooks(sheet, books)
    -- OCULTA: la pestaña de Perfil solo mostraba "En desarrollo...". La dejamos sin
    -- añadir al menú hasta que tenga contenido real. El archivo cl_tab_profile.lua
    -- sigue existiendo tal cual, así que basta con descomentar esta línea cuando
    -- esté lista para reactivarla.
    -- Library.InitTabProfile(sheet)
    if Library.InitTabAdmin then Library.InitTabAdmin(sheet, books, frame) end
end

net.Receive("Library_SendBooksClient", function()
    local books = net.ReadTable()
    Library.OpenLibraryMenu(books)
end)