package kanti;

#if openfl
import haxe.io.Bytes;
import openfl.media.Sound;
import openfl.utils.ByteArray;

/** The voice as an OpenFL sound, which HaxeFlixel plays too. **/
class KantiSound {
	/** Makes the line and hands over a sound that is ready to play, with its WAV for the mouth. **/
	public static function make(text:String, onSound:(Sound, Bytes) -> Void, ?onError:String->Void, ?seed:Int) {
		Kanti.say(text, wav -> {
			#if (js && html5)
			// Lime's web player drops a play that comes before the sound has loaded, so wait for it.
			Sound.loadFromFile("data:audio/wav;base64," + haxe.crypto.Base64.encode(wav))
				.onComplete(sound -> onSound(sound, wav))
				.onError(e -> if (onError != null) onError(Std.string(e)));
			#else
			final sound = new Sound();
			sound.loadCompressedDataFromByteArray(ByteArray.fromBytes(wav), wav.length);
			onSound(sound, wav);
			#end
		}, onError, seed);
	}
}
#end
