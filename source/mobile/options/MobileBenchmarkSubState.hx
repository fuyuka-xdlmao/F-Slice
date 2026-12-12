package mobile.options;

import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import haxe.Timer;

class MobileBenchmarkSubState extends MusicBeatSubstate
{
	static inline var WARMUP_SECONDS:Float = 1;
	static inline var MEASURE_SECONDS:Float = 5;
	static inline var NOTES_PER_FRAME:Int = 20000;

	var resultText:FlxText;
	var startTime:Float;
	var lastFrameTime:Float;
	var measureStartTime:Float = 0;
	var lastTextUpdate:Float = 0;
	var operationCount:Float = 0;
	var frameCount:Int = 0;
	var worstFrameMs:Float = 0;
	var checksum:Int = 0;
	var finished:Bool = false;

	override function create()
	{
		super.create();

		var background = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		background.scale.set(FlxG.width, FlxG.height);
		background.updateHitbox();
		background.alpha = 0.9;
		add(background);

		resultText = new FlxText(40, 0, FlxG.width - 80, '', 24);
		resultText.setFormat(Paths.font('vcr.ttf'), 24, FlxColor.WHITE, CENTER);
		resultText.screenCenter();
		add(resultText);

		startTime = Timer.stamp();
		lastFrameTime = startTime;
		updateProgress(0, 0);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if (controls.BACK)
		{
			close();
			return;
		}
		if (finished)
			return;

		var now = Timer.stamp();
		var frameMs = (now - lastFrameTime) * 1000;
		lastFrameTime = now;

		if (now - startTime < WARMUP_SECONDS)
		{
			runNoteChecks();
			return;
		}

		if (measureStartTime == 0)
			measureStartTime = now;

		runNoteChecks();
		operationCount += NOTES_PER_FRAME;
		frameCount++;
		worstFrameMs = Math.max(worstFrameMs, frameMs);

		var measuredTime = Timer.stamp() - measureStartTime;
		if (measuredTime >= MEASURE_SECONDS)
		{
			finished = true;
			showResults(measuredTime);
		}
		else if (measuredTime > 0 && now - lastTextUpdate >= 0.25)
		{
			lastTextUpdate = now;
			updateProgress(operationCount / measuredTime, frameCount / measuredTime);
		}
	}

	function runNoteChecks():Void
	{
		var state = checksum;
		var activeNotes = 0;
		var skippedNotes = 0;
		var laneMask = 0;

		for (i in 0...NOTES_PER_FRAME)
		{
			var noteTime = (i * 37 + state) & 0xFFFF;
			var lane = i & 7;
			var delta = noteTime - 32768;

			if (delta < -128)
			{
				skippedNotes++;
				laneMask |= 1 << lane;
			}
			else if (delta <= 128)
				activeNotes++;
			else
				state = (state + delta + lane) & 0x7FFFFFFF;
		}

		checksum = (state + activeNotes + skippedNotes + laneMask) & 0x7FFFFFFF;
	}

	function updateProgress(nps:Float, fps:Float):Void
	{
		resultText.text = 'Android Performance Benchmark\n\n'
			+ 'Testing 20,000 synthetic note checks per frame...\n'
			+ 'Current throughput: ${Math.round(nps)} checks/second\n'
			+ 'Average frame rate: ${CoolUtil.decimal(fps, 1)} FPS\n\n'
			+ 'Warm-up: 1 second | Measurement: 5 seconds\n'
			+ 'Press Back to cancel';
		resultText.screenCenter();
	}

	function showResults(measuredTime:Float):Void
	{
		var nps = operationCount / measuredTime;
		var fps = frameCount / measuredTime;
		var passed = nps >= 1200000 && fps >= 60;

		resultText.text = 'Android Performance Benchmark\n\n'
			+ (passed ? 'PASS' : 'BELOW TARGET') + '\n'
			+ '${Math.round(nps)} note checks/second\n'
			+ '${CoolUtil.decimal(fps, 1)} average FPS\n'
			+ '${CoolUtil.decimal(worstFrameMs, 1)} ms worst frame\n\n'
			+ 'Synthetic CPU workload; actual gameplay varies by chart and device.\n'
			+ 'Press Back to return';
		resultText.screenCenter();
	}
}
