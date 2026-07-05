Library = Library or {}
Library.Config = Library.Config or {}

-- TU NUEVA LISTA DE ETIQUETAS
Library.Config.Tags = {
    "Historia", "Biografía", "Aldeas", "Clanes", "Técnicas Ninja",
    "Naturalezas", "Estrategia y Combate", "Medicina", "Venenos y Antídotos",
    "Botánica", "Fauna", "Geografía", "Reliquias", "Investigación", "Leyes",
    "Diplomacia", "Academia", "Misiones", "Fuinjutsu", "Kenjutsu", "Taijutsu",
    "Ninjutsu", "Genjutsu", "Senjutsu", "Chakra", "Cultura", "Diarios"
}

-- ... (Mantén el resto de tu configuración como ReviewerJobs o AdminOverride igual)

-- Trabajos de DarkRP que pueden aprobar/rechazar libros
Library.Config.ReviewerJobs = {
    "Bibliotecario",
    "Profesor Academia",
    "Consejero",
    "Hokage"
}

Library.Config.AdminOverride = true -- SuperAdmins pueden revisar todo

-- Títulos de reputación basados en libros publicados
Library.Config.ReputationTitles = {
    [0] = "Escritor Novato",
    [3] = "Cronista",
    [10] = "Investigador",
    [25] = "Historiador",
    [50] = "Sabio"
}

-- Colores de la UI (Tema Shinobi)
Library.Config.Colors = {
    Background = Color(40, 40, 45, 240),
    Header = Color(20, 20, 25, 255),
    Text = Color(220, 220, 220, 255),
    Accent = Color(180, 50, 50, 255) -- Rojo oscuro estilo Konoha/Akatsuki
}

-- NUEVO: límites de contenido (usados por la paginación del cliente
-- y por la validación de longitud en el servidor)
Library.Config.MaxPageLength = 900 -- caracteres aprox. por página
Library.Config.MaxPages = 30       -- páginas máximas por libro

-- NUEVO: límites adicionales validados también en el servidor
Library.Config.MaxTitleLength = 60      -- caracteres máximos para el título
Library.Config.MaxCategoryLength = 100   -- caracteres máximos para la categoría
Library.Config.MaxCoverURLLength = 300  -- caracteres máximos para la URL de portada
-- MaxContentLength se calcula automáticamente a partir de MaxPageLength * MaxPages,
-- con un pequeño margen extra por si el cliente añade saltos de línea al paginar
Library.Config.MaxContentLength = Library.Config.MaxPageLength * Library.Config.MaxPages + Library.Config.MaxPages * 2

-- NUEVO: anti-flood para el envío/edición de libros (segundos entre envíos por jugador)
Library.Config.SubmitCooldown = 30

-- NUEVO: anti-flood para abrir la biblioteca (segundos entre usos del NPC por jugador).
-- Evita que spamear +use sobre el bibliotecario genere consultas SQL innecesarias.
Library.Config.OpenCooldown = 2

-- NUEVO: número máximo de etiquetas por libro. La UI ya limita a 3, pero ahora
-- el servidor también lo valida por si el envío no viene de la UI normal.
Library.Config.MaxTags = 3

-- NUEVO: límite de libros que un mismo autor puede tener a la vez en Borrador,
-- Pendiente o Devuelto (no cuenta los ya Publicados). Evita que un jugador
-- infle la base de datos acumulando cientos de borradores/pendientes.
Library.Config.MaxActiveBooksPerAuthor = 15

-- NUEVO: SteamIDs de los dueños del addon, los únicos con acceso al panel de administración.
-- Formato aceptado por cada entrada: "STEAM_0:X:XXXXXXXX" o el numérico de 17 dígitos (SteamID64).
-- Consíguelo en https://steamid.io pegando el link de tu perfil de Steam.
--
-- IMPORTANTE: esta tabla debe quedar VACÍA por defecto. Si la dejas vacía y no añades
-- ningún SteamID, NADIE (aparte de un SuperAdmin si AdminOverride está activo) podrá
-- entrar al panel de administración. Añade aquí tu(s) SteamID antes de usar el panel:
--
-- Library.Config.OwnerSteamIDs = { "STEAM_0:0:XXXXXXXX" }
Library.Config.OwnerSteamIDs = {
     "STEAM_0:0:99930114", -- <-- DESCOMENTA Y PON AQUÍ TU STEAMID
}