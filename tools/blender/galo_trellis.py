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
# `--variante comum|alto|pesado` (f679 T6; padrao comum = o galo de sempre, mesmo sha256): alto e pesado mudam a
# proporcao (pernas e pescoco, largura do corpo) e recolorem o atlas por regiao, tudo local, e gravam
# prova/modelos/galo_<variante>.glb com o mesmo esqueleto e os mesmos clips.
# Esqueleto e animacoes (f679 T5): 12 ossos, pesos por envelope de proximidade (calculados aqui, sem RNG) e duas
# actions, `andar` (ciclo de 1 s em laco) e `golpe` (1 s), exportadas no mesmo `.glb`. Um clip so serve aos dois lados:
# o jogo espelha o no do galo (escala -1 em X), nunca ha uma segunda copia do clip.
import math
import os
import sys

sys.dont_write_bytecode = True

import bmesh
import bpy
import numpy as np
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

# Variantes de raca (f679 T6), todas locais (so a malha e a textura do galo comum): proporcao + recolor, mesmo esqueleto.
# Fatores de proporcao (1.0 = o galo comum): `perna` e `pescoco` = comprimento; `largura`, `profundidade` e
# `altura_corpo` = escala do corpo em X (lado a lado), Y (frente-tras) e Z (cima-baixo), em torno do centro do corpo.
# `tintas`: regiao -> (cor alvo RGB 0..1, mistura 0..1, valor). A regiao de cada face e o osso de envelope dominante;
# o recolor so troca matiz e valor (o brilho do pixel original escala a cor alvo): as penas pintadas ficam.
# Relacao declarada: proporcao altura/largura do alto > comum > pesado (o teste confere a ordem, nao um numero).
VARIANTES = {
    "comum": {
        "perna": 1.0,
        "pescoco": 1.0,
        "largura": 1.0,
        "profundidade": 1.0,
        "altura_corpo": 1.0,
        "tintas": {},
    },
    "alto": {
        "perna": 1.9,
        "pescoco": 1.8,
        "largura": 0.85,
        "profundidade": 0.95,
        "altura_corpo": 1.05,
        "tintas": {
            "corpo": ((0.42, 0.50, 0.62), 0.85, 1.05),
            "asas": ((0.30, 0.36, 0.50), 0.80, 0.90),
            "cauda": ((0.20, 0.28, 0.45), 0.80, 0.85),
            "pernas": ((0.80, 0.75, 0.50), 0.70, 1.00),
        },
    },
    "pesado": {
        "perna": 0.6,
        "pescoco": 0.7,
        "largura": 1.4,
        "profundidade": 1.1,
        "altura_corpo": 0.9,
        "tintas": {
            "corpo": ((0.55, 0.35, 0.20), 0.85, 0.70),
            "asas": ((0.25, 0.15, 0.10), 0.85, 0.60),
            "cauda": ((0.10, 0.20, 0.15), 0.85, 0.70),
            "cabeca": ((0.70, 0.30, 0.20), 0.50, 0.85),
            "pernas": ((0.35, 0.30, 0.25), 0.80, 0.80),
        },
    },
}
Z_PERNA = -0.22  # topo da coxa: abaixo disso o comprimento da perna escala
RAIO_PESCOCO = 0.22  # distancia ao eixo do pescoco (e da cabeca) em que o alongamento some
PESO_MINIMO_REGIAO = 0.5
REGIAO_DO_OSSO = {
    "corpo": "corpo",
    "pescoco": "cabeca",
    "cabeca": "cabeca",
    "cauda": "cauda",
    "asa_e": "asas",
    "asa_d": "asas",
    "coxa_e": "pernas",
    "canela_e": "pernas",
    "pe_e": "pernas",
    "coxa_d": "pernas",
    "canela_d": "pernas",
    "pe_d": "pernas",
}
EPSILON_UV = 0.02  # folga do preenchimento de cada triangulo no atlas (evita fresta entre ilhas vizinhas)


def uso():
    print(
        "galo_trellis.py: uso: -- [--out <arquivo.glb>] [--alvo <triangulos>] [--variante comum|alto|pesado]",
        file=sys.stderr,
    )
    sys.exit(2)


def argumentos():
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    saida = None
    alvo = ALVO_TRIANGULOS
    variante = "comum"
    i = 0
    while i < len(args):
        if args[i] in ("--out", "--alvo", "--variante") and i + 1 >= len(args):
            uso()
        if args[i] == "--out":
            saida = os.path.abspath(args[i + 1])
        elif args[i] == "--alvo":
            alvo = int(args[i + 1])
        elif args[i] == "--variante":
            variante = args[i + 1]
            if variante not in VARIANTES:
                uso()
        else:
            print("galo_trellis.py: argumento desconhecido", args[i], file=sys.stderr)
            sys.exit(2)
        i += 2
    if saida is None:
        nome = "galo.glb" if variante == "comum" else "galo_%s.glb" % variante
        saida = os.path.join(RAIZ, "prova", "modelos", nome)
    return saida, alvo, variante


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


def reduzir_textura(recolorir=None):
    # o atlas do insumo vem em 1024 px; a prova aceita 256-512 px (reamostragem do proprio Blender, sem RNG)
    for img in bpy.data.images:
        mudou = False
        if img.size[0] > LADO_TEXTURA or img.size[1] > LADO_TEXTURA:
            img.scale(LADO_TEXTURA, LADO_TEXTURA)
            mudou = True
        if recolorir is not None:
            recolorir(img)
            mudou = True
        if mudou:
            img.pack()


def distancia_ao_segmento(p, a, b):
    """Distancia do ponto `p` ao segmento a-b e o parametro (0..1) da projecao."""
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
    return (p - (a + ab * t)).length, t


def suave(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3.0 - 2.0 * x)


def osso_por_nome(nome):
    return next(o for o in OSSOS if o[0] == nome)


def escalar_corpo(p, v):
    """Proporcao do corpo (escala em torno do centro) e comprimento da perna (a partir do topo da coxa)."""
    q = Vector((p[0] * v["largura"], p[1] * v["profundidade"], p[2] * v["altura_corpo"]))
    topo_perna = Z_PERNA * v["altura_corpo"]
    if q.z < topo_perna:
        q.z = topo_perna + (q.z - topo_perna) * v["perna"]
    return q


def deformar_ponto(p, v):
    """Ponto `p` na variante `v`: corpo e perna por `escalar_corpo`, depois o pescoco alongado ao longo do proprio eixo
    (a cabeca, alem da ponta, so desloca). Os ossos passam pela mesma funcao, entao o esqueleto acompanha a malha."""
    q = escalar_corpo(p, v)
    base = escalar_corpo(Vector(osso_por_nome("pescoco")[2]), v)
    eixo = escalar_corpo(Vector(osso_por_nome("pescoco")[3]), v) - base
    rel = q - base
    t = rel.dot(eixo) / eixo.length_squared
    perto = suave(1.0 - (rel - eixo * t).length / RAIO_PESCOCO)
    return q + eixo * ((v["pescoco"] - 1.0) * max(0.0, min(1.0, t)) * perto)


def deformar(obj, variante):
    """Aplica a variante na malha e devolve os ossos transformados da mesma forma. `comum` nao toca em nada."""
    v = VARIANTES[variante]
    if variante == "comum":
        return list(OSSOS)
    for vert in obj.data.vertices:
        vert.co = deformar_ponto(vert.co, v)
    obj.data.update()
    return [
        (nome, pai, tuple(deformar_ponto(Vector(cabeca), v)), tuple(deformar_ponto(Vector(cauda), v)), raio)
        for nome, pai, cabeca, cauda, raio in OSSOS
    ]


def peso_do_osso(p, osso):
    _nome, _pai, cabeca, cauda, raio = osso
    dist, t = distancia_ao_segmento(p, Vector(cabeca), Vector(cauda))
    return suave(PLATO * (1.0 - dist / raio)) * suave(t / RAMPA_BASE)


def regiao_da_face(centro, ossos):
    """Regiao da face: a do osso de membro com maior envelope (se pesa >= 0.5) ou `corpo`."""
    melhor, regiao = PESO_MINIMO_REGIAO, "corpo"
    for osso in ossos:
        if osso[0] == "corpo":
            continue
        w = peso_do_osso(centro, osso)
        if w > melhor:
            melhor, regiao = w, REGIAO_DO_OSSO[osso[0]]
    return regiao


def preencher_triangulo(mascara, a, b, c, valor):
    """Marca em `mascara` (linhas = v, colunas = u, em pixels) os texels dentro do triangulo a-b-c (coords em pixels)."""
    alto, largo = mascara.shape
    x0 = max(0, int(math.floor(min(a[0], b[0], c[0]))))
    x1 = min(largo - 1, int(math.ceil(max(a[0], b[0], c[0]))))
    y0 = max(0, int(math.floor(min(a[1], b[1], c[1]))))
    y1 = min(alto - 1, int(math.ceil(max(a[1], b[1], c[1]))))
    d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
    if abs(d) < 1e-12 or x1 < x0 or y1 < y0:
        return
    px, py = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
    l1 = ((b[1] - c[1]) * (px - c[0]) + (c[0] - b[0]) * (py - c[1])) / d
    l2 = ((c[1] - a[1]) * (px - c[0]) + (a[0] - c[0]) * (py - c[1])) / d
    l3 = 1.0 - l1 - l2
    dentro = (l1 >= -EPSILON_UV) & (l2 >= -EPSILON_UV) & (l3 >= -EPSILON_UV)
    trecho = mascara[y0 : y1 + 1, x0 : x1 + 1]
    trecho[dentro] = valor


def recolorir_por_regiao(img, obj, ossos, tintas):
    """Recolor local do atlas: cada texel das faces de uma regiao com tinta troca matiz e valor (o brilho do texel
    original escala a cor alvo, entao as penas pintadas seguem visiveis); sem rede, sem RNG."""
    regioes = sorted(tintas)
    largo, alto = img.size
    mascara = np.zeros((alto, largo), dtype=np.uint8)
    uv = obj.data.uv_layers.active.data
    for poly in obj.data.polygons:
        regiao = regiao_da_face(poly.center, ossos)
        if regiao not in tintas:
            continue
        valor = regioes.index(regiao) + 1
        pontos = [(uv[i].uv[0] * largo, uv[i].uv[1] * alto) for i in poly.loop_indices]
        for k in range(1, len(pontos) - 1):
            preencher_triangulo(mascara, pontos[0], pontos[k], pontos[k + 1], valor)
    pixels = np.empty(largo * alto * 4, dtype=np.float32)
    img.pixels.foreach_get(pixels)
    pixels = pixels.reshape(alto, largo, 4)
    rgb = pixels[..., :3]
    brilho = rgb[..., 0] * 0.2126 + rgb[..., 1] * 0.7152 + rgb[..., 2] * 0.0722
    for indice, regiao in enumerate(regioes, start=1):
        cor, mistura, valor = tintas[regiao]
        cor = np.array(cor, dtype=np.float32)
        cor = cor / (cor[0] * 0.2126 + cor[1] * 0.7152 + cor[2] * 0.0722)
        onde = mascara == indice
        alvo = brilho[onde][:, None] * cor[None, :] * valor
        rgb[onde] = rgb[onde] * (1.0 - mistura) + alvo * mistura
    pixels[..., :3] = np.clip(rgb, 0.0, 1.0)
    img.pixels.foreach_set(pixels.reshape(-1))
    img.update()


def criar_armature(ossos=OSSOS):
    """Esqueleto do galo (coordenadas do Blender: frente = -Y, cima = +Z, galo E = +X, galo D = -X). Cada tupla:
    (nome, pai, cabeca, cauda, raio de influencia). O corpo e a raiz; o resto do esqueleto pende dele."""
    arm_data = bpy.data.armatures.new("Armature")
    arm = bpy.data.objects.new("Armature", arm_data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for nome, pai, cabeca, cauda, _raio in ossos:
        osso = arm_data.edit_bones.new(nome)
        osso.head = Vector(cabeca)
        osso.tail = Vector(cauda)
        osso.roll = 0.0
        if pai:
            osso.parent = arm_data.edit_bones[pai]
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def pesos_por_envelope(obj, ossos=OSSOS):
    """Pesos por proximidade ao segmento de cada osso (envelope com queda suave), calculados aqui e sem RNG.
    Os ossos de membro (tudo menos o corpo) so pesam quando o vertice esta perto do osso e longe da base dele, de modo
    que o tronco fica no corpo; o que sobra do peso de membro vai para o corpo (soma 1). Foi escolhido no lugar de
    ARMATURE_AUTO: a malha decimada tem faces soltas e sem aneis de aresta em pescoco/asas/pernas."""
    grupos = {nome: obj.vertex_groups.new(name=nome) for nome, _p, _c, _t, _r in ossos}
    membros = [o for o in ossos if o[0] != "corpo"]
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


def prender(obj, arm, ossos=OSSOS):
    pesos_por_envelope(obj, ossos)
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
    # Padrao do gesto 2D (a folha e vista de cima e o andar dela le pelas ASAS que abrem e fecham, nao pelas pernas):
    # na camera do jogo as pernas ficam sob o corpo e so aparecem ~12 px, entao a passada le por (1) pe da frente que
    # projeta alem do peito e volta, (2) corpo que avanca e recua a cada passo, (3) asas alternadas abrindo/fechando,
    # (4) bob vertical e vai-e-vem de cabeca. Sem random: tudo e funcao do quadro.
    pose = {
        "corpo": (
            (5.0 * math.sin(2.0 * fase), 12.0 * math.sin(fase), 0.0),
            (0.03 * math.sin(fase), 0.06 * math.cos(fase), 0.08 * math.cos(2.0 * fase)),
        ),
        "pescoco": ((20.0 * math.sin(2.0 * fase), 0.0, 0.0), (0, 0, 0)),
        "cabeca": ((-14.0 * math.sin(2.0 * fase), 0.0, 0.0), (0, 0, 0)),
        "cauda": ((14.0 * math.sin(2.0 * fase + 1.0), 0.0, 22.0 * math.sin(fase)), (0, 0, 0)),
        "asa_e": ((0.0, 0.0, -14.0 - 16.0 * math.sin(fase)), (0, 0, 0)),
        "asa_d": ((0.0, 0.0, 14.0 - 16.0 * math.sin(fase)), (0, 0, 0)),
    }
    for lado, defasagem in (("e", 0.0), ("d", math.pi)):
        f = fase + defasagem
        coxa = 62.0 * math.sin(f)
        canela = 40.0 * max(0.0, -math.cos(f))
        pe = max(-LIMITE_PE, min(LIMITE_PE, -0.6 * (coxa + canela)))
        pose["coxa_" + lado] = ((coxa, 0.0, 0.0), (0, 0, 0))
        pose["canela_" + lado] = ((canela, 0.0, 0.0), (0, 0, 0))
        pose["pe_" + lado] = ((pe, 0.0, 0.0), (0, 0, 0))
    return pose


def pose_golpe(quadro):
    e = interpolar(ENVELOPE_GOLPE, quadro)
    ataque = max(e, 0.0)
    preparo = max(-e, 0.0)
    # Padrao do gesto 2D (frames 4 e 5 da folha): o galo avanca de cabeca com as asas abertas em leque, sem baixar o
    # peito. Aqui: preparo = o corpo recua e o peito sobe, as asas abrem ate a metade e as pernas armam para tras;
    # ataque = o corpo investe para a frente (-Y) e salta um pouco, o pescoco estica com a cabeca nivelada (bicada) e as
    # duas pernas projetam para a frente com o esporao. A cauda nao sobe (nao vira silhueta de coracao).
    corpo = 5.0 * ataque - 8.0 * preparo
    pose = {
        "corpo": ((corpo, 0.0, 0.0), (0.0, -0.20 * ataque + 0.08 * preparo, 0.06 * ataque - 0.01 * preparo)),
        "pescoco": ((14.0 * ataque - 12.0 * preparo, 0.0, 0.0), (0, 0, 0)),
        "cabeca": ((-12.0 * ataque + 6.0 * preparo, 0.0, 0.0), (0, 0, 0)),
        "cauda": ((-4.0 * ataque + 5.0 * preparo, 0.0, 0.0), (0, 0, 0)),
        "asa_e": ((0.0, 0.0, -(30.0 * ataque + 40.0 * preparo)), (0, 0, 0)),
        "asa_d": ((0.0, 0.0, 30.0 * ataque + 40.0 * preparo), (0, 0, 0)),
    }
    for lado in ("e", "d"):
        pose["coxa_" + lado] = ((-50.0 * ataque + 25.0 * preparo, 0.0, 0.0), (0, 0, 0))
        pose["canela_" + lado] = ((20.0 * ataque, 0.0, 0.0), (0, 0, 0))
        pose["pe_" + lado] = ((-15.0 * ataque, 0.0, 0.0), (0, 0, 0))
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
    saida, alvo, variante = argumentos()
    obj = importar()
    n_ilhas, n_removidas, antes, depois = limpar(obj)
    decimar(obj, alvo)
    facetar(obj)
    ossos = deformar(obj, variante)
    tintas = VARIANTES[variante]["tintas"]
    recolorir = (lambda img: recolorir_por_regiao(img, obj, ossos, tintas)) if tintas else None
    reduzir_textura(recolorir)
    arm = criar_armature(ossos)
    prender(obj, arm, ossos)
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
