# SPDX-License-Identifier: MIT
# Copyright (c) 2026 itsManeka
#
# Modela o galo low-poly FACETADO (flat shading, sem suavizacao, sem esferas coladas) e exporta `.glb` em batch, sem GUI
# e sem RNG (a mesma saida a cada rodada):
#   blender -b --python-exit-code 1 -P tools/blender/galo.py -- [--out <arquivo.glb>]
# Sem `--out`, grava em prova/modelos/galo.glb (relativo a raiz do repo). Blender 5.x.
# Tecnica: o corpo e um loft de aneis de 10 lados ao longo de uma espinha (peito projetado, pescoco, cabeca); crista,
# bico, barbelas, asas, penas da cauda/pescoco, pernas e dedos sao laminas/cilindros lofteados e SOLDADOS ao corpo (o
# vertice mais proximo de cada peca assume a posicao de um vertice ja existente), entao o `.glb` sai com poucos
# componentes conectados. O olho e uma face da cabeca com inset e extrusao.
# Cor por regiao: cada face recebe o UV do centro de uma celula da textura 32x32 (provisoria; a textura pintada e outra
# etapa); o olho (iris, pupila, brilho) e pintado numa celula propria, mapeada na face do olho.
import math
import os
import sys

sys.dont_write_bytecode = True

import bmesh
import bpy
from mathutils import Quaternion, Vector

LADO_TEXTURA = 32
CELULA = 8  # px; a textura e uma grade de 4x4 celulas

# Celulas (coluna, linha) da grade de 4x4; linha 0 = base da imagem.
CELULAS = {
    "corpo": (0, 0),
    "vermelho": (1, 0),
    "amarelo": (2, 0),
    "cauda": (3, 0),
    "olho": (0, 1),
    "dourado": (1, 1),
    "asa": (2, 1),
    "bico": (3, 1),
}
REGIOES = list(CELULAS)
CORES = {
    "corpo": (0.42, 0.10, 0.07),
    "vermelho": (0.86, 0.10, 0.10),
    "amarelo": (0.93, 0.72, 0.12),
    "cauda": (0.05, 0.30, 0.20),
    "dourado": (0.96, 0.58, 0.08),
    "asa": (0.70, 0.25, 0.07),
    "bico": (0.98, 0.66, 0.06),
}
LADOS_ANEL = 10
# (y, z, raio_x, raio_z, regiao). O galo olha para -Y (vira +Z no glTF); cada anel e perpendicular a espinha.
CAMINHO = [
    (0.64, 0.80, 0.09, 0.10, "corpo"),  # ponta traseira
    (0.46, 0.82, 0.28, 0.30, "corpo"),
    (0.14, 0.76, 0.42, 0.40, "corpo"),  # bacia
    (-0.18, 0.78, 0.45, 0.46, "corpo"),  # peito projetado
    (-0.42, 0.92, 0.36, 0.40, "dourado"),
    (-0.56, 1.18, 0.24, 0.26, "dourado"),  # pescoco
    (-0.62, 1.42, 0.20, 0.21, "dourado"),
    (-0.66, 1.58, 0.23, 0.22, "vermelho"),  # nuca
    (-0.74, 1.68, 0.25, 0.23, "vermelho"),  # cabeca
    (-0.82, 1.68, 0.20, 0.18, "vermelho"),
    (-0.88, 1.65, 0.10, 0.10, "vermelho"),  # frente da cabeca
]
OLHOS_ALVO = [(-0.24, -0.78, 1.68), (0.24, -0.78, 1.68)]


def caminho_saida():
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    if "--out" in args:
        pos = args.index("--out") + 1
        if pos >= len(args):
            print("galo.py: uso: -- --out <arquivo.glb>", file=sys.stderr)
            sys.exit(2)
        return os.path.abspath(args[pos])
    raiz = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    return os.path.join(raiz, "prova", "modelos", "galo.glb")


class Malha:
    """bmesh unico com a regiao de cor em cada face; toda peca entra por `parte`."""

    def __init__(self):
        self.bm = bmesh.new()
        self.reg = self.bm.faces.layers.int.new("regiao")
        self.maior_solda = 0.0

    def loft(self, aneis, regiao, tampas=True):
        """Une aneis (listas de coordenadas; lista de 1 = ponta) com faces planas. Devolve (verts, faces)."""
        vs = [[self.bm.verts.new(c) for c in coords] for coords in aneis]
        faces = []

        def nova(v):
            try:
                f = self.bm.faces.new(v)
            except ValueError:
                return
            f[self.reg] = REGIOES.index(regiao)
            faces.append(f)

        for k in range(len(vs) - 1):
            a, b = vs[k], vs[k + 1]
            if len(a) == 1:
                for i in range(len(b)):
                    nova([a[0], b[(i + 1) % len(b)], b[i]])
            elif len(b) == 1:
                for i in range(len(a)):
                    nova([a[i], a[(i + 1) % len(a)], b[0]])
            else:
                n = len(a)
                for i in range(n):
                    nova([a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]])
        if tampas:
            for extremo in (vs[0], vs[-1]):
                if len(extremo) > 2:
                    nova(extremo)
        bmesh.ops.recalc_face_normals(self.bm, faces=faces)
        return [v for anel in vs for v in anel], faces

    def parte(self, aneis, regiao, soldar=True, tampas=True):
        antes = list(self.bm.verts)
        novos, faces = self.loft(aneis, regiao, tampas)
        if soldar and antes:
            melhor = None
            for a in novos:
                for b in antes:
                    d = (a.co - b.co).length
                    if melhor is None or d < melhor[0]:
                        melhor = (d, a, b)
            melhor[1].co = melhor[2].co.copy()
            self.maior_solda = max(self.maior_solda, melhor[0])
        return novos, faces


def angulos(n):
    return [(i + 0.5) * 2.0 * math.pi / n for i in range(n)]


def aneis_do_corpo():
    aneis = []
    u = Vector((1.0, 0.0, 0.0))
    for k, (y, z, rx, rz, _regiao) in enumerate(CAMINHO):
        ant = CAMINHO[max(k - 1, 0)]
        prox = CAMINHO[min(k + 1, len(CAMINHO) - 1)]
        t = (Vector((0.0, prox[0], prox[1])) - Vector((0.0, ant[0], ant[1]))).normalized()
        v = t.cross(u).normalized()
        p = Vector((0.0, y, z))
        aneis.append([p + u * (rx * math.cos(a)) + v * (rz * math.sin(a)) for a in angulos(LADOS_ANEL)])
    return aneis


def corpo(m):
    """Loft do corpo; a regiao de cada segmento e a do anel de partida."""
    aneis = aneis_do_corpo()
    vs = [[m.bm.verts.new(c) for c in coords] for coords in aneis]
    faces = []
    for k in range(len(vs) - 1):
        a, b = vs[k], vs[k + 1]
        n = len(a)
        for i in range(n):
            f = m.bm.faces.new([a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]])
            f[m.reg] = REGIOES.index(CAMINHO[k][4])
            faces.append(f)
    for extremo, regiao in ((vs[0], CAMINHO[0][4]), (vs[-1], CAMINHO[-1][4])):
        f = m.bm.faces.new(extremo)
        f[m.reg] = REGIOES.index(regiao)
        faces.append(f)
    bmesh.ops.recalc_face_normals(m.bm, faces=faces)


def lamina(m, pts, hws, hts, largura, regiao):
    """Lamina losangular (4 lados) ao longo de `pts`; largura 0 = ponta. `largura` e um Vector ou f(tangente)."""
    aneis = []
    for k, p in enumerate(pts):
        if hws[k] == 0:
            aneis.append([p])
            continue
        t = (pts[min(k + 1, len(pts) - 1)] - pts[max(k - 1, 0)]).normalized()
        w = largura(t) if callable(largura) else largura
        w = (w - t * w.dot(t)).normalized()
        tv = t.cross(w).normalized()
        aneis.append([p + w * hws[k], p + tv * hts[k], p - w * hws[k], p - tv * hts[k]])
    return m.parte(aneis, regiao)


def cilindro(m, pts, raios, regiao, lados=5):
    aneis = []
    for p, r in zip(pts, raios):
        aneis.append([p + Vector((math.cos(a) * r, math.sin(a) * r, 0.0)) for a in angulos(lados)])
    return m.parte(aneis, regiao)


def olhos(m):
    for alvo in OLHOS_ALVO:
        alvo_v = Vector(alvo)
        f = min(m.bm.faces, key=lambda q: (q.calc_center_median() - alvo_v).length)
        c = f.calc_center_median()
        # junta a face do olho com a vizinha de tras (mesma altura): o olho fica com o dobro da area
        vizinhas = [g for e in f.edges for g in e.link_faces if g is not f]
        def distancia(q, c=c):
            qc = q.calc_center_median()
            return abs(qc.z - c.z) + (0.0 if qc.y > c.y else 10.0)

        g = min(vizinhas, key=distancia)
        juncao = bmesh.ops.dissolve_faces(m.bm, faces=[f, g])
        f = juncao["region"][0]
        res = bmesh.ops.inset_individual(m.bm, faces=[f], thickness=0.012, depth=0.0, use_even_offset=True)
        del res
        f.normal_update()
        n = f.normal.copy()
        for v in f.verts:
            v.co += n * 0.04
        f[m.reg] = REGIOES.index("olho")


def crista(m):
    base_z = [1.84, 1.89, 1.88, 1.82, 1.76]
    ys = [-0.84, -0.77, -0.70, -0.63, -0.56]
    alt = [0.20, 0.32, 0.30, 0.40, 0.22]
    lamina(
        m,
        [Vector((0.0, y, z)) for y, z in ((-0.88, 1.80), (-0.74, 1.90), (-0.62, 1.82), (-0.52, 1.72))],
        [0.0, 0.08, 0.08, 0.0],
        [0.0, 0.08, 0.08, 0.0],
        Vector((0.0, 0.0, 1.0)),
        "vermelho",
    )
    for y, z, h in zip(ys, base_z, alt):
        pts = [Vector((0.0, y, z - 0.04)), Vector((0.0, y + 0.02, z + h * 0.55)), Vector((0.0, y + 0.07, z + h))]
        lamina(m, pts, [0.05, 0.045, 0.0], [0.035, 0.03, 0.0], Vector((0.0, 1.0, 0.0)), "vermelho")


def bico_e_barbelas(m):
    lamina(
        m,
        [Vector((0.0, -0.82, 1.65)), Vector((0.0, -0.98, 1.62)), Vector((0.0, -1.20, 1.55))],
        [0.10, 0.07, 0.0],
        [0.09, 0.06, 0.0],
        Vector((1.0, 0.0, 0.0)),
        "bico",
    )
    lamina(
        m,
        [Vector((0.0, -0.82, 1.56)), Vector((0.0, -0.96, 1.55)), Vector((0.0, -1.06, 1.53))],
        [0.075, 0.05, 0.0],
        [0.035, 0.025, 0.0],
        Vector((1.0, 0.0, 0.0)),
        "bico",
    )
    for sx in (-1.0, 1.0):
        pts = [Vector((sx * 0.07, -0.84, 1.56)), Vector((sx * 0.08, -0.90, 1.40)), Vector((sx * 0.07, -0.90, 1.24))]
        lamina(m, pts, [0.05, 0.07, 0.0], [0.02, 0.025, 0.0], Vector((0.0, 1.0, 0.0)), "vermelho")


def gola(m):
    """Penas douradas do pescoco, em dois aneis, caindo sobre o peito."""
    for z, comp, n in ((1.42, 0.34, 10), (1.20, 0.44, 10)):
        for i in range(n):
            a = (i + 0.5 * (z < 1.3)) * 2.0 * math.pi / n
            r = Vector((math.cos(a), math.sin(a), 0.0))
            base = Vector((0.0, -0.60, z)) + r * 0.14
            d = (r * 0.55 + Vector((0.0, 0.0, -1.0))).normalized()
            pts = [base + d * (comp * s) + r * (0.06 * s * s) for s in (0.0, 0.4, 0.75, 1.0)]
            lamina(m, pts, [0.03, 0.075, 0.06, 0.0], [0.015, 0.02, 0.015, 0.0], lambda t, r=r: t.cross(r), "dourado")


def asas(m):
    for sx in (-1.0, 1.0):
        pts = [
            Vector((sx * 0.40, -0.26, 0.98)),
            Vector((sx * 0.45, 0.08, 0.90)),
            Vector((sx * 0.42, 0.40, 0.78)),
            Vector((sx * 0.33, 0.66, 0.64)),
        ]
        lamina(m, pts, [0.16, 0.26, 0.2, 0.0], [0.05, 0.08, 0.06, 0.0], Vector((0.0, 0.0, 1.0)), "asa")
        for k, (dz, comp) in enumerate(((0.0, 0.58), (-0.09, 0.52), (-0.17, 0.44))):
            d = Vector((sx * 0.12, 1.0, -0.45)).normalized()
            base = Vector((sx * 0.40, 0.30 + 0.05 * k, 0.78 + dz))
            pts = [base + d * (comp * s) for s in (0.0, 0.45, 0.8, 1.0)]
            pena = lambda t: t.cross(Vector((1.0, 0.0, 0.0)))  # noqa: E731
            lamina(m, pts, [0.05, 0.075, 0.06, 0.0], [0.02, 0.025, 0.02, 0.0], pena, "cauda")


def cauda(m):
    """Leque de penas compridas, em tres camadas laterais, levantado e caindo na ponta."""
    for lx in (-0.2, -0.1, 0.0, 0.1, 0.2):
        for fi in (-12.0, 6.0, 24.0, 42.0, 60.0):
            f = math.radians(fi)
            d = Vector((lx * 1.5, math.sin(f), math.cos(f))).normalized()
            comp = (1.65 - 0.006 * abs(fi - 20.0)) * (1.0 - 0.9 * abs(lx))
            base = Vector((lx * 0.5, 0.46, 0.92))
            pts = []
            for s in (0.0, 0.35, 0.7, 1.0):
                pts.append(base + d * (comp * s) + Vector((0.0, 0.18 * comp * s * s, -0.30 * comp * s * s)))
            giro = Quaternion(d, lx * 3.0)  # as camadas laterais rolam para a cauda ter volume visto de cima
            lamina(
                m,
                pts,
                [0.04, 0.14, 0.12, 0.0],
                [0.015, 0.025, 0.02, 0.0],
                lambda t, g=giro: g @ t.cross(Vector((1.0, 0.0, 0.0))),
                "cauda",
            )


def pernas(m):
    for sx in (-1.0, 1.0):
        x = sx * 0.22
        pts = [Vector((x, 0.0, 0.60)), Vector((x, 0.0, 0.40)), Vector((x, 0.0, 0.20)), Vector((x, -0.02, 0.07))]
        cilindro(m, pts, [0.055, 0.045, 0.04, 0.045], "amarelo")
        tornozelo = Vector((x, -0.02, 0.07))
        horizontal = lambda t: t.cross(Vector((0.0, 0.0, 1.0)))  # noqa: E731
        for dx, comp in ((0.0, 0.36), (0.55, 0.32), (-0.55, 0.32)):
            d = Vector((sx * dx, -1.0, -0.10)).normalized()
            pts = [tornozelo + d * (comp * s) for s in (0.0, 0.5, 0.85, 1.0)]
            lamina(m, pts, [0.045, 0.05, 0.035, 0.0], [0.04, 0.045, 0.03, 0.0], horizontal, "amarelo")
        d = Vector((0.0, 1.0, -0.05)).normalized()
        pts = [tornozelo + d * (0.18 * s) for s in (0.0, 0.5, 1.0)]
        lamina(m, pts, [0.04, 0.035, 0.0], [0.035, 0.025, 0.0], horizontal, "amarelo")
        # esporao: espinho atras da perna, apontando para tras e para cima
        pts = [Vector((x, 0.03, 0.32)), Vector((x, 0.09, 0.34)), Vector((x, 0.17, 0.39))]
        lamina(m, pts, [0.03, 0.025, 0.0], [0.025, 0.02, 0.0], Vector((1.0, 0.0, 0.0)), "amarelo")


def montar():
    m = Malha()
    corpo(m)
    olhos(m)
    crista(m)
    bico_e_barbelas(m)
    gola(m)
    asas(m)
    cauda(m)
    bmesh.ops.translate(m.bm, vec=(0.0, 0.0, 0.14), verts=list(m.bm.verts))  # corpo sobe; as pernas ficam mais longas
    pernas(m)
    bmesh.ops.remove_doubles(m.bm, verts=list(m.bm.verts), dist=1e-6)
    for f in m.bm.faces:
        f.smooth = False
    return m


def uv_e_malha(m):
    uv = m.bm.loops.layers.uv.new("UVMap")
    meia = 0.5 * CELULA / LADO_TEXTURA
    for f in m.bm.faces:
        regiao = REGIOES[f[m.reg]]
        col, lin = CELULAS[regiao]
        cu = (col + 0.5) * CELULA / LADO_TEXTURA
        cv = (lin + 0.5) * CELULA / LADO_TEXTURA
        if regiao == "olho":
            c = f.calc_center_median()
            alcance = max(max(abs(v.co.y - c.y), abs(v.co.z - c.z)) for v in f.verts) or 1.0
            lado = 1.0 if f.normal.x > 0 else -1.0
            for lo in f.loops:
                du = -lado * (lo.vert.co.y - c.y) / alcance
                dv = (lo.vert.co.z - c.z) / alcance
                lo[uv].uv = (cu + du * meia * 0.8, cv + dv * meia * 0.8)
        else:
            for lo in f.loops:
                lo[uv].uv = (cu, cv)
    malha = bpy.data.meshes.new("Corpo")
    m.bm.to_mesh(malha)
    triangulos = sum(len(f.verts) - 2 for f in m.bm.faces)
    faces = len(m.bm.faces)
    m.bm.free()
    for p in malha.polygons:
        p.use_smooth = False
    obj = bpy.data.objects.new("Corpo", malha)
    bpy.context.scene.collection.objects.link(obj)
    return obj, triangulos, faces


def textura():
    lado = LADO_TEXTURA
    img = bpy.data.images.new("GaloTextura", lado, lado, alpha=False)
    px = [0.0, 0.0, 0.0, 1.0] * (lado * lado)

    def pinta(x, y, rgb):
        i = (y * lado + x) * 4
        px[i : i + 3] = list(rgb)

    for nome, rgb in CORES.items():
        col, lin = CELULAS[nome]
        for y in range(lin * CELULA, (lin + 1) * CELULA):
            for x in range(col * CELULA, (col + 1) * CELULA):
                pinta(x, y, rgb)
    col, lin = CELULAS["olho"]  # iris laranja, pupila preta no meio e um brilho branco
    for y in range(lin * CELULA, (lin + 1) * CELULA):
        for x in range(col * CELULA, (col + 1) * CELULA):
            lx, ly = x - col * CELULA, y - lin * CELULA
            rgb = (0.92, 0.45, 0.05)
            if 2 <= lx <= 5 and 2 <= ly <= 5:
                rgb = (0.02, 0.02, 0.02)
            if lx == 5 and ly == 5:
                rgb = (1.0, 1.0, 1.0)
            pinta(x, y, rgb)
    img.pixels = px
    img.pack()
    return img


def material(img):
    mat = bpy.data.materials.new("GaloMaterial")
    mat.use_nodes = True
    nos = mat.node_tree.nodes
    bsdf = nos.get("Principled BSDF")
    tex = nos.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"
    mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 1.0
    return mat


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m = montar()
    obj, triangulos, faces = uv_e_malha(m)
    obj.data.materials.append(material(textura()))
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    saida = caminho_saida()
    os.makedirs(os.path.dirname(saida), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=saida,
        export_format="GLB",
        use_selection=True,
        export_apply=False,
        export_yup=True,
        export_image_format="AUTO",
        export_cameras=False,
        export_lights=False,
    )
    print("galo.py: gravou", saida, "triangulos", triangulos, "faces", faces, "maior solda %.3f" % m.maior_solda)


main()
