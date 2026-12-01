# SPDX-License-Identifier: MIT
# Copyright (c) 2026 itsManeka
#
# Modela o galo minimo como UMA malha continua (esqueleto de arestas + modificador Skin + Subdivision) e exporta
# `.glb` em batch, sem GUI e sem RNG (a mesma saida a cada rodada):
#   blender -b --python-exit-code 1 -P tools/blender/galo.py -- [--out <arquivo.glb>]
# Sem `--out`, grava em prova/modelos/galo.glb (relativo a raiz do repo). Blender 5.x.
# Cor por regiao: cada face recebe o UV do centro de uma celula da textura 32x32 (corpo, crista/barbela, bico/pernas,
# cauda); o olho (branco + pupila) e pintado numa celula propria, mapeada nas faces ao redor de cada olho.
import os
import sys

sys.dont_write_bytecode = True

import bpy
import bmesh

LADO_TEXTURA = 32
CELULA = 8  # px; a textura e uma grade de 4x4 celulas

# (x, y, z, raio_x, raio_y, regiao). O galo olha para -Y (vira +Z no glTF). Indice 0 e a raiz do Skin.
NOS = [
    (0.0, 0.10, 0.66, 0.52, 0.52, "corpo"),  # 0 bacia
    (0.0, -0.30, 0.78, 0.54, 0.54, "corpo"),  # 1 peito
    (0.0, -0.62, 1.05, 0.20, 0.20, "corpo"),  # 2 pescoco
    (0.0, -0.70, 1.34, 0.34, 0.34, "corpo"),  # 3 cabeca
    (0.0, -1.02, 1.28, 0.15, 0.11, "amarelo"),  # 4 bico, base
    (0.0, -1.30, 1.22, 0.10, 0.06, "amarelo"),  # 5 bico, ponta
    (0.0, -0.78, 1.72, 0.06, 0.15, "vermelho"),  # 6 crista, frente
    (0.0, -0.52, 1.80, 0.06, 0.17, "vermelho"),  # 7 crista, tras
    (0.0, -1.00, 1.14, 0.10, 0.12, "vermelho"),  # 8 barbela
    (0.0, 0.58, 0.98, 0.28, 0.28, "cauda"),  # 9 base da cauda
    (0.0, 0.84, 1.45, 0.24, 0.24, "cauda"),  # 10 meio da cauda
    (0.0, 0.70, 1.95, 0.15, 0.15, "cauda"),  # 11 ponta da cauda
    (-0.36, 0.0, 0.26, 0.11, 0.11, "amarelo"),  # 12 perna esquerda
    (-0.36, -0.30, 0.05, 0.10, 0.10, "amarelo"),  # 13 pe esquerdo
    (0.36, 0.0, 0.26, 0.11, 0.11, "amarelo"),  # 14 perna direita
    (0.36, -0.30, 0.05, 0.10, 0.10, "amarelo"),  # 15 pe direito
]
ARESTAS = [
    (0, 1),
    (1, 2),
    (2, 3),
    (3, 4),
    (4, 5),
    (3, 6),
    (6, 7),
    (3, 8),
    (0, 9),
    (9, 10),
    (10, 11),
    (0, 12),
    (12, 13),
    (0, 14),
    (14, 15),
]

# Celulas (coluna, linha) da grade de 4x4; linha 0 = base da imagem.
CELULAS = {"corpo": (0, 0), "vermelho": (1, 0), "amarelo": (2, 0), "cauda": (3, 0), "olho": (0, 1)}
CORES = {
    "corpo": (0.82, 0.32, 0.08),
    "vermelho": (0.85, 0.05, 0.08),
    "amarelo": (0.97, 0.78, 0.10),
    "cauda": (0.06, 0.22, 0.16),
}
# O Skin gera uma superficie mais fina que o raio pedido: cada regiao leva um fator.
ESCALA_RAIO = {"corpo": 1.6, "cauda": 1.4, "vermelho": 1.3, "amarelo": 1.2}
# Alvos aproximados dos olhos; o centro real e o centro da face mais proxima do alvo (fica sempre na superficie).
OLHOS_ALVO = [(-0.4, -0.85, 1.42), (0.4, -0.85, 1.42)]
OLHO_RAIO = 0.10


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


def esqueleto():
    malha = bpy.data.meshes.new("CorpoEsqueleto")
    bm = bmesh.new()
    skin = bm.verts.layers.skin.verify()
    verts = []
    for i, (x, y, z, rx, ry, _regiao) in enumerate(NOS):
        v = bm.verts.new((x, y, z))
        k = ESCALA_RAIO[_regiao]
        v[skin].radius = (rx * k, ry * k)
        v[skin].use_root = i == 0
        verts.append(v)
    for a, b in ARESTAS:
        bm.edges.new((verts[a], verts[b]))
    bm.to_mesh(malha)
    bm.free()
    obj = bpy.data.objects.new("Corpo", malha)
    bpy.context.scene.collection.objects.link(obj)
    skin_mod = obj.modifiers.new("Skin", "SKIN")
    skin_mod.branch_smoothing = 0.5
    sub = obj.modifiers.new("Subdiv", "SUBSURF")
    sub.levels = 2
    sub.render_levels = 2
    return obj


def aplicar(obj):
    """Avalia os modificadores e devolve um objeto novo com a malha resultante (uma so malha)."""
    dg = bpy.context.evaluated_depsgraph_get()
    avaliado = obj.evaluated_get(dg)
    malha = bpy.data.meshes.new_from_object(avaliado)
    bpy.data.objects.remove(obj)
    corpo = bpy.data.objects.new("Corpo", malha)
    bpy.context.scene.collection.objects.link(corpo)
    for p in malha.polygons:
        p.use_smooth = True
    return corpo


def regiao_da_face(centro):
    """Regiao do no do esqueleto mais proximo da superficie (distancia ao centro menos o raio do no)."""
    melhor = None
    for x, y, z, rx, ry, regiao in NOS:
        d = ((centro[0] - x) ** 2 + (centro[1] - y) ** 2 + (centro[2] - z) ** 2) ** 0.5 - max(rx, ry)
        if melhor is None or d < melhor[0]:
            melhor = (d, regiao)
    return melhor[1]


def centro_da_celula(nome):
    col, lin = CELULAS[nome]
    return ((col + 0.5) * CELULA / LADO_TEXTURA, (lin + 0.5) * CELULA / LADO_TEXTURA)


def projetar_uv(corpo):
    """Cada face vai para o centro da celula da sua regiao; faces perto de um olho mapeiam o desenho do olho."""
    malha = corpo.data
    uv = malha.uv_layers.new(name="UVMap")
    meia = 0.5 * CELULA / LADO_TEXTURA
    faces_de_olho = [0]
    olhos = []
    for alvo in OLHOS_ALVO:
        perto = min(malha.polygons, key=lambda q: sum((q.center[i] - alvo[i]) ** 2 for i in range(3)))
        olhos.append(tuple(perto.center))
    for p in malha.polygons:
        c = p.center
        olho = None
        for ox, oy, oz in olhos:
            if ((c[0] - ox) ** 2 + (c[1] - oy) ** 2 + (c[2] - oz) ** 2) ** 0.5 < OLHO_RAIO:
                olho = (ox, oy, oz)
        regiao = "olho" if olho else regiao_da_face(c)
        if olho:
            faces_de_olho[0] += 1
        cu, cv = centro_da_celula(regiao)
        for li in range(p.loop_start, p.loop_start + p.loop_total):
            if olho:
                co = malha.vertices[malha.loops[li].vertex_index].co
                du = max(-1.0, min(1.0, (co[1] - olho[1]) / OLHO_RAIO))
                dv = max(-1.0, min(1.0, (co[2] - olho[2]) / OLHO_RAIO))
                uv.data[li].uv = (cu + du * meia * 0.7, cv + dv * meia * 0.7)
            else:
                uv.data[li].uv = (cu, cv)
    print("galo.py: faces de olho", faces_de_olho[0])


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
    col, lin = CELULAS["olho"]  # branco com pupila preta de 3x3 px no meio
    for y in range(lin * CELULA, (lin + 1) * CELULA):
        for x in range(col * CELULA, (col + 1) * CELULA):
            dentro = 2 <= x - col * CELULA <= 5 and 2 <= y - lin * CELULA <= 5
            pinta(x, y, (0.02, 0.02, 0.02) if dentro else (1.0, 1.0, 1.0))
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
    tex.interpolation = "Linear"
    mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 1.0
    return mat


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    corpo = aplicar(esqueleto())
    projetar_uv(corpo)
    corpo.data.materials.append(material(textura()))
    bpy.ops.object.select_all(action="DESELECT")
    corpo.select_set(True)
    bpy.context.view_layer.objects.active = corpo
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
    print("galo.py: gravou", saida, "verts", len(corpo.data.vertices), "faces", len(corpo.data.polygons))


main()
