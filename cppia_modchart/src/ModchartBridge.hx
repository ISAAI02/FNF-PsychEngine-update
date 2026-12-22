import backend.Conductor;
import flixel.FlxBasic;
import flixel.tweens.FlxEase;
import modchart.Config;
import modchart.Manager;
import modchart.backend.graphics.ModchartStorage;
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

	public function new()
	{
		super();
		// Safe performance defaults for 60/120+ FPS and mobile devices
		Config.RENDER_ARROW_PATHS = false;
		manager = new Manager();
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (manager != null)
			manager.update(elapsed);
		ModchartStorage.prune(elapsed);
	}

	override public function draw():Void
	{
		super.draw();
		if (manager != null)
			manager.draw();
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
