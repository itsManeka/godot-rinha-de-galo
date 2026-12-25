class_name PalcoRingue
extends Node2D

## Desenho da regra `amplificadores`: os dois amplificadores do palco (recortados da propria arte do ringue) tremem e
## piscam durante o aviso, um anel pulsa no chao com setas para fora, e no tranco uma onda corre ate a borda. So mostra:
## o ritmo e de `Amplificadores`.

## Caixas de som no PNG do ringue (192x192), esquerda e direita.
const CAIXAS: Array[Rect2] = [Rect2(6.0, 4.0, 44.0, 52.0), Rect2(142.0, 4.0, 44.0, 52.0)]
const COR_AVISO: Color = Color("ff5a3c")
const COR_AVISO_CLARA: Color = Color("ffd23a")
const COR_CONTORNO: Color = Color("26100c")
const PONTOS: int = 48
const SETAS: int = 8
## Voltas do anel por aviso e duracao (s) da onda do tranco.
const PULSOS: float = 2.0
const DURACAO_DA_ONDA: float = 0.45
const PISCA_RITMO: float = 14.0

var avisando: bool = false
## Quanto do aviso ja passou (0 a 1).
var fracao: float = 0.0
## Segundos que ainda restam da onda do tranco (0 = sem onda).
var onda: float = 0.0
var caixas: Array[Sprite2D] = []

var _origens: Array[Vector2] = []
var _tempo: float = 0.0


## `arte` e o sprite do ringue ja vestido com o palco: as caixas sao recortes dele, no mesmo lugar.
func montar_caixas(arte: Sprite2D) -> void:
	var canto: Vector2 = to_local(arte.global_position) - arte.texture.get_size() / 2.0
	for i: int in CAIXAS.size():
		var sprite: Sprite2D = Sprite2D.new()
		sprite.name = "Amplificador%d" % i
		sprite.centered = false
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.texture = RecorteFolha.recorte(arte.texture, CAIXAS[i])
		sprite.position = canto + CAIXAS[i].position
		add_child(sprite)
		caixas.append(sprite)
		_origens.append(sprite.position)


## Estado do aviso neste tick (0 a 1); fora do aviso, `aviso` falso.
func mostrar_aviso(aviso: bool, quanto: float) -> void:
	avisando = aviso
	fracao = quanto
	queue_redraw()


func trancar() -> void:
	avisando = false
	onda = DURACAO_DA_ONDA
	queue_redraw()


func _process(delta: float) -> void:
	_tempo += delta
	if onda > 0.0:
		onda = maxf(onda - delta, 0.0)
		queue_redraw()
	tremer()


## Caixas: tremem e acendem no aviso e no tranco; paradas no resto.
func tremer() -> void:
	var forca: float = 0.0
	if onda > 0.0:
		forca = 2.0
	elif avisando:
		forca = 1.0 + fracao
	var aceso: bool = forca > 0.0 and int(_tempo * PISCA_RITMO) % 2 == 0
	for i: int in caixas.size():
		var desvio: Vector2 = Vector2.ZERO
		if forca > 0.0:
			desvio = Vector2(sin(_tempo * 71.0 + float(i) * 2.0), cos(_tempo * 89.0 + float(i))) * forca
		caixas[i].position = (_origens[i] + desvio).round()
		caixas[i].modulate = Color(1.9, 1.35, 1.0) if aceso else Color.WHITE


func _draw() -> void:
	if not avisando and onda <= 0.0:
		return
	var centro: Vector2 = GeometriaRingue.centro()
	var raio: float = GeometriaRingue.raio_colisao()
	if onda > 0.0:
		var andou: float = 1.0 - onda / DURACAO_DA_ONDA
		for atraso: float in [0.0, 0.18]:
			var passo: float = clampf(andou - atraso + 0.2, 0.0, 1.0)
			_anel(centro, raio * (0.2 + 0.85 * passo), Color(1.0, 0.98, 0.9, 1.0 - andou * 0.6), 4.0)
		return
	var cor: Color = COR_AVISO if int(fracao * 10.0) % 2 == 0 else COR_AVISO_CLARA
	var pulso: float = fposmod(fracao * PULSOS, 1.0)
	_anel(centro, raio * lerpf(0.2, 0.95, pulso), cor, 3.0)
	_anel(centro, raio * 0.97, Color(cor, 0.85), 2.0)
	for i: int in SETAS:
		var angulo: float = TAU * (float(i) + 0.5) / float(SETAS)
		_seta(centro, angulo, raio * lerpf(0.55, 0.72, pulso), cor)


func _ponto(centro: Vector2, angulo: float, raio: float) -> Vector2:
	return centro + Vector2(cos(angulo), sin(angulo) * ProjecaoChao.fator_vertical()) * raio


func _anel(centro: Vector2, raio: float, cor: Color, largura: float) -> void:
	var pontos: PackedVector2Array = []
	for i: int in PONTOS + 1:
		pontos.append(_ponto(centro, TAU * float(i) / float(PONTOS), raio))
	draw_polyline(pontos, Color(COR_CONTORNO, cor.a * 0.8), largura + 2.0)
	draw_polyline(pontos, cor, largura)


## Seta no chao apontando para fora.
func _seta(centro: Vector2, angulo: float, raio: float, cor: Color) -> void:
	var pontos: PackedVector2Array = [
		_ponto(centro, angulo - 0.14, raio), _ponto(centro, angulo, raio + 11.0), _ponto(centro, angulo + 0.14, raio),
	]
	draw_polyline(pontos, COR_CONTORNO, 5.0)
	draw_polyline(pontos, cor, 3.0)
