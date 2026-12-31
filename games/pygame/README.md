# Your pygame characters can talk

One object, one call per frame, and your character says any line you type. The voice is made on the player's computer, offline: 254 KB, no API key, no model to download.

![A captain drawn in pygame. His mouth moves as he says: Welcome aboard. The ferry leaves at six.](https://raw.githubusercontent.com/kantiai/kanti-tts-pygame/main/preview.png)

**[Hear it now](https://kantiai.com/?utm_source=pygame&utm_medium=listing)**: type a sentence and listen in your browser.

## Start

```sh
pip install pygame-ce kanti-tts-pygame
```

```python
import pygame
from kanti_pygame import KantiSay

pygame.init()
screen = pygame.display.set_mode((540, 360))
clock = pygame.time.Clock()
captain = KantiSay()
captain.speak("The ferry leaves at six.")

while not pygame.event.get(pygame.QUIT):
    captain.update()
    screen.fill("#172a3a")
    pygame.draw.circle(screen, "#ffbd66", (270, 180), 110)
    pygame.draw.rect(screen, "#242136", (240, 210, 60, 5 + int(50 * captain.loudness)))
    pygame.display.flip()
    clock.tick(60)
```

It works with `pygame-ce` and with `pygame`. Use the one you have. The character in the picture is [`example/guide.py`](https://github.com/kantiai/kanti-tts-pygame/blob/main/example/guide.py).

## The rest of it

| You want to | Do this |
|---|---|
| Move the mouth | `captain.loudness` runs from 0 to 1. Or pass a function: `KantiSay(on_level)` |
| Stop | `captain.stop()` |
| Say something else | Call `speak` again. The old line stops |
| Wait for the end | `captain.speaking` is true until the line has ended |
| Set volume or panning | `captain.channel` is a normal pygame `Channel` |
| Give a line another reading | `captain.speak("...", seed=7)` |
| Get the sound itself | `say(text).result()` gives 16-bit mono bytes at 24000 Hz |

The voice works on its own thread, so your frames keep running. Blank text raises `TextError`.

One voice, English only. Python 3.9 or later on Windows, macOS and Linux. It does not run in the browser with pygbag.

## Test

`python test/game.py` runs the real pygame with a silent sound driver. It speaks 50 sentences and compares every sample, plays one line to its end, cuts one short and tries blank text.

## More

[Python without pygame](https://pypi.org/project/kanti-tts/) · [Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=pygame&utm_medium=listing)

Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your copy.
