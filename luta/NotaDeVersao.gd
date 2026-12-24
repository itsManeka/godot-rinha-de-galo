class_name NotaDeVersao
extends Panel

## Faixa das "notas de atualizacao" (truque do Maneka), com cara de changelog: o cabecalho, o texto da versao e uma
## barra que mostra quanto a mudanca ainda vale. Fica no pe da tela, sobre a torcida, entre o stick e os botoes.

const TAMANHO: Vector2 = Vector2(232.0, 46.0)
## Topo no quadro logico: abaixo do ringue, sem cobrir HUD, relogio nem os botoes de toque.
const TOPO: float = 221.0
const COR_FUNDO: Color = Color(0.07, 0.09, 0.13, 0.96)
const COR_BORDA: Color = Color("6cc850")
const COR_CABECALHO: Color = Color("8fe070")
const COR_TEXTO: Color = Color("fffdf5")
const COR_BARRA: Color = Color("ffd23a")
const TEXTO_AVISO: String = "NOTAS DE ATUALIZAÇÃO: instalando..."
const TEXTO_VALENDO: String = "NOTAS DE ATUALIZAÇÃO: valendo"

var rotulo_cabecalho: Label = null
var rotulo_texto: Label = null
var barra: ColorRect = null

var _antes: float = 0.0
var _duracao: float = 0.0
var _resta: float = 0.0


func _init() -> void:
	name = "NotaDeVersao"
	size = TAMANHO
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var caixa: StyleBoxFlat = StyleBoxFlat.new()
	caixa.bg_color = COR_FUNDO
	caixa.border_color = COR_BORDA
	caixa.set_border_width_all(1)
	caixa.border_width_left = 4
	add_theme_stylebox_override("panel", caixa)
	rotulo_cabecalho = _rotulo(Rect2(10.0, 2.0, TAMANHO.x - 16.0, 12.0), COR_CABECALHO, 8)
	rotulo_texto = _rotulo(Rect2(8.0, 13.0, TAMANHO.x - 12.0, 29.0), COR_TEXTO, 11)
	rotulo_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo_texto.add_theme_constant_override("line_spacing", -1)
	barra = ColorRect.new()
	barra.name = "Barra"
	barra.color = COR_BARRA
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.position = Vector2(4.0, TAMANHO.y - 4.0)
	barra.size = Vector2(TAMANHO.x - 5.0, 3.0)
	add_child(barra)


func _rotulo(area: Rect2, cor: Color, fonte: int) -> Label:
	var rotulo: Label = Label.new()
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.clip_text = true
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.add_theme_font_size_override("font_size", fonte)
	rotulo.add_theme_color_override("font_color", cor)
	add_child(rotulo)
	rotulo.position = area.position
	rotulo.size = area.size
	return rotulo


## Mostra a nota: a mudanca liga depois de `antes` s e vale `duracao` s.
func anunciar(texto: String, antes: float, duracao: float) -> void:
	rotulo_texto.text = texto
	_antes = antes
	_duracao = duracao
	_resta = antes + duracao
	visible = true
	_atualizar()


func _process(delta: float) -> void:
	if not visible:
		return
	_resta -= delta
	if _resta <= 0.0:
		visible = false
		return
	_atualizar()


func _atualizar() -> void:
	var valendo: bool = _resta <= _duracao
	rotulo_cabecalho.text = TEXTO_VALENDO if valendo else TEXTO_AVISO
	var fracao: float = _resta / _duracao if valendo else 1.0 - (_resta - _duracao) / maxf(_antes, 0.001)
	barra.size.x = roundf((TAMANHO.x - 5.0) * clampf(fracao, 0.0, 1.0))
