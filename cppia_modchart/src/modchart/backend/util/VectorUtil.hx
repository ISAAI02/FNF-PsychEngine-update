package modchart.backend.util;

import openfl.Vector;

/**
 * Concrete openfl.Vector<Int> / openfl.Vector<Float> conversions for CPPIA.
 * Generic type parameters (<T:Float> / <T:Int>) instantiate ObjectVector instead of
 * FloatVector / IntVector on OpenFL's @:multiType abstract Vector<T>, breaking host
 * FlxDrawTrianglesItem.addTriangles calls inside CPPIA.
 */
class VectorUtil
{
	public static function toIntFlash(stdv:haxe.ds.Vector<Int>):Vector<Int>
	{
		var out:Vector<Int> = new Vector<Int>(stdv.length, true);
		for (i in 0...stdv.length)
			out[i] = stdv[i];
		return out;
	}

	public static function toFloatFlash(stdv:haxe.ds.Vector<Float>):Vector<Float>
	{
		var out:Vector<Float> = new Vector<Float>(stdv.length, true);
		for (i in 0...stdv.length)
			out[i] = stdv[i];
		return out;
	}
}
