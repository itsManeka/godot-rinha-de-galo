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
# Esqueleto e animacoes (f679 T5): 12 ossos, pesos por envelope de proximidade (calculados aqui, sem RNG) e duas
# actions, `andar` (ciclo de 1 s em laco) e `golpe` (1 s), exportadas no mesmo `.glb`. Um clip so serve aos dois lados:
# o jogo espelha o no do galo (escala -1 em X), nunca ha uma segunda copia do clip.
import math
import os
import sys

sys.dont_write_bytecode = True

import bmesh
import bpy
from mathutils import Euler, Vector

# Esqueleto (coordenadas do Blender: frente = -Y, cima = +Z; "e" = +X, "d" = -X): (nome, pai, cabeca, cauda, raio).
OSSOS = [
    ("corpo", None, (0.0, 0.0, -0.05), (0.0, 0.0, 0.05), 1.0),
    ("pescoco", "corpo", (0.0, -0.30, 0.05), (0.0, -0.38, 0.18), 0.11),
    ("cabeca", "pescoco", (0.0, -0.38, 0.18), (0.0, -0.47, 0.30), 0.15),
    ("cauda", "corpo", (0.0, 0.08, 0.02), (0.0, 0.45, 0.12), 0.17),
    ("asa_e", "corpo", (0.13, -0.28, -0.02), (0.16, 0.02, -0.12), 0.10),
    ("asa_d", "corpo", (-0.13, -0.28, -0.02), (-0.16, 0.02, -0.12), 0.10),
    ("coxa_e", "corpo", (0.075, -0.20, -0.22), (0.075, -0.20, -0.29), 0.06),
    ("canela_e", "coxa_e", (0.075, -0.20, -0.29), (0.075, -0.20, -0.35), 0.05),
    ("pe_e", "canela_e", (0.075, -0.18, -0.36), (0.075, -0.33, -0.395), 0.10),
    ("coxa_d", "corpo", (-0.075, -0.20, -0.22), (-0.075, -0.20, -0.29), 0.06),
    ("canela_d", "coxa_d", (-0.075, -0.20, -0.29), (-0.075, -0.20, -0.35), 0.05),
    ("pe_d", "canela_d", (-0.075, -0.18, -0.36), (-0.075, -0.33, -0.395), 0.10),
]
RAMPA_BASE = 0.4
LIMITE_PE = 22.0  # graus: acima disso a ponta do dedo estica em lasca
PLATO = 2.0  # peso cheio ate metade do raio de influencia
FPS = 24
QUADROS_CICLO = 24  # o ciclo de andar vai do quadro 0 ao 24 (1 s a 24 fps); o quadro 24 repete o 0 (laco limpo)
PASSO_CHAVE = 2
# (quadro, intensidade): negativo = preparo (recua), positivo = ataque (avanca)
ENVELOPE_GOLPE = [(0, 0.0), (6, -1.0), (10, 1.0), (12, 0.8), (21, 0.0), (24, 0.0)]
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


def distancia_ao_segmento(p, a, b):
    """Distancia do ponto `p` ao segmento a-b e o parametro (0..1) da projecao."""
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
    return (p - (a + ab * t)).length, t


def suave(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3.0 - 2.0 * x)


def criar_armature():
    """Esqueleto do galo (coordenadas do Blender: frente = -Y, cima = +Z, galo E = +X, galo D = -X). Cada tupla:
    (nome, pai, cabeca, cauda, raio de influencia). O corpo e a raiz; o resto do esqueleto pende dele."""
    arm_data = bpy.data.armatures.new("Armature")
    arm = bpy.data.objects.new("Armature", arm_data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for nome, pai, cabeca, cauda, _raio in OSSOS:
        osso = arm_data.edit_bones.new(nome)
        osso.head = Vector(cabeca)
        osso.tail = Vector(cauda)
        osso.roll = 0.0
        if pai:
            osso.parent = arm_data.edit_bones[pai]
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def pesos_por_envelope(obj):
    """Pesos por proximidade ao segmento de cada osso (envelope com queda suave), calculados aqui e sem RNG.
    Os ossos de membro (tudo menos o corpo) so pesam quando o vertice esta perto do osso e longe da base dele, de modo
    que o tronco fica no corpo; o que sobra do peso de membro vai para o corpo (soma 1). Foi escolhido no lugar de
    ARMATURE_AUTO: a malha decimada tem faces soltas e sem aneis de aresta em pescoco/asas/pernas."""
    grupos = {nome: obj.vertex_groups.new(name=nome) for nome, _p, _c, _t, _r in OSSOS}
    membros = [o for o in OSSOS if o[0] != "corpo"]
    for v in obj.data.vertices:
        pesos = {}
        for nome, _pai, cabeca, cauda, raio in membros:
            dist, t = distancia_ao_segmento(v.co, Vector(cabeca), Vector(cauda))
            w = suave(PLATO * (1.0 - dist / raio)) * suave(t / RAMPA_BASE)
            if w > 1e-3:
                pesos[nome] = w
        soma = sum(pesos.values())
        if soma > 1.0:
            pesos = {n: w / soma for n, w in pesos.items()}
            soma = 1.0
        pesos["corpo"] = 1.0 - soma
        for nome in sorted(pesos):
            if pesos[nome] > 1e-3:
                grupos[nome].add([v.index], pesos[nome], "REPLACE")


def prender(obj, arm):
    pesos_por_envelope(obj)
    obj.parent = arm
    mod = obj.modifiers.new("Armature", "ARMATURE")
    mod.object = arm


def posar(osso, rot=(0.0, 0.0, 0.0), loc=(0.0, 0.0, 0.0)):
    """Rotacao (graus, em torno dos eixos do ARMATURE: X = lado a lado) e deslocamento no espaco do armature, convertidos
    para o espaco local do osso (so o corpo, a raiz, recebe deslocamento)."""
    m = osso.bone.matrix_local.to_3x3()
    r = Euler(tuple(math.radians(g) for g in rot), "XYZ").to_matrix()
    osso.rotation_mode = "QUATERNION"
    osso.rotation_quaternion = (m.inverted() @ r @ m).to_quaternion()
    osso.location = m.inverted() @ Vector(loc)


def interpolar(tabela, quadro):
    """Valor linear por partes de `tabela` ([(quadro, valor), ...] crescente) no `quadro`."""
    for (q0, v0), (q1, v1) in zip(tabela, tabela[1:]):
        if q0 <= quadro <= q1:
            return v0 + (v1 - v0) * (quadro - q0) / (q1 - q0)
    return tabela[-1][1]


def pose_andar(quadro):
    fase = 2.0 * math.pi * quadro / QUADROS_CICLO
    # amplitudes grandes de proposito: na camera do jogo o galo tem ~150 px e a perna ~25 px, entao o ciclo so le
    # no quadro real com bob de corpo, vai-e-vem de cabeca e balanco de cauda bem marcados
    pose = {
        "corpo": (
            (4.0 * math.sin(2.0 * fase), 8.0 * math.sin(fase), 0.0),
            (0.02 * math.sin(fase), 0.03 * math.sin(2.0 * fase), 0.04 * math.cos(2.0 * fase)),
        ),
        "pescoco": ((16.0 * math.sin(2.0 * fase), 0.0, 0.0), (0, 0, 0)),
        "cabeca": ((-10.0 * math.sin(2.0 * fase), 0.0, 0.0), (0, 0, 0)),
        "cauda": ((14.0 * math.sin(2.0 * fase + 1.0), 0.0, 12.0 * math.sin(fase)), (0, 0, 0)),
        "asa_e": ((0.0, 0.0, -4.0 + 4.0 * math.sin(2.0 * fase)), (0, 0, 0)),
        "asa_d": ((0.0, 0.0, 4.0 - 4.0 * math.sin(2.0 * fase)), (0, 0, 0)),
    }
    for lado, defasagem in (("e", 0.0), ("d", math.pi)):
        f = fase + defasagem
        coxa = 45.0 * math.sin(f)
        canela = 70.0 * max(0.0, -math.cos(f))
        pe = max(-LIMITE_PE, min(LIMITE_PE, -0.6 * (coxa + canela)))
        pose["coxa_" + lado] = ((coxa, 0.0, 0.0), (0, 0, 0))
        pose["canela_" + lado] = ((canela, 0.0, 0.0), (0, 0, 0))
        pose["pe_" + lado] = ((pe, 0.0, 0.0), (0, 0, 0))
    return pose


def pose_golpe(quadro):
    e = interpolar(ENVELOPE_GOLPE, quadro)
    ataque = max(e, 0.0)
    preparo = max(-e, 0.0)
    corpo = 20.0 * ataque - 12.0 * preparo
    pose = {
        "corpo": ((corpo, 0.0, 0.0), (0.0, -0.08 * ataque + 0.03 * preparo, -0.02 * ataque)),
        "pescoco": ((18.0 * ataque - 15.0 * preparo, 0.0, 0.0), (0, 0, 0)),
        "cabeca": ((10.0 * ataque - 8.0 * preparo, 0.0, 0.0), (0, 0, 0)),
        "cauda": ((25.0 * ataque - 10.0 * preparo, 0.0, 0.0), (0, 0, 0)),
        "asa_e": ((0.0, 0.0, -(60.0 * ataque + 30.0 * preparo)), (0, 0, 0)),
        "asa_d": ((0.0, 0.0, 60.0 * ataque + 30.0 * preparo), (0, 0, 0)),
    }
    for lado in ("e", "d"):
        pose["coxa_" + lado] = ((-0.8 * corpo, 0.0, 0.0), (0, 0, 0))
        pose["canela_" + lado] = ((0.0, 0.0, 0.0), (0, 0, 0))
        pose["pe_" + lado] = ((0.0, 0.0, 0.0), (0, 0, 0))
    return pose


def gravar_acao(arm, nome, quadros, pose_do_quadro):
    """Uma action `nome` com uma chave por quadro de `quadros`; o clip serve aos dois lados (o jogo espelha o no)."""
    acao = bpy.data.actions.new(nome)
    acao.use_fake_user = True
    arm.animation_data_create()
    arm.animation_data.action = acao
    for quadro in quadros:
        pose = pose_do_quadro(quadro)
        for osso_nome in sorted(pose):
            osso = arm.pose.bones[osso_nome]
            rot, loc = pose[osso_nome]
            posar(osso, rot, loc)
            osso.keyframe_insert("rotation_quaternion", frame=quadro)
            if osso_nome == "corpo":
                osso.keyframe_insert("location", frame=quadro)
    return acao


def animar(arm):
    bpy.context.scene.render.fps = FPS
    gravar_acao(arm, "andar", range(0, QUADROS_CICLO + 1, PASSO_CHAVE), pose_andar)
    gravar_acao(arm, "golpe", [q for q, _v in ENVELOPE_GOLPE], pose_golpe)
    # volta ao repouso: o `.glb` guarda o esqueleto na pose de descanso
    arm.animation_data.action = None
    for osso in arm.pose.bones:
        osso.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        osso.location = (0.0, 0.0, 0.0)


def exportar(obj, arm, saida):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    arm.select_set(True)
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
        export_skins=True,
        export_animations=True,
        export_animation_mode="ACTIONS",
    )


def main():
    saida, alvo = argumentos()
    obj = importar()
    n_ilhas, n_removidas, antes, depois = limpar(obj)
    decimar(obj, alvo)
    facetar(obj)
    reduzir_textura()
    arm = criar_armature()
    prender(obj, arm)
    animar(arm)
    exportar(obj, arm, saida)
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
