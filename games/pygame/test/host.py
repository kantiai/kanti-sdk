import time
import pygame
from kanti_pygame import KantiSay
pygame.mixer.init(24000,-16,1,512)
levels=[]
actor=KantiSay(levels.append)
actor.speak("Welcome home.")
end=time.monotonic()+12
heard=False
while time.monotonic()<end:
    actor.update()
    heard|=pygame.mixer.get_busy()
    if heard and not pygame.mixer.get_busy() and levels[-1]==0:break
    time.sleep(.005)
assert heard and max(levels)>0 and levels[-1]==0
print('pygame dummy playback, meter peak',max(levels))
pygame.mixer.quit()
