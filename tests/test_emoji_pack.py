from pathlib import Path
import re
import struct

root = Path(__file__).resolve().parent.parent
data = (root / "app/text/emoji.pack").read_bytes()
table = (root / "app/text/exteria_emoji_data.c").read_text()
count = int(re.search(r"exteria_emoji_image_count = (\d+)", table).group(1))
assert data[:4] == b"EXEM"
assert struct.unpack_from("<I", data, 4)[0] == count
end = 12 + count * 8
for i in range(count):
    offset, length = struct.unpack_from("<II", data, 12 + i * 8)
    assert offset == end and length >= 8 and length <= len(data) - offset
    assert data[offset:offset + 4] == b"RIFF" and data[offset + 8:offset + 12] == b"WEBP"
    end += length
assert end == len(data)
print("emoji pack: %d bounded WebP images match the table" % count)
