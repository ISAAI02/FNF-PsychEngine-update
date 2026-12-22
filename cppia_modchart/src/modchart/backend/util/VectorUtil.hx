package modchart.backend.util;

import haxe.ds.IntMap;
import openfl.Vector;

/**
 * Concrete openfl.Vector<Int> / openfl.Vector<Float> conversions for CPPIA.
 * Generic type parameters (<T:Float> / <T:Int>) instantiate ObjectVector instead of
 * FloatVector / IntVector on OpenFL's @:multiType abstract Vector<T>, breaking host
 * FlxDrawTrianglesItem.addTriangles calls inside CPPIA.
 *
 * Uses three separate IntMap pools (indices / vertices / UVs) so vertices and UVs
 * never alias each other inside the same draw call while eliminating per-frame
 * openfl.Vector allocations.
 */
class VectorUtil
{
	private static var _intPool:IntMap<Vector<Int>> = new IntMap<Vector<Int>>();
	private static var _vertPool:IntMap<Vector<Float>> = new IntMap<Vector<Float>>();
	private static var _uvPool:IntMap<Vector<Float>> = new IntMap<Vector<Float>>();

	public static function toIntFlash(stdv:haxe.ds.Vector<Int>):Vector<Int>
	{
		var len:Int = stdv.length;
		var out:Vector<Int> = _intPool.get(len);
		if (out == null)
		{
			out = new Vector<Int>(len, true);
			_intPool.set(len, out);
		}
		for (i in 0...len)
			out[i] = stdv[i];
		return out;
	}

	public static function toVerticesFlash(stdv:haxe.ds.Vector<Float>):Vector<Float>
	{
		var len:Int = stdv.length;
		var out:Vector<Float> = _vertPool.get(len);
		if (out == null)
		{
			out = new Vector<Float>(len, true);
			_vertPool.set(len, out);
		}
		for (i in 0...len)
			out[i] = stdv[i];
		return out;
	}

	public static function toUVsFlash(stdv:haxe.ds.Vector<Float>):Vector<Float>
	{
		var len:Int = stdv.length;
		var out:Vector<Float> = _uvPool.get(len);
		if (out == null)
		{
			out = new Vector<Float>(len, true);
			_uvPool.set(len, out);
		}
		for (i in 0...len)
			out[i] = stdv[i];
		return out;
	}

	public static function toFloatFlash(stdv:haxe.ds.Vector<Float>):Vector<Float>
	{
		var len:Int = stdv.length;
		var out:Vector<Float> = new Vector<Float>(len, true);
		for (i in 0...len)
			out[i] = stdv[i];
		return out;
	}
}
