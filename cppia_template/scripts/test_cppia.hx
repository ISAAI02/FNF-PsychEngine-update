// Ejemplo de uso en HScript (hscript-iris)
// Coloca TestPlugin.cppia en: mods/<tu_mod>/plugins/TestPlugin.cppia
// y este script en: mods/<tu_mod>/scripts/test_cppia.hx

var plugin = null;

function onCreatePost() {
	if (!loadCppia('plugins/TestPlugin.cppia')) {
		debugPrint('No se pudo cargar TestPlugin.cppia', 0xFFFF4444);
		return;
	}

	// En HScript, createCppia devuelve la instancia real directamente
	plugin = createCppia('miPlugin', 'TestPlugin', [200, 180, 0xFF00FFFF]);
	if (plugin == null) {
		debugPrint('No se pudo crear la instancia TestPlugin', 0xFFFF4444);
		return;
	}

	// Opcional: si lo creaste desde Lua, puedes obtenerlo con getCppia('miPlugin')
	plugin.cameras = [game.camHUD];
	addCppia('miPlugin');

	// Llamada directa o via callCppia
	callCppia('miPlugin', 'setSpeed', [120]);
	debugPrint('HScript OK: ' + callCppia('miPlugin', 'getInfo'), 0xFF44FF44);
}

function onBeatHit() {
	var p = getCppia('miPlugin');
	if (p != null) {
		p.pulse(1.35);
	}
}

function onDestroy() {
	removeCppia('miPlugin');
	plugin = null;
}
