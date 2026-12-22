import flixel.FlxSprite;

/**
 * Plugin CPPIA minimo de prueba:
 * - No requiere assets externos (usa makeGraphic).
 * - Todo movimiento depende de `elapsed` (independiente de 60/120/240+ FPS).
 * - Cero asignaciones por frame en `update`.
 */
class TestPlugin extends FlxSprite
{
	public var speed:Float = 90.0;
	public var bobAmplitude:Float = 24.0;
	public var bobSpeed:Float = 2.5;

	private var _baseY:Float = 0.0;
	private var _time:Float = 0.0;
	private var _baseScale:Float = 1.0;
	private var _curScale:Float = 1.0;

	public function new(x:Float = 200, y:Float = 180, color:Int = 0xFF00FFFF)
	{
		super(x, y);
		_baseY = y;
		makeGraphic(120, 120, color);
		scrollFactor.set(0, 0);
		antialiasing = true;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		_time += elapsed;
		angle = (angle + speed * elapsed) % 360.0;
		y = _baseY + Math.sin(_time * bobSpeed) * bobAmplitude;

		if (_curScale > _baseScale)
		{
			_curScale -= (elapsed * 3.0);
			if (_curScale < _baseScale)
				_curScale = _baseScale;
			scale.set(_curScale, _curScale);
		}
	}

	public function setSpeed(newSpeed:Float):Float
	{
		speed = newSpeed;
		return speed;
	}

	public function pulse(boost:Float = 1.35):Void
	{
		_curScale = boost;
		scale.set(_curScale, _curScale);
	}

	public function setPluginColor(col:Int):Void
	{
		color = col;
	}

	public function getInfo():String
	{
		return 'TestPlugin(speed=' + speed + ', angle=' + Math.round(angle) + ')';
	}
}
