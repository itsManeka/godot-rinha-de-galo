class_name LayoutLegado
extends RefCounted

## Layout provisorio das cenas legadas (f851 T3): as telas desenhadas em 320x180 ficam CENTRADAS no retangulo seguro (o quadro
## do projeto, centrado na area visivel: f851 T8), com as mesmas coordenadas locais de antes, ate cada uma ser recomposta
## (f852-f855). Mecanismo unico, sem tocar filho:
## - menu: a raiz `Control` vai para `deslocamento()` e o `Fundo` cobre a AREA VISIVEL inteira (sem barras);
## - luta: a raiz `Node2D` nao se move (o `global_position` dos galos alimenta o `GameState`); a `Camera2D` mostra o mundo
##   deslocado e o `Fundo` cobre a area visivel inteira;
## O quadro vem sempre de `SafeAreaFonte.tamanho_logico()` (fonte unica: `project.godot`). Em janela 16:9 a area visivel e o
## quadro, o retangulo seguro nasce em (0,0) e com 320x180 o deslocamento e zero.

## Quadro em que as cenas legadas foram desenhadas.
const BASE: Vector2i = Vector2i(320, 180)


## Quadro logico atual do projeto.
static func quadro() -> Vector2i:
	return SafeAreaFonte.tamanho_logico()


## Deslocamento que centraliza a base 320x180 no retangulo seguro: origem do retangulo seguro + `(quadro - base) / 2`
## (divisao inteira). Coordenadas do raiz.
static func deslocamento() -> Vector2:
	return Quadro.retangulo_seguro().position + Vector2((quadro() - BASE) / 2)


## Cena de menu: a raiz vai para o deslocamento (filhos intactos).
static func centralizar_menu(raiz: Control) -> void:
	raiz.position = deslocamento()


## `Fundo` de qualquer cena legada: cobre a area visivel inteira em coordenadas do pai deslocado.
static func ajustar_fundo(fundo: Control) -> void:
	var visivel: Rect2 = Quadro.area_visivel()
	fundo.position = visivel.position - deslocamento()
	fundo.size = visivel.size


## Camera da luta: o (0,0) do mundo cai em `deslocamento()` no raiz, qualquer que seja o tamanho real da janela. A camera
## vive no viewport do mundo, cuja origem e a da area visivel (variante A: o container nasce nela).
static func ajustar_camera(camera: Camera2D) -> void:
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	camera.position = Quadro.area_visivel().position - deslocamento()
