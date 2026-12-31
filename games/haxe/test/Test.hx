import haxe.io.Bytes;
import kanti.Kanti;

/** 50 lines sample by sample, loudness, blank text. On C++ also a wait-for-me call. **/
class Test {
	static final lines = split(haxe.Resource.getString("sentences"));
	static final rows = split(haxe.Resource.getString("expected"));

	static function split(s:String)
		return [for (l in s.split("\n")) if (StringTools.trim(l) != "") StringTools.trim(l)];

	static function check(i:Int, wav:Bytes) {
		var h = 0x811C9DC5;
		for (k in 44...wav.length) {
			h ^= wav.get(k);
			h = mul(h);
		}
		final sum = h < 0 ? 4294967296. + h : h * 1.;
		final row = '${i + 1} ${(wav.length - 44) >> 1} ' + big(sum);
		if (row != rows[i]) throw 'line ${i + 1}: $row, expected ${rows[i]}';
	}

	static function mul(h:Int):Int // h * 16777619, kept to 32 bits on every target
		return ((h << 24) + (h << 8) + (h << 7) + (h << 4) + (h << 1) + h) | 0;

	static function big(v:Float):String {
		final high = Math.ffloor(v / 1000000), low = Std.int(v - high * 1000000);
		return high == 0 ? '$low' : Std.int(high) + StringTools.lpad('$low', "0", 6);
	}

	static function main() {
		if (lines.length != 50 || rows.length != 50) throw "50 lines wanted";
		var blank = 0;
		for (bad in ["", "  ", null, "a" + String.fromCharCode(0) + "b"])
			Kanti.say(bad, _ -> throw "blank text spoke", _ -> blank++);
		if (blank != 4) throw "blank text";
		next(0);
	}

	static function next(i:Int) {
		if (i == 50) return finish();
		Kanti.say(lines[i], wav -> {
			check(i, wav);
			var peak = 0.;
			for (t in 0...Std.int(Kanti.duration(wav) * 50)) peak = Math.max(peak, Kanti.loudness(wav, t / 50));
			if (peak < 0.2 || Kanti.loudness(wav, 1000) != 0) throw "loudness";
			next(i + 1);
		}, message -> throw message);
	}

	static function finish() {
		#if cpp
		check(0, Kanti.wav(lines[0]));
		try {
			Kanti.wav(" ");
			throw "spoke";
		} catch (e:haxe.Exception) if (e.message == "spoke") throw e;
		Sys.println('Haxe ${haxe.macro.Compiler.getDefine("haxe")}, C++: 50/50, loudness, blank text');
		#else
		js.Browser.document.title = "50/50";
		#end
	}
}
