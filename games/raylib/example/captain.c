/* A captain who talks. Press Space or click for the next line. */
#include "../kanti_raylib.h"

static const char *lines[] = {
    "Welcome aboard. The ferry leaves at six.",
    "The lighthouse is straight ahead.",
    "Mind the third step, it is loose.",
};

int main(void)
{
    InitWindow(960, 600, "Kanti Tiny");
    InitAudioDevice();
    SetTargetFPS(60);

    int line = 0;
    Wave wave = LoadWaveKanti(lines[line], 0);
    Sound voice = LoadSoundFromWave(wave);
    PlaySound(voice);
    double start = GetTime();

    while (!WindowShouldClose()) {
        if (IsKeyPressed(KEY_SPACE) || IsMouseButtonPressed(MOUSE_BUTTON_LEFT)) {
            UnloadSound(voice);
            UnloadWave(wave);
            line = (line + 1)%3;
            wave = LoadWaveKanti(lines[line], 0);
            voice = LoadSoundFromWave(wave);
            PlaySound(voice);
            start = GetTime();
        }
        float mouth = 6 + 60*GetWaveLoudness(wave, (float)(GetTime() - start));

        BeginDrawing();
        ClearBackground((Color){ 23, 42, 58, 255 });
        DrawCircle(480, 280, 150, (Color){ 255, 189, 102, 255 });
        DrawCircle(428, 252, 13, (Color){ 36, 33, 54, 255 });
        DrawCircle(532, 252, 13, (Color){ 36, 33, 54, 255 });
        DrawRectangle(440, 335 - (int)mouth/2, 80, (int)mouth, (Color){ 36, 33, 54, 255 });
        DrawRectangle(375, 115, 210, 60, (Color){ 245, 239, 226, 255 });
        DrawRectangle(350, 171, 260, 18, (Color){ 36, 33, 54, 255 });
        DrawText(lines[line], 480 - MeasureText(lines[line], 30)/2, 495, 30, (Color){ 245, 239, 226, 255 });
        EndDrawing();
    }
    UnloadSound(voice);
    UnloadWave(wave);
    CloseAudioDevice();
    CloseWindow();
}
