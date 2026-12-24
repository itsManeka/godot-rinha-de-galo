class_name BanhoCena
extends Node

## O banho de areia no quintal: o cercadinho, a etiqueta e o alvo de toque; com um Galo descansando, ele aparece
## deitado na areia ciscando de vez em quando.
# ARTE PROVISORIA: desenhado por codigo ate a esteira entregar o PNG do banho de areia.

signal tocado

## Centro do cercadinho no quadro da granja.
const POSICAO: Vector2 = Vector2(306.0, 232.0)
const ALVO: Rect2 = Rect2(-36.0, -26.0, 72.0, 46.0)
const ETIQUETA_Y: float = 17.0
const PAUSA_DO_GALO: float = 1.4

var alvo: Button = null
var etiqueta: Label = null
var desenho: Node2D = null
var galo_visual: GaloVisual = null

var _quintal: Node2D = null
var _galo: Galo = null
var _relogio: float = 0.0


func montar(chao: Node2D, quintal: Node2D, frente: Control) -> void:
	_quintal = quintal
	desenho = Cercado.new()
	desenho.name = "BanhoDeAreia"
	desenho.position = POSICAO
	chao.add_child(desenho)
	alvo = PecasUI.alvo(frente, Rect2(POSICAO + ALVO.position, ALVO.size))
	alvo.name = "Alvo_banho"
	alvo.pressed.connect(func() -> void: tocado.emit())
	etiqueta = PecasUI.rotulo(frente, "", Rect2(), HORIZONTAL_ALIGNMENT_CENTER)
	etiqueta.name = "Etiqueta_banho"
	etiqueta.add_theme_stylebox_override("normal", PecasUI.caixa_escura())


func atualizar(galos: Array[Galo]) -> void:
	var descansando: Galo = null
	for galo: Galo in galos:
		if galo.no_banho():
			descansando = galo
			break
	etiqueta.text = "Banho de areia" if descansando == null else "Banho: descansando"
	etiqueta.size = Vector2.ZERO
	etiqueta.size = etiqueta.get_combined_minimum_size()
	etiqueta.position = (POSICAO + Vector2(-etiqueta.size.x / 2.0, ETIQUETA_Y)).round()
	if descansando == _galo:
		return
	_galo = descansando
	if galo_visual != null:
		_quintal.remove_child(galo_visual)
		galo_visual.queue_free()
		galo_visual = null
	if descansando == null:
		return
	galo_visual = GaloVisual.new()
	galo_visual.name = "GaloNoBanho"
	galo_visual.configurar(descansando)
	galo_visual.tamanho = clampf(descansando.tamanho * Quintal.ESCALA_DO_PORTE, Quintal.PORTE_MINIMO, Quintal.PORTE_MAXIMO)
	_quintal.add_child(galo_visual)
	galo_visual.girar(GaloVisual.yaw_do_angulo(0.0))
	galo_visual.position = POSICAO + Vector2(0.0, 3.0)
	if galo_visual.sprite != null:
		galo_visual.sprite.position = (-galo_visual.apoio()).round()


# Descansa parado e cisca a areia de vez em quando.
func _process(delta: float) -> void:
	if galo_visual == null:
		return
	_relogio -= delta
	if _relogio <= 0.0:
		var ciscando: bool = galo_visual.clipe_atual == Quintal.CLIPE_CISCAR
		galo_visual.tocar(Quintal.CLIPE_PARADO if ciscando else Quintal.CLIPE_CISCAR)
		_relogio = PAUSA_DO_GALO if ciscando else maxf(galo_visual.duracao(Quintal.CLIPE_CISCAR), 0.5)
		galo_visual.avancar(0.0)
	elif galo_visual.clipe_atual == Quintal.CLIPE_CISCAR:
		galo_visual.avancar(delta)


## O cercadinho de madeira com areia clara e marcas de ciscado.
class Cercado:
	extends Node2D

	const MEIO: Vector2 = Vector2(32.0, 14.0)
	const CONTORNO: Color = Color("3a2215")
	const MADEIRA: Color = Color("9a6b3c")
	const MADEIRA_CLARA: Color = Color("c08a50")
	const AREIA: Color = Color("e2c48a")
	const AREIA_ESCURA: Color = Color("c4a066")
	const AREIA_CLARA: Color = Color("f0dcae")
	const RISCOS: Array[Vector2] = [
		Vector2(-22.0, -5.0), Vector2(-12.0, 6.0), Vector2(8.0, -7.0), Vector2(19.0, 4.0), Vector2(-2.0, 8.0),
	]

	func _draw() -> void:
		var borda: Rect2 = Rect2(-MEIO, MEIO * 2.0)
		draw_rect(borda.grow(4.0), CONTORNO)
		draw_rect(borda.grow(3.0), MADEIRA)
		draw_rect(borda.grow(3.0).grow_side(SIDE_BOTTOM, -MEIO.y * 2.0), MADEIRA_CLARA)
		draw_rect(borda.grow(1.0), CONTORNO)
		draw_rect(borda, AREIA)
		draw_rect(Rect2(borda.position, Vector2(borda.size.x, 3.0)), AREIA_ESCURA)
		for risco: Vector2 in RISCOS:
			for i: int in 3:
				var de: Vector2 = risco + Vector2(float(i) * 3.0, 0.0)
				draw_line(de, de + Vector2(-2.0, 4.0), AREIA_ESCURA, 1.0)
			draw_rect(Rect2(risco + Vector2(3.0, 5.0), Vector2(3.0, 1.0)), AREIA_CLARA)
		# Estacas nos cantos e no meio dos lados compridos
		for x: float in [-MEIO.x - 4.0, -2.0, MEIO.x - 1.0]:
			for y: float in [-MEIO.y - 7.0, MEIO.y - 2.0]:
				draw_rect(Rect2(x, y, 5.0, 10.0), CONTORNO)
				draw_rect(Rect2(x + 1.0, y + 1.0, 3.0, 8.0), MADEIRA)
				draw_rect(Rect2(x + 1.0, y + 1.0, 3.0, 2.0), MADEIRA_CLARA)
