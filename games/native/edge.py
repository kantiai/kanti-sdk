from kanti_voice import say, stream, TextError
from pathlib import Path
from hashlib import sha256
a='Please turn on the light.'
b='The door is open.'
seed=123
p=say(a,seed)
q=say(b)
pair=(p.result(),q.result())
assert pair[0]!=say(a).result()
assert pair[1]==say(b).result()
# Padding forces a split at the first sentence boundary, with an audible tail.
long=a+(' '*5000)+b
pcm=say(long).result()
assert pcm==say(a).result()+say(b).result(),len(pcm)
try: stream(a,lambda b:1/0).result()
except ZeroDivisionError: pass
else: raise AssertionError('callback error lost')
assert say(a,seed).result()==pair[0]
for blank in ['','   ','\0x']:
    try: say(blank)
    except TextError: continue
    raise AssertionError('bad text accepted')
print('Native concurrency, seed, long tail, callback error recovery and empty passed')
