#!/usr/bin/env python3
"""Render committed ZalGPS SVGs to Android and iOS icons, offline."""
from pathlib import Path
import ctypes as C
import ctypes.util
import io
import json
import tempfile
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
RES = ROOT / 'android/app/src/main/res'
IOS = ROOT / 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
ART = ROOT / 'assets/branding'

def lib(name):
    path = ctypes.util.find_library(name)
    if not path:
        raise RuntimeError('Missing system library: ' + name)
    return C.CDLL(path)

rsvg, cairo, gobj = lib('rsvg-2'), lib('cairo'), lib('gobject-2.0')
def bind(lib, name, result, *args):
    f = getattr(lib, name)
    f.restype, f.argtypes = result, args
    return f

ptr, integer = C.c_void_p, C.c_int
load = bind(rsvg, 'rsvg_handle_new_from_data', ptr, ptr, C.c_size_t, ptr)
surface = bind(cairo, 'cairo_image_surface_create', ptr, integer, integer, integer)
context = bind(cairo, 'cairo_create', ptr, ptr)
render = bind(rsvg, 'rsvg_handle_render_cairo', integer, ptr, ptr)
write = bind(cairo, 'cairo_surface_write_to_png', integer, ptr, C.c_char_p)
destroy = bind(cairo, 'cairo_destroy', None, ptr)
destroy_surface = bind(cairo, 'cairo_surface_destroy', None, ptr)
unref = bind(gobj, 'g_object_unref', None, ptr)

def raster(svg):
    data = svg.encode()
    buf = C.create_string_buffer(data)
    handle = load(buf, len(data), None)
    if not handle:
        raise RuntimeError('SVG parse failed')
    surf = surface(0, 1024, 1024)
    cr = context(surf)
    try:
        if not render(handle, cr):
            raise RuntimeError('SVG render failed')
        with tempfile.TemporaryDirectory() as temp:
            png = Path(temp) / 'render.png'
            if write(surf, str(png).encode()):
                raise RuntimeError('PNG write failed')
            with Image.open(png) as im:
                return im.convert('RGBA')
    finally:
        destroy(cr)
        destroy_surface(surf)
        unref(handle)

def save(im, path, size, opaque=False):
    path.parent.mkdir(parents=True, exist_ok=True)
    im = im.resize((size, size), Image.Resampling.LANCZOS)
    if opaque:
        bg = Image.new('RGB', im.size, '#071F5A')
        bg.paste(im, mask=im.getchannel('A'))
        im = bg
    im.save(path, format='PNG', optimize=True)

icon = raster((ART/'zalgps_icon.svg').read_text())
fg = raster((ART/'zalgps_foreground.svg').read_text())
# Keep all visible artwork in Android's central adaptive safe zone.
def safe_layer(im):
    bounds = im.getbbox()
    if not bounds:
        raise RuntimeError('Empty artwork')
    crop = im.crop(bounds)
    crop.thumbnail((540, 540), Image.Resampling.LANCZOS)
    canvas = Image.new('RGBA', (1024, 1024))
    canvas.paste(crop, ((1024-crop.width)//2, (1024-crop.height)//2))
    return canvas

for density, size in {'mdpi':48,'hdpi':72,'xhdpi':96,'xxhdpi':144,'xxxhdpi':192}.items():
    save(icon, RES/f'mipmap-{density}/ic_launcher.png', size, True)
save(safe_layer(fg), RES/'drawable-nodpi/zalgps_launcher_foreground.png', 432)
# Monochrome silhouette uses the same pin and Z artwork, cut out for contrast.
mono = raster('''<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><defs><mask id="m"><rect width="1024" height="1024" fill="white"/><path d="M340 333 H687 L614 425 L470 474 L579 365 H387 Z M366 653 H688 L617 563 H504 L584 485 L442 532 Z" fill="black"/><path d="M274 632 C392 492 570 493 745 390" fill="none" stroke="black" stroke-width="54" stroke-linecap="round"/></mask></defs><path d="M512 98 C322 98 168 250 168 438 C168 645 363 827 512 948 C661 827 856 645 856 438 C856 250 702 98 512 98 Z" fill="white" mask="url(#m)"/></svg>''')
save(safe_layer(mono), RES/'drawable-nodpi/zalgps_launcher_monochrome.png', 432)
old = RES/'drawable/ic_launcher_foreground.xml'
if old.exists():
    old.unlink()
for api in [26,33]:
    path=RES/f'mipmap-anydpi-v{api}/ic_launcher.xml'
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text('<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n    <background android:drawable="@color/zalgps_launcher_background"/>\n    <foreground android:drawable="@drawable/zalgps_launcher_foreground"/>\n'+('    <monochrome android:drawable="@drawable/zalgps_launcher_monochrome"/>\n' if api==33 else '')+'</adaptive-icon>\n')
path=RES/'values/zalgps_launcher_colors.xml'
path.parent.mkdir(parents=True,exist_ok=True)
path.write_text('<?xml version="1.0" encoding="utf-8"?>\n<resources><color name="zalgps_launcher_background">#071F5A</color></resources>\n')
for entry in json.loads((IOS/'Contents.json').read_text())['images']:
    save(icon, IOS/entry['filename'], int(entry['expected-size']), True)
print('BRANDING_RENDER_PASS')
