"""Makes our own toy-like 3D models from code, inside Blender. No outside models are used.

    Blender -b --factory-startup -P tools/build_models.py

Up is +Y and a model looks to +Z, with its feet on y = 0. Every part has a colour, a kind of
surface and, if it moves, a joint; everything ends up in one small file read by BTModels.
"""
import bpy, bmesh, gzip, json, math, random, struct, sys
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

# Surfaces, kept in the alpha of the vertex colour.
MATTE, SHINY, METAL, WINDOW, GLOW = 1.0, 0.8, 0.6, 0.4, 0.2
# Joints: (kind, how far, pivot a, pivot b).
def leg(side, y, z=0.0): return (0, side, y, z)        # swings forwards and back while walking
def wing(side, x, y): return (1, side, x, y)           # beats up and down
def rotor(x=0.0, z=0.0, speed=1.0): return (2, speed, x, z)   # turns round the upright axis, always
def wheel(y, z, speed=1.0): return (3, speed, y, z)    # rolls while the thing drives
def sway(amount=1.0, y=0.0): return (4, amount, y, 0)  # bends in the wind
def turnz(x, y, speed=1.0): return (5, speed, x, y)    # turns like a ferris wheel, always
def tail(amount, y, z): return (6, amount, y, z)       # wags

MODELS = []

def lin(h):
    if not isinstance(h, str): return h
    h = h.lstrip('#'); c = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)

def gam(x):
    # Godot reads the colours of points as screen colours.
    return 12.92 * x if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055

UP = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1)))  # from z-up to y-up

def rot(r):
    return Matrix.Rotation(math.radians(r[1]), 4, 'Y') @ Matrix.Rotation(math.radians(r[0]), 4, 'X') @ Matrix.Rotation(math.radians(r[2]), 4, 'Z')

class Model:
    def __init__(s, name, ground=True, ao=1.0):
        s.name, s.ground, s.ao, s.parts = name, ground, ao, []
        s.base = Matrix(); MODELS.append(s)

    def _put(s, bm, at, r, scale, color, mat, joint, sharp, raw=False):
        m = s.base @ Matrix.Translation(Vector(at)) @ rot(r) @ Matrix.Diagonal((*scale, 1))
        if not raw: m = m @ UP
        bm.transform(m)
        if m.determinant() < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.normal_update(); bm.verts.index_update()
        s.parts.append(([v.co.copy() for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], color, mat, joint, sharp))
        bm.free(); return s

    def box(s, size, at, color, bevel=0.06, r=(0, 0, 0), mat=MATTE, joint=None, taper=1.0, seg=2, cut=0):
        """A rounded box. `at` is the middle of its bottom."""
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            k = taper if v.co.z > 0 else 1.0
            v.co = Vector((v.co.x * size[0] * k, v.co.y * size[2] * k, (v.co.z + 0.5) * size[1]))
        if cut: bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cut, use_grid_fill=True)
        b = min(bevel, min(size) * 0.45)
        if b > 0:
            e = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 0.5]
            bmesh.ops.bevel(bm, geom=e, offset=b, segments=seg, profile=0.5, affect='EDGES', clamp_overlap=True)
        return s._put(bm, at, r, (1, 1, 1), color, mat, joint, 40 if b > 0 else 20)

    def cyl(s, rad, h, at, color, top=None, n=16, bevel=0.03, r=(0, 0, 0), mat=MATTE, joint=None, sx=1.0, sz=1.0):
        """A round post; `top` is the radius at the top. `at` is the middle of its bottom."""
        bm = bmesh.new(); t = rad if top is None else top
        bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=rad, radius2=max(t, 0.0001), depth=h)
        for v in bm.verts: v.co.z += h / 2
        if t < 0.001: bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.001)
        if bevel > 0:
            e = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 0.9]
            if e: bmesh.ops.bevel(bm, geom=e, offset=min(bevel, h * 0.4, rad * 0.4), segments=2, profile=0.5, affect='EDGES', clamp_overlap=True)
        return s._put(bm, at, r, (sx, 1, sz), color, mat, joint, 46)

    def ball(s, size, at, color, r=(0, 0, 0), mat=MATTE, joint=None, n=2, cut=None, lumps=0.0, seed=1):
        """A ball or egg round its middle `at`. `cut` keeps only what is above that height (-1 to 1)."""
        q = (size, size, size) if not hasattr(size, '__len__') else size
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=n, radius=1.0)
        if cut is not None:
            g = bm.verts[:] + bm.edges[:] + bm.faces[:]
            x = bmesh.ops.bisect_plane(bm, geom=g, plane_co=(0, 0, cut), plane_no=(0, 0, -1), clear_outer=True)
            e = [k for k in x['geom_cut'] if isinstance(k, bmesh.types.BMEdge)]
            bmesh.ops.contextual_create(bm, geom=e)
        if lumps:
            rnd = random.Random(seed); d = [Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1))).normalized() for _ in range(14)]
            for v in bm.verts: v.co *= 1 + lumps * (max(v.co.normalized().dot(k) ** 7 if v.co.dot(k) > 0 else 0 for k in d) * 1.5 - 0.5)
        return s._put(bm, at, r, q, color, mat, joint, 60 if not lumps else 180)

    def ring(s, rad, thick, at, color, r=(0, 0, 0), mat=MATTE, joint=None, n=24, m=8, arc=360):
        """Stands up and looks to the front; r=(90, 0, 0) lays it down."""
        bm = bmesh.new(); full = arc >= 360; rows = []
        for i in range(n if full else n + 1):
            a = math.radians(arc) * i / n
            rows.append([bm.verts.new(((rad + thick * math.cos(b)) * math.cos(a), (rad + thick * math.cos(b)) * math.sin(a), thick * math.sin(b))) for b in [2 * math.pi * j / m for j in range(m)]])
        for i in range(n):
            p, q = rows[i], rows[(i + 1) % len(rows)]
            for j in range(m): bm.faces.new((p[j], q[j], q[(j + 1) % m], p[(j + 1) % m]))
        if not full: bm.faces.new(rows[0]); bm.faces.new(rows[-1][::-1])
        return s._put(bm, at, r, (1, 1, 1), color, mat, joint, 60, raw=True)

    def roof(s, size, at, color, r=(0, 0, 0), over=0.0, mat=MATTE, hip=0.0, joint=None, bevel=0.03):
        """A gable roof with its ridge along x; `hip` pulls the ends of the ridge in."""
        w, h, d = size; w += over * 2; d += over * 2; k = w / 2 - hip * w / 2
        bm = bmesh.new()
        v = [bm.verts.new(p) for p in ((-w/2, -d/2, 0), (w/2, -d/2, 0), (w/2, d/2, 0), (-w/2, d/2, 0), (-k, 0, h), (k, 0, h))]
        for f in ((3, 2, 1, 0), (0, 1, 5, 4), (2, 3, 4, 5), (1, 2, 5), (3, 0, 4)): bm.faces.new([v[i] for i in f])
        if bevel: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=2, profile=0.5, affect='EDGES', clamp_overlap=True)
        return s._put(bm, at, r, (1, 1, 1), color, mat, joint, 35)

    def poly(s, pts, h, at, color, r=(0, 0, 0), mat=MATTE, joint=None, bevel=0.0):
        """A flat shape (points x, y seen from the front) with thickness h along z."""
        bm = bmesh.new(); f = bm.faces.new([bm.verts.new((x, y, -h / 2)) for x, y in pts])
        x = bmesh.ops.extrude_face_region(bm, geom=[f])
        bmesh.ops.translate(bm, verts=[v for v in x['geom'] if isinstance(v, bmesh.types.BMVert)], vec=(0, 0, h))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bevel: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=2, profile=0.5, affect='EDGES', clamp_overlap=True)
        return s._put(bm, at, r, (1, 1, 1), color, mat, joint, 35, raw=True)

    def lathe(s, prof, at, color, n=20, r=(0, 0, 0), mat=MATTE, joint=None):
        """Turns a profile of (radius, height) round the upright axis."""
        bm = bmesh.new(); rows = []
        for rad, y in prof:
            rows.append([bm.verts.new((rad * math.sin(2 * math.pi * i / n), y, rad * math.cos(2 * math.pi * i / n))) for i in range(n)] if rad > 1e-4 else [bm.verts.new((0, y, 0))])
        for p, q in zip(rows, rows[1:]):
            for i in range(n):
                j = (i + 1) % n
                if len(p) == 1 and len(q) == 1: break
                if len(p) == 1: bm.faces.new((p[0], q[j], q[i]))
                elif len(q) == 1: bm.faces.new((p[i], p[j], q[0]))
                else: bm.faces.new((p[i], p[j], q[j], q[i]))
        for w, k in ((rows[0], -1), (rows[-1], 1)):
            if len(w) > 1: bm.faces.new(w[::k] if k < 0 else w)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return s._put(bm, at, r, (1, 1, 1), color, mat, joint, 44, raw=True)

    def tube(s, pts, rad, color, n=8, mat=MATTE, joint=None):
        """A bent pipe through points; rad is a number or one for each point."""
        P = [Vector(p) for p in pts]; R = [rad] * len(P) if not hasattr(rad, '__len__') else rad
        bm = bmesh.new(); rows = []; side = None
        for i, p in enumerate(P):
            d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
            side = (side - d * side.dot(d)).normalized() if side else d.orthogonal().normalized()
            o = d.cross(side)
            rows.append([bm.verts.new(p + (side * math.cos(a) + o * math.sin(a)) * R[i]) for a in [2 * math.pi * j / n for j in range(n)]])
        for p, q in zip(rows, rows[1:]):
            for j in range(n): bm.faces.new((p[j], p[(j + 1) % n], q[(j + 1) % n], q[j]))
        bm.faces.new(rows[0][::-1]); bm.faces.new(rows[-1])
        return s._put(bm, (0, 0, 0), (0, 0, 0), (1, 1, 1), color, mat, joint, 60, raw=True)

    def blob(s, balls, voxel=0.05, ratio=0.5, soft=6, mat=MATTE, joint=None, edge=0.5):
        """One soft body out of many eggs: (middle, size, colour[, turn]). Colours melt at the seams."""
        bm = bmesh.new(); inv = []
        for b in balls:
            q = b[1] if hasattr(b[1], '__len__') else (b[1],) * 3
            m = Matrix.Translation(Vector(b[0])) @ rot(b[3] if len(b) > 3 else (0, 0, 0)) @ Matrix.Diagonal((*q, 1))
            bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0, matrix=m); inv.append((m.inverted(), lin(b[2])))
        me = bpy.data.meshes.new('b'); bm.to_mesh(me); bm.free()
        ob = bpy.data.objects.new('b', me); bpy.context.collection.objects.link(ob)
        k = ob.modifiers.new('r', 'REMESH'); k.mode = 'VOXEL'; k.voxel_size = voxel
        k = ob.modifiers.new('s', 'SMOOTH'); k.factor = 0.5; k.iterations = soft
        k = ob.modifiers.new('d', 'DECIMATE'); k.ratio = ratio
        ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); em = ev.to_mesh()
        bm = bmesh.new(); bm.from_mesh(em); ev.to_mesh_clear(); bpy.data.objects.remove(ob); bpy.data.meshes.remove(me)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        def paint(p):
            w = []
            for m, c in inv: w.append((max((m @ p).length, 0.05), c))
            lo = min(w)[0]; t = 0; out = [0, 0, 0]
            for d, c in w:
                g = math.exp(-(d - lo) / (0.16 * edge)); t += g
                for i in range(3): out[i] += c[i] * g
            return tuple(x / t for x in out)
        cols = [paint(v.co) for v in bm.verts]
        return s._put(bm, (0, 0, 0), (0, 0, 0), (1, 1, 1), cols, mat, joint, 180, raw=True)

    def eyes(s, x, y, z, rad=0.05, color='#1b1512', white=False, turn=0):
        for k in (-1, 1):
            if white: s.ball(rad * 1.5, (x * k, y, z - rad * 0.5), '#ffffff', mat=SHINY)
            s.ball(rad, (x * k, y, z), color, mat=SHINY)
            s.ball(rad * 0.34, (x * k + rad * 0.25, y + rad * 0.45, z + rad * 0.75), '#ffffff', mat=GLOW, n=1)
        return s

    def finish(s):
        """Soft shadow from the model itself, split normals, and one list of points."""
        vs, fs = [], []
        for p in s.parts:
            o = len(vs); vs += p[0]; fs += [[i + o for i in f] for f in p[1]]
        tree = BVHTree.FromPolygons(vs, fs); rnd = random.Random(7)
        size = max((max(v[i] for v in vs) - min(v[i] for v in vs)) for i in range(3)); reach = size * 0.45
        dirs = []
        for i in range(28):
            z = 1 - (i + 0.5) / 28; a = i * 2.399963; q = math.sqrt(1 - z * z); dirs.append(Vector((q * math.cos(a), q * math.sin(a), z)))
        out, idx = [], []
        for pv, pf, color, mat, joint, sharp in s.parts:
            lim = math.cos(math.radians(sharp)); nf, ar, near = [], [], [[] for _ in pv]
            for i, f in enumerate(pf):
                n = Vector()
                for a, b in zip(f, f[1:] + f[:1]): n += pv[a].cross(pv[b])
                ar.append(n.length); nf.append(n.normalized() if n.length > 1e-12 else Vector((0, 1, 0)))
                for v in f: near[v].append(i)
            seen = {}; grad = isinstance(color, tuple) and isinstance(color[0], str)
            if grad: lo, hi = min(v.y for v in pv), max(v.y for v in pv); c0, c1 = lin(color[0]), lin(color[1])
            flat = None if grad or isinstance(color, list) else lin(color); aos = {}
            for i, f in enumerate(pf):
                corner = []
                for v in f:
                    n = Vector()
                    for k in near[v]:
                        if sharp >= 180 or nf[k].dot(nf[i]) > lim: n += nf[k] * ar[k]
                    n = n.normalized() if n.length > 1e-12 else nf[i]
                    key = (v, round(n.x, 1), round(n.y, 1), round(n.z, 1))
                    if key not in seen:
                        p = pv[v]
                        if s.ao > 0 and mat != GLOW:
                            q = n.to_track_quat('Z', 'Y'); hit = 0.0; from_ = p + n * size * 0.006
                            for d in dirs:
                                w = q @ d; h = tree.ray_cast(from_, w, reach)
                                if h[0] is not None: hit += (1 - h[3] / reach) ** 0.5
                                elif s.ground and w.y < 0 and from_.y / -w.y < reach: hit += 0.55 * (1 - from_.y / -w.y / reach)
                            ao = 1 - min(hit / len(dirs) * 1.05 * s.ao, 0.62)
                        else: ao = 1.0
                        c = flat or (color[v] if isinstance(color, list) else tuple(c0[j] + (c1[j] - c0[j]) * ((p.y - lo) / max(hi - lo, 1e-6)) for j in range(3)))
                        # Shade goes a little to blue, which looks warmer than grey.
                        c = (c[0] * ao, c[1] * (ao * 0.97 + 0.03), c[2] * (ao * 0.9 + 0.1)); c = tuple(gam(min(max(x, 0), 1)) for x in c)
                        seen[key] = len(out)
                        out.append((p.x, p.y, p.z, n.x, n.y, n.z, *c, mat, *((joint[2], joint[3], joint[1], joint[0]) if joint else (0, 0, 0, -1))))
                    corner.append(seen[key])
                for k in range(1, len(corner) - 1): idx += [corner[0], corner[k + 1], corner[k]]
        return out, idx

def save(path):
    head, blob = {}, b''
    for m in MODELS:
        v, i = m.finish(); n = len(v)
        flat = lambda a, b: struct.pack('<%df' % (n * (b - a)), *[x for p in v for x in p[a:b]])
        head[m.name] = [n, len(i), len(blob)]
        blob += flat(0, 3) + flat(3, 6) + flat(6, 10) + flat(10, 12) + flat(12, 14) + struct.pack('<%di' % len(i), *i)
        print('%-12s %5d points %5d triangles' % (m.name, n, len(i) // 3))
    h = json.dumps(head).encode(); raw = struct.pack('<I', len(h)) + h + blob
    open(path, 'wb').write(struct.pack('<I', len(raw)) + gzip.compress(raw, 9, mtime=0))
    print('TOTAL', len(MODELS), 'models', sum(x[0] for x in head.values()), 'points', sum(x[1] for x in head.values()) // 3, 'triangles')
