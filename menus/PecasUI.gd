class_name PecasUI
extends RefCounted

## Pecas comuns das telas de campanha, dialogo e granja sobre a arte da esteira, com o tema do jogo (`tema.tres`):
## fundo que cobre a janela, imagem, icone, texto sobre o cenario, faixa escura, placa e botao. Medidas no quadro
## logico 480x270.

const QUADRO: Vector2 = Vector2(480.0, 270.0)
## Os cenarios tem 720x270: o quadro comeca em x 120 da imagem (sobra para janela mais larga que 16:9).
const SOBRA_DO_CENARIO: float = 120.0
const COR_FUNDO: Color = Color(0.235294, 0.133333, 0.0784314, 1.0)
const COR_TEXTO: Color = Color("fffdf5")
const COR_CONTORNO: Color = Color("26100c")
const COR_DINHEIRO: Color = Color("77f339")
const COR_DESTAQUE: Color = Color("f2b632")
const COR_ALERTA: Color = Color("9c1f14")
const COR_FAIXA: Color = Color(0.149, 0.063, 0.047, 0.86)
const TAMANHO_TITULO: int = 20
const VARIACAO_PLACA: StringName = &"LabelPlaca"
const VARIACAO_CTA: StringName = &"Cta"
## Altura minima de um alvo de toque.
const ALVO_MINIMO: float = 34.0
const PASTA_ICONES: String = "res://assets/hud_luta/"
const LADO_ICONE: float = 12.0


## Fundo da tela, com o mesmo mecanismo das cenas de menu (`FundoLegado`, quadro novo): a raiz `pai` vai para o
## retangulo seguro e o fundo cobre a area visivel inteira.
static func fundo(pai: Control, cor: Color = COR_FUNDO) -> ColorRect:
	var no: FundoLegado = FundoLegado.new()
	no.name = "Fundo"
	no.quadro_novo = true
	no.color = cor
	no.size = QUADRO
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(no)
	return no


## Cenario 720x270 de `assets/menus_fundo` (o quadro e o centro), desenhado logo acima do `Fundo` da tela.
static func cenario(pai: Control, nome: String) -> TextureRect:
	var no: TextureRect = imagem(pai, arte_de_menu(nome), Vector2(-SOBRA_DO_CENARIO, 0.0))
	no.name = "Cenario"
	pai.move_child(no, mini(1, pai.get_child_count() - 1))
	return no


static func arte_de_menu(nome: String) -> Texture2D:
	return load("res://assets/menus_fundo/%s.png" % nome) as Texture2D


## Textura no tamanho natural (ou em `tamanho`), sem filtro e sem receber toque.
static func imagem(pai: Node, textura: Texture2D, posicao: Vector2, tamanho: Vector2 = Vector2.ZERO) -> TextureRect:
	var no: TextureRect = TextureRect.new()
	no.texture = textura
	no.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	no.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	no.stretch_mode = TextureRect.STRETCH_SCALE
	no.position = posicao
	no.size = tamanho if tamanho != Vector2.ZERO or textura == null else textura.get_size()
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(no)
	return no


## Icone 12x12 do kit (`milho`, `fama`, `moeda`, `cadeado`, `trofeu`).
static func icone(pai: Node, nome: String, posicao: Vector2) -> TextureRect:
	var textura: Texture2D = load("%sic_%s_%d.png" % [PASTA_ICONES, nome, int(LADO_ICONE)]) as Texture2D
	return imagem(pai, textura, posicao)


## Texto claro com contorno, para ficar sobre o cenario ou sobre a faixa escura.
static func rotulo(pai: Node, texto: String, area: Rect2, alinhamento: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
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


## Texto escuro para ficar sobre a placa creme. `quebra` liga a quebra de linha por palavra.
static func rotulo_placa(pai: Node, texto: String, area: Rect2, quebra: bool = false) -> Label:
	var no: Label = Label.new()
	no.text = texto
	no.theme_type_variation = VARIACAO_PLACA
	if quebra:
		no.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		no.add_theme_constant_override("line_spacing", -1)
	no.position = area.position
	no.size = area.size
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(no)
	return no


static func caixa_escura(cor: Color = COR_FAIXA) -> StyleBoxFlat:
	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.set_corner_radius_all(3)
	estilo.content_margin_left = 5.0
	estilo.content_margin_right = 5.0
	return estilo


## Faixa escura translucida (barra de recursos, etiquetas).
static func faixa(pai: Node, area: Rect2, cor: Color = COR_FAIXA) -> Panel:
	var no: Panel = placa(pai, area)
	no.add_theme_stylebox_override("panel", caixa_escura(cor))
	return no


static func placa(pai: Node, area: Rect2) -> Panel:
	var no: Panel = Panel.new()
	no.position = area.position
	no.size = area.size
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(no)
	return no


static func botao(pai: Node, texto: String, area: Rect2, destaque: bool = false) -> Button:
	var no: Button = Button.new()
	no.text = texto
	if destaque:
		no.theme_type_variation = VARIACAO_CTA
	no.position = area.position
	no.size = area.size
	pai.add_child(no)
	return no


## Texto escuro e sem contorno no botao de destaque (amarelo): texto claro sobre amarelo nao se le no celular. O botao
## desligado (cinza) segue com o texto do tema.
static func texto_escuro(no: Button) -> void:
	for cor: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		no.add_theme_color_override(cor, COR_CONTORNO)
	no.add_theme_constant_override("outline_size", 0)


## Botao invisivel sobre um desenho: so o contorno aparece, no foco (teclado/controle) e sob o mouse.
static func alvo(pai: Node, area: Rect2) -> Button:
	var no: Button = Button.new()
	no.position = area.position
	no.size = area.size
	var vazio: StyleBoxEmpty = StyleBoxEmpty.new()
	for estado: String in ["normal", "pressed", "disabled"]:
		no.add_theme_stylebox_override(estado, vazio)
	var contorno: StyleBoxFlat = StyleBoxFlat.new()
	contorno.draw_center = false
	contorno.border_color = COR_DESTAQUE
	contorno.set_border_width_all(1)
	contorno.set_corner_radius_all(4)
	no.add_theme_stylebox_override("focus", contorno)
	no.add_theme_stylebox_override("hover", contorno)
	pai.add_child(no)
	return no
