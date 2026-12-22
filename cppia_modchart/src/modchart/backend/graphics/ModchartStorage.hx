package modchart.backend.graphics;

import flixel.FlxBasic;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.graphics.tile.FlxDrawTrianglesItem;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import haxe.ds.ObjectMap;
import haxe.ds.Vector;
import openfl.geom.ColorTransform;

/**
 * Pure CPPIA storage & draw shim replacing FunkinModchart's compile-time build macros
 * (FlxBasic._z, FlxBasic._fmVisible, and FlxDrawTrianglesItem.addGradientTriangles)
 * without requiring any changes or recompilation of Psych Engine (PC or Android).
 */
@:access(flixel.graphics.tile.FlxDrawTrianglesItem)
class ModchartStorage
{
	private static var zMap:ObjectMap<FlxBasic, Float> = new ObjectMap<FlxBasic, Float>();
	private static var visMap:ObjectMap<FlxBasic, Bool> = new ObjectMap<FlxBasic, Bool>();
	private static var _deadKeys:Array<FlxBasic> = [];
	private static var _pruneTimer:Float = 0.0;
	private static inline var PRUNE_INTERVAL:Float = 2.0;

	private static var _tmpPoint:FlxPoint = FlxPoint.get();
	private static var _tmpRect:FlxRect = FlxRect.get();
	private static var _tmpBounds:FlxRect = FlxRect.get();

	public static inline function getZ(obj:FlxBasic):Float
	{
		if (obj == null) return 0.0;
		var v:Null<Float> = zMap.get(obj);
		return (v == null || Math.isNaN(v)) ? 0.0 : v;
	}

	public static inline function setZ(obj:FlxBasic, value:Float):Void
	{
		if (obj != null)
			zMap.set(obj, value);
	}

	public static function getVisibility(obj:FlxObject):Bool
	{
		if (obj == null) return false;
		if (!visMap.exists(obj))
		{
			visMap.set(obj, true);
			@:bypassAccessor obj.visible = false;
			return true;
		}
		var orig:Null<Bool> = visMap.get(obj);
		if (obj.visible)
		{
			orig = true;
			visMap.set(obj, true);
		}
		@:bypassAccessor obj.visible = false;
		return orig != null ? orig : true;
	}

	/**
	 * Lightweight periodic cleanup removing dead/destroyed FlxBasic keys
	 * so ObjectMap never retains old notes or splashes during long songs.
	 */
	public static function prune(elapsed:Float):Void
	{
		_pruneTimer += elapsed;
		if (_pruneTimer < PRUNE_INTERVAL)
			return;
		_pruneTimer = 0.0;

		_deadKeys.resize(0);
		for (obj in zMap.keys())
		{
			if (obj == null || !obj.exists)
				_deadKeys.push(obj);
		}
		for (i in 0..._deadKeys.length)
			zMap.remove(_deadKeys[i]);

		_deadKeys.resize(0);
		for (obj in visMap.keys())
		{
			if (obj == null || !obj.exists)
				_deadKeys.push(obj);
		}
		for (i in 0..._deadKeys.length)
			visMap.remove(_deadKeys[i]);
		_deadKeys.resize(0);
	}

	/**
	 * Restores visibility only for live objects and clears all storage maps.
	 */
	public static function dispose():Void
	{
		for (obj => origVis in visMap)
		{
			if (obj != null && obj.exists && obj.alive)
			{
				try
				{
					@:bypassAccessor obj.visible = origVis;
				}
				catch (_:Dynamic) {}
			}
		}
		zMap.clear();
		visMap.clear();
		_deadKeys.resize(0);
		_pruneTimer = 0.0;
	}

	/**
	 * Static CPPIA replacement for FlxDrawTrianglesItem.addGradientTriangles.
	 * Uses only standard FlxDrawTrianglesItem fields shared across Flixel 5.6.1 (PC)
	 * and the Android fork, with zero per-frame helper allocations.
	 */
	public static function addGradientTriangles(
		dc:FlxDrawTrianglesItem,
		vertices:DrawData<Float>,
		indices:DrawData<Int>,
		uvtData:DrawData<Float>,
		?position:FlxPoint,
		?cameraBounds:FlxRect,
		?transforms:Vector<ColorTransform>
	):Void
	{
		if (dc == null || vertices == null || indices == null || uvtData == null)
			return;

		if (position == null)
			position = _tmpPoint.set(0, 0);

		if (cameraBounds == null)
			cameraBounds = _tmpRect.set(0, 0, FlxG.width, FlxG.height);

		var verticesLength:Int = vertices.length;
		var prevVerticesLength:Int = dc.vertices.length;
		var numberOfVertices:Int = Std.int(verticesLength / 2);
		var prevIndicesLength:Int = dc.indices.length;
		var prevUVTDataLength:Int = dc.uvtData.length;
		var prevNumberOfVertices:Int = dc.numVertices;
		var prevColorsLength:Int = dc.colors.length;

		var tempX:Float = 0.0;
		var tempY:Float = 0.0;
		var i:Int = 0;
		var currentVertexPosition:Int = prevVerticesLength;

		while (i < verticesLength)
		{
			tempX = position.x + vertices[i];
			tempY = position.y + vertices[i + 1];

			dc.vertices[currentVertexPosition++] = tempX;
			dc.vertices[currentVertexPosition++] = tempY;

			if (i == 0)
				_tmpBounds.set(tempX, tempY, 0, 0);
			else
				FlxDrawTrianglesItem.inflateBounds(_tmpBounds, tempX, tempY);

			i += 2;
		}

		var indicesLength:Int = indices.length;
		if (!cameraBounds.overlaps(_tmpBounds))
		{
			dc.vertices.splice(dc.vertices.length - verticesLength, verticesLength);
			position.putWeak();
			cameraBounds.putWeak();
			return;
		}
		var uvtDataLength:Int = uvtData.length;
		for (k in 0...uvtDataLength)
			dc.uvtData[prevUVTDataLength + k] = uvtData[k];

		for (k in 0...indicesLength)
			dc.indices[prevIndicesLength + k] = indices[k] + prevNumberOfVertices;

		if (dc.colored)
		{
			for (k in 0...numberOfVertices)
				dc.colors[prevColorsLength + k] = 0;
			dc.colorsPosition += numberOfVertices;
		}

		dc.verticesPosition += verticesLength;
		dc.indicesPosition += indicesLength;

		position.putWeak();
		cameraBounds.putWeak();

		#if (flixel >= "5.2.0")
		var tLen:Int = transforms != null ? transforms.length : 0;
		if (tLen > 0 && indicesLength > 0)
		{
			for (k in 0...indicesLength)
			{
				final possibleTransform:ColorTransform = transforms[Math.floor(k / indicesLength * tLen)];
				dc.alphas.push(possibleTransform != null ? possibleTransform.alphaMultiplier : 1.0);
			}

			if (dc.colored || dc.hasColorOffsets)
			{
				if (dc.colorMultipliers == null)
					dc.colorMultipliers = [];
				if (dc.colorOffsets == null)
					dc.colorOffsets = [];

				for (k in 0...indicesLength)
				{
					final transform:ColorTransform = transforms[Math.floor(k / indicesLength * tLen)];
					if (transform != null)
					{
						dc.colorMultipliers.push(transform.redMultiplier);
						dc.colorMultipliers.push(transform.greenMultiplier);
						dc.colorMultipliers.push(transform.blueMultiplier);

						dc.colorOffsets.push(transform.redOffset);
						dc.colorOffsets.push(transform.greenOffset);
						dc.colorOffsets.push(transform.blueOffset);
						dc.colorOffsets.push(transform.alphaOffset);
					}
					else
					{
						dc.colorMultipliers.push(1);
						dc.colorMultipliers.push(1);
						dc.colorMultipliers.push(1);

						dc.colorOffsets.push(0);
						dc.colorOffsets.push(0);
						dc.colorOffsets.push(0);
						dc.colorOffsets.push(0);
					}
					dc.colorMultipliers.push(1);
				}
			}
		}
		else
		{
			for (_ in 0...indicesLength)
				dc.alphas.push(1.0);
		}
		#end
	}
}
