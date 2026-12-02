# SPDX-License-Identifier: MIT
# Copyright (c) 2026 itsManeka
#
# Texturas dos controles de toque da luta (ADR 0008: UI no estilo 3D low-poly pintado a mao do galo aprovado), em batch,
# sem GUI, sem rede e sem RNG (duas rodadas = mesmo sha256 de cada PNG):
#   blender -b --factory-startup --python-exit-code 1 -P tools/blender/toque_arte.py -- [--out <pasta>] [--review <pasta>]
# Sem `--out`, grava em toque/arte (fora de tools/blender, que tem `.gdignore`). `--review` grava as imagens de revisao
# (1 PNG por asset ao lado do galo, o painel unico e o tamanho real), so quando pedido; nao e insumo do jogo.
# Estilo: pecas facetadas de poucos poligonos (revolucao de um perfil, 8 lados), cada face com UMA cor lisa da paleta do
# galo (amostrada do atlas de prova/modelos/galo.glb em pontos fixos: crista, ouro, laranja, penas verde-azuladas,
# marrom) e um leve vai-e-vem de valor por face, como os planos pintados do galo; o volume vem do sombreado flat sob a
# MESMA luz do `render.py` (duas luzes de sol, mundo claro, view Standard). Camera ortografica inclinada.
# Cada controle tem forma propria: base = anel com cavidade, ponta = cupula, ataque = placa com espora em relevo,
# slot = cavidade escura vazia. `pressed` = mais escuro, menor e mais baixo (a diferenca sobrevive aos 24 px logicos).
import math
import os
import sys

sys.dont_write_bytecode = True

import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GALO = os.path.join(RAIZ, "prova", "modelos", "galo.glb")
LADO = 96  # px de cada textura do jogo (o alvo logico e 24 px; o jogo reduz com filtro linear e mipmaps)
LADO_REVISAO = 256
SEGMENTOS = 8
ELEVACAO = 62.0  # graus acima do horizonte: inclinada o bastante para mostrar a parede e a cavidade
ESCALA_ORTO = 2.4
ALVO_CAMERA = Vector((0.0, 0.0, 0.2))
FUNDO_REVISAO = (0.55, 0.58, 0.62)
ATLAS_LADO = 512

# Paleta amostrada do atlas do galo (px do atlas, origem no topo; media de uma janela de 9x9).
PONTOS_PALETA = {
    "crista": (285, 62),
    "ouro": (322, 40),
    "laranja": (280, 170),
    "ferrugem": (60, 320),
    "vermelho": (420, 160),
    "pena": (310, 260),
    "pena_escura": (100, 485),
    "marrom": (100, 420),
    "marrom_claro": (330, 440),
}
# Vai-e-vem de valor por face (planos pintados): multiplica a cor da faixa, em ciclo pelo indice da face.
VARIACAO_FACE = (1.0, 0.86, 1.1, 0.93)
ESCURECE_PRESSED = 0.55

# Perfis (raio, altura) de fora para o centro; raio 1 = metade do quadro de 24 px logicos. `cores` = uma por faixa entre
# pontos consecutivos: nome da paleta ou (nome, multiplicador de valor). `escala` encolhe o raio, `desce` baixa a altura.
PECAS = {
    "base": {
        "normal": {
            "pontos": [(1.0, 0.0), (1.0, 0.30), (0.84, 0.44), (0.66, 0.44), (0.58, 0.16), (0.0, 0.12)],
            "cores": ["pena_escura", "pena", "pena", ("marrom_claro", 1.0), ("marrom", 2.0)],
        },
        "pressed": {
            "pontos": [(1.0, 0.0), (1.0, 0.20), (0.84, 0.30), (0.66, 0.30), (0.58, 0.08), (0.0, 0.05)],
            "cores": ["pena_escura", "pena", "pena", ("marrom_claro", 1.0), ("marrom", 2.0)],
        },
    },
    "ponta": {
        "normal": {
            "pontos": [(0.9, 0.0), (0.9, 0.2), (0.74, 0.52), (0.46, 0.78), (0.0, 0.9)],
            "cores": ["ferrugem", "laranja", "laranja", ("ouro", 1.4)],
        },
        "pressed": {
            "pontos": [(0.8, 0.0), (0.8, 0.1), (0.66, 0.28), (0.4, 0.42), (0.0, 0.5)],
            "cores": ["ferrugem", "laranja", "laranja", ("ouro", 1.4)],
        },
    },
    "ataque": {
        "normal": {
            "pontos": [(1.0, 0.0), (1.0, 0.22), (0.86, 0.34), (0.0, 0.34)],
            "cores": ["vermelho", "crista", "crista"],
            "espora": {"base": (-0.50, -0.38, 0.30), "inclina": 72.0, "gira": 35.0, "escala": 1.0},
        },
        "pressed": {
            "pontos": [(0.9, 0.0), (0.9, 0.10), (0.78, 0.18), (0.0, 0.18)],
            "cores": ["vermelho", "crista", "crista"],
            "espora": {"base": (-0.45, -0.34, 0.14), "inclina": 72.0, "gira": 35.0, "escala": 0.9},
        },
    },
    "slot": {
        "normal": {
            "pontos": [(1.0, 0.0), (1.0, 0.24), (0.84, 0.28), (0.72, 0.28), (0.62, 0.02), (0.0, 0.0)],
            "cores": [("marrom_claro", 1.2), ("marrom_claro", 2.0), ("marrom", 1.5), ("marrom", 0.7), ("marrom", 0.6)],
        },
    },
}
# Espora do ataque: cone curto de 3 aneis (raio, altura), cor ouro.
ESPORA = [(0.32, 0.0), (0.26, 0.4), (0.14, 0.8), (0.0, 1.15)]
# Ordem dos assets no painel e nas imagens de revisao.
ASSETS = ["base", "ponta", "ataque", "slot"]


def uso():
    print("toque_arte.py: uso: -- [--out <pasta>] [--review <pasta>]", file=sys.stderr)
    sys.exit(2)


def argumentos():
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    saida = os.path.join(RAIZ, "toque", "arte")
    revisao = None
    i = 0
    while i < len(args):
        if args[i] not in ("--out", "--review") or i + 1 >= len(args):
            uso()
        if args[i] == "--out":
            saida = os.path.abspath(args[i + 1])
        else:
            revisao = os.path.abspath(args[i + 1])
        i += 2
    return saida, revisao


def importar_galo():
    """Importa o galo aprovado; devolve os objetos dele e o atlas (a maior imagem embutida)."""
    if not os.path.isfile(GALO):
        print("toque_arte.py: galo ausente", GALO, file=sys.stderr)
        sys.exit(2)
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=GALO)
    objetos = sorted((o for o in bpy.data.objects if o not in antes), key=lambda o: o.name)
    imagens = sorted((i for i in bpy.data.images if i.size[0] > 0), key=lambda i: (-i.size[0], i.name))
    if not imagens:
        print("toque_arte.py: galo sem atlas", file=sys.stderr)
        sys.exit(2)
    return objetos, imagens[0]


def srgb_para_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def paleta_do_atlas(atlas):
    """Cor (RGB linear) de cada ponto de PONTOS_PALETA: media 9x9 do atlas lido sem conversao de cor (valores sRGB)."""
    atlas.colorspace_settings.name = "Non-Color"
    largo, alto = atlas.size
    pixels = np.empty(largo * alto * 4, dtype=np.float32)
    atlas.pixels.foreach_get(pixels)
    pixels = pixels.reshape(alto, largo, 4)[::-1]
    paleta = {}
    for nome, (x, y) in PONTOS_PALETA.items():
        media = pixels[y - 4 : y + 5, x - 4 : x + 5, :3].mean(axis=(0, 1))
        paleta[nome] = tuple(srgb_para_linear(float(v)) for v in media)
    return paleta


def luz(nome, energia, euler):
    dados = bpy.data.lights.new(nome, "SUN")
    dados.energy = energia
    obj = bpy.data.objects.new(nome, dados)
    obj.rotation_euler = euler
    bpy.context.scene.collection.objects.link(obj)


def preparar_cena():
    """Mesma luz do render.py (duas luzes de sol, mundo claro, Standard), com fundo transparente."""
    cena = bpy.context.scene
    # Cycles em CPU com semente fixa: o EEVEE nao tem semente e duas rodadas davam PNG diferentes (sha256 diferente)
    cena.render.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.samples = 128
    cena.cycles.seed = 0
    cena.cycles.use_animated_seed = False
    cena.cycles.use_denoising = False
    cena.render.image_settings.file_format = "PNG"
    cena.render.image_settings.color_mode = "RGBA"
    cena.render.film_transparent = True
    cena.render.use_stamp = False
    cena.view_settings.view_transform = "Standard"
    mundo = bpy.data.worlds.new("Fundo")
    mundo.use_nodes = True
    fundo = mundo.node_tree.nodes["Background"]
    fundo.inputs[0].default_value = (0.60, 0.63, 0.68, 1.0)
    fundo.inputs[1].default_value = 0.8
    cena.world = mundo
    luz("Chave", 3.2, (math.radians(50.0), 0.0, math.radians(-30.0)))
    luz("Preenchimento", 1.2, (math.radians(60.0), 0.0, math.radians(150.0)))
    dados = bpy.data.cameras.new("Cam")
    dados.type = "ORTHO"
    dados.clip_end = 100.0
    cam = bpy.data.objects.new("Cam", dados)
    cena.collection.objects.link(cam)
    cena.camera = cam
    return cam, dados


def material(nome):
    """Principled fosco que le a cor por face do atributo de cor `Cor` (sem textura: nada de atlas ampliado)."""
    mat = bpy.data.materials.new(nome)
    mat.use_nodes = True
    arvore = mat.node_tree
    principled = arvore.nodes["Principled BSDF"]
    cor = arvore.nodes.new("ShaderNodeVertexColor")
    cor.layer_name = "Cor"
    arvore.links.new(cor.outputs["Color"], principled.inputs["Base Color"])
    principled.inputs["Roughness"].default_value = 0.9
    principled.inputs["Specular IOR Level"].default_value = 0.1
    return mat


def cor_da_faixa(especificacao, paleta, escurece):
    nome, mult = (especificacao, 1.0) if isinstance(especificacao, str) else especificacao
    return tuple(min(1.0, c * mult * escurece) for c in paleta[nome])


def revolucao(bm, camada, pontos, cores, paleta, escurece, deslocamento=Vector(), matriz=Matrix.Identity(4), escala=1.0):
    """Solido de revolucao facetado (SEGMENTOS lados) somado a `bm`; cada face leva a cor da faixa dela."""
    aneis = []
    for raio, altura in pontos:
        if raio == 0.0:
            aneis.append([bm.verts.new(matriz @ Vector((0.0, 0.0, altura * escala)) + deslocamento)])
            continue
        anel = []
        for k in range(SEGMENTOS):
            ang = 2.0 * math.pi * (k + 0.5) / SEGMENTOS
            p = Vector((raio * escala * math.cos(ang), raio * escala * math.sin(ang), altura * escala))
            anel.append(bm.verts.new(matriz @ p + deslocamento))
        aneis.append(anel)
    faces = [(bm.faces.new(aneis[0][::-1]), None)]
    for faixa, (a, b) in enumerate(zip(aneis, aneis[1:])):
        for k in range(SEGMENTOS):
            k2 = (k + 1) % SEGMENTOS
            if len(b) == 1:
                faces.append((bm.faces.new((a[k], a[k2], b[0])), faixa))
            else:
                faces.append((bm.faces.new((a[k], a[k2], b[k2], b[k])), faixa))
    for indice, (face, faixa) in enumerate(faces):
        # a tampa de baixo (nunca vista) fica quase preta; as demais levam a cor da faixa
        base = (0.02, 0.02, 0.02) if faixa is None else cor_da_faixa(cores[faixa], paleta, escurece)
        valor = VARIACAO_FACE[indice % len(VARIACAO_FACE)]
        rgba = (min(1.0, base[0] * valor), min(1.0, base[1] * valor), min(1.0, base[2] * valor), 1.0)
        for loop in face.loops:
            loop[camada] = rgba


def peca(nome, estado, descricao, paleta, mat):
    """Peca de um asset/estado: perfil de revolucao e, no ataque, a espora em relevo."""
    escurece = ESCURECE_PRESSED if estado == "pressed" else 1.0
    malha = bpy.data.meshes.new(nome)
    bm = bmesh.new()
    camada = bm.loops.layers.color.new("Cor")
    revolucao(bm, camada, descricao["pontos"], descricao["cores"], paleta, escurece)
    espora = descricao.get("espora")
    if espora:
        rot = Matrix.Rotation(math.radians(espora["gira"]), 4, "Z") @ Matrix.Rotation(math.radians(espora["inclina"]), 4, "Y")
        revolucao(
            bm,
            camada,
            ESPORA,
            [("ouro", 1.6), ("ouro", 1.6), ("ouro", 1.9)],
            paleta,
            escurece,
            deslocamento=Vector(espora["base"]),
            matriz=rot,
            escala=espora["escala"],
        )
    bm.normal_update()
    bm.to_mesh(malha)
    bm.free()
    malha.materials.append(mat)
    obj = bpy.data.objects.new(nome, malha)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def posicionar_camera(cam, dados):
    el = math.radians(ELEVACAO)
    cam.location = ALVO_CAMERA + Vector((0.0, -8.0 * math.cos(el), 8.0 * math.sin(el)))
    cam.rotation_euler = (ALVO_CAMERA - cam.location).to_track_quat("-Z", "Y").to_euler()
    dados.ortho_scale = ESCALA_ORTO


def renderizar(caminho, lado):
    cena = bpy.context.scene
    cena.render.resolution_x = lado
    cena.render.resolution_y = lado
    cena.render.filepath = caminho
    bpy.ops.render.render(write_still=True)
    # o PNG do render leva metadado de data e tempo de render (muda a cada rodada): regrava so os pixels
    gravar(ler(caminho), caminho)


def renderizar_galo(cam, dados, galo, caminho, lado):
    """Referencia: o galo aprovado na vista 3/4 do `render.py`, mesma luz, no mesmo tamanho de quadro das pecas."""
    # so a malha do galo (com grupos de vertice); o glb traz tambem uma icosfera auxiliar que nao e o galo
    corpo = [o for o in galo if o.type == "MESH" and len(o.vertex_groups) > 0]
    for o in corpo:
        o.hide_render = False
    # enquadra a caixa do galo (a vista e a 3/4 do render.py; o tamanho do quadro e o das pecas)
    cantos = [o.matrix_world @ Vector(c) for o in corpo for c in o.bound_box]
    minimo = Vector((min(c[i] for c in cantos) for i in range(3)))
    maximo = Vector((max(c[i] for c in cantos) for i in range(3)))
    alvo = (minimo + maximo) / 2.0
    direcao = Vector((5.0, -4.7, 3.0)).normalized()
    cam.location = alvo + direcao * 20.0
    cam.rotation_euler = (alvo - cam.location).to_track_quat("-Z", "Y").to_euler()
    dados.ortho_scale = (maximo - minimo).length * 1.05
    renderizar(caminho, lado)
    for o in corpo:
        o.hide_render = True


def ler(caminho):
    """PNG -> matriz (alto, largo, 4) com a linha 0 no topo, valores como gravados (sem conversao de cor)."""
    img = bpy.data.images.load(caminho)
    img.colorspace_settings.name = "Non-Color"
    largo, alto = img.size
    pixels = np.empty(largo * alto * 4, dtype=np.float32)
    img.pixels.foreach_get(pixels)
    bpy.data.images.remove(img)
    return pixels.reshape(alto, largo, 4)[::-1]


def sobre_fundo(rgba):
    cor = np.array(FUNDO_REVISAO, dtype=np.float32)
    a = rgba[..., 3:4]
    return np.concatenate([cor * (1.0 - a) + rgba[..., :3] * a, np.ones_like(a)], axis=-1)


def gravar(matriz, caminho):
    alto, largo, _ = matriz.shape
    img = bpy.data.images.new("revisao", largo, alto, alpha=True)
    img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(np.ascontiguousarray(matriz[::-1]).reshape(-1))
    img.filepath_raw = caminho
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    print("toque_arte.py: gravou", caminho)


def em_branco(alto, largo):
    return sobre_fundo(np.zeros((alto, largo, 4), dtype=np.float32))


def reduzir(rgba, fator):
    """Media por bloco, fator inteiro (alpha pre-multiplicada para nao sujar a borda)."""
    alto, largo, _ = rgba.shape
    pre = rgba.copy()
    pre[..., :3] *= pre[..., 3:4]
    bloco = pre.reshape(alto // fator, fator, largo // fator, fator, 4).mean(axis=(1, 3))
    a = np.maximum(bloco[..., 3:4], 1e-6)
    bloco[..., :3] /= a
    return bloco


def montar_revisao(pasta, saida, estados):
    """1 PNG por asset (galo | normal | pressed) e o painel unico; tudo na mesma escala (quadro de LADO_REVISAO px)."""
    os.makedirs(pasta, exist_ok=True)
    galo = sobre_fundo(ler(os.path.join(pasta, "_galo.png")))
    vazio = em_branco(LADO_REVISAO, LADO_REVISAO)
    grande = {(a, e): sobre_fundo(ler(os.path.join(pasta, "_%s_%s.png" % (a, e)))) for a, e in estados}
    for asset in ASSETS:
        faixa = [galo] + [grande[(asset, e)] for e in ("normal", "pressed") if (asset, e) in grande]
        gravar(np.concatenate(faixa, axis=1), os.path.join(pasta, "%s.png" % asset))
    linha1 = np.concatenate([galo] + [grande[(a, "normal")] for a in ASSETS], axis=1)
    linha2 = np.concatenate([vazio] + [grande.get((a, "pressed"), vazio) for a in ASSETS], axis=1)
    gravar(np.concatenate([linha1, linha2], axis=0), os.path.join(pasta, "painel.png"))
    # tamanho real: as texturas do jogo reduzidas para o alvo de 24 px logicos x2 = 48 px de janela
    pequenos = []
    for asset in ASSETS:
        for e in ("normal", "pressed"):
            if (asset, e) in grande:
                jogo = ler(os.path.join(saida, "%s_%s.png" % (asset, e)))
                pequenos.append(sobre_fundo(reduzir(jogo, LADO // 48)))
    gravar(np.concatenate(pequenos, axis=1), os.path.join(pasta, "tamanho_real.png"))
    for nome in os.listdir(pasta):
        if nome.startswith("_"):
            os.remove(os.path.join(pasta, nome))


def main():
    saida, revisao = argumentos()
    os.makedirs(saida, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    galo, atlas = importar_galo()
    paleta = paleta_do_atlas(atlas)
    cam, dados = preparar_cena()
    for o in galo:
        o.hide_render = True
    mat = material("Controle")
    estados = [(a, e) for a in ASSETS for e in PECAS[a]]
    for asset, estado in estados:
        obj = peca("%s_%s" % (asset, estado), estado, PECAS[asset][estado], paleta, mat)
        posicionar_camera(cam, dados)
        renderizar(os.path.join(saida, "%s_%s.png" % (asset, estado)), LADO)
        if revisao:
            os.makedirs(revisao, exist_ok=True)
            renderizar(os.path.join(revisao, "_%s_%s.png" % (asset, estado)), LADO_REVISAO)
        obj.hide_render = True
    if revisao:
        renderizar_galo(cam, dados, galo, os.path.join(revisao, "_galo.png"), LADO_REVISAO)
        montar_revisao(revisao, saida, estados)


main()
