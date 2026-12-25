#!/usr/bin/env python3
"""3D 키아트 (Blender 5.x, Cycles). 이야기 내용은 드러내지 않음.
   python keyart3d.py <wide|square> <출력.png> [--nologo] [--scale 0.4] [--samples 160] [--blend 저장.blend]
   (pip install bpy pillow numpy 가 된 파이썬으로 실행)"""
import argparse, math, os, random, tempfile
import bpy, bmesh
from mathutils import Vector
from PIL import Image, ImageDraw, ImageFont, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, "..", "..", "godot", "fonts", "Galmuri11-Bold.ttf")
ap = argparse.ArgumentParser()
ap.add_argument("shape", choices=["wide", "square"])
ap.add_argument("out")
ap.add_argument("--nologo", action="store_true")
ap.add_argument("--scale", type=float, default=1.0)
ap.add_argument("--samples", type=int, default=160)
ap.add_argument("--blend", default="")
A = ap.parse_args()
TMP = os.path.join(HERE, "textures")
os.makedirs(TMP, exist_ok=True)
R = random.Random(4)


# ================================================================ 그림 (화면 · 종이)
def pixel_text(s, scale):
    f = ImageFont.truetype(FONT, 12)
    l, t, r, b = f.getbbox(s)
    im = Image.new("L", (r + 2, b + 2))
    d = ImageDraw.Draw(im); d.fontmode = "1"
    d.text((0, 0), s, font=f, fill=255)
    im = im.crop(im.getbbox())
    return im.resize((im.width * scale, im.height * scale), Image.NEAREST)


def emblem(im, cx, cy, k, gold, cool, bg):
    S = 2
    lay = Image.new("RGBA", (im.width * S, im.height * S))
    d = ImageDraw.Draw(lay)
    for i, a in enumerate((45, 62, 28)):
        r = (190 - i * 42) * k * S / math.sqrt(2)
        p = [(cx * S + r * math.cos(math.radians(a + 45 + q * 90)), cy * S + r * math.sin(math.radians(a + 45 + q * 90))) for q in range(4)]
        d.line(p + [p[0], p[1]], fill=cool + (170 - i * 40,), width=int((4 - i * 0.7) * k * S * 0.75), joint="curve")
    w = int(5 * k * S)
    d.rounded_rectangle([(cx - 112 * k) * S, (cy - 53 * k) * S, (cx + 112 * k) * S, (cy + 53 * k) * S], 53 * k * S, fill=bg + (255,), outline=gold + (255,), width=w)
    d.ellipse([(cx - 40 * k) * S, (cy - 40 * k) * S, (cx + 40 * k) * S, (cy + 40 * k) * S], fill=(6, 9, 14, 255), outline=gold + (255,), width=w)
    d.ellipse([(cx - 17 * k) * S, (cy - 17 * k) * S, (cx + 17 * k) * S, (cy + 17 * k) * S], fill=gold + (255,))
    im.paste(Image.alpha_composite(im.convert("RGBA"), lay.resize(im.size, Image.LANCZOS)).convert("RGB"))


def screen_tex(path, logo, dim=False):
    W, H = 1600, 1200
    im = Image.new("RGB", (W, H), (7, 11, 17))
    g = Image.new("L", (W, H)); ImageDraw.Draw(g).ellipse([W * 0.02, -H * 0.1, W * 0.98, H * 0.95], fill=120)
    im = Image.composite(Image.new("RGB", (W, H), (17, 34, 42)), im, g.filter(ImageFilter.GaussianBlur(210)))
    gold, cool = (243, 188, 92), (92, 134, 152)
    if dim:
        emblem(im, W / 2, H / 2, 3.6, (214, 190, 140), (110, 150, 160), (14, 24, 28))
    elif logo:
        emblem(im, W / 2, 318, 2.2, gold, cool, (5, 8, 12))
        y = 640
        for s, sc in (("THE", 11), ("MODERATOR", 20)):
            m = pixel_text(s, sc)
            x = (W - m.width) // 2
            halo = Image.new("L", (W, H)); halo.paste(m, (x, y))
            fat = halo.filter(ImageFilter.MaxFilter(2 * (sc // 2) + 7))
            im = Image.composite(Image.new("RGB", (W, H), (84, 50, 14)), im, fat)
            im = Image.composite(Image.new("RGB", (W, H), gold), im, halo)
            y += m.height + 44
    else:
        emblem(im, W / 2, H / 2, 4.0, gold, cool, (5, 8, 12))
    px = im.load()
    sc = Image.new("L", (1, H), 255)
    for yy in range(H):
        sc.putpixel((0, yy), 205 if yy % 8 < 3 else 255)
    im = Image.composite(im, Image.new("RGB", (W, H)), sc.resize((W, H)))
    im.save(path)


def paper_tex(path, seed):
    r = random.Random(seed)
    W, H = 720, 980
    im = Image.new("RGB", (W, H), (216, 211, 194))
    d = ImageDraw.Draw(im)
    d.rectangle([60, 60, 60 + r.randint(200, 330), 88], fill=(24, 25, 24))
    y = 150
    while y < H - 90:
        stop = W - 60 if r.random() < 0.75 else r.randint(260, 520)
        x = 60
        while x < stop - 20:
            w = min(r.randint(50, 190), stop - x)
            d.rectangle([x, y, x + w, y + 25], fill=(22, 23, 22))
            x += w + 14
        y += 46
    im.filter(ImageFilter.GaussianBlur(0.6)).save(path)


T_MAIN = os.path.join(TMP, "screen_logo.png" if not A.nologo else "screen_eye.png")
screen_tex(T_MAIN, not A.nologo)
T_DIM = os.path.join(TMP, "screen_back.png"); screen_tex(T_DIM, False, True)
T_PAPER = [os.path.join(TMP, "paper_%d.png" % i) for i in range(4)]
for i, p in enumerate(T_PAPER):
    paper_tex(p, i)

# ================================================================ 장면
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
col = sc.collection


def srgb(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c) + (1.0,)


def mat(name, color, rough=0.6, metal=0.0, noise=0.0, bump=0.0, scale=8.0, emit=None, strength=0.0, tex=None, coat=0.0, vary=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    b = next(x for x in n if x.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = srgb(color)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Coat Weight"].default_value = coat
    src = None
    if tex:
        t = n.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(tex, check_existing=True)
        if emit == "tex":
            l.new(t.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = strength
        else:
            src = t.outputs["Color"]
    elif emit:
        b.inputs["Emission Color"].default_value = srgb(emit); b.inputs["Emission Strength"].default_value = strength
    if noise or bump:
        c = n.new("ShaderNodeTexCoord"); z = n.new("ShaderNodeTexNoise")
        z.inputs["Scale"].default_value = scale; z.inputs["Detail"].default_value = 8
        l.new(c.outputs["Object"], z.inputs["Vector"])
        if noise:
            r = n.new("ShaderNodeMapRange")
            r.inputs["From Min"].default_value = 0.3; r.inputs["From Max"].default_value = 0.72
            r.inputs["To Min"].default_value = 1.0 - noise; r.inputs["To Max"].default_value = 1.08
            l.new(z.outputs["Fac"] if "Fac" in z.outputs else z.outputs[0], r.inputs["Value"])
            h = n.new("ShaderNodeHueSaturation")
            if src: l.new(src, h.inputs["Color"])
            else: h.inputs["Color"].default_value = srgb(color)
            l.new(r.outputs[0], h.inputs["Value"]); src = h.outputs["Color"]
        if bump:
            u = n.new("ShaderNodeBump"); u.inputs["Strength"].default_value = bump; u.inputs["Distance"].default_value = 0.01
            l.new(z.outputs["Fac"] if "Fac" in z.outputs else z.outputs[0], u.inputs["Height"]); l.new(u.outputs["Normal"], b.inputs["Normal"])
    if vary:
        o = n.new("ShaderNodeObjectInfo"); r = n.new("ShaderNodeMapRange")
        r.inputs["To Min"].default_value = 1 - vary; r.inputs["To Max"].default_value = 1.05
        l.new(o.outputs["Random"], r.inputs["Value"])
        h = n.new("ShaderNodeHueSaturation")
        if src: l.new(src, h.inputs["Color"])
        else: h.inputs["Color"].default_value = srgb(color)
        l.new(r.outputs[0], h.inputs["Value"]); src = h.outputs["Color"]
    if src:
        l.new(src, b.inputs["Base Color"])
    return m


M_CASE = mat("케이스", "b3ad97", 0.55, noise=0.28, bump=0.12, scale=3.5)
M_CASE_D = mat("케이스 어두움", "4a4638", 0.6, noise=0.2, scale=5)
M_BLACK = mat("검정", "0f1110", 0.45)
M_KEY = mat("자판", "bdb7a2", 0.5, noise=0.15, scale=9, vary=0.12)
M_DESK = mat("책상", "4a3b2a", 0.42, noise=0.45, bump=0.25, scale=2.2)
M_WALL = mat("벽", "47544f", 0.85, noise=0.3, bump=0.3, scale=1.2)
M_SHELF = mat("선반", "2b3836", 0.6, metal=0.4)
M_EDGE = mat("종이 옆면", "c9c4b0", 0.9, vary=0.32)
M_PAPER = [mat("지운 문서 %d" % i, "ffffff", 0.85, tex=p) for i, p in enumerate(T_PAPER)]
M_SCREEN = mat("화면", "05070a", 0.12, emit="tex", strength=1.7, tex=T_MAIN, coat=0.6)
M_BACK = mat("뒤쪽 화면", "05070a", 0.2, emit="tex", strength=1.5, tex=T_DIM)
M_OFF = mat("꺼진 화면", "0a0e0e", 0.12)
M_RED = mat("붉은 렌즈", "3a0a06", 0.15, emit="ff3a20", strength=4)
M_LED = mat("작은 붉은 불", "3a0a06", 0.3, emit="ff3a20", strength=2.2)
M_CUP = mat("컵", "2f4a49", 0.25, coat=0.5)
M_CABLE = mat("전선", "121412", 0.5)


def obj(name, me, m=None, loc=(0, 0, 0), rot=(0, 0, 0)):
    o = bpy.data.objects.new(name, me); col.objects.link(o)
    o.location = loc; o.rotation_euler = rot
    if m and not me.materials: me.materials.append(m)
    return o


def box_mesh(w, d, h, bev=0.0, seg=3):
    b = bmesh.new(); bmesh.ops.create_cube(b, size=1.0)
    bmesh.ops.scale(b, vec=(w, d, h), verts=b.verts)
    if bev:
        bmesh.ops.bevel(b, geom=b.edges[:], offset=bev, segments=seg, affect="EDGES", profile=0.5)
    me = bpy.data.meshes.new("box"); b.to_mesh(me); b.free()
    if bev:
        for p in me.polygons: p.use_smooth = True
        me.set_sharp_from_angle(angle=math.radians(40))
    return me


def box(name, size, loc, m, bev=0.01, rot=(0, 0, 0), seg=3):
    return obj(name, box_mesh(*size, bev, seg), m, loc, rot)


def rrect(w, h, r, n=8):
    pts = []
    for cx, cz, a in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for i in range(n + 1):
            t = math.radians(a + 90 * i / n); pts.append((cx + r * math.cos(t), cz + r * math.sin(t)))
    return pts


def loft(name, rings, m, caps=(False, False)):
    """앞에서 뒤로 이어지는 둥근 사각 고리: [(너비, 높이, 모서리, y, z)]"""
    b = bmesh.new(); prev = None; first = None
    for w, h, r, y, z in rings:
        vs = [b.verts.new((x, y, zz + z)) for x, zz in rrect(w, h, r)]
        if prev:
            for i in range(len(vs)):
                j = (i + 1) % len(vs); b.faces.new((prev[i], prev[j], vs[j], vs[i]))
        else: first = vs
        prev = vs
    if caps[0]: b.faces.new(first)
    if caps[1]: b.faces.new(prev)
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    me = bpy.data.meshes.new(name); b.to_mesh(me); b.free()
    for p in me.polygons: p.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(32))
    me.materials.append(m)
    return me


SW, SH = 1.60, 1.20     # 화면 크기
case_me = loft("브라운관 몸체", [
    (SW - 0.02, SH - 0.02, 0.09, 0.075, 0.05), (SW + 0.07, SH + 0.07, 0.11, 0.0, 0.05), (SW + 0.09, SH + 0.09, 0.115, -0.012, 0.05),
    (SW + 0.33, SH + 0.40, 0.075, -0.02, 0.0), (SW + 0.375, SH + 0.445, 0.085, 0.0, 0.0), (SW + 0.40, SH + 0.47, 0.09, 0.035, 0.0),
    (SW + 0.40, SH + 0.47, 0.09, 0.34, 0.0), (SW + 0.34, SH + 0.41, 0.09, 0.36, 0.0), (SW + 0.30, SH + 0.37, 0.09, 0.40, 0.0),
    (SW - 0.25, SH - 0.15, 0.12, 1.25, -0.02)], M_CASE, (False, True))
b = bmesh.new(); bmesh.ops.create_grid(b, x_segments=32, y_segments=24, size=0.5)
uvl = b.loops.layers.uv.new("uv")
for f in b.faces:
    for lp in f.loops: lp[uvl].uv = (lp.vert.co.x + 0.5, lp.vert.co.y + 0.5)
for v in b.verts:
    x, z = v.co.x, v.co.y
    v.co = Vector((x * SW, 0.07 - 0.075 * (1 - (4 * x * x + 4 * z * z) / 2), z * SH))
scr_me = bpy.data.meshes.new("화면"); b.to_mesh(scr_me); b.free()
if (scr_me.polygons[0].normal.y > 0): scr_me.flip_normals()
for p in scr_me.polygons: p.use_smooth = True


def monitor(x, y, z, screen, detail, rot=0.0):
    e = bpy.data.objects.new("단말기", None); col.objects.link(e); e.location = (x, y, z); e.rotation_euler = (0, 0, rot)
    parts = [obj("몸체", case_me)]
    me = scr_me.copy(); me.materials.append(screen)
    parts.append(obj("화면", me, None, (0, 0, 0.05)))
    zb = -(SH + 0.47) / 2
    parts.append(box("전원등", (0.05, 0.02, 0.028), (SW / 2 + 0.02, -0.022, zb + 0.10), M_LED, 0.004))
    if detail:
        for i in range(4):
            parts.append(box("단추", (0.085, 0.035, 0.036), (-SW / 2 + 0.06 + i * 0.12, -0.026, zb + 0.10), M_CASE_D if i else M_CASE, 0.008))
        for i in range(12):
            parts.append(box("통풍구", (0.022, 0.012, 0.05), (0.30 + i * 0.034, -0.0195, zb + 0.10), M_BLACK, 0.002))
        parts.append(box("받침 목", (0.9, 0.7, 0.1), (0, 0.5, zb - 0.04), M_CASE_D, 0.02))
        parts.append(box("받침", (1.35, 1.0, 0.07), (0, 0.45, zb - 0.115), M_CASE, 0.025))
        # 위에서 내려다보는 렌즈
        zt = (SH + 0.47) / 2
        parts.append(box("감시 렌즈 몸체", (0.34, 0.2, 0.15), (0, 0.13, zt + 0.07), M_CASE_D, 0.03))
        for r, d, m, yy in ((0.062, 0.05, M_BLACK, 0.02), (0.045, 0.055, M_CASE_D, 0.015), (0.03, 0.06, M_RED, 0.012)):
            bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=r, depth=d, location=(0, yy, zt + 0.07), rotation=(math.pi / 2, 0, 0))
            c = bpy.context.object; c.data.materials.append(m)
            for p in c.data.polygons: p.use_smooth = len(p.vertices) == 4
            parts.append(c)
    for p in parts: p.parent = e
    return e


CZ = 0.15 + (SH + 0.47) / 2
monitor(0, 0, CZ, M_SCREEN, True)

# 책상 · 벽 · 바닥
box("책상", (9, 3.4, 0.14), (0, 0.15, -0.07), M_DESK, 0.02)
obj("벽", box_mesh(26, 0.2, 14), M_WALL, (0, 7.2, 3))
obj("바닥", box_mesh(30, 20, 0.1), M_WALL, (0, 0, -1.9))

# 뒤쪽: 같은 눈이 켜진 단말기의 벽
for r in range(5):
    box("선반", (22, 1.5, 0.06), (0, 5.7, -1.40 + r * 1.95), M_SHELF, 0.0)
    for c in range(-5, 6):
        off = R.random() < 0.16
        monitor(c * 2.42, 5.1 + R.uniform(-0.05, 0.05), -1.37 + r * 1.95 + (SH + 0.47) / 2, M_OFF if off else M_BACK, False, R.uniform(-0.03, 0.03))

# 문서 더미
bundle = box_mesh(0.74, 1.0, 0.014); bundle.materials.append(M_EDGE)
sheets = []
for m in M_PAPER:
    b = bmesh.new(); bmesh.ops.create_grid(b, x_segments=10, y_segments=14, size=0.5)
    uvl = b.loops.layers.uv.new("uv")
    for f in b.faces:
        for lp in f.loops: lp[uvl].uv = (lp.vert.co.x + 0.5, lp.vert.co.y + 0.5)
    for v in b.verts:
        x, y = v.co.x, v.co.y
        v.co = Vector((x * 0.74, y * 1.0, 0.03 * max(0, abs(x) - 0.25) * (1 if x > 0 else 0.3) + 0.05 * max(0, -y - 0.3) ** 1.3))
    me = bpy.data.meshes.new("종이"); b.to_mesh(me); b.free()
    for p in me.polygons: p.use_smooth = True
    me.materials.append(m); sheets.append(me)


def stack(x, y, h, rot=0.0):
    z = 0.0; k = 0; dx = dy = 0.0
    while z < h:
        t = R.uniform(0.010, 0.022)
        if R.random() < 0.10: dx, dy = R.uniform(-0.03, 0.03), R.uniform(-0.03, 0.03)
        o = obj("문서 묶음", bundle, None, (x + dx + R.uniform(-0.008, 0.008), y + dy + R.uniform(-0.01, 0.01), z + t / 2), (0, 0, rot + R.uniform(-0.03, 0.03)))
        o.scale.z = t / 0.014 * 0.86
        z += t; k += 1
        if R.random() < 0.07:   # 비죽 나온 문서
            obj("비죽 나온 문서", R.choice(sheets), None, (x + R.uniform(-0.07, 0.07), y - R.uniform(0.02, 0.09), z), (0, 0, rot + R.uniform(-0.2, 0.2)))
            z += 0.003
    obj("맨 위 문서", R.choice(sheets), None, (x, y, z + 0.004), (0, 0, rot + R.uniform(-0.12, 0.12)))


for x, y, h, r in ((-1.66, 0.20, 0.62, 0.05), (-2.50, 0.05, 0.98, -0.08), (-2.10, 1.35, 0.95, 0.03), (-3.35, 0.7, 1.45, 0.1),
                   (1.68, 0.25, 0.86, -0.04), (2.52, 0.00, 0.52, 0.07), (2.15, 1.35, 0.80, -0.05), (3.30, 0.6, 1.25, -0.1), (-3.0, 1.9, 1.1, 0), (3.1, 1.9, 1.5, 0.06)):
    stack(x, y, h, r)
for x, y, r, i in ((-1.22, -0.78, 0.32, 0), (-1.75, -0.92, -0.22, 1), (1.30, -0.92, -0.30, 2), (1.95, -0.80, 0.18, 3), (-0.98, -1.02, -0.08, 2), (2.5, -0.95, 0.4, 0)):
    obj("흩어진 문서", sheets[i], None, (x, y, 0.004 + 0.003 * R.random()), (0, 0, r))

# 자판
kb = (0, -0.78)
box("자판 몸체", (1.36, 0.50, 0.07), (kb[0], kb[1], 0.045), M_CASE, 0.02, (math.radians(4), 0, 0))
kme = box_mesh(0.072, 0.072, 0.045, 0.012, 2); kme.materials.append(M_KEY)
for ry in range(5):
    for kx in range(16):
        if ry == 0 and 3 < kx < 11: continue
        yy = -0.18 + ry * 0.084
        obj("글쇠", kme, None, (kb[0] - 0.62 + kx * 0.0825, kb[1] + yy, 0.098 + (yy) * 0.07), (math.radians(4), 0, 0))
yy = -0.18
box("긴 글쇠", (0.56, 0.072, 0.045), (kb[0] - 0.62 + 7 * 0.0825, kb[1] + yy, 0.098 + yy * 0.07), M_KEY, 0.012, (math.radians(4), 0, 0))


# 마우스 · 컵
def lathe(name, prof, m, loc):
    b = bmesh.new(); n = 48; prev = None
    for r, z in prof:
        vs = [b.verts.new((r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n), z)) for i in range(n)]
        if prev:
            for i in range(n): b.faces.new((prev[i], prev[(i + 1) % n], vs[(i + 1) % n], vs[i]))
        prev = vs
    b.faces.new(prev); bmesh.ops.recalc_face_normals(b, faces=b.faces)
    me = bpy.data.meshes.new(name); b.to_mesh(me); b.free()
    for p in me.polygons: p.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(45))
    return obj(name, me, m, loc)


# 마우스: 단추 두 개 달린 낡은 베이지색
mx, my, mr = 0.93, -0.76, -0.10
mb = bmesh.new(); bmesh.ops.create_cube(mb, size=1.0)
bmesh.ops.subdivide_edges(mb, edges=mb.edges[:], cuts=9, use_grid_fill=True)
for v in mb.verts:
    x, y, z = v.co
    top = z > 0
    v.co = Vector((x * 0.19 * (1 - 0.10 * (2 * y) ** 2), y * 0.32, 0.012 + (z + 0.5) * (0.092 - 0.05 * max(0, 2 * y) ** 2 - 0.018 * max(0, -2 * y) ** 2 - 0.022 * (2 * x) ** 2)))
me = bpy.data.meshes.new("마우스"); mb.to_mesh(me); mb.free()
for p in me.polygons: p.use_smooth = True
mouse = obj("마우스", me, M_CASE, (mx, my, 0), (0, 0, mr))
bv = mouse.modifiers.new("둥글게", "BEVEL"); bv.width = 0.014; bv.segments = 4; bv.limit_method = "ANGLE"; bv.angle_limit = math.radians(40)


def on_mouse(x, y): return Vector((mx + x * math.cos(mr) - y * math.sin(mr), my + x * math.sin(mr) + y * math.cos(mr), 0))


g1 = on_mouse(0, 0.085); g1.z = 0.082
box("단추 사이 홈", (0.007, 0.145, 0.035), g1, M_BLACK, 0.0, (math.radians(-11), 0, mr))
g2 = on_mouse(0, 0.012); g2.z = 0.080
box("단추 아래 홈", (0.168, 0.007, 0.036), g2, M_BLACK, 0.0, (0, 0, mr))
cu = bpy.data.curves.new("마우스 줄", "CURVE"); cu.dimensions = "3D"; cu.bevel_depth = 0.011; cu.bevel_resolution = 4
sp = cu.splines.new("BEZIER"); a0 = on_mouse(0, 0.155)
pts = [(a0.x, a0.y, 0.035), (1.16, -0.32, 0.011), (0.98, 0.0, 0.011), (0.75, 0.55, 0.011)]
sp.bezier_points.add(len(pts) - 1)
for bp, q in zip(sp.bezier_points, pts): bp.co = q; bp.handle_left_type = bp.handle_right_type = "AUTO"
cu.materials.append(M_CASE_D); col.objects.link(bpy.data.objects.new("마우스 줄", cu))
lathe("컵", [(0.001, 0.012), (0.085, 0.0), (0.095, 0.01), (0.098, 0.20), (0.103, 0.215), (0.094, 0.215), (0.09, 0.17), (0.001, 0.17)], M_CUP, (-1.0, -0.52, 0))

# ================================================================ 빛 · 안개 · 카메라
def area(name, loc, target, size, power, color, sy=None):
    l = bpy.data.lights.new(name, "AREA"); l.energy = power; l.color = srgb(color)[:3]; l.size = size
    if sy: l.shape = "RECTANGLE"; l.size_y = sy
    o = bpy.data.objects.new(name, l); col.objects.link(o); o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    o.visible_camera = False
    o.visible_glossy = name != "앞 채움"      # 화면 유리에 조명 모양이 비치지 않게
    return o


area("천장 등", (-0.6, -0.9, 4.3), (0, 0.1, 0.4), 0.9, 105, "ffe6c4")
area("화면 빛", (0, -0.16, 0.95), (0, -1.3, -0.1), 1.4, 9, "e8c48a", 0.9)
area("왼쪽 푸른 빛", (-4.6, 2.6, 2.6), (0, 0.2, 0.7), 2.2, 190, "83b3ab")
area("오른쪽 푸른 빛", (4.6, 2.6, 2.6), (0, 0.2, 0.7), 2.2, 190, "83b3ab")
area("앞 채움", (0, -5.5, 1.8), (0, 0, 0.8), 4.0, 34, "a9c4bd")
area("벽 빛", (0, 2.0, 5.5), (0, 6.5, 1.5), 6.0, 150, "7d9d96")
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
bg = next(x for x in w.node_tree.nodes if x.type == "BACKGROUND")
bg.inputs[0].default_value = srgb("16211f"); bg.inputs[1].default_value = 0.35
fog = obj("안개", box_mesh(24, 6.6, 9), None, (0, 3.9, 2.4))
fm = bpy.data.materials.new("안개"); fm.use_nodes = True; nt = fm.node_tree; nt.nodes.clear()
v = nt.nodes.new("ShaderNodeVolumePrincipled"); v.inputs["Color"].default_value = srgb("b4c6c0"); v.inputs["Density"].default_value = 0.055
v.inputs["Anisotropy"].default_value = 0.3
ot = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(v.outputs[0], ot.inputs["Volume"]); fog.data.materials.append(fm)

cam = bpy.data.objects.new("카메라", bpy.data.cameras.new("카메라")); col.objects.link(cam); sc.camera = cam
wide = A.shape == "wide"
cam.location = (0, -6.4, 1.62) if wide else (0, -7.0, 1.62)
aim = Vector((0, 0, 0.90 if wide else 0.94))
cam.rotation_euler = (aim - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.sensor_width = 36
cam.data.lens = 57 if wide else 99
cam.data.dof.use_dof = True; cam.data.dof.focus_distance = abs(cam.location.y) - 0.05; cam.data.dof.aperture_fstop = 0.95 if wide else 1.1

sc.render.engine = "CYCLES"
sc.render.resolution_x, sc.render.resolution_y = (1920, 1080) if wide else (1080, 1080)
sc.render.resolution_percentage = int(A.scale * 100)
c = sc.cycles
c.samples = A.samples; c.use_adaptive_sampling = True; c.adaptive_threshold = 0.02
c.max_bounces = 6; c.diffuse_bounces = 3; c.glossy_bounces = 3; c.volume_bounces = 0
c.sample_clamp_indirect = 4.0
try:
    c.use_denoising = True; c.denoiser = "OPENIMAGEDENOISE"
except Exception as e:
    print("denoise:", e)
sc.view_settings.view_transform = "AgX"
try: sc.view_settings.look = "AgX - Medium High Contrast"
except Exception as e: print("look:", e)
sc.view_settings.exposure = 0.25
sc.render.filepath = os.path.abspath(A.out)
if A.blend:
    bpy.ops.file.pack_all(); bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(A.blend), compress=True)
bpy.ops.render.render(write_still=True)

# ================================================================ 마무리: 화면 번짐 · 가장자리 어둡게 · 고운 입자
import numpy as np
im = Image.open(A.out).convert("RGB"); W, H = im.size
a = np.asarray(im, float) / 255
br = Image.fromarray((np.clip((a.max(2, keepdims=True) - 0.62) / 0.38, 0, 1) * a * 255).astype("uint8"))
for rad, k in ((W * 0.006, 0.30), (W * 0.025, 0.26)):
    a = 1 - (1 - a) * (1 - np.asarray(br.filter(ImageFilter.GaussianBlur(rad)), float) / 255 * k)
Y, X = np.mgrid[0:H, 0:W]
a *= np.clip(1.12 - 0.42 * np.hypot((X / W - 0.5) / 0.62, (Y / H - 0.5) / 0.62) ** 2.4, 0.3, 1)[:, :, None]
a += np.random.default_rng(1).normal(0, 0.011, (H, W, 1))
Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")).save(A.out)
