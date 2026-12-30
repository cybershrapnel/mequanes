import sys, struct, zlib

def raw_to_png(path_in, path_out, W=256, H=240, hdr=11):
    data = open(path_in, 'rb').read()
    px = data[hdr:]
    assert len(px) >= W*H*4, f"too small {len(px)}"
    raw = bytearray()
    for y in range(H):
        raw.append(0)  # filter none
        for x in range(W):
            i = (y*W+x)*4
            # try A,R,G,B order
            a, r, g, b = px[i], px[i+1], px[i+2], px[i+3]
            raw += bytes((r, g, b))
    def chunk(typ, d):
        c = struct.pack('>I', len(d)) + typ + d
        c += struct.pack('>I', zlib.crc32(typ + d) & 0xffffffff)
        return c
    png = b'\x89PNG\r\n\x1a\n'
    png += chunk(b'IHDR', struct.pack('>IIBBBBB', W, H, 8, 2, 0, 0, 0))
    png += chunk(b'IDAT', zlib.compress(bytes(raw), 9))
    png += chunk(b'IEND', b'')
    open(path_out, 'wb').write(png)
    print("wrote", path_out)

if __name__ == '__main__':
    raw_to_png(sys.argv[1], sys.argv[2])