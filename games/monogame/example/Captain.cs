using Kanti.MonoGame;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;
using Microsoft.Xna.Framework.Input;

using var game = new Captain();
game.Run();

/// <summary>A captain who talks. Press Space or click for the next line.</summary>
public class Captain : Game
{
    static readonly string[] Lines =
    [
        "Welcome aboard. The ferry leaves at six.",
        "The lighthouse is straight ahead.",
        "Mind the third step, it is loose."
    ];
    static readonly Color Sea = new(23, 42, 58), Skin = new(255, 189, 102), Ink = new(36, 33, 54), Paper = new(245, 239, 226);

    readonly KantiVoice _voice = new();
    SpriteBatch _batch = null!;
    Texture2D _dot = null!, _disc = null!;
    bool _held;
    int _next;

    public Captain()
    {
        _ = new GraphicsDeviceManager(this) { PreferredBackBufferWidth = 960, PreferredBackBufferHeight = 600 };
        Window.Title = "Kanti Tiny";
        IsMouseVisible = true;
    }

    protected override void LoadContent()
    {
        _batch = new SpriteBatch(GraphicsDevice);
        _dot = new Texture2D(GraphicsDevice, 1, 1);
        _dot.SetData([Color.White]);
        _disc = new Texture2D(GraphicsDevice, 300, 300);
        _disc.SetData(Enumerable.Range(0, 300 * 300)
            .Select(i => Color.White * Math.Clamp(150 - Vector2.Distance(new(i % 300 + .5f, i / 300 + .5f), new(150)), 0, 1)).ToArray());
        NextLine();
    }

    void NextLine()
    {
        Window.Title = Lines[_next];
        _voice.Speak(Lines[_next]);
        _next = (_next + 1) % Lines.Length;
    }

    protected override void Update(GameTime time)
    {
        var pressed = Keyboard.GetState().IsKeyDown(Keys.Space) || Mouse.GetState().LeftButton == ButtonState.Pressed;
        if (pressed && !_held) NextLine();
        _held = pressed;
        _voice.Update();
        base.Update(time);
    }

    protected override void Draw(GameTime time)
    {
        var open = 6 + (int)(60 * _voice.Loudness);
        GraphicsDevice.Clear(Sea);
        _batch.Begin();
        _batch.Draw(_disc, new Rectangle(330, 130, 300, 300), Skin);
        _batch.Draw(_disc, new Rectangle(415, 239, 26, 26), Ink);
        _batch.Draw(_disc, new Rectangle(519, 239, 26, 26), Ink);
        _batch.Draw(_dot, new Rectangle(440, 335 - open / 2, 80, open), Ink);
        _batch.Draw(_dot, new Rectangle(375, 115, 210, 60), Paper);
        _batch.Draw(_dot, new Rectangle(350, 171, 260, 18), Ink);
        _batch.End();
        base.Draw(time);
    }

    protected override void Dispose(bool disposing)
    {
        _voice.Dispose();
        base.Dispose(disposing);
    }
}
