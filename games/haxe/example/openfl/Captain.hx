import haxe.io.Bytes;
import kanti.Kanti;
import kanti.KantiSound;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.media.SoundChannel;
import openfl.text.TextField;
import openfl.text.TextFormat;

/** A captain who talks. Click for the next line. **/
class Captain extends Sprite {
	static final LINES = [
		"Welcome aboard. The ferry leaves at six.",
		"The lighthouse is straight ahead.",
		"Mind the third step, it is loose."
	];

	final mouth = new Shape();
	final subtitle = new TextField();
	var next = 0;
	var wav:Bytes;
	var channel:SoundChannel;

	public function new() {
		super();
		final g = graphics;
		g.beginFill(0xFFBD66);
		g.drawCircle(480, 280, 150);
		g.beginFill(0x242136);
		g.drawCircle(428, 252, 13);
		g.drawCircle(532, 252, 13);
		g.beginFill(0xF5EFE2);
		g.drawRect(375, 115, 210, 60);
		g.beginFill(0x242136);
		g.drawRect(350, 171, 260, 18);
		mouth.graphics.beginFill(0x242136);
		mouth.graphics.drawRect(-40, -30, 80, 60);
		mouth.x = 480;
		mouth.y = 335;
		mouth.scaleY = 0.1;
		addChild(mouth);
		subtitle.defaultTextFormat = new TextFormat("_sans", 28, 0xF5EFE2, null, null, null, null, null, CENTER);
		subtitle.width = 960;
		subtitle.y = 490;
		subtitle.selectable = false;
		subtitle.text = "Click to talk to the captain";
		addChild(subtitle);
		addEventListener(Event.ADDED_TO_STAGE, _ -> stage.addEventListener(MouseEvent.CLICK, _ -> speak()));
		addEventListener(Event.ENTER_FRAME, _ -> {
			final level = channel == null ? 0 : Kanti.loudness(wav, channel.position / 1000);
			mouth.scaleY = 0.1 + level;
		});
	}

	function speak() {
		final line = LINES[next++ % LINES.length];
		subtitle.text = line;
		KantiSound.make(line, (sound, made) -> {
			if (channel != null) channel.stop();
			wav = made;
			channel = sound.play();
			channel.addEventListener(Event.SOUND_COMPLETE, _ -> channel = null);
		});
	}
}
