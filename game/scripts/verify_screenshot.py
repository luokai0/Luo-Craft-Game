#!/usr/bin/env python3
"""Reject Android emulator captures that are only the app's clear-color screen."""
from __future__ import annotations
import struct
import sys
import zlib
from pathlib import Path

def fail(message: str) -> None:
    print(f"SCREENSHOT CHECK FAILED: {message}", file=sys.stderr)
    raise SystemExit(1)

if len(sys.argv) != 2:
    fail("usage: verify_screenshot.py screenshot.png")
data = Path(sys.argv[1]).read_bytes()
if data[:8] != b"\x89PNG\r\n\x1a\n":
    fail("capture is not a PNG")
offset = 8
width = height = bit_depth = color_type = interlace = None
compressed = bytearray()
while offset < len(data):
    length = struct.unpack(">I", data[offset:offset + 4])[0]
    kind = data[offset + 4:offset + 8]
    chunk = data[offset + 8:offset + 8 + length]
    offset += 12 + length
    if kind == b"IHDR":
        width, height, bit_depth, color_type, compression, filtering, interlace = struct.unpack(">IIBBBBB", chunk)
    elif kind == b"IDAT":
        compressed.extend(chunk)
    elif kind == b"IEND":
        break
if not width or not height or bit_depth != 8 or color_type not in (2, 6) or interlace != 0:
    fail("unsupported or malformed PNG format")
channels = 3 if color_type == 2 else 4
stride = width * channels
raw = zlib.decompress(compressed)
if len(raw) != height * (stride + 1):
    fail("PNG pixel payload has an unexpected size")
previous = bytearray(stride)
colors: set[tuple[int, int, int]] = set()
luminance_min = 255
luminance_max = 0
cursor = 0

def paeth(a: int, b: int, c: int) -> int:
    p = a + b - c
    pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
    return a if pa <= pb and pa <= pc else (b if pb <= pc else c)

for y in range(height):
    filter_type = raw[cursor]
    cursor += 1
    row = bytearray(raw[cursor:cursor + stride])
    cursor += stride
    if filter_type not in (0, 1, 2, 3, 4):
        fail(f"unknown PNG filter {filter_type}")
    for i in range(stride):
        left = row[i - channels] if i >= channels else 0
        above = previous[i]
        upper_left = previous[i - channels] if i >= channels else 0
        if filter_type == 1:
            row[i] = (row[i] + left) & 255
        elif filter_type == 2:
            row[i] = (row[i] + above) & 255
        elif filter_type == 3:
            row[i] = (row[i] + ((left + above) // 2)) & 255
        elif filter_type == 4:
            row[i] = (row[i] + paeth(left, above, upper_left)) & 255
    if y % 8 == 0:
        for x in range(0, width, 8):
            i = x * channels
            red, green, blue = row[i], row[i + 1], row[i + 2]
            colors.add((red, green, blue))
            luminance = (red * 2126 + green * 7152 + blue * 722) // 10000
            luminance_min = min(luminance_min, luminance)
            luminance_max = max(luminance_max, luminance)
    previous = row
spread = luminance_max - luminance_min
print(f"Screenshot content: {width}x{height}, {len(colors)} sampled colors, luminance spread {spread}")
if len(colors) < 32 or spread < 20:
    fail("frame is effectively blank; gameplay did not render")
print("SCREENSHOT CHECK PASSED")
