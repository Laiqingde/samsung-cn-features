# 解码三星 OMC 编码的 xml/json；算法表从 OmcTextDecoder.java 文本中提取。用法: omcdec.py <java源> <编码文件>
import re, sys, gzip
src = open(sys.argv[1]).read()
salts = [int(x) & 255 for x in re.findall(r'\(byte\) (-?\d+)', src.split('salts = new byte[]{')[1].split('};')[0])]
shifts = [0] * 256
for i, v in re.findall(r'bArr\[(\d+)\] = \(byte\) (\d+)', src):
    shifts[int(i)] = int(v)
assert len(salts) == 256, len(salts)
raw = open(sys.argv[2], 'rb').read()
if raw.lstrip()[:1] not in (b'<', b'{'):
    raw = gzip.decompress(bytes(((((b << shifts[i % 256]) | (b >> (8 - shifts[i % 256]))) & 255) ^ salts[i % 256]) for i, b in enumerate(raw)))
sys.stdout.write(raw.decode('utf-8', 'replace'))
