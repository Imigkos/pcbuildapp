"""Draws the studio lamps that parts reflect, once per roughness, so a phone only has to look one colour up.
Writes game/assets/lamps.bin: six faces, each with all its smaller copies, as half floats (RGBA)."""
import numpy as np, sys
N = 64
def norm(v): v = np.asarray(v, float); return v / np.linalg.norm(v, axis=-1, keepdims=True)
def faces(n):
    a = (np.arange(n) + .5) / n * 2 - 1; t, s = np.meshgrid(a, a, indexing='ij'); o = np.ones_like(s)
    return norm(np.stack([np.stack(q, -1) for q in [(o,-t,-s),(-o,-t,s),(s,o,t),(s,-o,-t),(s,-t,o),(-s,-t,-o)]]))
def area(n):
    a = (np.arange(n) + .5) / n * 2 - 1; t, s = np.meshgrid(a, a, indexing='ij')
    return np.repeat(((1 + s*s + t*t) ** -1.5 * 4 / n / n)[None], 6, 0)
def ss(a, b, x): x = np.clip((x - a) / (b - a), 0, 1); return x*x*(3-2*x)
def box(d, n, up, size, edge):
    n = norm(n); k = d @ n; r = norm(np.cross(up, n)); u = np.cross(n, r); kk = np.maximum(k, 1e-4)
    q = np.maximum(abs(d @ r / kk) - size[0], abs(d @ u / kk) - size[1]); return np.where(k > 0, 1 - ss(-edge, edge, q), 0)[..., None]
def sky(d):
    c = np.array([.050,.060,.066]) + (np.array([.20,.225,.235]) - np.array([.050,.060,.066])) * ss(-.7, .9, d[..., 1:2])
    c = c + np.array([1,.965,.91])*4.2*box(d, (-.75,.55,.62), (0,1,0), (.34,.62), .09)
    c = c + np.array([.80,.92,1])*2.4*box(d, (.95,.18,.42), (0,1,0), (.13,.85), .06)
    c = c + np.array([1,.98,.95])*2.6*box(d, (.10,1,.16), (0,0,1), (.75,.24), .10)
    c = c + np.array([1,.62,.42])*1.1*box(d, (-.2,-.35,1), (0,1,0), (.7,.10), .12)
    for v, col, e in [((-26,40,52), (1,.965,.91), 16), ((50,16,-8), (.72,.88,1), 7)]: # the two direct lamps
        c = c + np.array(col) * e * ss(np.cos(.17), np.cos(.09), d @ norm(v))[..., None]
    return c
D = faces(N).reshape(-1, 3); W = area(N).reshape(-1); L = sky(D); levels = [L.reshape(6, N, N, 3)]
n = N // 2; lod = 1
while n >= 1:
    r = min(lod / 4, 1.0); a2 = max(r, .05) ** 4; q = faces(n).reshape(-1, 3); out = np.zeros_like(q)
    for i in range(0, len(q), 512):
        nl = np.clip(q[i:i+512] @ D.T, 0, 1); h2 = (1 + nl) / 2 # view along the normal
        w = a2 / (h2 * (a2 - 1) + 1) ** 2 * nl * W; out[i:i+512] = w @ L / w.sum(1, keepdims=True)
    levels.append(out.reshape(6, n, n, 3)); n //= 2; lod += 1
with open(sys.argv[1], 'wb') as f:
    for k in range(6):
        for l in levels: f.write(np.concatenate([l[k], np.ones(l[k].shape[:2] + (1,))], -1).astype('<f2').tobytes())
# soft light from all around, as a constant and a slope along each axis
A = area(N).reshape(-1, 1); S = sky(D); lamp = np.zeros_like(S)
for v, col, e in [((-26,40,52), (1,.965,.91), 16), ((50,16,-8), (.72,.88,1), 7)]: lamp += np.array(col) * e * ss(np.cos(.17), np.cos(.09), D @ norm(v))[..., None]
S = S - lamp; print('flat', (S*A).sum(0) / 4 / np.pi)
for i, x in enumerate('xyz'): print(x, (S*A*D[:, i:i+1]).sum(0) / 4 / np.pi * 2)
