--[[
    Rust-style ESC menu
    Путь: garrysmod/addons/rust_esc/lua/autorun/client/cl_rust_esc.lua
]]

if SERVER then return end

-- =====================================================================
-- НАСТРОЙКИ
-- =====================================================================
local CFG = {
    -- nil = брать название сервера автоматически (hostname)
    ServerName = nil,

    -- Ссылки в меню. Пустой список = ссылок не будет
    Links = {
        { "DISCORD", "https://discord.gg/yourinvite" },
        { "ПРАВИЛА", "https://example.com/rules" },
        { "ДОНАТ",   "https://example.com/donate" },
    },

    ShowReconnect = true,
}

local COL = {
    Rust    = Color(205, 65, 43),
    RustDim = Color(120, 34, 24),
    Panel   = Color(22, 21, 20, 238),
    Text    = Color(217, 211, 199),
    TextDim = Color(138, 132, 122),
    White   = Color(255, 255, 255),
}

-- =====================================================================
-- ШРИФТЫ (пересоздаются при смене разрешения)
-- =====================================================================
local function S(n) return math.floor(n * ScrH() / 1080 + 0.5) end

local function MakeFonts()
    local f = "Roboto Condensed"
    surface.CreateFont("RustESC.Btn",   { font = f, size = S(30), weight = 600, extended = true })
    surface.CreateFont("RustESC.Title", { font = f, size = S(42), weight = 800, extended = true })
    surface.CreateFont("RustESC.Sub",   { font = f, size = S(22), weight = 500, extended = true })
    surface.CreateFont("RustESC.Info",  { font = f, size = S(24), weight = 500, extended = true })
end
MakeFonts()
hook.Add("OnScreenSizeChanged", "RustESC.Fonts", MakeFonts)

-- =====================================================================
-- ВСПОМОГАТЕЛЬНОЕ
-- =====================================================================
local blur = Material("pp/blurscreen")

local function DrawBlur(panel, amount)
    local x, y = panel:LocalToScreen(0, 0)
    surface.SetDrawColor(255, 255, 255)
    surface.SetMaterial(blur)
    for i = 1, 3 do
        blur:SetFloat("$blur", (i / 3) * amount)
        blur:Recompute()
        render.UpdateScreenEffectTexture()
        surface.DrawTexturedRect(-x, -y, ScrW(), ScrH())
    end
end

-- Логотип "T": ржавый квадрат с белой буквой, без внешних файлов
local function DrawLogo(x, y, size)
    surface.SetDrawColor(COL.Rust)
    surface.DrawRect(x, y, size, size)

    local barW,  barH  = math.floor(size * 0.64), math.floor(size * 0.17)
    local stemW, stemH = math.floor(size * 0.20), math.floor(size * 0.46)
    local top = y + math.floor(size * 0.22)

    surface.SetDrawColor(235, 230, 220)
    surface.DrawRect(x + math.floor((size - barW) / 2), top, barW, barH)
    surface.DrawRect(x + math.floor((size - stemW) / 2), top + barH, stemW, stemH)
end

-- Обрезка длинного текста с "…"
local function Fit(text, font, maxW)
    surface.SetFont(font)
    if surface.GetTextSize(text) <= maxW then return text end
    while #text > 1 and surface.GetTextSize(text .. "…") > maxW do
        text = string.sub(text, 1, utf8.offset(text, -1) - 1)
    end
    return text .. "…"
end

-- =====================================================================
-- КНОПКА
-- =====================================================================
local BTN = {}

function BTN:Init()
    self:SetText("")
    self.Fill = 0
    self.Label = ""
    self.Danger = false
    self.NeedConfirm = false
    self.Confirming = false
    self.ConfirmUntil = 0
end

function BTN:OnCursorEntered()
    surface.PlaySound("garrysmod/ui_hover.wav")
end

function BTN:DoClick()
    surface.PlaySound("garrysmod/ui_click.wav")

    if self.NeedConfirm and not self.Confirming then
        self.Confirming = true
        self.ConfirmUntil = CurTime() + 3
        return
    end

    if self.Callback then self.Callback() end
end

function BTN:Think()
    if self.Confirming and CurTime() > self.ConfirmUntil then
        self.Confirming = false
    end
end

function BTN:Paint(w, h)
    self.Fill = Lerp(FrameTime() * 14, self.Fill, self:IsHovered() and 1 or 0)

    surface.SetDrawColor(0, 0, 0, 125)
    surface.DrawRect(0, 0, w, h)

    -- заливка выезжает слева при наведении
    local fillCol = self.Danger and COL.RustDim or COL.Rust
    surface.SetDrawColor(fillCol)
    surface.DrawRect(0, 0, math.floor(w * self.Fill), h)

    -- маркер слева
    surface.SetDrawColor(self.Danger and COL.Rust or Color(90, 88, 84))
    surface.DrawRect(0, 0, S(4), h)

    local txt = self.Confirming and "НАЖМИТЕ ЕЩЁ РАЗ" or self.Label
    local c = self.Confirming and COL.White or Color(
        Lerp(self.Fill, COL.Text.r, 255),
        Lerp(self.Fill, COL.Text.g, 255),
        Lerp(self.Fill, COL.Text.b, 255)
    )
    draw.SimpleText(txt, "RustESC.Btn", S(26), h / 2, c, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

vgui.Register("RustESC.Button", BTN, "DButton")

-- =====================================================================
-- МЕНЮ
-- =====================================================================
local MENU
local bypass, bypassUntil = false, 0

local function CloseMenu()
    if not IsValid(MENU) or MENU.Closing then return end
    MENU.Closing = true
    MENU:SetMouseInputEnabled(false)
    MENU:SetKeyboardInputEnabled(false)
    MENU:AlphaTo(0, 0.1, 0, function(_, pnl)
        if IsValid(pnl) then pnl:Remove() end
    end)
end

local function OpenMenu()
    if IsValid(MENU) then MENU:Remove() end

    local pw  = S(470)   -- ширина левой колонки
    local pad = S(56)

    MENU = vgui.Create("EditablePanel")
    MENU:SetSize(ScrW(), ScrH())
    MENU:SetPos(0, 0)
    MENU:MakePopup()
    MENU:SetAlpha(0)
    MENU:AlphaTo(255, 0.15, 0)

    local serverName = string.upper(CFG.ServerName or GetHostName() or "SERVER")

    function MENU:Paint(w, h)
        DrawBlur(self, 4)

        surface.SetDrawColor(0, 0, 0, 150)
        surface.DrawRect(0, 0, w, h)

        surface.SetDrawColor(COL.Panel)
        surface.DrawRect(0, 0, pw, h)

        surface.SetDrawColor(COL.Rust)
        surface.DrawRect(pw, 0, S(3), h)

        -- шапка
        local logo = S(84)
        DrawLogo(pad, S(72), logo)
        local tx = pad + logo + S(22)
        local name = Fit(serverName, "RustESC.Title", pw - tx - pad + S(20))
        draw.SimpleText(name, "RustESC.Title", tx, S(72) + logo * 0.5, COL.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        draw.SimpleText("ПАУЗА", "RustESC.Sub", tx, S(72) + logo * 0.5, COL.TextDim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        -- сводка внизу
        local lp = LocalPlayer()
        local ping = IsValid(lp) and lp:Ping() or 0
        local y = h - S(70)
        draw.SimpleText("Игроков: " .. player.GetCount() .. " / " .. game.MaxPlayers(), "RustESC.Info", pad, y - S(60), COL.TextDim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText("Карта: " .. game.GetMap(), "RustESC.Info", pad, y - S(30), COL.TextDim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText("Пинг: " .. ping .. " мс", "RustESC.Info", pad, y, COL.TextDim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        -- профиль игрока справа сверху
        if IsValid(lp) then
            local nick = Fit(lp:Nick(), "RustESC.Btn", S(360))
            draw.SimpleText(nick, "RustESC.Btn", w - S(56) - S(64) - S(16), S(56) + S(32), COL.Text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    -- аватар
    local avatar = vgui.Create("AvatarImage", MENU)
    avatar:SetSize(S(64), S(64))
    avatar:SetPos(ScrW() - S(56) - S(64), S(56))
    avatar:SetPlayer(LocalPlayer(), 184)

    -- список кнопок
    local items = {
        { label = "ПРОДОЛЖИТЬ", fn = CloseMenu },
        { label = "НАСТРОЙКИ", fn = function()
            bypass, bypassUntil = true, CurTime() + 0.5
            CloseMenu()
            RunConsoleCommand("gamemenucommand", "OpenOptionsDialog")
        end },
    }

    for _, link in ipairs(CFG.Links) do
        items[#items + 1] = { label = link[1], fn = function() gui.OpenURL(link[2]) end }
    end

    if CFG.ShowReconnect then
        items[#items + 1] = { label = "ПЕРЕПОДКЛЮЧИТЬСЯ", confirm = true, fn = function() RunConsoleCommand("retry") end }
    end

    items[#items + 1] = { label = "ОТКЛЮЧИТЬСЯ", confirm = true, danger = true, fn = function() RunConsoleCommand("disconnect") end }

    local y = S(250)
    local bw, bh, gap = pw - pad * 2, S(62), S(10)

    for _, it in ipairs(items) do
        local b = vgui.Create("RustESC.Button", MENU)
        b:SetPos(pad, y)
        b:SetSize(bw, bh)
        b.Label = it.label
        b.Danger = it.danger or false
        b.NeedConfirm = it.confirm or false
        b.Callback = it.fn
        y = y + bh + gap
    end

    -- клик по тёмной области справа закрывает меню
    local closer = vgui.Create("DButton", MENU)
    closer:SetPos(pw + S(3), 0)
    closer:SetSize(ScrW() - pw - S(3), ScrH())
    closer:SetText("")
    closer.Paint = function() end
    closer.DoClick = CloseMenu
    closer:MoveToBack()
    avatar:MoveToFront()
end

-- =====================================================================
-- ПЕРЕХВАТ ESC
-- =====================================================================
local nextToggle = 0

hook.Add("PreRender", "RustESC.Intercept", function()
    if not IsValid(LocalPlayer()) then return end

    if not gui.IsGameUIVisible() then
        if bypass and CurTime() > bypassUntil then bypass = false end
        return
    end

    -- пока открыты штатные настройки, не мешаем им
    if bypass then return end

    gui.HideGameUI()

    if CurTime() < nextToggle then return end
    nextToggle = CurTime() + 0.2

    if IsValid(MENU) and not MENU.Closing then
        CloseMenu()
    else
        OpenMenu()
    end
end)

concommand.Add("rust_esc_toggle", function()
    if IsValid(MENU) and not MENU.Closing then CloseMenu() else OpenMenu() end
end)

print("[RustESC] cl_rust_esc.lua loaded")
