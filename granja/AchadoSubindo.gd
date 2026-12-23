class_name AchadoSubindo
extends Node2D

## O tesouro recolhido: o icone sai do chao, sobe e some, com o texto do ganho embaixo dele. `congelado` para no meio
## (alvo de debug e print).

## Terminou de subir e vai sumir (a relíquia abre o album aqui).
signal terminou

const SEGUNDOS: float = 1.8
const SUBIDA: float = 34.0
const INICIO_DO_SUMICO: float = 0.65
const ICONE: float = 32.0

var icone: Sprite2D = null
var rotulo: Label = null
var congelado: bool = false
var _tempo: float = 0.0


func _init(textura: Texture2D, texto: String) -> void:
	name = "AchadoSubindo"
	icone = Sprite2D.new()
	icone.texture = textura
	icone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(icone)
	rotulo = PecasUI.rotulo(self, texto, Rect2(), HORIZONTAL_ALIGNMENT_CENTER)
	rotulo.add_theme_stylebox_override("normal", PecasUI.caixa_escura())
	rotulo.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)


func _ready() -> void:
	rotulo.size = rotulo.get_combined_minimum_size()
	rotulo.position = Vector2(-rotulo.size.x / 2.0, ICONE / 2.0).round()
	avancar(0.0)


## Desloca o texto para caber entre `esquerda` e `direita` (coordenadas do pai).
func conter(esquerda: float, direita: float) -> void:
	var x: float = position.x - rotulo.size.x / 2.0
	rotulo.position.x = roundf(clampf(x, esquerda, maxf(direita - rotulo.size.x, esquerda)) - position.x)


func avancar(delta: float) -> void:
	_tempo += delta
	var fracao: float = clampf(_tempo / SEGUNDOS, 0.0, 1.0)
	var subida: float = -SUBIDA * ease(minf(fracao * 2.0, 1.0), 0.5)
	icone.position = Vector2(0.0, roundf(subida))
	rotulo.position.y = roundf(ICONE / 2.0 + subida)
	modulate.a = 1.0 - clampf((fracao - INICIO_DO_SUMICO) / (1.0 - INICIO_DO_SUMICO), 0.0, 1.0)
	if fracao >= 1.0 and not is_queued_for_deletion():
		terminou.emit()
		queue_free()


## Para no meio da subida.
func congelar() -> void:
	avancar(SEGUNDOS * 0.45 - _tempo)
	congelado = true


func _process(delta: float) -> void:
	if not congelado:
		avancar(delta)
