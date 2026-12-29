import pygame
from kanti_pygame import KantiSay

pygame.mixer.pre_init(24000, -16, 1)
pygame.init()
screen = pygame.display.set_mode((540, 360))
clock = pygame.time.Clock()
mouth = pygame.Rect(235, 205, 70, 6)
voice = KantiSay(lambda v: setattr(mouth, "height", 6+int(50*v)))
voice.speak("Welcome back, captain.")
while not pygame.event.get(pygame.QUIT):
    pygame.event.pump()
    voice.update()
    screen.fill("#17262a")
    pygame.draw.circle(screen, "#ffbd66", (270,180), 116)
    for x in (230,310):
        pygame.draw.circle(screen, "#17262a", (x,145), 9)
    pygame.draw.rect(screen, "#17262a", mouth)
    pygame.display.flip()
    clock.tick(60)
pygame.quit()
