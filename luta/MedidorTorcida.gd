class_name MedidorTorcida
extends Control

## O medidor da regra `torcida`, no topo abaixo do relogio: seis pedacos de plateia (tres de cada lado), acesos do
## centro para o lado apoiado, com a cor dele e uma legenda. Na virada, o aviso grande embaixo.

const LARGURA: float = 112.0
const ALTURA: float = 27.0
const PEDACO: Vector2 = Vector2(14.0, 6.0)
const VAO: float = 2.0
const PEDACOS_Y: float = 4.0
const COR_JOGADOR: Color = Color("55b7ff")
const COR_RIVAL: Color = Color("ff6a52")
const COR_VAZIO: Color = Color("5a463c")
const COR_DIVIDIDA: Color = Color("fffdf5")
const TAMANHO_LEGENDA: int = 10
const TAMANHO_AVISO: int = 14
const AVISO_SEGUNDOS: float = 1.6
const TEXTO_VIROU: String = "A TORCIDA VIROU!"
const TEXTO_JOGADOR: String = "TORCIDA COM VOCÊ"
const TEXTO_RIVAL: String = "TORCIDA COM O RIVAL"
const TEXTO_DIVIDIDA: String = "TORCIDA DIVIDIDA"

var apoio: ApoioDaTorcida = null
## Do mais a esquerda (todo do jogador) ao mais a direita (todo do rival).
var pedacos: Array[ColorRect] = []
var legenda: Label = null
var aviso: Label = null

var _tween: Tween = null


func _init() -> void:
	name = "MedidorTorcida"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(LARGURA, ALTURA)
	var caixa: Panel = Panel.new()
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_theme_stylebox_override("panel", PecasUI.caixa_escura())
	caixa.size = size
	add_child(caixa)
	var total: int = ApoioDaTorcida.PEDACOS * 2
	var inicio: float = floorf((LARGURA - PEDACO.x * float(total) - VAO * float(total - 1)) / 2.0)
	for i: int in total:
		var pedaco: ColorRect = ColorRect.new()
		pedaco.name = "Pedaco%d" % i
		pedaco.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pedaco.position = Vector2(inicio + (PEDACO.x + VAO) * float(i), PEDACOS_Y)
		pedaco.size = PEDACO
		pedaco.color = COR_VAZIO
		add_child(pedaco)
		pedacos.append(pedaco)
	legenda = _rotulo("Legenda", TAMANHO_LEGENDA, Rect2(0.0, 12.0, LARGURA, 13.0))
	aviso = _rotulo("Aviso", TAMANHO_AVISO, Rect2(-24.0, ALTURA + 2.0, LARGURA + 48.0, 18.0))
	aviso.text = TEXTO_VIROU
	aviso.visible = false


func _rotulo(nome_no: String, corpo: int, area: Rect2) -> Label:
	var rotulo: Label = Label.new()
	rotulo.name = nome_no
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.add_theme_font_size_override("font_size", corpo)
	rotulo.add_theme_color_override("font_outline_color", PecasUI.COR_CONTORNO)
	rotulo.add_theme_constant_override("outline_size", 3)
	rotulo.position = area.position
	rotulo.size = area.size
	add_child(rotulo)
	return rotulo


func ligar(da_luta: ApoioDaTorcida) -> void:
	apoio = da_luta
	apoio.virou.connect(avisar_virada)
	atualizar()


static func cor_do_lado(lado: int) -> Color:
	match lado:
		ApoioDaTorcida.JOGADOR:
			return COR_JOGADOR
		ApoioDaTorcida.RIVAL:
			return COR_RIVAL
	return COR_DIVIDIDA


static func texto_do_lado(lado: int) -> String:
	match lado:
		ApoioDaTorcida.JOGADOR:
			return TEXTO_JOGADOR
		ApoioDaTorcida.RIVAL:
			return TEXTO_RIVAL
	return TEXTO_DIVIDIDA


## O pedaco `indice` (0 a 5) esta aceso com o medidor em `valor`: enche do centro para o lado apoiado.
static func aceso(indice: int, valor: int) -> bool:
	var meio: int = ApoioDaTorcida.PEDACOS
	if valor > 0:
		return indice < meio and indice >= meio - valor
	return indice >= meio and indice < meio - valor


func atualizar() -> void:
	if apoio == null:
		return
	var lado: int = apoio.apoiado()
	for i: int in pedacos.size():
		pedacos[i].color = cor_do_lado(lado) if aceso(i, apoio.valor) else COR_VAZIO
	legenda.text = texto_do_lado(lado)
	legenda.add_theme_color_override("font_color", cor_do_lado(lado))


func avisar_virada(lado: int) -> void:
	atualizar()
	aviso.add_theme_color_override("font_color", cor_do_lado(lado))
	aviso.visible = true
	aviso.modulate.a = 1.0
	if not is_inside_tree():
		return
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(AVISO_SEGUNDOS)
	_tween.tween_property(aviso, "modulate:a", 0.0, 0.4)
	_tween.tween_callback(aviso.hide)


## Debug de captura: o aviso fica parado na tela.
func segurar_aviso() -> void:
	if _tween != null:
		_tween.kill()


func _process(_delta: float) -> void:
	atualizar()
