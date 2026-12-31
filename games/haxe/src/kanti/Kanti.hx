package kanti;

import haxe.io.Bytes;
import haxe.io.BytesBuffer;

/**
	A small English voice that runs offline. Works on the C++ and the JavaScript target.

	```haxe
	Kanti.say("The ferry leaves at six.", wav -> play(wav));
	```
**/
class Kanti {
	public static inline var SAMPLE_RATE = 24000;
	public static inline var DEFAULT_SEED = 0x5EED1234;

	/**
		Makes a line without holding up your frames and hands you a complete WAV file:
		24000 Hz, 16 bit, mono.

		On C++ the voice works on its own thread. If the calling thread has an event loop, as in
		every OpenFL, Lime and HaxeFlixel game, the callbacks run back on that thread.
	**/
	public static function say(text:String, onWav:Bytes->Void, ?onError:String->Void, seed = DEFAULT_SEED):Void {
		final fail = onError != null ? onError : message -> trace(message);
		if (!valid(text)) {
			fail(BLANK);
			return;
		}
		#if cpp
		final home = sys.thread.Thread.current();
		final events = try home.events catch (_:haxe.Exception) null;
		if (events != null) events.promise();
		sys.thread.Thread.create(() -> {
			var result:Bytes = null, message:String = null;
			try result = wav(text, seed) catch (e:haxe.Exception) message = e.message;
			final done = () -> if (message == null) onWav(result) else fail(message);
			if (events != null) events.runPromised(done) else done();
		});
		#elseif js
		js.Syntax.code("globalThis.Kanti.say({0}, {1} >>> 0)", text, seed).then(function(pcm:js.lib.Int16Array) {
			onWav(toWav(Bytes.ofData(pcm.buffer)));
		}, function(e:Dynamic) fail(Std.string(e.message)));
		#else
		#error "kanti-tts works on the cpp and js targets."
		#end
	}

	#if cpp
	/** The same, but it waits. A line of three seconds takes a fraction of a second to make. **/
	public static function wav(text:String, seed = DEFAULT_SEED):Bytes {
		if (!valid(text)) throw BLANK;
		final pcm = new haxe.io.BytesData();
		lock.acquire();
		final ok = KantiNative.render(text, seed, pcm);
		lock.release();
		if (!ok) throw BLANK;
		return toWav(Bytes.ofData(pcm));
	}

	static final lock = new sys.thread.Mutex();
	#end

	static inline var BLANK = "Enter some English text.";

	static function valid(text:String):Bool
		return text != null && StringTools.trim(text) != "" && text.indexOf(String.fromCharCode(0)) < 0;

	/** Length of a WAV from this class, in seconds. **/
	public static function duration(wav:Bytes):Float
		return (wav.length - 44) / 2 / SAMPLE_RATE;

	/** How loud a WAV from this class is after this many seconds, from 0 to 1. Put it on a mouth. **/
	public static function loudness(wav:Bytes, seconds:Float):Float {
		if (seconds < 0) return 0;
		final count = (wav.length - 44) >> 1;
		final from = Std.int(seconds * SAMPLE_RATE);
		final to = from + 480 < count ? from + 480 : count;
		if (from >= to) return 0;
		var sum = 0.;
		for (i in from...to) {
			var v = wav.getUInt16(44 + 2 * i);
			if (v > 32767) v -= 65536;
			sum += v * v;
		}
		final level = 6 * Math.sqrt(sum / (to - from)) / 32768;
		return level > 1 ? 1 : level;
	}

	static function toWav(pcm:Bytes):Bytes {
		final out = new BytesBuffer();
		out.addString("RIFF");
		out.addInt32(36 + pcm.length);
		out.addString("WAVEfmt ");
		for (v in [16, 0x10001, SAMPLE_RATE, SAMPLE_RATE * 2, 0x100002]) out.addInt32(v);
		out.addString("data");
		out.addInt32(pcm.length);
		out.add(pcm);
		return out.getBytes();
	}
}
