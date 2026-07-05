function Library.InitTabProfile(sheet)
    local tabProfile = vgui.Create("DPanel", sheet)
    tabProfile.Paint = function(self, w, h) draw.RoundedBox(0, 0, 0, w, h, Library.UIColors.bg) end
    
    local profLbl = vgui.Create("DLabel", tabProfile)
    profLbl:Dock(FILL)
    profLbl:SetContentAlignment(5)
    profLbl:SetFont("DermaLarge")
    profLbl:SetText("Perfil de Escritor\nEn desarrollo...")
    
    sheet:AddSheet("👤 Perfil", tabProfile)
end