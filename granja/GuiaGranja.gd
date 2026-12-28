class_name GuiaGranja
extends Control

## Tela do tutorial da granja (`TutorialGranja`): anel que pulsa sobre o alvo, o busto do Tiao e a fala curta. Sem botao
## de OK: sai o passo quando o jogador faz a acao. So o botao Pular recebe toque; o resto deixa passar. Com um painel
## aberto, busto, fala e Pular vao para o lado livre, sem cobrir os botoes dele.

signal pular_pedido

## Sem painel: em baixo, acima do botao Menu (y 222).
const POSICAO_BUSTO: Vector2 = Vector2(6.0, 138.0)
const TAMANHO_BUSTO: Vector2 = Vector2(80.0, 80.0)
const AREA_FALA: Rect2 = Rect2(92.0, 156.0, 300.0, 44.0)
const AREA_PULAR: Rect2 = Rect2(400.0, 162.0, 76.0, 40.0)
## Sem painel e com o alvo do passo em baixo (chocadeira, milharal): a guia sobe para debaixo da barra do topo.
const BUSTO_NO_TOPO_Y: float = 44.0
const GUIA_NO_TOPO_Y: float = 48.0
## Com painel: a fala fica no lado livre (meia tela), em cima do busto, e o Pular ao lado dele.
const FALA_AO_LADO: Vector2 = Vector2(220.0, 58.0)
const FALA_AO_LADO_Y: float = 84.0
const BUSTO_AO_LADO_Y: float = 150.0
const ROTULO_PULAR: String = "Pular"
const COR_ANEL: Color = Color(1.0, 0.85, 0.3, 1.0)
const ESPESSURA_ANEL: int = 2
const FOLEGA_ANEL: Vector2 = Vector2(4.0, 4.0)
const PULSO_SEGUNDOS: float = 0.45

var _anel: Panel = null
var _fala: Label = null
var _busto: TextureRect = null
var _pular: Button = null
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
	# Contorno escuro por fora e por dentro do amarelo: sobre a placa creme o amarelo sozinho some
	_contorna_o_anel("ContornoDeFora", -1.0)
	_contorna_o_anel("ContornoDeDentro", float(ESPESSURA_ANEL))
	var folha: Texture2D = Retratos.folha("TIÃO MARMITA")
	if folha != null:
		_busto = PecasUI.imagem(self, Retratos.quadro(folha, 1), POSICAO_BUSTO, TAMANHO_BUSTO)
		_busto.name = "Tiao"
		_busto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fala = PecasUI.rotulo(self, "", AREA_FALA)
	_fala.name = "Fala"
	_fala.add_theme_stylebox_override("normal", PecasUI.caixa_escura())
	_fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pular = PecasUI.botao(self, ROTULO_PULAR, AREA_PULAR)
	_pular.name = "Pular"
	_pular.pressed.connect(func() -> void: pular_pedido.emit())
	_tween = create_tween().set_loops()
	# `self_modulate`: so o amarelo pulsa, os contornos (filhos) ficam firmes
	_tween.tween_property(_anel, "self_modulate:a", 0.35, PULSO_SEGUNDOS)
	_tween.tween_property(_anel, "self_modulate:a", 1.0, PULSO_SEGUNDOS)


## Traco escuro de 1 px sobre o anel, `recuo` px para dentro da borda dele (negativo = para fora).
func _contorna_o_anel(nome: String, recuo: float) -> void:
	var traco: Panel = Panel.new()
	traco.name = nome
	traco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	estilo.draw_center = false
	estilo.border_color = PecasUI.COR_CONTORNO
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(3)
	traco.add_theme_stylebox_override("panel", estilo)
	_anel.add_child(traco)
	traco.set_anchors_preset(Control.PRESET_FULL_RECT)
	traco.offset_left = recuo
	traco.offset_top = recuo
	traco.offset_right = -recuo
	traco.offset_bottom = -recuo


## Mostra o passo: `texto` na fala e o anel em volta de `alvo` (coordenadas da tela). `painel` e a area do painel
## aberto (vazia sem painel).
func mostra(texto: String, alvo: Rect2, painel: Rect2 = Rect2()) -> void:
	_fala.text = texto
	_anel.position = alvo.position - FOLEGA_ANEL
	_anel.size = alvo.size + FOLEGA_ANEL * 2.0
	_anel.visible = alvo.size != Vector2.ZERO
	_arruma(painel, alvo)
	visible = true


func _arruma(painel: Rect2, alvo: Rect2) -> void:
	var fala: Rect2 = AREA_FALA
	var busto: Vector2 = POSICAO_BUSTO
	var pular: Vector2 = AREA_PULAR.position
	if painel.size != Vector2.ZERO:
		var painel_na_direita: bool = painel.get_center().x >= PecasUI.QUADRO.x / 2.0
		var x: float = 8.0 if painel_na_direita else PecasUI.QUADRO.x - 8.0 - FALA_AO_LADO.x
		fala = Rect2(Vector2(x, FALA_AO_LADO_Y), FALA_AO_LADO)
		busto = Vector2(x, BUSTO_AO_LADO_Y)
		pular = Vector2(x + 100.0, 176.0)
	elif (
		alvo.intersects(AREA_FALA) or alvo.intersects(AREA_PULAR)
		or alvo.intersects(Rect2(POSICAO_BUSTO, TAMANHO_BUSTO))
	):
		fala.position.y = GUIA_NO_TOPO_Y
		busto.y = BUSTO_NO_TOPO_Y
		pular.y = GUIA_NO_TOPO_Y
	_fala.position = fala.position
	_fala.size = fala.size
	_pular.position = pular
	if _busto != null:
		_busto.position = busto


func texto_da_fala() -> String:
	return _fala.text
