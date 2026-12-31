import com.badlogic.gdx.ApplicationAdapter;
import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.graphics.Color;
import com.badlogic.gdx.graphics.g2d.BitmapFont;
import com.badlogic.gdx.graphics.g2d.SpriteBatch;
import com.badlogic.gdx.graphics.glutils.ShapeRenderer;
import com.badlogic.gdx.utils.Align;
import com.badlogic.gdx.utils.ScreenUtils;
import com.kantiai.gdx.KantiVoice;

/** A captain who talks. Click or tap for the next line. Made for a window of 960 x 600. */
public class Captain extends ApplicationAdapter {
    static final String[] LINES = {
        "Welcome aboard. The ferry leaves at six.",
        "The lighthouse is straight ahead.",
        "Mind the third step, it is loose."
    };
    final Color sea = Color.valueOf("172a3a"), skin = Color.valueOf("ffbd66");
    final Color ink = Color.valueOf("242136"), paper = Color.valueOf("f5efe2");
    ShapeRenderer shapes;
    SpriteBatch batch;
    BitmapFont font;
    KantiVoice captain;
    int line;

    @Override
    public void create() {
        shapes = new ShapeRenderer();
        batch = new SpriteBatch();
        font = new BitmapFont();
        font.getData().setScale(2);
        captain = new KantiVoice();
        captain.speak(LINES[line]);
    }

    @Override
    public void render() {
        if (Gdx.input.justTouched()) {
            line = (line + 1) % LINES.length;
            captain.speak(LINES[line]);
        }
        float mouth = 6 + 60 * captain.update();

        ScreenUtils.clear(sea);
        shapes.begin(ShapeRenderer.ShapeType.Filled);
        shapes.setColor(skin);
        shapes.circle(480, 320, 150, 64);
        shapes.setColor(ink);
        shapes.circle(428, 348, 13);
        shapes.circle(532, 348, 13);
        shapes.rect(440, 265 - mouth / 2, 80, mouth);
        shapes.setColor(paper);
        shapes.rect(375, 425, 210, 60);
        shapes.setColor(ink);
        shapes.rect(350, 411, 260, 18);
        shapes.end();
        batch.begin();
        font.setColor(paper);
        font.draw(batch, LINES[line], 0, 100, 960, Align.center, false);
        batch.end();
    }

    @Override
    public void dispose() {
        captain.dispose();
        font.dispose();
        batch.dispose();
        shapes.dispose();
    }
}
