-- Prueba de FunkinModchart.cppia desde Lua (PC y Android)
-- Coloca FunkinModchart.cppia en: mods/<tu_mod>/plugins/FunkinModchart.cppia

function onCreatePost()
    if not loadCppia('plugins/FunkinModchart.cppia') then
        debugPrint('Error cargando FunkinModchart.cppia', 'FF4444')
        return
    end

    if not createCppia('modchart3d', 'ModchartBridge') then
        debugPrint('Error creando ModchartBridge', 'FF4444')
        return
    end

    addCppia('modchart3d')

    callCppia('modchart3d', 'addModifier', { 'drunk' })
    callCppia('modchart3d', 'addModifier', { 'tipsy' })
    callCppia('modchart3d', 'addModifier', { 'rotate' })
    callCppia('modchart3d', 'addModifier', { 'transform' })

    callCppia('modchart3d', 'setPercent', { 'drunk', 0.35 })
    callCppia('modchart3d', 'setPercent', { 'tipsy', 0.25 })
    callCppia('modchart3d', 'easePercent', { 'rotateY', 25, 4, 'quadOut' })
    callCppia('modchart3d', 'easePercent', { 'transformZ', -120, 4, 'cubeInOut' })
    debugPrint('FunkinModchart 3D OK (Lua)', '44FF44')
end

function onDestroy()
    removeCppia('modchart3d')
end
