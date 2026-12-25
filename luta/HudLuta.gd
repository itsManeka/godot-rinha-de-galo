class_name HudLuta
extends Control

## HUD da luta: a placa de cada galo (jogador à esquerda, rival à direita) e o cartão do tutorial. O que o jogador
## precisa ler durante a luta: quão perto cada galo está de voar (tontura) e se ele pode agir (fôlego). A cor da
## tontura sobe em degraus (verde, amarelo, vermelho).

const ROTULO_JOGADOR: String = "VOCÊ"
## Racas cujo nome nao cabe na placa da luta.
const NOMES_NA_PLACA: Dictionary = {"Gigante Negro de Jersey": "Gigante Negro"}
const ROTULO_ADVERSARIO: String = "RIVAL"
const COR_CALMA: Color = Color("6cc850")
const COR_ALERTA: Color = Color("ffd23a")
const COR_PERIGO: Color = Color("e5482f")
const TONTURA_ALERTA: float = 50.0
## Tontura que enche a barra inteira (o número segue subindo).
const TONTURA_BARRA_CHEIA: float = 150.0
const CAMINHO_GARRA_TRILHO: String = "res://assets/hud_luta/garra_trilho.png"
const CAMINHO_GARRA_CHEIO: String = "res://assets/hud_luta/garra_cheio.png"
const CAMINHO_ICONE_CANTO: String = "res://assets/hud_luta/ic_canto_12.png"
const CAMINHO_CADEADO: String = "res://assets/hud_luta/ic_cadeado_12.png"
const TEXTO_RACHADA: String = "CANTO RACHADO"
## Logo abaixo da placa do jogador (a placa tem `PlacaLutador.ALTURA`), com um vao de 2 px.
const GARRA_Y: float = PlacaLutador.ALTURA + 2.0
## Linha da Garra no mesmo desenho das barras da placa: icone na coluna do icone (x 35), barra na coluna da barra (x 49).
const ICONE_X: float = 35.0
const GARRA_X: float = 49.0
const GARRA_LARGURA: float = 72.0
const GARRA_ALTURA: float = 6.0
## Meio ciclo do pulso do icone do Canto (s): sobe e desce em `2 x PULSO_METADE`.
const PULSO_METADE: float = 0.45
var garra_rachada: Control = null
var _garra_moldura: Control = null
var _garra_cheio: NinePatchRect = null
var _garra_largura: float = 0.0
var _canto_icone: TextureRect = null
var _fase_canto: float = 0.0
var _pulso_canto: Tween = null

var jogador: Lutador = null
var adversario: Lutador = null

var placa_jogador: PlacaLutador = null
var placa_rival: PlacaLutador = null
var cartao: CartaoTutorial = null
## Medidor da regra `torcida`; null fora dela.
var torcida: MedidorTorcida = null
var _relogio: Rect2 = Rect2()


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
	_montar_garra()
	if jogador.canto_rachado:
		_montar_garra_rachada()
	atualizar()


## Conexao rachada: a barra de Garra aparece apagada, partida ao meio, com o cadeado e "RACHADA".
func _montar_garra_rachada() -> void:
	if garra_rachada != null:
		return
	var trilho: Texture2D = load(CAMINHO_GARRA_TRILHO) as Texture2D
	var cadeado: Texture2D = load(CAMINHO_CADEADO) as Texture2D
	if trilho == null or cadeado == null:
		return
	garra_rachada = Control.new()
	garra_rachada.name = "GarraRachada"
	garra_rachada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa_jogador.add_child(garra_rachada)
	var fundo: NinePatchRect = _faixa_de_garra(trilho, Vector2(GARRA_LARGURA, GARRA_ALTURA))
	fundo.position = Vector2(GARRA_X, GARRA_Y + 3.0)
	garra_rachada.add_child(fundo)
	var icone: TextureRect = TextureRect.new()
	icone.texture = cadeado
	icone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icone.position = Vector2(ICONE_X, GARRA_Y)
	garra_rachada.add_child(icone)
	var rotulo: Label = Label.new()
	rotulo.name = "Rotulo"
	rotulo.text = TEXTO_RACHADA
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.add_theme_font_size_override("font_size", PlacaLutador.TAMANHO_FONTE)
	rotulo.add_theme_color_override("font_color", PlacaLutador.COR_SEM_FOLEGO)
	rotulo.add_theme_color_override("font_outline_color", PlacaLutador.COR_CONTORNO)
	rotulo.add_theme_constant_override("outline_size", 3)
	rotulo.position = Vector2(GARRA_X + 3.0, GARRA_Y + GARRA_ALTURA + 3.0)
	garra_rachada.add_child(rotulo)
	var rachadura: Line2D = Line2D.new()
	rachadura.name = "Rachadura"
	rachadura.width = 2.0
	rachadura.default_color = PlacaLutador.COR_SEM_FOLEGO
	var meio: float = GARRA_X + GARRA_LARGURA / 2.0
	rachadura.points = PackedVector2Array([
		Vector2(meio + 2.0, GARRA_Y), Vector2(meio - 3.0, GARRA_Y + 5.0),
		Vector2(meio + 3.0, GARRA_Y + 8.0), Vector2(meio - 2.0, GARRA_Y + 12.0),
	])
	garra_rachada.add_child(rachadura)


## Barra de Garra sob a placa do jogador: so existe com a Garra liberada (Conexao 3 ou mais). Enche da esquerda
## para a direita; as pecas sao as da esteira (`assets/hud_luta/garra_*.png`).
func _montar_garra() -> void:
	if _garra_moldura != null or not jogador.garra_ativa:
		return
	var trilho: Texture2D = load(CAMINHO_GARRA_TRILHO) as Texture2D
	var cheio: Texture2D = load(CAMINHO_GARRA_CHEIO) as Texture2D
	if trilho == null or cheio == null:
		return
	_garra_largura = GARRA_LARGURA
	var origem: Vector2 = Vector2(GARRA_X, GARRA_Y + 3.0)
	var tamanho: Vector2 = Vector2(GARRA_LARGURA, GARRA_ALTURA)
	var fundo: NinePatchRect = _faixa_de_garra(trilho, tamanho)
	fundo.position = origem
	placa_jogador.add_child(fundo)
	_garra_moldura = Control.new()
	_garra_moldura.clip_contents = true
	_garra_moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_garra_moldura.position = origem
	_garra_moldura.size = tamanho
	placa_jogador.add_child(_garra_moldura)
	_garra_cheio = _faixa_de_garra(cheio, tamanho)
	_garra_moldura.add_child(_garra_cheio)
	_garra_moldura.visible = false
	_montar_icone_canto()


## Peca de 9 fatias da esteira (margem 2) esticada no tamanho da barra: a mesma das barras de tontura e folego.
static func _faixa_de_garra(textura: Texture2D, tamanho: Vector2) -> NinePatchRect:
	var faixa: NinePatchRect = NinePatchRect.new()
	faixa.texture = textura
	faixa.patch_margin_left = 2
	faixa.patch_margin_right = 2
	faixa.patch_margin_top = 2
	faixa.patch_margin_bottom = 2
	faixa.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faixa.size = tamanho
	return faixa


## Icone do Canto ao lado da barra: apagado sem poder cantar, pulsando quando pode (tween em laco).
func _montar_icone_canto() -> void:
	if _canto_icone != null:
		return
	var icone: Texture2D = load(CAMINHO_ICONE_CANTO) as Texture2D
	if icone == null:
		return
	_canto_icone = TextureRect.new()
	_canto_icone.texture = icone
	_canto_icone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canto_icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canto_icone.size = icone.get_size()
	_canto_icone.position = Vector2(ICONE_X, GARRA_Y)
	placa_jogador.add_child(_canto_icone)
	_pulso_canto = create_tween().set_loops()
	_pulso_canto.tween_method(_ao_pulsar_canto, 0.0, 1.0, PULSO_METADE)
	_pulso_canto.tween_method(_ao_pulsar_canto, 1.0, 0.0, PULSO_METADE)


func _ao_pulsar_canto(fase: float) -> void:
	_fase_canto = fase
	_mostrar_canto()


func _mostrar_canto() -> void:
	if _canto_icone == null or jogador == null:
		return
	_canto_icone.modulate = ApresentacaoCanto.cor_do_canto(jogador.pode_cantar(), _fase_canto)


func _mostrar_garra() -> void:
	if _garra_moldura == null:
		return
	var fracao: float = clampf(jogador.garra / Canto.GARRA_MAXIMA, 0.0, 1.0)
	_garra_moldura.size.x = roundf(_garra_largura * fracao)
	_garra_moldura.visible = fracao > 0.0


## Posições (no espaço deste nó) das duas placas e do cartão. `do_relogio` e a area do relogio: o medidor da torcida
## fica centrado logo abaixo dele.
func posicionar(do_jogador: Vector2, do_rival: Vector2, do_cartao: Vector2, do_relogio: Rect2 = Rect2()) -> void:
	placa_jogador.position = do_jogador
	placa_rival.position = do_rival
	cartao.position = do_cartao
	_relogio = do_relogio
	_posicionar_torcida()


## Regra `torcida`: monta o medidor (uma vez).
func mostrar_torcida(apoio: ApoioDaTorcida) -> void:
	if torcida != null:
		return
	torcida = MedidorTorcida.new()
	add_child(torcida)
	torcida.ligar(apoio)
	_posicionar_torcida()


func _posicionar_torcida() -> void:
	if torcida == null or not _relogio.has_area():
		return
	# Ao lado do relogio, na linha das placas: abaixo dele cobria o telao do ringue da praca
	torcida.position = Vector2(_relogio.position.x - MedidorTorcida.LARGURA - 4.0, _relogio.position.y).round()


## Nome na placa do rival: o dono do galo na campanha, o campeão no Rei dos Galos, a raça na rua.
static func nome_do_adversario(tipo: Variant, luta: LutaDef, campeao: Variant, galo: Galo) -> String:
	if tipo == Global.tipo_luta.CAMPANHA and luta != null:
		return luta.adversario if luta.nome_curto == "" else luta.nome_curto
	if tipo == Global.tipo_luta.REI_DOS_GALOS and campeao != null:
		return str(campeao)
	if galo == null:
		return ROTULO_ADVERSARIO
	return str(NOMES_NA_PLACA.get(galo.raca, galo.raca))


func _process(delta: float) -> void:
	atualizar()
	placa_jogador.passar(delta)


func atualizar() -> void:
	if jogador == null or adversario == null:
		return
	_mostrar(placa_jogador, jogador)
	_mostrar(placa_rival, adversario)
	# So a tontura do rival se esconde (escuro, sem cabeca): a do proprio galo quem joga sente
	if adversario.tontura_oculta():
		placa_rival.mostrar_tontura_oculta()
	_mostrar_garra()
	_mostrar_canto()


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
