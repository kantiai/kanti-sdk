"""A captain who talks. Press Space or click for the next line."""
import pygame
from kanti_pygame import KantiSay

LINES = ["Welcome aboard. The ferry leaves at six.",
         "The lighthouse is straight ahead.",
         "Mind the third step, it is loose."]
INK, SKIN, SEA, PAPER = "#242136", "#ffbd66", "#172a3a", "#f5efe2"


def draw(screen, font, text, loudness):
    screen.fill(SEA)
    pygame.draw.circle(screen, SKIN, (480, 280), 150)
    for x in (428, 532):
        pygame.draw.circle(screen, INK, (x, 252), 13)
    height = 6 + int(60 * loudness)
    pygame.draw.rect(screen, INK, (440, 335 - height // 2, 80, height), border_radius=3)
    pygame.draw.rect(screen, PAPER, (375, 115, 210, 60), border_top_left_radius=14, border_top_right_radius=14)
    pygame.draw.rect(screen, INK, (350, 171, 260, 18))
    label = font.render(text, True, PAPER)
    screen.blit(label, label.get_rect(center=(480, 510)))


def main():
    pygame.init()
    screen = pygame.display.set_mode((960, 600))
    pygame.display.set_caption("Kanti Tiny")
    font, clock = pygame.font.Font(None, 34), pygame.time.Clock()
    captain, line = KantiSay(), 0
    captain.speak(LINES[line])
    while True:
        for event in pygame.event.get():
            if event.type == pygame.QUIT:
                return
            if event.type == pygame.MOUSEBUTTONDOWN or event.type == pygame.KEYDOWN and event.key == pygame.K_SPACE:
                line = (line + 1) % len(LINES)
                captain.speak(LINES[line])
        captain.update()
        draw(screen, font, LINES[line], captain.loudness)
        pygame.display.flip()
        clock.tick(60)


if __name__ == "__main__":
    main()
    pygame.quit()
