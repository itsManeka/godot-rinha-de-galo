class_name GramadoRingue
extends Node2D

## Gramado da luta: repete o ladrilho do chao (`chao_ringue.png`) pela area visivel inteira, na mesma malha do `Chao` e da
## `FaixaExtra` da cena (centros em `ORIGEM + (i * PASSO_X, j * PASSO_Y)`), para nao sobrar fundo liso em janela mais larga ou
## mais alta que o quadro. Desenha em coordenadas do mundo (origem no retangulo seguro); `definir_area` recebe a area visivel
## nessas coordenadas e refaz o desenho.

const TEXTURA: Texture2D = preload("res://assets/luta480/chao_ringue.png")
## Centro do ladrilho (0, 0): o mesmo do `Ladrilho00` do `Chao`.
const ORIGEM: Vector2 = Vector2(48.0, -13.0)
const PASSO_X: float = 96.0
const PASSO_Y: float = 73.0
## Lado do PNG: o ladrilho desenha de `centro - LADO / 2` ate `centro + LADO / 2`.
const LADO: float = 112.0

## Ladrilho desenhado; o `Ringue` troca pelo da fase (`ArteRingue`).
var textura: Texture2D = TEXTURA
var area: Rect2 = Rect2()


## Centros dos ladrilhos que tocam `visivel` (coordenadas do mundo), por linha de cima para baixo e, em cada linha, da esquerda
## para a direita (a ordem de desenho do `Chao`). Funcao pura: a malha so depende de `ORIGEM` e dos passos.
static func centros_em(visivel: Rect2) -> Array[Vector2]:
	var saida: Array[Vector2] = []
	if visivel.size.x <= 0.0 or visivel.size.y <= 0.0:
		return saida
	var meio: float = LADO / 2.0
	var i_min: int = floori((visivel.position.x - meio - ORIGEM.x) / PASSO_X)
	var i_max: int = ceili((visivel.end.x + meio - ORIGEM.x) / PASSO_X)
	var j_min: int = floori((visivel.position.y - meio - ORIGEM.y) / PASSO_Y)
	var j_max: int = ceili((visivel.end.y + meio - ORIGEM.y) / PASSO_Y)
	for j: int in range(j_min, j_max + 1):
		for i: int in range(i_min, i_max + 1):
			saida.append(ORIGEM + Vector2(float(i) * PASSO_X, float(j) * PASSO_Y))
	return saida


## Ladrilhos desenhados agora (para a area guardada).
func ladrilhos() -> Array[Vector2]:
	return centros_em(area)


## Nova area visivel (coordenadas do mundo): so refaz o desenho quando ela muda.
func definir_area(nova: Rect2) -> void:
	if nova == area:
		return
	area = nova
	queue_redraw()


func _draw() -> void:
	for centro: Vector2 in ladrilhos():
		draw_texture(textura, centro - Vector2(LADO, LADO) / 2.0)


## Troca o ladrilho e refaz o desenho.
func definir_textura(nova: Texture2D) -> void:
	if nova == null or nova == textura:
		return
	textura = nova
	queue_redraw()
