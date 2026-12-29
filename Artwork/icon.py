from pathlib import Path
from struct import pack
def chunk(tag, data):
    return tag.encode('ascii')+pack('>I',8+len(data))+data
data=b''
for size,tag,retina in [(16,'icp4','ic11'),(32,'icp5','ic12'),(128,'ic07','ic13'),(256,'ic08','ic14'),(512,'ic09','ic10')]:
    for scale,t in [('',tag),('@2x',retina)]:
        data+=chunk(t,Path(f'Icon.iconset/icon_{size}x{size}{scale}.png').read_bytes())
Path('Icon.icns').write_bytes(chunk('icns',data))
