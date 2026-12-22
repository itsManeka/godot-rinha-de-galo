class_name HudLuta
extends Control

## HUD da luta: tontura % dos dois galos e folego do jogador. Montado por codigo com o tema do jogo (fonte e barra do
## kit de interface). O que o jogador precisa ler durante a luta: quao perto cada galo esta de voar e se ele pode agir.
## A cor da tontura sobe em degraus (texto claro, amarelo, vermelho); a barra de folego pisca quando falta para o golpe.

const LARGURA: float = 220.0
const ALTURA: float = 38.0
const LARGURA_LADO: float = 84.0
const ALTURA_BARRA: float = 8.0
const ROTULO_JOGADOR: String = "VOCÊ"
const ROTULO_ADVERSARIO: String = "RIVAL"
const COR_CALMA: Color = Color("fffdf5")
const COR_ALERTA: Color = Color("f2b632")
const COR_PERIGO: Color = Color("e5482f")
const COR_CONTORNO: Color = Color("26100c")
const COR_SEM_FOLEGO: Color = Color(1.0, 0.45, 0.4, 1.0)
const TONTURA_ALERTA: float = 50.0

var jogador: Lutador = null
var adversario: Lutador = null

var tontura_jogador: Label = null
var tontura_adversario: Label = null
var barra_folego: ProgressBar = null


func _init() -> void:
	size = Vector2(LARGURA, ALTURA)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotulo(ROTULO_JOGADOR, 0.0, HORIZONTAL_ALIGNMENT_LEFT)
	_rotulo(ROTULO_ADVERSARIO, LARGURA - LARGURA_LADO, HORIZONTAL_ALIGNMENT_RIGHT)
	tontura_jogador = _numero(0.0, HORIZONTAL_ALIGNMENT_LEFT)
	tontura_adversario = _numero(LARGURA - LARGURA_LADO, HORIZONTAL_ALIGNMENT_RIGHT)
	barra_folego = ProgressBar.new()
	barra_folego.name = "Folego"
	barra_folego.show_percentage = false
	barra_folego.position = Vector2(0.0, ALTURA - ALTURA_BARRA)
	barra_folego.size = Vector2(LARGURA_LADO, ALTURA_BARRA)
	barra_folego.custom_minimum_size = Vector2(LARGURA_LADO, ALTURA_BARRA)
	barra_folego.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(barra_folego)


func ligar(galo_jogador: Lutador, galo_adversario: Lutador) -> void:
	jogador = galo_jogador
	adversario = galo_adversario
	atualizar()


func _process(_delta: float) -> void:
	atualizar()


func atualizar() -> void:
	if jogador == null or adversario == null:
		return
	_pintar(tontura_jogador, jogador.tontura, jogador.bal.tontura_perigo)
	_pintar(tontura_adversario, adversario.tontura, adversario.bal.tontura_perigo)
	barra_folego.max_value = jogador.bal.folego_max
	barra_folego.value = jogador.folego
	barra_folego.modulate = COR_SEM_FOLEGO if jogador.folego < jogador.bal.custo_leve else Color.WHITE


## Texto da tontura: inteiro com `%`.
static func texto_tontura(tontura: float) -> String:
	return "%d%%" % roundi(tontura)


## Cor da tontura por degrau: calma, alerta (metade do perigo) e perigo.
static func cor_tontura(tontura: float, perigo: float) -> Color:
	if tontura >= perigo:
		return COR_PERIGO
	if tontura >= TONTURA_ALERTA:
		return COR_ALERTA
	return COR_CALMA


func _pintar(rotulo: Label, tontura: float, perigo: float) -> void:
	rotulo.text = texto_tontura(tontura)
	rotulo.add_theme_color_override("font_color", cor_tontura(tontura, perigo))


func _rotulo(texto: String, x: float, alinhamento: HorizontalAlignment) -> Label:
	var rotulo: Label = _label(x, 0.0, 10, alinhamento)
	rotulo.text = texto
	return rotulo


func _numero(x: float, alinhamento: HorizontalAlignment) -> Label:
	var rotulo: Label = _label(x, 8.0, 20, alinhamento)
	rotulo.text = texto_tontura(0.0)
	return rotulo


func _label(x: float, y: float, tamanho_fonte: int, alinhamento: HorizontalAlignment) -> Label:
	var rotulo: Label = Label.new()
	rotulo.position = Vector2(x, y)
	rotulo.size = Vector2(LARGURA_LADO, float(tamanho_fonte) + 4.0)
	rotulo.horizontal_alignment = alinhamento
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.add_theme_font_size_override("font_size", tamanho_fonte)
	rotulo.add_theme_color_override("font_color", COR_CALMA)
	rotulo.add_theme_color_override("font_outline_color", COR_CONTORNO)
	rotulo.add_theme_constant_override("outline_size", 2)
	add_child(rotulo)
	return rotulo
