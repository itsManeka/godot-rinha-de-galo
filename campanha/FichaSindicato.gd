class_name FichaSindicato
extends Control

## A ficha do Sindicato Galactico: cartao de corte de cena com a letra da Classe, o numero 13 e o carimbo. A faixa
## escura atravessa a tela e o cartao entra pela lateral. So visual: quem avanca e o `Dialogo`.

const FAIXA: Rect2 = Rect2(-140.0, 52.0, 760.0, 170.0)
const CARTAO: Rect2 = Rect2(96.0, 62.0, 288.0, 150.0)
const ENTRADA: float = 0.35
const TEXTO_TITULO: String = "SINDICATO GALÁCTICO"
const TEXTO_SUBTITULO: String = "Ficha de lutador"
const TEXTO_CARIMBO: String = "REGISTRADO"
const TEXTO_DICA: String = "toque para continuar"

var classe: int = Classe.DELTA
var cartao: Control = null
var rotulo_letra: Label = null
var rotulo_classe: Label = null
var rotulo_numero: Label = null


func _init(da_classe: int = Classe.DELTA) -> void:
	classe = clampi(da_classe, Classe.ZERO, Classe.ALPHA)
	name = "FichaSindicato"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	PecasUI.faixa(self, FAIXA, Color(0.06, 0.02, 0.03, 0.86))
	cartao = Control.new()
	cartao.name = "Cartao"
	cartao.position = CARTAO.position
	cartao.size = CARTAO.size
	cartao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cartao)
	PecasUI.placa(cartao, Rect2(Vector2.ZERO, CARTAO.size))
	var titulo: Label = PecasUI.rotulo_placa(cartao, TEXTO_TITULO, Rect2(0.0, 8.0, CARTAO.size.x, 22.0))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	var subtitulo: Label = PecasUI.rotulo_placa(cartao, TEXTO_SUBTITULO, Rect2(0.0, 30.0, CARTAO.size.x, 14.0))
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	PecasUI.faixa(cartao, Rect2(16.0, 50.0, 70.0, 70.0), Color("26100c"))
	rotulo_letra = PecasUI.rotulo(cartao, Classe.LETRAS[classe], Rect2(16.0, 50.0, 70.0, 70.0), HORIZONTAL_ALIGNMENT_CENTER)
	rotulo_letra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo_letra.add_theme_font_size_override("font_size", 50)
	rotulo_letra.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)
	# O delta da fonte vira um borrao neste tamanho: e desenhado como triangulo
	if classe == Classe.DELTA:
		rotulo_letra.visible = false
		var delta: Line2D = Line2D.new()
		delta.name = "Delta"
		delta.points = PackedVector2Array([Vector2(51.0, 63.0), Vector2(72.0, 107.0), Vector2(30.0, 107.0)])
		delta.closed = true
		delta.width = 6.0
		delta.default_color = PecasUI.COR_DESTAQUE
		cartao.add_child(delta)
	rotulo_classe = PecasUI.rotulo_placa(cartao, "Classe %s" % Classe.NOMES[classe], Rect2(100.0, 54.0, 176.0, 22.0))
	rotulo_classe.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	rotulo_numero = PecasUI.rotulo_placa(cartao, "Nº %d" % Classe.NUMERO_DA_FICHA, Rect2(100.0, 78.0, 176.0, 30.0))
	rotulo_numero.add_theme_font_size_override("font_size", 30)
	var carimbo: Label = PecasUI.rotulo(cartao, TEXTO_CARIMBO, Rect2(170.0, 112.0, 100.0, 18.0), HORIZONTAL_ALIGNMENT_CENTER)
	carimbo.name = "Carimbo"
	carimbo.add_theme_stylebox_override("normal", PecasUI.caixa_escura(PecasUI.COR_ALERTA))
	carimbo.pivot_offset = Vector2(50.0, 9.0)
	carimbo.rotation = -0.12
	var dica: Label = PecasUI.rotulo_placa(cartao, TEXTO_DICA, Rect2(16.0, 130.0, 140.0, 14.0))
	dica.modulate = Color(1.0, 1.0, 1.0, 0.6)
	if is_inside_tree():
		cartao.position.x = -CARTAO.size.x
		var entrada: Tween = cartao.create_tween()
		entrada.tween_property(cartao, "position:x", CARTAO.position.x, ENTRADA).set_trans(Tween.TRANS_BACK)
