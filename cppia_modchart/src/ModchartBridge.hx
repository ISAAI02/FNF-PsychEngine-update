import backend.Conductor;
import flixel.FlxBasic;
import flixel.tweens.FlxEase;
import flixel.util.FlxColor;
import modchart.Config;
import modchart.Manager;
import modchart.backend.graphics.ModchartStorage;
import modchart.backend.standalone.Adapter;
import modchart.engine.PlayField;
import psychlua.LuaUtils;
import states.PlayState;

/**
 * Bridge class wrapping modchart.Manager so both HScript (.hx) and Lua (.lua)
 * can drive FunkinModchart 3D effects cleanly via CppiaLoader tags.
 *
 * Compatible with both PC (Windows/Linux) and Android (no #if desktop APIs).
 */
class ModchartBridge extends FlxBasic
{
	public var manager:Manager;
	private var _camerasSynced:Bool = false;
	private var _reportedError:Bool = false;
	private var _loggedFirstDraw:Bool = false;

	public function new()
	{
		super();
		// Safe performance defaults for 60/120+ FPS and mobile devices
		Config.RENDER_ARROW_PATHS = false;
		Config.OPTIMIZE_HOLDS = true;
		Config.COLUMN_SPECIFIC_MODIFIERS = false;
		manager = new Manager();
	}

	private function reportError(stage:String, err:Dynamic):Void
	{
		if (_reportedError)
			return;
		_reportedError = true;
		var msg:String = '[ModchartBridge $stage] ' + Std.string(err);
		trace(msg);
		#if (LUA_ALLOWED || HSCRIPT_ALLOWED)
		if (PlayState.instance != null)
		{
			try
			{
				PlayState.instance.addTextToDebug(msg, FlxColor.RED);
			}
			catch (_:Dynamic) {}
		}
		#end
	}

	private function syncCameras():Void
	{
		if (Adapter.instance == null)
			return;
		var cams = Adapter.instance.getArrowCamera();
		if (cams == null || cams.length == 0)
			return;
		cameras = cams;
		if (manager != null && manager.playfields != null)
		{
			for (pf in manager.playfields)
			{
				if (pf != null)
					pf.cameras = cams;
			}
		}
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		try
		{
			if (manager != null)
				manager.update(elapsed);
			ModchartStorage.prune(elapsed);
		}
		catch (e:Dynamic)
		{
			reportError('update', e);
		}
	}

	override public function draw():Void
	{
		super.draw();
		if (manager == null)
			return;
		if (PlayState.instance == null || PlayState.instance.strumLineNotes == null || PlayState.instance.strumLineNotes.length == 0)
			return;
		try
		{
			if (!_camerasSynced)
			{
				syncCameras();
				_camerasSynced = true;
			}
			manager.draw();
			if (!_loggedFirstDraw)
			{
				_loggedFirstDraw = true;
				var strums:Int = PlayState.instance.strumLineNotes.length;
				var notes:Int = PlayState.instance.notes != null ? PlayState.instance.notes.length : 0;
				@:privateAccess
				var drawCmds:Int = manager.renderer != null ? manager.renderer.lastDrawCount : -1;
				var camName:String = (cameras != null && cameras.length > 0 && cameras[0] == PlayState.instance.camHUD) ? 'camHUD' : (cameras != null && cameras.length > 0 ? 'other' : 'none');
				var msg:String = '[ModchartBridge draw OK] strums=$strums notes=$notes cmds=$drawCmds cam=$camName err=none';
				trace(msg);
				#if (LUA_ALLOWED || HSCRIPT_ALLOWED)
				try { PlayState.instance.addTextToDebug(msg, FlxColor.CYAN); } catch (_:Dynamic) {}
				#end
			}
		}
		catch (e:Dynamic)
		{
			reportError('draw', e);
		}
	}

	private static function resolveModifierName(name:String):String
	{
		if (name == null) return '';
		var lower:String = name.toLowerCase();
		return switch (lower)
		{
			case 'rotatex', 'rotatey', 'rotatez': 'rotate';
			case 'transformx', 'transformy', 'transformz', 'x', 'y', 'z': 'transform';
			default: lower;
		};
	}

	private static function resolvePercentName(name:String):String
	{
		if (name == null) return '';
		var lower:String = name.toLowerCase();
		return switch (lower)
		{
			case 'transformx': 'x';
			case 'transformy': 'y';
			case 'transformz': 'z';
			default: name;
		};
	}

	private function getCurrentBeat():Float
	{
		if (PlayState.instance != null)
		{
			@:privateAccess
			return PlayState.instance.curDecBeat;
		}
		return Conductor.crochet > 0 ? (Conductor.songPosition / Conductor.crochet) : 0.0;
	}

	/**
	 * Adds a FunkinModchart modifier (e.g. drunk, tipsy, rotate, transform, rotateY, transformZ).
	 */
	public function addModifier(name:String, ?player:Int = -1):Void
	{
		if (manager == null || name == null || name.length == 0)
			return;
		var modName:String = resolveModifierName(name);
		manager.addModifier(modName, player != null ? player : -1);
	}

	/**
	 * Sets a modifier percent immediately.
	 */
	public function setPercent(name:String, value:Float, ?player:Int = -1):Void
	{
		if (manager == null || name == null || name.length == 0)
			return;
		var pctName:String = resolvePercentName(name);
		manager.setPercent(pctName, value, player != null ? player : -1);
	}

	/**
	 * Eases a modifier percent over `durationBeats` starting at the current beat.
	 */
	public function easePercent(name:String, targetValue:Float, durationBeats:Float, easeName:String, ?player:Int = -1):Void
	{
		if (manager == null || name == null || name.length == 0)
			return;
		var pctName:String = resolvePercentName(name);
		var easeFn = LuaUtils.getTweenEaseByString(easeName != null ? easeName : 'linear');
		if (easeFn == null)
			easeFn = FlxEase.linear;
		var curBeat:Float = getCurrentBeat();
		manager.ease(pctName, curBeat, durationBeats, targetValue, easeFn, player != null ? player : -1);
	}

	/**
	 * Safely clears queued events and resets modifier percents on all playfields.
	 */
	@:access(modchart.engine.PlayField)
	@:access(modchart.engine.events.EventManager)
	@:access(modchart.engine.modifiers.ModifierGroup)
	public function clear():Void
	{
		if (manager == null || manager.playfields == null)
			return;

		for (pf in manager.playfields)
		{
			if (pf == null) continue;

			if (pf.events != null)
			{
				pf.events.eventCount = 0;
				pf.events.table.clear();
				var list = pf.events.eventList;
				if (list != null)
				{
					for (i in 0...list.length)
						list[i] = null;
				}
			}

			if (pf.modifiers != null && pf.modifiers.percents != null)
			{
				@:privateAccess
				var vec = pf.modifiers.percents.vector;
				if (vec != null)
				{
					for (i in 0...vec.length)
					{
						var arr = vec[i];
						if (arr != null)
						{
							for (p in 0...arr.length)
								arr[p] = 0.0;
						}
					}
				}
			}
		}

		ModchartStorage.dispose();
	}

	override public function destroy():Void
	{
		ModchartStorage.dispose();
		if (manager != null)
		{
			var mgr:Manager = manager;
			manager = null;
			if (Manager.instance == mgr)
				Manager.instance = null;
			mgr.destroy();
		}
		super.destroy();
	}
}
