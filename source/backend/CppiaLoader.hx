package backend;

#if (cpp && CPPIA_ALLOWED)
import flixel.FlxBasic;
import flixel.FlxG;
import flixel.FlxState;
import flixel.util.FlxColor;
import haxe.io.Bytes;
import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;
import states.PlayState;

@:keep
class CppiaLoader
{
	/** Archivos .cppia ya ejecutados en memoria (no se limpia en clearInstances para no re-ejecutar bytecode). */
	public static var loadedFiles:Map<String, Bool> = new Map<String, Bool>();

	/** Instancias activas registradas por etiqueta (tag). */
	public static var instances:Map<String, Dynamic> = new Map<String, Dynamic>();

	private static final EMPTY_ARGS:Array<Dynamic> = [];

	private static function logError(msg:String):Void
	{
		var fullMsg:String = '[CppiaLoader] $msg';
		trace(fullMsg);
		#if (LUA_ALLOWED || HSCRIPT_ALLOWED)
		if (PlayState.instance != null)
		{
			try
			{
				PlayState.instance.addTextToDebug(fullMsg, FlxColor.RED);
			}
			catch (_:Dynamic) {}
		}
		#end
	}

	private static function resolvePath(path:String):Null<String>
	{
		if (path == null) return null;
		var clean:String = StringTools.trim(path);
		if (clean.length == 0) return null;
		clean = StringTools.replace(clean, '\\', '/');

		var candidates:Array<String> = [clean];
		if (!StringTools.endsWith(clean.toLowerCase(), '.cppia'))
			candidates.push(clean + '.cppia');

		for (candidate in candidates)
		{
			#if MODS_ALLOWED
			var modPath:String = Paths.modFolders(candidate);
			if (FileSystem.exists(modPath) && !FileSystem.isDirectory(modPath))
				return modPath;
			#end

			if (FileSystem.exists(candidate) && !FileSystem.isDirectory(candidate))
				return candidate;
		}
		return null;
	}

	private static function normalizeCacheKey(resolvedPath:String):String
	{
		try
		{
			return Path.normalize(FileSystem.fullPath(resolvedPath));
		}
		catch (_:Dynamic)
		{
			return Path.normalize(resolvedPath);
		}
	}

	private static function getVariablesMap():Null<Map<String, Dynamic>>
	{
		if (PlayState.instance != null)
			return PlayState.instance.variables;

		var state:MusicBeatState = MusicBeatState.getState();
		if (state != null)
			return state.variables;

		return null;
	}

	private static function getTargetState():Null<FlxState>
	{
		if (PlayState.instance != null)
			return PlayState.instance;
		return FlxG.state;
	}

	private static function disposeInstance(obj:Dynamic):Void
	{
		if (obj == null) return;
		try
		{
			if (Std.isOfType(obj, FlxBasic))
			{
				var basic:FlxBasic = cast obj;
				if (PlayState.instance != null && PlayState.instance.members != null && PlayState.instance.members.indexOf(basic) != -1)
					PlayState.instance.remove(basic, true);
				else if (FlxG.state != null && FlxG.state != PlayState.instance && FlxG.state.members != null && FlxG.state.members.indexOf(basic) != -1)
					FlxG.state.remove(basic, true);
				basic.destroy();
			}
			else
			{
				var destroyFn:Dynamic = Reflect.field(obj, 'destroy');
				if (destroyFn != null && Reflect.isFunction(destroyFn))
					Reflect.callMethod(obj, destroyFn, EMPTY_ARGS);
			}
		}
		catch (e:Dynamic)
		{
			logError('Error al liberar instancia CPPIA: $e');
		}
	}

	/**
	 * Carga y ejecuta el bytecode de un archivo .cppia desde bytes.
	 * Si el archivo ya fue cargado anteriormente, retorna true sin re-ejecutarlo.
	 */
	public static function load(path:String):Bool
	{
		try
		{
			var resolved:Null<String> = resolvePath(path);
			if (resolved == null)
			{
				logError('No se encontro el archivo CPPIA: "$path"');
				return false;
			}

			var cacheKey:String = normalizeCacheKey(resolved);
			if (loadedFiles.exists(cacheKey))
				return true;

			var bytes:Bytes = File.getBytes(resolved);
			if (bytes == null || bytes.length == 0)
			{
				logError('El archivo CPPIA esta vacio o no se pudo leer: "$resolved"');
				return false;
			}

			cpp.cppia.Host.run(bytes);
			loadedFiles.set(cacheKey, true);
			return true;
		}
		catch (e:Dynamic)
		{
			logError('Error al cargar "$path": $e');
			return false;
		}
	}

	/**
	 * Crea una instancia de `className`, la registra bajo `tag` en `instances`
	 * y en `PlayState.instance.variables`, y devuelve el objeto real (o null si falla).
	 */
	public static function create(tag:String, className:String, ?args:Array<Dynamic>):Dynamic
	{
		if (tag == null || tag.length == 0 || className == null || className.length == 0)
		{
			logError('create(): tag o className invalido.');
			return null;
		}

		try
		{
			var cls:Class<Dynamic> = Type.resolveClass(className);
			if (cls == null)
			{
				logError('create("$tag"): clase no encontrada "$className".');
				return null;
			}

			if (instances.exists(tag))
				removeInstance(tag);

			var instance:Dynamic = Type.createInstance(cls, args != null ? args : EMPTY_ARGS);
			if (instance == null)
			{
				logError('create("$tag"): Type.createInstance devolvio null para "$className".');
				return null;
			}

			instances.set(tag, instance);
			var vars:Null<Map<String, Dynamic>> = getVariablesMap();
			if (vars != null)
				vars.set(tag, instance);

			return instance;
		}
		catch (e:Dynamic)
		{
			logError('Error en create("$tag", "$className"): $e');
			return null;
		}
	}

	/** Devuelve la instancia registrada bajo `tag`, o null si no existe. */
	public static function get(tag:String):Dynamic
	{
		if (tag == null || tag.length == 0) return null;
		return instances.get(tag);
	}

	/** Agrega una instancia FlxBasic registrada bajo `tag` al estado actual (PlayState / FlxG.state). */
	public static function addToState(tag:String):Bool
	{
		if (tag == null || tag.length == 0) return false;

		try
		{
			var obj:Dynamic = instances.get(tag);
			if (obj == null)
			{
				logError('addToState("$tag"): no existe ninguna instancia con ese tag.');
				return false;
			}

			if (!Std.isOfType(obj, FlxBasic))
			{
				logError('addToState("$tag"): la instancia no hereda de FlxBasic.');
				return false;
			}

			var state:FlxState = getTargetState();
			if (state == null)
			{
				logError('addToState("$tag"): no hay un FlxState activo.');
				return false;
			}

			var basic:FlxBasic = cast obj;
			if (state.members == null || state.members.indexOf(basic) == -1)
				state.add(basic);

			return true;
		}
		catch (e:Dynamic)
		{
			logError('Error en addToState("$tag"): $e');
			return false;
		}
	}

	/** Invoca un metodo por nombre sobre la instancia registrada bajo `tag`. */
	public static function call(tag:String, funcName:String, ?args:Array<Dynamic>):Dynamic
	{
		if (tag == null || tag.length == 0 || funcName == null || funcName.length == 0)
			return null;

		try
		{
			var obj:Dynamic = instances.get(tag);
			if (obj == null)
			{
				logError('call("$tag", "$funcName"): no existe ninguna instancia con ese tag.');
				return null;
			}

			var fn:Dynamic = Reflect.field(obj, funcName);
			if (fn == null)
				fn = Reflect.getProperty(obj, funcName);

			if (fn == null || !Reflect.isFunction(fn))
			{
				logError('call("$tag", "$funcName"): metodo no encontrado o no invocable.');
				return null;
			}

			return Reflect.callMethod(obj, fn, args != null ? args : EMPTY_ARGS);
		}
		catch (e:Dynamic)
		{
			logError('Error en call("$tag", "$funcName"): $e');
			return null;
		}
	}

	/** Elimina y destruye una instancia individual por `tag`. */
	public static function removeInstance(tag:String):Bool
	{
		if (tag == null || !instances.exists(tag)) return false;

		var obj:Dynamic = instances.get(tag);
		instances.remove(tag);

		var vars:Null<Map<String, Dynamic>> = getVariablesMap();
		if (vars != null && vars.exists(tag) && vars.get(tag) == obj)
			vars.remove(tag);

		disposeInstance(obj);
		return true;
	}

	/**
	 * Limpia y destruye todas las instancias activas al salir o reiniciar PlayState
	 * sin limpiar `loadedFiles`, evitando fugas de RAM y recargas de bytecode.
	 */
	public static function clearInstances():Void
	{
		var vars:Null<Map<String, Dynamic>> = getVariablesMap();
		var tags:Array<String> = [for (tag in instances.keys()) tag];

		for (tag in tags)
		{
			var obj:Dynamic = instances.get(tag);
			instances.remove(tag);

			if (vars != null && vars.exists(tag) && vars.get(tag) == obj)
				vars.remove(tag);

			disposeInstance(obj);
		}

		instances.clear();
	}
}
#end
