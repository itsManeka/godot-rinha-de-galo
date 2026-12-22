class_name HudLuta
extends Control

## HUD da luta: a placa de cada galo (jogador à esquerda, rival à direita) e o cartão do tutorial. O que o jogador
## precisa ler durante a luta: quão perto cada galo está de voar (tontura) e se ele pode agir (fôlego). A cor da
## tontura sobe em degraus (verde, amarelo, vermelho).

const ROTULO_JOGADOR: String = "VOCÊ"
const ROTULO_ADVERSARIO: String = "RIVAL"
const COR_CALMA: Color = Color("6cc850")
const COR_ALERTA: Color = Color("ffd23a")
const COR_PERIGO: Color = Color("e5482f")
const TONTURA_ALERTA: float = 50.0
## Tontura que enche a barra inteira (o número segue subindo).
const TONTURA_BARRA_CHEIA: float = 150.0

var jogador: Lutador = null
var adversario: Lutador = null

var placa_jogador: PlacaLutador = null
var placa_rival: PlacaLutador = null
var cartao: CartaoTutorial = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa_jogador = PlacaLutador.new(false)
	placa_jogador.name = "PlacaJogador"
	add_child(placa_jogador)
	placa_rival = PlacaLutador.new(true)
	placa_rival.name = "PlacaRival"
	add_child(placa_rival)
	cartao = CartaoTutorial.new()
	cartao.name = "CartaoTutorial"
	add_child(cartao)


func ligar(galo_jogador: Lutador, galo_adversario: Lutador, nome_adversario: String = ROTULO_ADVERSARIO) -> void:
	jogador = galo_jogador
	adversario = galo_adversario
	placa_jogador.apresentar(ROTULO_JOGADOR, jogador.dados_galo)
	placa_rival.apresentar(nome_adversario, adversario.dados_galo)
	if not jogador.faltou_folego.is_connected(placa_jogador.avisar):
		jogador.faltou_folego.connect(placa_jogador.avisar)
	atualizar()


## Posições (no espaço deste nó) das duas placas e do cartão.
func posicionar(do_jogador: Vector2, do_rival: Vector2, do_cartao: Vector2) -> void:
	placa_jogador.position = do_jogador
	placa_rival.position = do_rival
	cartao.position = do_cartao


## Nome na placa do rival: o dono do galo na campanha, o campeão no Rei dos Galos, a raça na rua.
static func nome_do_adversario(tipo: Variant, luta: LutaDef, campeao: Variant, galo: Galo) -> String:
	if tipo == Global.tipo_luta.CAMPANHA and luta != null:
		return luta.adversario
	if tipo == Global.tipo_luta.REI_DOS_GALOS and campeao != null:
		return str(campeao)
	return galo.raca if galo != null else ROTULO_ADVERSARIO


func _process(delta: float) -> void:
	atualizar()
	placa_jogador.passar(delta)


func atualizar() -> void:
	if jogador == null or adversario == null:
		return
	_mostrar(placa_jogador, jogador)
	_mostrar(placa_rival, adversario)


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


static func fracao_tontura(tontura: float) -> float:
	return clampf(tontura / TONTURA_BARRA_CHEIA, 0.0, 1.0)


func _mostrar(placa: PlacaLutador, galo: Lutador) -> void:
	placa.mostrar_tontura(
		galo.tontura, fracao_tontura(galo.tontura), cor_tontura(galo.tontura, galo.bal.tontura_perigo)
	)
	placa.mostrar_folego(galo.folego / maxf(galo.bal.folego_max, 0.001), galo.folego < galo.bal.custo_leve)
