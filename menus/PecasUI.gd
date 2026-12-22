class_name PecasUI
extends RefCounted

## Pecas de tela montada por codigo com o tema do jogo (`tema.tres`, kit de interface da esteira): fundo, titulo, texto
## sobre o fundo, texto sobre placa, placa e botao. Usado pelas telas que ainda nao tem composicao propria na esteira
## (dialogo, campanha, granja); quando a composicao chegar, a tela troca estas pecas pela cena desenhada.
## Medidas no quadro logico 480x270, margem lateral de 24 px como as demais telas.

const QUADRO: Vector2 = Vector2(480.0, 270.0)
const MARGEM: float = 24.0
const COR_FUNDO: Color = Color(0.235294, 0.133333, 0.0784314, 1.0)
const COR_TEXTO: Color = Color("fffdf5")
const COR_CONTORNO: Color = Color("26100c")
const COR_DINHEIRO: Color = Color("77f339")
const COR_DESTAQUE: Color = Color("f2b632")
const TAMANHO_TITULO: int = 20
const VARIACAO_PLACA: StringName = &"LabelPlaca"
const VARIACAO_CTA: StringName = &"Cta"
## Altura dos botoes da base da tela e a linha em que ficam (igual a Selecao e ao Aviario).
const BOTAO_ALTURA: float = 44.0
const BOTAO_Y: float = 214.0


static func fundo(pai: Control, cor: Color = COR_FUNDO) -> ColorRect:
	var no: ColorRect = ColorRect.new()
	no.name = "Fundo"
	no.color = cor
	no.size = QUADRO
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(no)
	return no


## Texto claro com contorno, para ficar sobre o fundo.
static func rotulo(pai: Control, texto: String, area: Rect2, alinhamento: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var no: Label = Label.new()
	no.text = texto
	no.position = area.position
	no.size = area.size
	no.horizontal_alignment = alinhamento
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	no.add_theme_color_override("font_color", COR_TEXTO)
	no.add_theme_color_override("font_outline_color", COR_CONTORNO)
	no.add_theme_constant_override("outline_size", 1)
	pai.add_child(no)
	return no


static func titulo(pai: Control, texto: String, area: Rect2, alinhamento: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var no: Label = rotulo(pai, texto, area, alinhamento)
	no.add_theme_font_size_override("font_size", TAMANHO_TITULO)
	no.add_theme_constant_override("outline_size", 2)
	return no


## Texto escuro para ficar sobre a placa creme. `quebra` liga a quebra de linha por palavra.
static func rotulo_placa(pai: Control, texto: String, area: Rect2, quebra: bool = false) -> Label:
	var no: Label = Label.new()
	no.text = texto
	no.theme_type_variation = VARIACAO_PLACA
	no.position = area.position
	no.size = area.size
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if quebra:
		no.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pai.add_child(no)
	return no


static func placa(pai: Control, area: Rect2) -> Panel:
	var no: Panel = Panel.new()
	no.position = area.position
	no.size = area.size
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(no)
	return no


static func botao(pai: Control, texto: String, area: Rect2, destaque: bool = false) -> Button:
	var no: Button = Button.new()
	no.text = texto
	if destaque:
		no.theme_type_variation = VARIACAO_CTA
	no.position = area.position
	no.size = area.size
	pai.add_child(no)
	return no
