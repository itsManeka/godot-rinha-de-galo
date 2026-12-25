class_name FichaVinculo
extends Control

## Cartao de corte de cena do reparo da Conexao (fim da Estrada Velha): o marco rachado do Vinculo recebe um remendo
## dourado e a Garra e o Canto voltam. So visual: quem avanca e o `Dialogo`.

const FAIXA: Rect2 = Rect2(-140.0, 52.0, 760.0, 170.0)
const CARTAO: Rect2 = Rect2(96.0, 62.0, 288.0, 150.0)
const ENTRADA: float = 0.35
const TEXTO_TITULO: String = "VÍNCULO"
const TEXTO_SUBTITULO: String = "A Conexão foi refeita"
const TEXTO_VOLTOU: String = "A Garra e o Canto voltaram."
const TEXTO_DICA: String = "toque para continuar"
const COR_OURO: Color = Color("ffd23a")
const COR_FUNDO_MARCO: Color = Color("5a3424")
## Marco partido ao meio e o desenho da rachadura, em px dentro do cartao.
const MARCO: Rect2 = Rect2(104.0, 48.0, 80.0, 62.0)
const RACHADURA: Array[Vector2] = [
	Vector2(146.0, 46.0), Vector2(137.0, 62.0), Vector2(150.0, 76.0), Vector2(138.0, 92.0), Vector2(146.0, 112.0),
]

var cartao: Control = null
var remendo: Line2D = null


func _init() -> void:
	name = "FichaVinculo"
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
	var titulo: Label = PecasUI.rotulo_placa(cartao, TEXTO_TITULO, Rect2(0.0, 7.0, CARTAO.size.x, 22.0))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	var subtitulo: Label = PecasUI.rotulo_placa(cartao, TEXTO_SUBTITULO, Rect2(0.0, 29.0, CARTAO.size.x, 14.0))
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	PecasUI.faixa(cartao, MARCO, COR_FUNDO_MARCO)
	var pontos: PackedVector2Array = PackedVector2Array(RACHADURA)
	_traco(pontos, 9.0, PecasUI.COR_CONTORNO)
	remendo = _traco(pontos, 5.0, COR_OURO)
	# Pontos do remendo atravessando a rachadura
	for i: int in pontos.size() - 1:
		var meio: Vector2 = (pontos[i] + pontos[i + 1]) / 2.0
		_traco(PackedVector2Array([meio - Vector2(9.0, 0.0), meio + Vector2(9.0, 0.0)]), 2.0, COR_OURO)
	var voltou: Label = PecasUI.rotulo_placa(cartao, TEXTO_VOLTOU, Rect2(0.0, 114.0, CARTAO.size.x, 14.0))
	voltou.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var dica: Label = PecasUI.rotulo_placa(cartao, TEXTO_DICA, Rect2(0.0, 130.0, CARTAO.size.x, 14.0))
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.modulate = Color(1.0, 1.0, 1.0, 0.6)
	if is_inside_tree():
		cartao.position.x = -CARTAO.size.x
		var entrada: Tween = cartao.create_tween()
		entrada.tween_property(cartao, "position:x", CARTAO.position.x, ENTRADA).set_trans(Tween.TRANS_BACK)


func _traco(pontos: PackedVector2Array, largura: float, cor: Color) -> Line2D:
	var linha: Line2D = Line2D.new()
	linha.points = pontos
	linha.width = largura
	linha.default_color = cor
	cartao.add_child(linha)
	return linha
