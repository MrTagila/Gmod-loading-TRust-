--[[
    Rust-style экран загрузки на чистом Lua
    Путь: garrysmod/addons/rust_esc/lua/autorun/client/cl_rust_loading.lua

    Показывается, как только на клиенте запустился Lua, и держится
    до входа на сервер (InitPostEntity). Файлы с сервера в это время
    уже скачаны, поэтому прогресс-бар тут "бегущий", без процентов.
]]

if SERVER then return end

local CFG = {
    ServerName = nil, -- nil = hostname сервера
    MinTime    = 2.5, -- минимум секунд на экране, чтобы не мелькало
    Tips = {
        "Первым делом сделайте каменную кирку и факел.",
        "Не бегите на шум в одиночку: у незнакомцев может быть засада.",
        "Не храните всё в одном сундуке. Разделяйте запасы.",
        "Ночью по-настоящему темно. Без света врага увидите последним.",
        "Доверяйте осторожно: союзник сегодня может стать грабителем завтра.",
    },
}

local RUST = Color(205, 65, 43)
local TEXT = Color(217, 211, 199)
local DIM  = Color(138, 132, 122)

local function S(n) return math.floor(n * ScrH() / 1080 + 0.5) end

local function MakeFonts()
    local f = "Roboto Condensed"
    surface.CreateFont("RustLoad.Title", { font = f, size = S(64), weight = 800, extended = true })
    surface.CreateFont("RustLoad.Tip",   { font = f, size = S(34), weight = 500, extended = true })
    surface.CreateFont("RustLoad.Small", { font = f, size = S(24), weight = 500, extended = true })
end

local function DrawLogo(x, y, size)
    surface.SetDrawColor(RUST)
    surface.DrawRect(x, y, size, size)

    local barW,  barH  = math.floor(size * 0.64), math.floor(size * 0.17)
    local stemW, stemH = math.floor(size * 0.20), math.floor(size * 0.46)
    local top = y + math.floor(size * 0.22)

    surface.SetDrawColor(235, 230, 220)
    surface.DrawRect(x + math.floor((size - barW) / 2), top, barW, barH)
    surface.DrawRect(x + math.floor((size - stemW) / 2), top + barH, stemW, stemH)
end

-- Большая T-плата справа
local function DrawPlate(cx, cy, h)
    local w = math.floor(h * 0.85)
    local barH = math.floor(h * 0.2)
    local stemW = math.floor(w * 0.35)
    local x = cx - w / 2
    local y = cy - h / 2

    surface.SetDrawColor(RUST)
    surface.DrawRect(x, y, w, barH)
    surface.DrawRect(cx - stemW / 2, y + barH, stemW, h - barH)

    -- "заклёпки"
    surface.SetDrawColor(23, 22, 21, 140)
    local r = math.max(4, math.floor(h * 0.012))
    for _, p in ipairs({
        { x + h * 0.05, y + barH * 0.5 }, { x + w - h * 0.05, y + barH * 0.5 },
        { cx - stemW * 0.25, y + h - h * 0.05 }, { cx + stemW * 0.25, y + h - h * 0.05 },
    }) do
        surface.DrawRect(p[1] - r, p[2] - r, r * 2, r * 2)
    end
end

local LOAD
local started = 0

local function RemoveLoading()
    if not IsValid(LOAD) or LOAD.Closing then return end
    LOAD.Closing = true
    LOAD:SetMouseInputEnabled(false)
    LOAD:SetKeyboardInputEnabled(false)
    LOAD:AlphaTo(0, 0.4, 0, function(_, pnl)
        if IsValid(pnl) then pnl:Remove() end
    end)
end

local function CreateLoading()
    if IsValid(LOAD) then return end
    MakeFonts()

    started = CurTime()
    local tipIndex = math.random(#CFG.Tips)
    local nextTip = CurTime() + 6

    LOAD = vgui.Create("EditablePanel")
    LOAD:SetSize(ScrW(), ScrH())
    LOAD:SetPos(0, 0)
    LOAD:SetZPos(32767)
    LOAD:MakePopup()
    LOAD:SetKeyboardInputEnabled(false)

    function LOAD:Think()
        if CurTime() > nextTip then
            tipIndex = tipIndex % #CFG.Tips + 1
            nextTip = CurTime() + 6
        end
    end

    function LOAD:Paint(w, h)
        surface.SetDrawColor(23, 22, 21, 255)
        surface.DrawRect(0, 0, w, h)

        -- шапка
        local pad = S(70)
        local logo = S(96)
        DrawLogo(pad, pad, logo)

        local name = string.upper(CFG.ServerName or GetHostName() or "SERVER")
        draw.SimpleText(name, "RustLoad.Title", pad + logo + S(24), pad + logo * 0.5, TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        draw.SimpleText("Подключение к серверу", "RustLoad.Small", pad + logo + S(24), pad + logo * 0.5, DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        -- плита
        DrawPlate(w * 0.74, h * 0.46, h * 0.62)

        -- совет
        draw.SimpleText("Совет", "RustLoad.Small", pad, h - S(250), RUST, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(CFG.Tips[tipIndex], "RustLoad.Tip", pad, h - S(215), TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        -- бегущая полоса
        local barY = h - S(70)
        local barH = math.max(3, S(6))
        surface.SetDrawColor(255, 255, 255, 25)
        surface.DrawRect(pad, barY, w - pad * 2, barH)

        local seg = (w - pad * 2) * 0.25
        local t = (CurTime() * 0.6) % 1.4 - 0.2
        local sx = pad + t * (w - pad * 2)
        local x1 = math.max(pad, sx)
        local x2 = math.min(w - pad, sx + seg)
        if x2 > x1 then
            surface.SetDrawColor(RUST)
            surface.DrawRect(x1, barY, x2 - x1, barH)
        end

        draw.SimpleText("Загрузка…", "RustLoad.Small", pad, barY - S(34), DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end
end

-- Показываем сразу, если мы ещё не в игре
timer.Simple(0, function()
    if not IsValid(LocalPlayer()) then CreateLoading() end
end)

-- Убираем, когда вошли на сервер (но не раньше MinTime)
hook.Add("InitPostEntity", "RustLoad.Finish", function()
    local left = math.max(0, CFG.MinTime - (CurTime() - started))
    timer.Simple(left, RemoveLoading)
end)

-- Страховка: если что-то пошло не так, экран не зависнет навсегда
timer.Simple(120, RemoveLoading)

-- Ручной тест из консоли: rust_loading_test (закрыть: rust_loading_close)
concommand.Add("rust_loading_test", CreateLoading)
concommand.Add("rust_loading_close", RemoveLoading)

print("[RustESC] cl_rust_loading.lua loaded")
