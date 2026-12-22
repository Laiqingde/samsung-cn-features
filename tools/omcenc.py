# 按 OMC 格式编码。用法: omcenc.py <java源> <明文xml> <输出>
import re, sys, gzip
src = open(sys.argv[1]).read()
salts = [int(x) & 255 for x in re.findall(r'\(byte\) (-?\d+)', src.split('salts = new byte[]{')[1].split('};')[0])]
shifts = [0] * 256
for i, v in re.findall(r'bArr\[(\d+)\] = \(byte\) (\d+)', src):
    shifts[int(i)] = int(v)
out = bytearray()
for i, b in enumerate(gzip.compress(open(sys.argv[2], 'rb').read(), 9, mtime=0)):
    b ^= salts[i % 256]; s = shifts[i % 256]
    out.append(((b >> s) | (b << (8 - s))) & 255)
open(sys.argv[3], 'wb').write(out)
