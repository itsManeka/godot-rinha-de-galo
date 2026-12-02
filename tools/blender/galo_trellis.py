# SPDX-License-Identifier: MIT
# Copyright (c) 2026 itsManeka
#
# Galo do gate a partir da malha image-to-3D (TRELLIS) versionada como insumo, em batch, sem GUI, sem rede e sem RNG
# (a mesma saida a cada rodada):
#   blender -b --python-exit-code 1 -P tools/blender/galo_trellis.py -- [--out <arquivo.glb>] [--alvo <triangulos>]
# Sem `--out`, grava em prova/modelos/galo.glb (relativo a raiz do repo). Blender 5.x.
# Passos: importa insumos/galo_trellis.glb (15.675 triangulos, 6 ilhas, atlas 512x512), solda vertices por posicao
# (1e-4), remove as ilhas com menos de 1% dos triangulos, Decimate collapse para ~2.000 triangulos, flat shading e
# exporta com a textura (atlas de 1024 px do insumo reamostrado para 512 px) embutida. `galo.py` (galo por script) fica como fallback sem a malha de IA.
import os
import sys

sys.dont_write_bytecode = True

import bmesh
import bpy

ALVO_TRIANGULOS = 2000
SOLDA = 1e-4
FRACAO_ILHA_MINIMA = 0.01
LADO_TEXTURA = 512
RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
INSUMO = os.path.join(RAIZ, "tools", "blender", "insumos", "galo_trellis.glb")


def argumentos():
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    saida = os.path.join(RAIZ, "prova", "modelos", "galo.glb")
    alvo = ALVO_TRIANGULOS
    i = 0
    while i < len(args):
        if args[i] in ("--out", "--alvo") and i + 1 >= len(args):
            print("galo_trellis.py: uso: -- [--out <arquivo.glb>] [--alvo <triangulos>]", file=sys.stderr)
            sys.exit(2)
        if args[i] == "--out":
            saida = os.path.abspath(args[i + 1])
        elif args[i] == "--alvo":
            alvo = int(args[i + 1])
        else:
            print("galo_trellis.py: argumento desconhecido", args[i], file=sys.stderr)
            sys.exit(2)
        i += 2
    return saida, alvo


def importar():
    if not os.path.isfile(INSUMO):
        print("galo_trellis.py: insumo ausente", INSUMO, file=sys.stderr)
        sys.exit(2)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=INSUMO)
    malhas = sorted((o for o in bpy.context.scene.objects if o.type == "MESH"), key=lambda o: o.name)
    if not malhas:
        print("galo_trellis.py: insumo sem malha", file=sys.stderr)
        sys.exit(2)
    bpy.ops.object.select_all(action="DESELECT")
    for o in malhas:
        o.select_set(True)
    bpy.context.view_layer.objects.active = malhas[0]
    if len(malhas) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    # aplica a transformacao dos nos do glTF na malha: a decimacao e o export partem de vertices em espaco do mundo
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return obj


def ilhas(bm):
    """Faces agrupadas por conectividade de vertice (depois da solda)."""
    visto = set()
    grupos = []
    for semente in bm.faces:
        if semente.index in visto:
            continue
        visto.add(semente.index)
        pilha = [semente]
        grupo = []
        while pilha:
            f = pilha.pop()
            grupo.append(f)
            for v in f.verts:
                for g in v.link_faces:
                    if g.index not in visto:
                        visto.add(g.index)
                        pilha.append(g)
        grupos.append(grupo)
    return grupos


def limpar(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.triangulate(bm, faces=list(bm.faces))
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=SOLDA)
    bm.faces.index_update()
    grupos = ilhas(bm)
    total = len(bm.faces)
    removidas = [g for g in grupos if len(g) < FRACAO_ILHA_MINIMA * total]
    bmesh.ops.delete(bm, geom=[f for g in removidas for f in g], context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(obj.data)
    restantes = len(bm.faces)
    bm.free()
    obj.data.update()
    return len(grupos), len(removidas), total, restantes


def decimar(obj, alvo):
    restantes = len(obj.data.polygons)
    mod = obj.modifiers.new("Decimar", "DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = min(1.0, alvo / restantes)
    mod.use_collapse_triangulate = True
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)


def facetar(obj):
    # descarta as normais suaves do insumo: cada face recebe a propria normal
    for p in obj.data.polygons:
        p.use_smooth = False
    if obj.data.has_custom_normals:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()


def reduzir_textura():
    # o atlas do insumo vem em 1024 px; a prova aceita 256-512 px (reamostragem do proprio Blender, sem RNG)
    for img in bpy.data.images:
        if img.size[0] > LADO_TEXTURA or img.size[1] > LADO_TEXTURA:
            img.scale(LADO_TEXTURA, LADO_TEXTURA)
            img.pack()


def exportar(obj, saida):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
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


def main():
    saida, alvo = argumentos()
    obj = importar()
    n_ilhas, n_removidas, antes, depois = limpar(obj)
    decimar(obj, alvo)
    facetar(obj)
    reduzir_textura()
    exportar(obj, saida)
    print(
        "galo_trellis.py: gravou",
        saida,
        "triangulos",
        sum(len(p.vertices) - 2 for p in obj.data.polygons),
        "ilhas",
        n_ilhas,
        "removidas",
        n_removidas,
        "de",
        antes,
        "para",
        depois,
    )


main()
