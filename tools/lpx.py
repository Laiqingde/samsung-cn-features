# 从 Android 稀疏镜像中读取：无参数展开单分区，或按 LP 元数据取出 super 里的分区。
# 用法: lpx.py unsparse <in> <out> | lpx.py list <super> | lpx.py extract <super> <outdir> <分区名>...
import os, sys, struct, bisect
class Sparse:
    def __init__(s, p):
        s.f = open(p, 'rb'); h = s.f.read(28)
        m, _, _, fh, ch, s.bs, s.blks, n, _ = struct.unpack('<IHHHHIIII', h); assert m == 0xed26ff3a
        s.f.seek(fh); s.st = []; s.ch = []; b = 0
        for _ in range(n):
            t, _, c, tot = struct.unpack('<HHII', s.f.read(12)); s.f.seek(ch - 12, 1); d = s.f.tell()
            fill = s.f.read(4) if t == 0xCAC2 else None
            s.st.append(b * s.bs); s.ch.append((t, c * s.bs, d, fill)); b += c if t != 0xCAC4 else 0
            s.f.seek(d + tot - ch)
        s.size = b * s.bs
    def stream(s, off, n):
        i = bisect.bisect_right(s.st, off) - 1
        while n:
            t, ln, d, fill = s.ch[i]; o = off - s.st[i]; k = min(n, ln - o, 8 << 20)
            if k <= 0: i += 1; continue
            if t == 0xCAC1:
                s.f.seek(d + o); b = s.f.read(k); assert len(b) == k, '镜像不完整'
            elif t == 0xCAC2: b = (fill * (k // 4 + 2))[o % 4:o % 4 + k]
            else: b = bytes(k)
            yield b; off += k; n -= k
    def read(s, off, n): return b''.join(s.stream(off, n))
def parts(s):
    g = s.read(4096, 52); assert struct.unpack('<I', g[:4])[0] == 0x616c4467
    H = 12288; h = s.read(H, 256); magic, _, _, hs = struct.unpack('<IHHI', h[:12]); assert magic == 0x414C5030
    T = [struct.unpack('<III', h[80 + i * 12:92 + i * 12]) for i in range(3)]
    tab = lambda i: [s.read(H + hs + T[i][0] + k * T[i][2], T[i][2]) for k in range(T[i][1])]
    ext = [struct.unpack('<QIQI', e[:24]) for e in tab(1)]
    for p in tab(0):
        a, f, n, g = struct.unpack('<IIII', p[36:52]); yield p[:36].rstrip(b'\0').decode(), ext[f:f + n]
s = Sparse(sys.argv[2])
if sys.argv[1] == 'unsparse':
    with open(sys.argv[3], 'wb') as o:
        for b in s.stream(0, s.size): o.write(b)
else:
    if sys.argv[1] != 'list': os.makedirs(sys.argv[3], exist_ok=True)
    for name, ex in parts(s):
        if sys.argv[1] == 'list': print(name, sum(e[0] for e in ex) * 512 // 1048576, 'MB')
        elif name in sys.argv[4:]:
            with open(f'{sys.argv[3]}/{name}.img', 'wb') as o:
                for n, t, sec, _ in ex:
                    for b in (s.stream(sec * 512, n * 512) if t == 0 else [bytes(n * 512)]): o.write(b)
            print('ok', name)
