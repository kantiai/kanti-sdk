import sys
data = open(sys.argv[1], "rb").read()
h = 0x811C9DC5
for b in data:
    h = (h ^ b) * 0x01000193 & 0xFFFFFFFF
print(len(data) // 2, h)
