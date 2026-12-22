package modchart.backend.standalone.adapters.psych;

#if (FM_ENGINE_VERSION == "1.0" || FM_ENGINE_VERSION == "0.7")
import backend.ClientPrefs;
import backend.Conductor;
import objects.Note;
import objects.NoteSplash;
import objects.StrumNote as Strum;
import states.PlayState;
#else
import ClientPrefs;
import Conductor;
import Note;
import PlayState;
import StrumNote as Strum;
#end
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import modchart.Manager;
import modchart.backend.standalone.IAdapter;

class Psych implements IAdapter {
	private var __fCrochet:Float = 0;
	private var _pspr:Array<Array<Array<FlxSprite>>> = [[[], [], [], []], [[], [], [], []]];

	public function new() {
		try {
			setupLuaFunctions();
		} catch (e) {
			trace('[FunkinModchart Psych Adapter] Failed while adding lua functions: $e');
		}
	}

	public function onModchartingDispose() {}

	public function onModchartingInitialization() {
		__fCrochet = (Conductor.crochet + 8) / 4;
	}

	private function setupLuaFunctions() {
		#if LUA_ALLOWED
		// todo
		#end
	}

	public function isTapNote(sprite:FlxSprite) {
		return sprite is Note;
	}

	// Song related
	public function getSongPosition():Float {
		return Conductor.songPosition;
	}

	public function getCurrentBeat():Float {
		@:privateAccess
		return PlayState.instance.curDecBeat;
	}

	public function getCurrentCrochet():Float {
		return Conductor.crochet;
	}

	public function getBeatFromStep(step:Float)
		return step * .25;

	public function arrowHit(arrow:FlxSprite) {
		if (arrow is Note)
			return cast(arrow, Note).wasGoodHit;
		return false;
	}

	public function isHoldEnd(arrow:FlxSprite) {
		if (arrow is Note) {
			final castedNote = cast(arrow, Note);

			if (castedNote.nextNote != null)
				return !castedNote.nextNote.isSustainNote;
		}
		return false;
	}

	public function getLaneFromArrow(arrow:FlxSprite) {
		if (arrow is Note)
			return cast(arrow, Note).noteData;
		else if (arrow is Strum) @:privateAccess
			return cast(arrow, Strum).noteData;
		#if (FM_ENGINE_VERSION >= "1.0")
		if (arrow is NoteSplash) @:privateAccess
			return cast(arrow, NoteSplash).babyArrow.noteData;
		#end

		return 0;
	}

	public function getPlayerFromArrow(arrow:FlxSprite) {
		if (arrow is Note)
			return cast(arrow, Note).mustPress ? 1 : 0;
		if (arrow is Strum) @:privateAccess
			return cast(arrow, Strum).player;
		#if (FM_ENGINE_VERSION >= "1.0")
		if (arrow is NoteSplash) @:privateAccess
			return cast(arrow, NoteSplash).babyArrow.player;
		#end
		return 0;
	}

	public function getKeyCount(?player:Int = 0):Int {
		return 4;
	}

	public function getPlayerCount():Int {
		return 2;
	}

	public function getTimeFromArrow(arrow:FlxSprite) {
		if (arrow is Note)
			return cast(arrow, Note).strumTime;

		return 0;
	}

	public function getHoldSubdivisions(hold:FlxSprite):Int {
		return 2;
	}

	public function getHoldLength(item:FlxSprite):Float
		return __fCrochet;

	public function getHoldParentTime(arrow:FlxSprite) {
		final note:Note = cast arrow;
		return note.parent.strumTime;
	}

	public function getDownscroll():Bool {
		#if (FM_ENGINE_VERSION >= "0.7")
		return ClientPrefs.data.downScroll;
		#else
		return ClientPrefs.downScroll;
		#end
	}

	inline function getStrumFromInfo(lane:Int, player:Int):Strum {
		var group = player == 0 ? PlayState.instance.opponentStrums : PlayState.instance.playerStrums;
		if (group == null)
			return null;
		var members = group.members;
		if (members == null)
			return null;

		if (lane >= 0 && lane < members.length) {
			var direct = members[lane];
			@:privateAccess
			if (direct != null && direct.noteData == lane)
				return direct;
		}

		var len = members.length;
		for (i in 0...len) {
			var str = members[i];
			@:privateAccess
			if (str != null && str.noteData == lane)
				return str;
		}
		return null;
	}

	public function getDefaultReceptorX(lane:Int, player:Int):Float {
		var strum = getStrumFromInfo(lane, player);
		return strum != null ? strum.x : 0.0;
	}

	public function getDefaultReceptorY(lane:Int, player:Int):Float {
		var strum = getStrumFromInfo(lane, player);
		if (strum == null)
			return 0.0;
		return getDownscroll() ? FlxG.height - strum.y - Note.swagWidth : strum.y;
	}

	public function getArrowCamera():Array<FlxCamera>
		return [PlayState.instance.camHUD];

	public function getCurrentScrollSpeed():Float {
		return PlayState.instance.songSpeed * .45;
	}

	// 0 receptors
	// 1 tap arrows
	// 2 hold arrows
	// 3 attachments (splashes)
	public function getArrowItems() {
		var pspr = _pspr;
		for (p in 0...pspr.length) {
			var buckets = pspr[p];
			for (b in 0...buckets.length)
				buckets[b].resize(0);
		}

		var strumGroup = PlayState.instance.strumLineNotes;
		if (strumGroup != null && strumGroup.members != null) {
			var members = strumGroup.members;
			var len = members.length;
			for (i in 0...len) {
				var strumNote = members[i];
				if (strumNote == null || !strumNote.exists || !strumNote.alive)
					continue;
				@:privateAccess
				var player = strumNote.player;
				if (player >= 0 && player < pspr.length)
					pspr[player][0].push(strumNote);
			}
		}

		var notesGroup = PlayState.instance.notes;
		if (notesGroup != null && notesGroup.members != null) {
			var members = notesGroup.members;
			var len = members.length;
			for (i in 0...len) {
				var note = members[i];
				if (note == null || !note.exists || !note.alive)
					continue;
				var player = getPlayerFromArrow(note);
				if (player >= 0 && player < pspr.length)
					pspr[player][note.isSustainNote ? 2 : 1].push(note);
			}
		}

		#if (FM_ENGINE_VERSION >= "1.0")
		var splashGroup = PlayState.instance.grpNoteSplashes;
		if (splashGroup != null && splashGroup.members != null) {
			var members = splashGroup.members;
			var len = members.length;
			for (i in 0...len) {
				var splash = members[i];
				@:privateAccess
				if (splash == null || !splash.exists || !splash.alive || !splash.active || splash.babyArrow == null)
					continue;
				@:privateAccess
				var player = splash.babyArrow.player;
				if (player >= 0 && player < pspr.length)
					pspr[player][3].push(splash);
			}
		}
		#end

		return pspr;
	}
}
