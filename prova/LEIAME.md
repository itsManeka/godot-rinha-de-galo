# Prova 3D (rota Blender)

## Diorama

Diorama escolhido: **balcao da loja com vendedor** (`prova/Diorama.tscn`, `prova/Diorama.gd`). O galo aprovado
(`prova/modelos/galo.glb`, sem alteracao) fica atras de um balcao low-poly de caixas simples (sem arte de terceiros),
num mundo 3D de 640x360 com MSAA e fog. O painel de UI 2D (icone + texto) fica num `CanvasLayer` fora desse mundo, entao
nao recebe Environment, fog nem MSAA. O icone do painel e a `ViewportTexture` de um `SubViewport` que renderiza o
proprio `.glb`; nao ha arquivo de arte 2D em `assets/`.

Captura (com janela, nunca `--headless`): `<godot> --path <repo> res://prova/Captura.tscn -- --saida=<pasta>`; grava
`diorama_real.png` (1280x720) e `diorama_4x.png` (2560x1440) junto das demais imagens da prova.
