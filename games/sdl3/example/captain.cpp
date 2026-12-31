// A captain who talks. Press Space or click for the next line.
#include "../KantiSDL.hpp"
#include <SDL3/SDL_main.h>

static const char* lines[] = {
    "Welcome aboard. The ferry leaves at six.",
    "The lighthouse is straight ahead.",
    "Mind the third step, it is loose.",
};

static void box(SDL_Renderer* r, SDL_Color c, float x, float y, float w, float h) {
    SDL_FRect rect{x, y, w, h};
    SDL_SetRenderDrawColor(r, c.r, c.g, c.b, 255);
    SDL_RenderFillRect(r, &rect);
}
static void disc(SDL_Renderer* r, SDL_Color c, float x, float y, float radius) {
    for (float dy = -radius; dy < radius; ++dy) {
        float half = SDL_sqrtf(radius * radius - dy * dy);
        box(r, c, x - half, y + dy, 2 * half, 1);
    }
}
void draw(SDL_Renderer* r, const char* text, float mouth) {
    const SDL_Color sea{23, 42, 58, 255}, skin{255, 189, 102, 255}, ink{36, 33, 54, 255}, paper{245, 239, 226, 255};
    SDL_SetRenderDrawColor(r, sea.r, sea.g, sea.b, 255);
    SDL_RenderClear(r);
    disc(r, skin, 480, 280, 150);
    disc(r, ink, 428, 252, 13);
    disc(r, ink, 532, 252, 13);
    float open = 6 + 60 * mouth;
    box(r, ink, 440, 335 - open / 2, 80, open);
    box(r, paper, 375, 115, 210, 60);
    box(r, ink, 350, 171, 260, 18);
    SDL_SetRenderScale(r, 2, 2);
    SDL_SetRenderDrawColor(r, paper.r, paper.g, paper.b, 255);
    SDL_RenderDebugText(r, 240 - 4.f * SDL_strlen(text), 250, text);
    SDL_SetRenderScale(r, 1, 1);
}

#ifndef KANTI_NO_MAIN
int main(int, char**) {
    if (!SDL_Init(SDL_INIT_VIDEO | SDL_INIT_AUDIO)) return 1;
    SDL_Window* window;
    SDL_Renderer* renderer;
    if (!SDL_CreateWindowAndRenderer("Kanti Tiny", 960, 600, 0, &window, &renderer)) return 1;
    SDL_SetRenderVSync(renderer, 1);
    {
        float mouth = 0;
        int line = 0;
        kanti::Speaker captain;
        captain.loudness = [&](float level) { mouth = level; };
        captain.speak(lines[line]);
        for (bool open = true; open;) {
            for (SDL_Event e; SDL_PollEvent(&e);) {
                if (e.type == SDL_EVENT_QUIT) open = false;
                if (e.type == SDL_EVENT_MOUSE_BUTTON_DOWN || (e.type == SDL_EVENT_KEY_DOWN && e.key.key == SDLK_SPACE)) {
                    line = (line + 1) % 3;
                    captain.speak(lines[line]);
                }
            }
            captain.update();
            draw(renderer, lines[line], mouth);
            SDL_RenderPresent(renderer);
        }
    }
    SDL_Quit();
}
#endif
