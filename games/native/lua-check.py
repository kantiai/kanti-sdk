import sys
rows=open('test/expected.txt').read().splitlines()
f=sys.stdin.buffer
assert len(rows)==50
for i,row in enumerate(rows,1):
    size=int(f.read(8))
    pcm=f.read(size)
    h=2166136261
    for b in pcm: h=((h^b)*16777619)&0xffffffff
    assert f'{i} {size//2} {h}'==row
assert not f.read()
print(sys.argv[1],'Lua 5.1 50/50 plus stream and empty')
