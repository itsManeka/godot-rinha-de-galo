class_name GuiaGranja
extends Control

## Tela do tutorial da granja (`TutorialGranja`): anel que pulsa sobre o alvo, o busto do Tiao e a fala curta. Sem botao
## de OK: sai o passo quando o jogador faz a acao. So o botao Pular recebe toque; o resto deixa passar.

signal pular_pedido

const POSICAO_BUSTO: Vector2 = Vector2(6.0, 150.0)
const TAMANHO_BUSTO: Vector2 = Vector2(80.0, 80.0)
const AREA_FALA: Rect2 = Rect2(92.0, 156.0, 300.0, 44.0)
const AREA_PULAR: Rect2 = Rect2(400.0, 162.0, 76.0, 40.0)
const ROTULO_PULAR: String = "Pular"
const COR_ANEL: Color = Color(1.0, 0.85, 0.3, 1.0)
const ESPESSURA_ANEL: int = 2
const FOLEGA_ANEL: Vector2 = Vector2(4.0, 4.0)
const PULSO_SEGUNDOS: float = 0.45

var _anel: Panel = null
var _fala: Label = null
var _tween: Tween = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anel = Panel.new()
	_anel.name = "Anel"
	_anel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var contorno: StyleBoxFlat = StyleBoxFlat.new()
	contorno.draw_center = false
	contorno.border_color = COR_ANEL
	contorno.set_border_width_all(ESPESSURA_ANEL)
	contorno.set_corner_radius_all(3)
	_anel.add_theme_stylebox_override("panel", contorno)
	add_child(_anel)
	var folha: Texture2D = Retratos.folha("TIÃO MARMITA")
	if folha != null:
		var busto: TextureRect = PecasUI.imagem(self, Retratos.quadro(folha, 1), POSICAO_BUSTO, TAMANHO_BUSTO)
		busto.name = "Tiao"
		busto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fala = PecasUI.rotulo(self, "", AREA_FALA)
	_fala.name = "Fala"
	_fala.add_theme_stylebox_override("normal", PecasUI.caixa_escura())
	_fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var pular: Button = PecasUI.botao(self, ROTULO_PULAR, AREA_PULAR)
	pular.name = "Pular"
	pular.pressed.connect(func() -> void: pular_pedido.emit())
	_tween = create_tween().set_loops()
	_tween.tween_property(_anel, "modulate:a", 0.35, PULSO_SEGUNDOS)
	_tween.tween_property(_anel, "modulate:a", 1.0, PULSO_SEGUNDOS)


## Mostra o passo: `texto` na fala e o anel em volta de `alvo` (coordenadas da tela).
func mostra(texto: String, alvo: Rect2) -> void:
	_fala.text = texto
	_anel.position = alvo.position - FOLEGA_ANEL
	_anel.size = alvo.size + FOLEGA_ANEL * 2.0
	_anel.visible = alvo.size != Vector2.ZERO
	visible = true


func texto_da_fala() -> String:
	return _fala.text
