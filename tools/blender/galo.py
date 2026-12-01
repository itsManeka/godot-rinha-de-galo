# SPDX-License-Identifier: MIT
# Copyright (c) 2026 itsManeka
#
# Modela o galo minimo como UMA malha continua (esqueleto de arestas + modificador Skin + Subdivision) e exporta
# `.glb` em batch, sem GUI e sem RNG (a mesma saida a cada rodada):
#   blender -b -P tools/blender/galo.py -- [--out <arquivo.glb>]
# Sem `--out`, grava em prova/modelos/galo.glb (relativo a raiz do repo). Blender 5.x.
import os
import sys

sys.dont_write_bytecode = True

import bpy
import bmesh

LADO_TEXTURA = 32

# (x, y, z, raio). O galo olha para -Y (vira +Z no glTF). Indice 0 e a raiz do Skin.
NOS = [
    (0.0, 0.00, 0.50, 0.32),  # 0 bacia
    (0.0, -0.30, 0.65, 0.36),  # 1 peito
    (0.0, -0.50, 0.95, 0.17),  # 2 pescoco
    (0.0, -0.55, 1.15, 0.17),  # 3 cabeca
    (0.0, -0.80, 1.10, 0.06),  # 4 bico
    (0.0, -0.50, 1.35, 0.06),  # 5 crista
    (0.0, 0.40, 0.70, 0.12),  # 6 base da cauda
    (0.0, 0.65, 1.00, 0.08),  # 7 ponta da cauda
    (-0.17, 0.00, 0.25, 0.07),  # 8 coxa esquerda
    (-0.17, -0.10, 0.02, 0.06),  # 9 pe esquerdo
    (0.17, 0.00, 0.25, 0.07),  # 10 coxa direita
    (0.17, -0.10, 0.02, 0.06),  # 11 pe direito
]
ARESTAS = [(0, 1), (1, 2), (2, 3), (3, 4), (3, 5), (0, 6), (6, 7), (0, 8), (8, 9), (0, 10), (10, 11)]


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
    for i, (x, y, z, r) in enumerate(NOS):
        v = bm.verts.new((x, y, z))
        v[skin].radius = (r, r)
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


def projetar_uv(corpo):
    """UV planar lateral: u pelo eixo Y, v pela altura (o gradiente da textura vai de baixo para cima)."""
    malha = corpo.data
    uv = malha.uv_layers.new(name="UVMap")
    for loop in malha.loops:
        x, y, z = malha.vertices[loop.vertex_index].co
        u = min(max((y + 0.9) / 1.7, 0.0), 1.0)
        v = min(max(z / 1.4, 0.0), 1.0)
        uv.data[loop.index].uv = (u, v)


def textura():
    lado = LADO_TEXTURA
    img = bpy.data.images.new("GaloTextura", lado, lado, alpha=False)
    px = []
    for j in range(lado):  # linha 0 = base da imagem
        t = j / (lado - 1)
        if t < 0.2:
            base = (0.85, 0.62, 0.15)  # patas
        elif t < 0.55:
            base = (0.62, 0.22, 0.10)  # corpo
        else:
            base = (0.30, 0.12, 0.08)  # dorso e cabeca
        for i in range(lado):
            f = 0.88 + 0.12 * ((i // 4 + j // 4) % 2)  # xadrez suave de penas
            px.extend((base[0] * f, base[1] * f, base[2] * f, 1.0))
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
