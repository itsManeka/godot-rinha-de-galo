class_name LampadasDoTorneio
extends Node2D

## Lampadas apagadas na frente da plataforma da arena: o codigo acende uma por luta vencida do torneio (a ultima, da
## final, e maior). Filho do `RingueSprite` (encolhe junto no minuto final): as posicoes sao as da arte de 192x192,
## medidas a partir do centro. A tela do corner usa o mesmo desenho.

const LADO_DA_ARTE: float = 192.0
const CENTROS_X: Array[float] = [40.0, 60.0, 80.0, 100.0, 120.0, 148.0]
const CENTRO_Y: float = 181.0
const MIOLO: Vector2 = Vector2(6.0, 4.0)
const MIOLO_DA_FINAL: Vector2 = Vector2(8.0, 5.0)
const COR_LUZ: Color = Color("ffe45c")
const COR_BRILHO: Color = Color("fffdf0")
const COR_HALO: Color = Color(1.0, 0.82, 0.25, 0.45)

const COR_SOQUETE: Color = Color("1f1a30")
const COR_ARO: Color = Color("c3cbda")
const COR_ARO_DA_FINAL: Color = Color("f7c035")

## Fora da arte do ringue (tela do corner) o proprio no desenha os soquetes apagados.
var desenha_soquetes: bool = false
var acesas: int = 0:
	set(valor):
		acesas = clampi(valor, 0, CENTROS_X.size())
		queue_redraw()


## Centro da lampada `indice` no espaco do `RingueSprite` (centrado).
static func centro(indice: int) -> Vector2:
	return Vector2(CENTROS_X[indice], CENTRO_Y) - Vector2(LADO_DA_ARTE, LADO_DA_ARTE) / 2.0


func _draw() -> void:
	if desenha_soquetes:
		for i: int in CENTROS_X.size():
			var ultima: bool = i == CENTROS_X.size() - 1
			var area: Rect2 = Rect2(centro(i), Vector2.ZERO)
			area = area.grow_individual(4.0, 3.0, 4.0, 3.0) if ultima else area.grow_individual(3.0, 2.0, 3.0, 2.0)
			draw_rect(area.grow(1.0), COR_ARO_DA_FINAL if ultima else COR_ARO)
			draw_rect(area, COR_SOQUETE)
	for i: int in acesas:
		var onde: Vector2 = centro(i)
		var miolo: Vector2 = MIOLO_DA_FINAL if i == CENTROS_X.size() - 1 else MIOLO
		draw_rect(Rect2(onde - miolo / 2.0 - Vector2(3.0, 2.0), miolo + Vector2(6.0, 4.0)), COR_HALO)
		draw_rect(Rect2(onde - miolo / 2.0, miolo), COR_LUZ)
		draw_rect(Rect2(onde - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), COR_BRILHO)
