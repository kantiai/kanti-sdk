import com.kantiai.processing.KantiTTS;

KantiTTS kanti;

void setup() {
  size(480, 240);
  kanti = new KantiTTS();
  kanti.speak("Click the canvas to hear Kanti Tiny in Processing.");
}

void draw() {
  background(17, 24, 39);
  fill(255);
  textAlign(CENTER, CENTER);
  text("Click anywhere to speak", width / 2, height / 2);
}

void mousePressed() {
  kanti.speak("Mouse clicked at " + mouseX + " by " + mouseY + ".");
}
