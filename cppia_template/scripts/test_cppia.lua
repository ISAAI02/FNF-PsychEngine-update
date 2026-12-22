-- Ejemplo de uso en Lua (comparte el mismo registro por tag con HScript)
-- Coloca TestPlugin.cppia en: mods/<tu_mod>/plugins/TestPlugin.cppia
-- y este script en: mods/<tu_mod>/scripts/test_cppia.lua

function onCreatePost()
    if not loadCppia('plugins/TestPlugin.cppia') then
        debugPrint('No se pudo cargar TestPlugin.cppia', 'FF4444')
        return
    end

    -- En Lua, createCppia devuelve true/false
    local ok = createCppia('miPlugin', 'TestPlugin', { 200, 180, 0xFF00FFFF })
    if not ok then
        debugPrint('No se pudo crear TestPlugin desde Lua', 'FF4444')
        return
    end

    setObjectCamera('miPlugin', 'hud')
    addCppia('miPlugin')

    callCppia('miPlugin', 'setSpeed', { 120 })
    local info = callCppia('miPlugin', 'getInfo')
    debugPrint('Lua OK: ' .. tostring(info), '44FF44')
end

function onBeatHit()
    callCppia('miPlugin', 'pulse', { 1.35 })
end

function onDestroy()
    removeCppia('miPlugin')
end
