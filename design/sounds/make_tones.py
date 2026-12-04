import numpy as np, wave, sys
SR=44100
out=sys.argv[1]
def env(n, attack, decay):
    t=np.arange(n)/SR
    a=np.minimum(1, t/attack)
    return a*np.exp(-t/decay)
def note(f, dur, partials, attack=0.006, decay=0.35):
    n=int(SR*dur); t=np.arange(n)/SR; s=np.zeros(n)
    for ratio, amp, dk in partials:
        s+=amp*np.sin(2*np.pi*f*ratio*t)*np.exp(-t/(decay*dk))
    return s*np.minimum(1,t/attack)
def mix(length, parts):
    s=np.zeros(int(SR*length))
    for off, sig in parts:
        i=int(SR*off); s[i:i+len(sig)]+=sig[:len(s)-i]
    return s
def fade(s, ms=60):
    n=int(SR*ms/1000); s[-n:]*=np.linspace(1,0,n); return s
def save(name, s, peak=0.45):
    s=fade(s); s=s/np.max(np.abs(s))*peak
    with wave.open(f"{out}/{name}.wav","wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((s*32767).astype(np.int16).tobytes())
# 1. Bowl: one soft strike, inharmonic singing-bowl partials, slow fade.
bowl=note(432, 1.6, [(1,1,1),(2.76,0.35,0.6),(5.40,0.12,0.35),(1.003,0.6,1)], attack=0.02, decay=0.55)
save("sitara-bowl", mix(1.6,[(0,bowl)]))
# 2. Two notes: a rising fifth, soft bell.
b=[(1,1,1),(2,0.18,0.5),(3,0.06,0.3)]
save("sitara-two-notes", mix(1.3,[(0,note(659.25,1.1,b,decay=0.32)),(0.17,note(987.77,1.1,b,decay=0.36)*0.8)]))
# 3. Pluck: kalimba-like tine, two gentle notes.
k=[(1,1,1),(5.4,0.22,0.12),(1.5,0.05,0.4)]
save("sitara-pluck", mix(1.1,[(0,note(783.99,1.0,k,attack=0.003,decay=0.22)),(0.13,note(1174.66,1.0,k,attack=0.003,decay=0.2)*0.7)]))
