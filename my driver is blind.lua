local TECLA_ACTIVAR = Enum.KeyCode.B

local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")

local activo = false
local efectosOcultos = {}

-- Valores reales que el juego cree que tiene
local fakeSettings = {
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    GlobalShadows = Lighting.GlobalShadows,
    Brightness = Lighting.Brightness,
    FogColor = Lighting.FogColor,
    FogEnd = Lighting.FogEnd,
    FogStart = Lighting.FogStart,
    ClockTime = Lighting.ClockTime
}

-- Bypass de lectura/escritura (Metatable Hooking)
local mt = getrawmetatable(game)
local old_index = mt.__index
local old_newindex = mt.__newindex
setreadonly(mt, false)

mt.__index = newcclosure(function(t, k)
    if not checkcaller() and t == Lighting and activo then
        if fakeSettings[k] ~= nil then
            return fakeSettings[k] -- Le miente al juego diciéndole que todo sigue oscuro
        end
    end
    return old_index(t, k)
end)

mt.__newindex = newcclosure(function(t, k, v)
    if not checkcaller() and t == Lighting then
        if fakeSettings[k] ~= nil then
            fakeSettings[k] = v -- Si el juego intenta cambiar el clima, guardamos su cambio en secreto
            if activo then return end -- Pero no dejamos que afecte nuestra iluminación bufeada
        end
    end
    old_newindex(t, k, v)
end)

setreadonly(mt, true)

-- Ocultar efectos atmosféricos sin eliminarlos del todo (cambiando su clase de forma interna)
local function ocultarAtmosfera()
    for _, objeto in ipairs(Lighting:GetChildren()) do
        if objeto:IsA("Atmosphere") or objeto:IsA("Sky") or objeto:IsA("Clouds") or objeto:IsA("PostEffect") then
            if objeto.Parent == Lighting then
                table.insert(efectosOcultos, objeto)
                objeto.Parent = nil -- Bypass visual simple
            end
        end
    end
end

local function restaurarAtmosfera()
    for _, objeto in ipairs(efectosOcultos) do
        if objeto then objeto.Parent = Lighting end
    end
    efectosOcultos = {}
end

-- Bucle seguro y camuflado
task.spawn(function()
    while true do
        task.wait(0.1) -- Evita saturar la memoria y pasar desapercibido
        if activo then
            -- Aplicamos los cambios usando funciones nativas para evitar loops detectables
            old_newindex(Lighting, "Ambient", Color3.fromRGB(255, 255, 255))
            old_newindex(Lighting, "OutdoorAmbient", Color3.fromRGB(255, 255, 255))
            old_newindex(Lighting, "GlobalShadows", false)
            old_newindex(Lighting, "Brightness", 4)
            old_newindex(Lighting, "ClockTime", 14)
            old_newindex(Lighting, "FogColor", Color3.fromRGB(255, 255, 255))
            old_newindex(Lighting, "FogStart", 999999)
            old_newindex(Lighting, "FogEnd", 999999)
        end
    end
end)

local function desactivar()
    activo = false
    restaurarAtmosfera()
    -- Devolver manualmente todo al estado que el juego guardó
    old_newindex(Lighting, "Ambient", fakeSettings.Ambient)
    old_newindex(Lighting, "OutdoorAmbient", fakeSettings.OutdoorAmbient)
    old_newindex(Lighting, "GlobalShadows", fakeSettings.GlobalShadows)
    old_newindex(Lighting, "Brightness", fakeSettings.Brightness)
    old_newindex(Lighting, "ClockTime", fakeSettings.ClockTime)
    old_newindex(Lighting, "FogColor", fakeSettings.FogColor)
    old_newindex(Lighting, "FogStart", fakeSettings.FogStart)
    old_newindex(Lighting, "FogEnd", fakeSettings.FogEnd)
end

-- Activación por teclado limpia
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == TECLA_ACTIVAR then
        if activo then
            desactivar()
        else
            ocultarAtmosfera()
            activo = true
        end
    end
end)
