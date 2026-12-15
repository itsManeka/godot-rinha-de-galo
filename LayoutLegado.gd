class_name LayoutLegado
extends RefCounted

## Layout provisorio das cenas legadas (f851 T3): as telas desenhadas em 320x180 ficam CENTRADAS no quadro do projeto,
## com as mesmas coordenadas locais de antes, ate cada uma ser recomposta (f852-f855). Mecanismo unico, sem tocar filho:
## - menu: a raiz `Control` vai para `deslocamento()` e o `Fundo` volta para a origem do quadro e o cobre inteiro;
## - luta: a raiz `Node2D` nao se move (o `global_position` dos galos alimenta o `GameState`); a `Camera2D` mostra o mundo
##   deslocado e o `Fundo` cobre o quadro inteiro;
## O quadro vem sempre de `SafeAreaFonte.tamanho_logico()` (fonte unica: `project.godot`); com 320x180 o deslocamento e zero.

## Quadro em que as cenas legadas foram desenhadas.
const BASE: Vector2i = Vector2i(320, 180)


## Quadro logico atual do projeto.
static func quadro() -> Vector2i:
	return SafeAreaFonte.tamanho_logico()


## Deslocamento que centraliza a base 320x180 no quadro atual: `(quadro - base) / 2` (divisao inteira).
static func deslocamento() -> Vector2:
	return Vector2((quadro() - BASE) / 2)


## Cena de menu: a raiz vai para o deslocamento (filhos intactos).
static func centralizar_menu(raiz: Control) -> void:
	raiz.position = deslocamento()


## `Fundo` de qualquer cena legada: cobre o quadro inteiro em coordenadas do pai deslocado (origem do quadro).
static func ajustar_fundo(fundo: Control) -> void:
	fundo.position = -deslocamento()
	fundo.size = Vector2(quadro())


## Camera da luta: o canto superior esquerdo da tela mostra o ponto `-deslocamento()` do mundo, entao o (0,0) do mundo
## cai em `deslocamento()` na tela, qualquer que seja o tamanho real da janela.
static func ajustar_camera(camera: Camera2D) -> void:
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	camera.position = -deslocamento()
