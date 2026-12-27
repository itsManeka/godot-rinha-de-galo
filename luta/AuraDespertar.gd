class_name AuraDespertar
extends Node2D

## Retorno visual do Despertar: aneis dourados e faiscas sob o Galo desperto e os ovos do cofre brilhando em volta do
## ringue. So desenho; fica logo acima do chao, abaixo dos galos.

const COR_ANEL: Color = Color("ffd23c")
const COR_FAISCA: Color = Color("fff6c2")
const COR_OVO: Color = Color("fff1d6")
const COR_HALO: Color = Color(1.0, 0.82, 0.25, 0.35)
const ANEIS: int = 3
const RAIO_MINIMO: float = 10.0
const RAIO_MAXIMO: float = 30.0
const CICLO: float = 0.9
const FAISCAS: int = 10
const OVOS: int = 14
## Os aneis sao achatados como o chao visto de cima e de lado.
const ACHATAMENTO: float = 0.6

var galo: Lutador = null
var tempo: float = 0.0


func _process(delta: float) -> void:
	tempo += delta
	queue_redraw()


func _draw() -> void:
	if galo == null:
		return
	var centro: Vector2 = GeometriaRingue.centro()
	var raio: float = GeometriaRingue.raio_colisao() + 12.0
	for i: int in OVOS:
		var angulo: float = TAU * float(i) / float(OVOS)
		var onde: Vector2 = centro + Vector2(cos(angulo), sin(angulo)) * raio
		var pulso: float = 0.5 + 0.5 * sin(tempo * 4.0 + float(i))
		draw_circle(onde, 5.0 + 3.0 * pulso, COR_HALO)
		draw_circle(onde, 3.0, COR_OVO)
		draw_circle(onde + Vector2(0.0, -2.0), 2.0, COR_OVO)
	var pe: Vector2 = galo.global_position
	draw_set_transform(pe, 0.0, Vector2(1.0, ACHATAMENTO))
	draw_circle(Vector2.ZERO, RAIO_MAXIMO * 0.8, COR_HALO)
	for i: int in ANEIS:
		var fase: float = fposmod(tempo / CICLO + float(i) / float(ANEIS), 1.0)
		var cor: Color = COR_ANEL
		cor.a = 1.0 - fase
		draw_arc(Vector2.ZERO, lerpf(RAIO_MINIMO, RAIO_MAXIMO, fase), 0.0, TAU, 32, cor, 2.0)
	draw_set_transform(Vector2.ZERO)
	for i: int in FAISCAS:
		var fase: float = fposmod(tempo * 0.9 + float(i) * 0.37, 1.0)
		var x: float = sin(float(i) * 2.4) * 18.0
		var onde: Vector2 = pe + Vector2(x, 6.0 - fase * 34.0)
		var cor: Color = COR_FAISCA
		cor.a = 1.0 - fase
		draw_rect(Rect2(onde.round(), Vector2(2.0, 2.0)), cor)
