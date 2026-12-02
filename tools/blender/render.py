# SPDX-License-Identifier: MIT
# Copyright (c) 2026 itsManeka
#
# Loop visual do galo: importa um `.glb` e renderiza 4 PNG (frente, lado, 3/4, de cima) num UNICO processo Blender:
#   blender -b --factory-startup --python-exit-code 1 -P tools/blender/render.py -- --glb <galo.glb> --out <pasta>
# Camera ortografica e luzes fixas (sem RNG): a mesma entrada da a mesma imagem. Blender 5.x (EEVEE).
import math
import os
import sys

sys.dont_write_bytecode = True

import bpy
from mathutils import Vector

ALVO = Vector((0.0, 0.3, 1.2))
# nome -> (posicao da camera, escala ortografica); "cima" olha reto para baixo com a frente do galo no topo da imagem
VISTAS = {
    "frente": (Vector((0.0, -7.0, 1.2)), 3.6),
    "lado": (Vector((7.0, 0.3, 1.2)), 4.0),
    "tres_quartos": (Vector((5.0, -4.7, 3.0)), 4.0),
    "cima": (Vector((0.0, 0.3, 8.0)), 4.0),
}


def argumentos():
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    saida = {}
    for chave in ("--glb", "--out"):
        if chave not in args or args.index(chave) + 1 >= len(args):
            print("render.py: uso: -- --glb <arquivo.glb> --out <pasta>", file=sys.stderr)
            sys.exit(2)
        saida[chave] = os.path.abspath(args[args.index(chave) + 1])
    return saida["--glb"], saida["--out"]


def luz(nome, energia, euler):
    dados = bpy.data.lights.new(nome, "SUN")
    dados.energy = energia
    obj = bpy.data.objects.new(nome, dados)
    obj.rotation_euler = euler
    bpy.context.scene.collection.objects.link(obj)


def chao():
    bpy.ops.mesh.primitive_plane_add(size=8.0, location=(0.0, 0.0, 0.0))
    mat = bpy.data.materials.new("Chao")
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.34, 0.31, 0.27, 1.0)
    bpy.context.active_object.data.materials.append(mat)


def main():
    glb, pasta = argumentos()
    os.makedirs(pasta, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=glb)
    cena = bpy.context.scene
    cena.render.engine = "BLENDER_EEVEE"
    cena.render.resolution_x = 512
    cena.render.resolution_y = 512
    cena.render.image_settings.file_format = "PNG"
    cena.view_settings.view_transform = "Standard"
    mundo = bpy.data.worlds.new("Fundo")
    mundo.use_nodes = True
    fundo = mundo.node_tree.nodes["Background"]
    fundo.inputs[0].default_value = (0.60, 0.63, 0.68, 1.0)
    fundo.inputs[1].default_value = 0.8
    cena.world = mundo
    luz("Chave", 3.2, (math.radians(50.0), 0.0, math.radians(-30.0)))
    luz("Preenchimento", 1.2, (math.radians(60.0), 0.0, math.radians(150.0)))
    chao()
    cam_dados = bpy.data.cameras.new("Cam")
    cam_dados.type = "ORTHO"
    cam_dados.clip_end = 100.0
    cam = bpy.data.objects.new("Cam", cam_dados)
    cena.collection.objects.link(cam)
    cena.camera = cam
    for nome, (pos, escala) in VISTAS.items():
        cam.location = pos
        cam_dados.ortho_scale = escala
        if nome == "cima":
            cam.rotation_euler = (0.0, 0.0, math.pi)
        else:
            cam.rotation_euler = (ALVO - pos).to_track_quat("-Z", "Y").to_euler()
        cena.render.filepath = os.path.join(pasta, nome + ".png")
        bpy.ops.render.render(write_still=True)
        print("render.py: gravou", cena.render.filepath)


main()
