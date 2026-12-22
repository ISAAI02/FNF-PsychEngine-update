// Prueba de FunkinModchart.cppia desde HScript (PC y Android)
// Coloca FunkinModchart.cppia en: mods/<tu_mod>/plugins/FunkinModchart.cppia

var mc = null;

function onCreatePost() {
	if (!loadCppia('plugins/FunkinModchart.cppia')) {
		debugPrint('Error cargando FunkinModchart.cppia', 0xFFFF4444);
		return;
	}

	mc = createCppia('modchart3d', 'ModchartBridge');
	if (mc == null) {
		debugPrint('Error creando ModchartBridge', 0xFFFF4444);
		return;
	}

	addCppia('modchart3d');

	mc.addModifier('drunk');
	mc.addModifier('tipsy');
	mc.addModifier('rotate');
	mc.addModifier('transform');

	mc.setPercent('drunk', 0.35);
	mc.setPercent('tipsy', 0.25);
	mc.easePercent('rotateY', 25, 4, 'quadOut');
	mc.easePercent('transformZ', -120, 4, 'cubeInOut');
	debugPrint('FunkinModchart 3D OK (HScript)', 0xFF44FF44);
}

function onDestroy() {
	removeCppia('modchart3d');
	mc = null;
}
