class_name CartaoTutorial
extends Control

## Cartão `tut_*` da esteira com o texto do passo escrito pelo jogo na `area_texto` do manifesto.

const COR_TEXTO: Color = Color("fffdf5")
const COR_CONTORNO: Color = Color("26100c")
const TAMANHO_FONTE: int = 10
const PRIMEIRO: String = "tut_golpe.png"

var arte: TextureRect = null
var texto: Label = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = ManifestoArte.ponto(ManifestoArte.peca(ManifestoArte.HUD, PRIMEIRO)["tamanho"] as Array)
	arte = TextureRect.new()
	arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arte.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(arte)
	texto = Label.new()
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Sem quebra automática (os textos trazem a sua): com ela o rótulo mede a altura com largura zero, cresce além da
	# área e o texto centrado sai do cartão
	texto.add_theme_font_size_override("font_size", TAMANHO_FONTE)
	texto.add_theme_color_override("font_color", COR_TEXTO)
	texto.add_theme_color_override("font_outline_color", COR_CONTORNO)
	texto.add_theme_constant_override("outline_size", 2)
	texto.add_theme_constant_override("line_spacing", 0)
	add_child(texto)
	visible = false


## Mostra o cartão do passo; no fim do tutorial, esconde.
func mostrar(passo: TutorialLuta.Passo) -> void:
	visible = TutorialLuta.CARTOES.has(passo)
	if not visible:
		return
	var cartao: Array = TutorialLuta.CARTOES[passo]
	var arquivo: String = str(cartao[0]) + ".png"
	arte.texture = ManifestoArte.textura(ManifestoArte.HUD, arquivo)
	var area: Rect2 = ManifestoArte.retangulo(ManifestoArte.peca(ManifestoArte.HUD, arquivo)["area_texto"] as Array)
	texto.text = str(cartao[1])
	texto.position = area.position
	texto.size = area.size
