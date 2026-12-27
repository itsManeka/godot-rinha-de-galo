class_name ControlesToque
extends Control

## Controles de toque da luta (ADR 0007): stick virtual, botao de ataque (segurar carrega o golpe) e botao de esquiva (no
## retangulo `slot` de `ControlesToqueConfig`, reservado para ele).
## O VirtualJoystick e o TouchScreenButton nativos rastreiam o dedo, o multitoque e o modo do stick, mas escrevem so
## nas acoes PRIVADAS `toque_*` (fora das `ui_*`). Este script le o vetor delas, quantiza em 8 setores com histerese
## (`StickDirecao`) e so pressiona/solta `ui_*`, `ataque` e `esquiva` quando o teclado ou o controle fisico nao as seguram (d7).
## Visibilidade (ADR 0012): dispositivo de toque ou flag de debug mostram desde a abertura da luta; o toque real visto em `_input`
## segue valendo para o aparelho que nao se declara de toque; nunca `TOUCHSCREEN_ONLY` (o motor diz "ha tela de toque" com o mouse emulado). Tamanhos e posicoes vem de `ControlesToqueConfig`.

const ACAO_ESQUERDA: String = "toque_esquerda"
const ACAO_DIREITA: String = "toque_direita"
const ACAO_CIMA: String = "toque_cima"
const ACAO_BAIXO: String = "toque_baixo"
const ACAO_ATAQUE_TOQUE: String = "toque_ataque"
## Acao privada da esquiva: registrada em runtime (`_registrar_acao_privada`), sem tecla.
const ACAO_ESQUIVA_TOQUE: String = "toque_esquiva"
## Canto (botao acima do ataque, so com a Garra cheia): acao privada e a acao de jogo que ela pressiona.
const ACAO_CANTO_TOQUE: String = "toque_canto"
const ACAO_CANTO: String = "canto"
const CAMINHO_ICONE_CANTO: String = "res://assets/hud_luta/ic_canto_16.png"
const ESCALA_ICONE_CANTO: int = 2

const UI_ESQUERDA: String = "ui_left"
const UI_DIREITA: String = "ui_right"
const UI_CIMA: String = "ui_up"
const UI_BAIXO: String = "ui_down"
const ACAO_ATAQUE: String = "ataque"
const ACAO_ESQUIVA: String = "esquiva"
## Tinta (`self_modulate`) dos botoes: normal, acao indisponivel e carga cheia. A opacidade segue no `modulate`.
const TINTA_NORMAL: Color = Color(1.0, 1.0, 1.0, 1.0)
const TINTA_APAGADA: Color = Color(0.42, 0.42, 0.48, 0.7)
const TINTA_CARGA_CHEIA: Color = Color(1.0, 0.86, 0.3, 1.0)
## As 6 acoes que a camada de toque pode pressionar (ADR 0007 d7).
const ACOES_JOGO: Array[String] = [UI_ESQUERDA, UI_DIREITA, UI_CIMA, UI_BAIXO, ACAO_ATAQUE, ACAO_ESQUIVA]
const ACOES_PRIVADAS: Array[String] = [
	ACAO_ESQUERDA, ACAO_DIREITA, ACAO_CIMA, ACAO_BAIXO, ACAO_ATAQUE_TOQUE, ACAO_ESQUIVA_TOQUE
]

## Nome do parametro de debug: web `?toque=1`, nativo `-- --toque`. So build debug (ADR 0007 d9).
const PARAM_DEBUG: String = "toque"
## Posicao da base do stick dentro da zona dele (centro).
const DESLOCAMENTO_INICIAL_STICK: Vector2 = Vector2(0.5, 0.5)

## Um toque real visto numa luta vale para as seguintes da mesma sessao (cada luta instancia a cena de novo).
static var _toque_real_na_sessao: bool = false

## Fontes injetaveis (teste): `func() -> bool`. Vazias, valem `ler_flag_debug` e `dispositivo_de_toque`.
var fonte_flag_debug: Callable = Callable()
var fonte_dispositivo_toque: Callable = Callable()
## Fonte da metrica `{dpr, fator}` lida no `_ready`; vazia, vale `ControlesToqueConfig.metrica_atual`. Depois do `_ready` quem
## manda a metrica e quem chama `aplicar_layout` (o Ringue le o ambiente 1x por mudanca de janela, nunca por frame).
var fonte_metrica: Callable = Callable()

var canhoto: bool = ControlesToqueConfig.CANHOTO_PADRAO
var modo: ControlesToqueConfig.ModoStick = ControlesToqueConfig.MODO_PADRAO
## Opacidade dos controles (0.0 = invisiveis, 1.0 = opacos), aplicada por `modulate` dos nos: a textura nao muda e o
## toque segue funcionando com 0.0. So o mecanismo; opcao salva e menu sao da f684.
var opacidade: float = ControlesToqueAparencia.OPACIDADE_PADRAO:
	set(valor):
		opacidade = clampf(valor, 0.0, 1.0)
		_aplicar_opacidade()

var _insets: Dictionary = SafeArea.zerados()
var _metrica: Dictionary = ControlesToqueConfig.METRICA_REFERENCIA
var _ativo: bool = true
var _setor: int = StickDirecao.PARADO
## Acoes pressionadas por esta camada (e nao pelo teclado): so essas ela solta.
var _nossas: Dictionary = {}
## Toque no ataque ainda nao visto por um tick de physics (consumida em `_physics_process`).
var _ataque_pendente: bool = false
## Mesma trava para a esquiva.
var _esquiva_pendente: bool = false
## Galo do jogador: os botoes mostram o que ele pode fazer agora (`acompanhar`).
var _galo: Lutador = null
## Toque no Canto ainda nao visto por um tick de physics (mesma trava do ataque).
var _canto_pendente: bool = false
var botao_canto: TouchScreenButton = null
var fundo_canto: Panel = null
## Pulso do botao do Canto (tween em laco): fase 0..1 lida em `_process` (cor, so apresentacao).
var _fase_canto: float = 0.0
var _pulso_canto: Tween = null
const PULSO_METADE_CANTO: float = 0.45

@onready var stick: VirtualJoystick = $Stick
@onready var botao_ataque: TouchScreenButton = $Ataque
@onready var fundo_ataque: Panel = $AtaqueFundo
@onready var botao_esquiva: TouchScreenButton = $Esquiva
@onready var fundo_esquiva: Panel = $EsquivaFundo


## Pontos de toque que o navegador declara (`navigator.maxTouchPoints`). O `JavaScriptBridge.eval` devolve `int`/`float` (ou
## `bool`), e comparar Variant numerico com `== true` e erro de runtime no GDScript: decide-se por tipo. Null/outro tipo = false.
static func decide_toque_web(bruto: Variant) -> bool:
	if bruto is bool:
		return bruto
	if bruto is int or bruto is float:
		return float(bruto) > 0.0
	return false


## Valor bruto do parametro de debug vira bool: ausente, vazio de build debug ou release -> false; `0` -> false.
static func decide_flag(bruto: Variant, is_debug: bool) -> bool:
	if not is_debug or bruto == null:
		return false
	return not (bruto is String and bruto == "0")


## Le o parametro `toque`. Release: false. Web debug: query string. Nativo debug: argumento de usuario (`-- --toque`).
static func ler_flag_debug() -> bool:
	var is_debug: bool = OS.is_debug_build()
	if not is_debug:
		return false
	var bruto: Variant = null
	if OS.has_feature("web"):
		bruto = JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('%s')" % PARAM_DEBUG, true)
	else:
		bruto = DebugArgs.fonte(false, true, OS.get_cmdline_user_args(), PARAM_DEBUG)
	return decide_flag(bruto, is_debug)


## Dispositivo com tela de toque (ADR 0012, supera o §9 do ADR 0007): os controles e a pausa aparecem desde a abertura da luta.
## `DisplayServer.is_touchscreen_available` sozinho nao serve: e true com o mouse emulado (`emulate_touch_from_mouse`), entao o
## desktop o ganharia. Web: o navegador declara os pontos de toque (`navigator.maxTouchPoints`); nativo: so mobile com tela de
## toque. Teclado e controle fisico em desktop seguem sem controles. Quem quiser outra fonte injeta a sua.
static func dispositivo_de_toque() -> bool:
	if OS.has_feature("web"):
		return decide_toque_web(JavaScriptBridge.eval("navigator.maxTouchPoints || 0", true))
	return OS.has_feature("mobile") and DisplayServer.is_touchscreen_available()


## Esquece o toque real visto na sessao (teste).
static func esquecer_toque_real() -> void:
	_toque_real_na_sessao = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = ControlesToqueConfig.logico()
	if not fonte_flag_debug.is_valid():
		fonte_flag_debug = ler_flag_debug
	if not fonte_dispositivo_toque.is_valid():
		fonte_dispositivo_toque = dispositivo_de_toque
	if not fonte_metrica.is_valid():
		fonte_metrica = ControlesToqueConfig.metrica_atual
	_metrica = fonte_metrica.call()
	ControlesToqueAparencia.pre_aquecer()
	for fundo: Panel in [fundo_ataque, fundo_esquiva]:
		fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fundo.texture_filter = ControlesToqueAparencia.FILTRO
	_registrar_acao_privada(ACAO_ESQUIVA_TOQUE)
	_registrar_acao_privada(ACAO_CANTO_TOQUE)
	_aplicar_opacidade()
	_mostrar_ataque(false)
	_mostrar_esquiva(false)
	_configurar_stick()
	_configurar_ataque()
	_configurar_esquiva()
	_montar_canto()
	aplicar_layout(_insets, canhoto)
	_atualizar_visibilidade()


## Todas as propriedades do stick e do botao saem de `ControlesToqueConfig` (nenhum default nativo vale).
func _configurar_stick() -> void:
	stick.joystick_mode = (
		VirtualJoystick.JOYSTICK_FIXED if modo == ControlesToqueConfig.ModoStick.FIXO else VirtualJoystick.JOYSTICK_DYNAMIC
	)
	_medidas_stick()
	stick.deadzone_ratio = ControlesToqueConfig.DEADZONE_RATIO
	stick.initial_offset_ratio = DESLOCAMENTO_INICIAL_STICK
	stick.visibility_mode = VirtualJoystick.VISIBILITY_ALWAYS
	stick.action_left = ACAO_ESQUERDA
	stick.action_right = ACAO_DIREITA
	stick.action_up = ACAO_CIMA
	stick.action_down = ACAO_BAIXO
	stick.texture_filter = ControlesToqueAparencia.FILTRO
	var pecas: Dictionary = {
		"normal_joystick": ControlesToqueAparencia.Peca.BASE_NORMAL,
		"pressed_joystick": ControlesToqueAparencia.Peca.BASE_PRESSIONADA,
		"normal_tip": ControlesToqueAparencia.Peca.PONTA_NORMAL,
		"pressed_tip": ControlesToqueAparencia.Peca.PONTA_PRESSIONADA,
	}
	for estilo: String in pecas:
		var peca: ControlesToqueAparencia.Peca = pecas[estilo]
		stick.add_theme_stylebox_override(estilo, ControlesToqueAparencia.caixa(ControlesToqueAparencia.textura(peca)))


## Tamanho do stick, da ponta e da zona de clamp pela metrica corrente (em dp; refeito a cada `aplicar_layout`).
func _medidas_stick() -> void:
	var lado: float = ControlesToqueConfig.stick_px(_metrica)
	stick.joystick_size = lado
	stick.tip_size = ControlesToqueConfig.tip_px(_metrica)
	stick.clampzone_ratio = ControlesToqueConfig.clamp_px(_metrica) / lado


func _configurar_ataque() -> void:
	_configurar_botao(botao_ataque, ACAO_ATAQUE_TOQUE, ControlesToqueConfig.ataque_px(_metrica))
	botao_ataque.pressed.connect(_ao_apertar_ataque)
	botao_ataque.released.connect(_mostrar_ataque.bind(false))


func _configurar_esquiva() -> void:
	_configurar_botao(botao_esquiva, ACAO_ESQUIVA_TOQUE, ControlesToqueConfig.slot_px(_metrica))
	botao_esquiva.pressed.connect(_ao_apertar_esquiva)
	botao_esquiva.released.connect(_mostrar_esquiva.bind(false))


## Botao do Canto: a mesma peca do ataque (mesmo tamanho), com o icone da esteira ampliado em escala inteira. Nasce
## escondido; `_process` mostra com a Garra cheia.
func _montar_canto() -> void:
	fundo_canto = Panel.new()
	fundo_canto.name = "CantoFundo"
	fundo_canto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo_canto.texture_filter = ControlesToqueAparencia.FILTRO
	fundo_canto.add_theme_stylebox_override(
		"panel", ControlesToqueAparencia.caixa(ControlesToqueAparencia.textura(ControlesToqueAparencia.Peca.ATAQUE_NORMAL))
	)
	add_child(fundo_canto)
	var icone: Texture2D = load(CAMINHO_ICONE_CANTO) as Texture2D
	if icone != null:
		var figura: TextureRect = TextureRect.new()
		figura.texture = icone
		figura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		figura.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Centro da peca em qualquer tamanho (o layout muda o tamanho depois): ancora no meio, offset simetrico
		var meio: Vector2 = icone.get_size() * ESCALA_ICONE_CANTO / 2.0
		figura.anchor_left = 0.5
		figura.anchor_top = 0.5
		figura.anchor_right = 0.5
		figura.anchor_bottom = 0.5
		figura.offset_left = -meio.x
		figura.offset_top = -meio.y
		figura.offset_right = meio.x
		figura.offset_bottom = meio.y
		fundo_canto.add_child(figura)
	# Filho do painel do Canto (e nao do controle): o contrato dos controles conta so os dois botoes diretos
	botao_canto = TouchScreenButton.new()
	botao_canto.name = "Canto"
	fundo_canto.add_child(botao_canto)
	_configurar_botao(botao_canto, ACAO_CANTO_TOQUE, ControlesToqueConfig.ataque_px(_metrica))
	botao_canto.pressed.connect(_ao_apertar_canto)
	botao_canto.visible = false
	fundo_canto.visible = false
	_pulso_canto = create_tween().set_loops()
	_pulso_canto.tween_method(_ao_pulsar_canto, 0.0, 1.0, PULSO_METADE_CANTO)
	_pulso_canto.tween_method(_ao_pulsar_canto, 1.0, 0.0, PULSO_METADE_CANTO)


func _ao_pulsar_canto(fase: float) -> void:
	_fase_canto = fase


func _ao_apertar_canto() -> void:
	if _ativo:
		_canto_pendente = true


func _configurar_botao(botao: TouchScreenButton, acao: String, lado: float) -> void:
	botao.action = acao
	botao.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
	botao.passby_press = false
	botao.shape_visible = false
	botao.shape_centered = true
	var forma: RectangleShape2D = RectangleShape2D.new()
	forma.size = Vector2(lado, lado)
	botao.shape = forma


static func _registrar_acao_privada(acao: String) -> void:
	if not InputMap.has_action(acao):
		InputMap.add_action(acao)


## Toque no ataque: marca a trava e mostra o botao apertado. A trava garante que um toque mais curto que 1 tick de
## physics ainda pressione `ataque` em um tick (o `Jogador` le `is_action_just_pressed`).
func _ao_apertar_ataque() -> void:
	if _ativo:
		_ataque_pendente = true
	_mostrar_ataque(true)


## Troca a textura do botao de ataque (normal/pressionado). A arte fica no `Panel` (retangulo da T1), nao na textura do
## `TouchScreenButton`: ela desenharia no tamanho cru do PNG e `scale` tambem escalaria a forma tocavel.
func _mostrar_ataque(apertado: bool) -> void:
	if fundo_ataque == null:
		return
	var peca: ControlesToqueAparencia.Peca = (
		ControlesToqueAparencia.Peca.ATAQUE_PRESSIONADO if apertado else ControlesToqueAparencia.Peca.ATAQUE_NORMAL
	)
	fundo_ataque.add_theme_stylebox_override("panel", ControlesToqueAparencia.caixa(ControlesToqueAparencia.textura(peca)))


## Liga os botoes ao galo do jogador: eles apagam quando a acao nao esta disponivel e o de ataque acende com a carga.
func acompanhar(galo: Lutador) -> void:
	_galo = galo


## O botao de esquiva vale agora? So com o galo livre e com folego para pagar.
static func esquiva_disponivel(estado: Lutador.Estado, folego: float, custo: float) -> bool:
	return estado == Lutador.Estado.LIVRE and folego >= custo


## Tinta do botao de ataque: apagado sem folego para a bicada, dourado com a carga cheia, normal no resto.
static func tinta_do_ataque(folego: float, custo_leve: float, fracao_carga: float) -> Color:
	if fracao_carga >= 1.0:
		return TINTA_CARGA_CHEIA
	if fracao_carga > 0.0:
		return TINTA_NORMAL.lerp(TINTA_CARGA_CHEIA, fracao_carga * 0.6)
	return TINTA_NORMAL if folego >= custo_leve else TINTA_APAGADA


func _process(_delta: float) -> void:
	if _galo == null or not is_instance_valid(_galo) or fundo_ataque == null or fundo_esquiva == null:
		return
	var pode_esquivar: bool = esquiva_disponivel(_galo.estado, _galo.folego, _galo.custo_da_esquiva())
	fundo_esquiva.self_modulate = TINTA_NORMAL if pode_esquivar else TINTA_APAGADA
	fundo_ataque.self_modulate = tinta_do_ataque(_galo.folego, _galo.bal.custo_leve, _galo.fracao_carga())
	# Canto: aparece so com a Garra liberada (Conexao 3 ou mais); apagado enquanto `Lutador.pode_cantar` e falso
	var com_garra: bool = _galo.garra_ativa
	fundo_canto.visible = com_garra
	botao_canto.visible = com_garra
	fundo_canto.self_modulate = ApresentacaoCanto.cor_do_canto(_galo.pode_cantar(), _fase_canto)


func _ao_apertar_esquiva() -> void:
	if _ativo:
		_esquiva_pendente = true
	_mostrar_esquiva(true)


func _mostrar_esquiva(apertado: bool) -> void:
	if fundo_esquiva == null:
		return
	var peca: ControlesToqueAparencia.Peca = (
		ControlesToqueAparencia.Peca.ESQUIVA_PRESSIONADA if apertado else ControlesToqueAparencia.Peca.ESQUIVA_NORMAL
	)
	fundo_esquiva.add_theme_stylebox_override("panel", ControlesToqueAparencia.caixa(ControlesToqueAparencia.textura(peca)))


## `modulate` (nunca a textura) dos nos que desenham; o `visible` do conjunto segue em `_atualizar_visibilidade`.
func _aplicar_opacidade() -> void:
	if stick == null:
		return
	stick.modulate = Color(1.0, 1.0, 1.0, opacidade)
	# Os botões são arte opaca da esteira: acompanham a opacidade na mesma proporção, a partir de um padrão mais alto
	for no: CanvasItem in [botao_ataque, fundo_ataque, botao_esquiva, fundo_esquiva]:
		no.modulate = Color(1.0, 1.0, 1.0, ControlesToqueAparencia.alfa_dos_botoes(opacidade))


## Guarda a metrica `{dpr, fator}` (dp -> px logicos) que o proximo `aplicar_layout` usa; quem le o ambiente (o Ringue, 1x por
## mudanca de janela) a entrega aqui. Sem chamada, vale a lida no `_ready`.
func definir_metrica(metrica: Dictionary) -> void:
	_metrica = metrica


## Posiciona stick, ataque e esquiva a partir da area segura (insets logicos medidos da borda da JANELA, ver
## `Ringue.insets_do_hud`), do canhoto e da metrica guardada. Tamanhos em dp: o stick, a forma tocavel do ataque e o slot sao
## refeitos a cada chamada. Recalcula sobre a base: idempotente.
func aplicar_layout(insets: Dictionary, canhoto_ligado: bool) -> void:
	_insets = insets
	canhoto = canhoto_ligado
	var pecas: Dictionary = ControlesToqueConfig.layout_dp(insets, canhoto, _metrica)
	var r_stick: Rect2 = pecas["stick"]
	var r_ataque: Rect2 = pecas["ataque"]
	var r_esquiva: Rect2 = pecas["slot"]
	_medidas_stick()
	(botao_ataque.shape as RectangleShape2D).size = r_ataque.size
	(botao_esquiva.shape as RectangleShape2D).size = r_esquiva.size
	stick.position = r_stick.position
	stick.size = r_stick.size
	fundo_ataque.position = r_ataque.position
	fundo_ataque.size = r_ataque.size
	botao_ataque.position = r_ataque.get_center()
	fundo_esquiva.position = r_esquiva.position
	fundo_esquiva.size = r_esquiva.size
	botao_esquiva.position = r_esquiva.get_center()
	if fundo_canto != null:
		# Empilhado acima da esquiva (ela fica deslocada para o lado do ataque, e o Canto em cima do ataque a cobria), do
		# mesmo tamanho do ataque, centrado na esquiva e separado pela mesma folga do layout
		var lado_canto: float = r_ataque.size.x
		var centro_esquiva: Vector2 = r_esquiva.get_center()
		var r_canto: Rect2 = Rect2(
			Vector2(
				centro_esquiva.x - lado_canto / 2.0,
				r_esquiva.position.y - ControlesToqueConfig.separacao_px(_metrica) - lado_canto
			),
			Vector2(lado_canto, lado_canto)
		)
		(botao_canto.shape as RectangleShape2D).size = r_canto.size
		fundo_canto.position = r_canto.position
		fundo_canto.size = r_canto.size
		# O botao e filho do painel: a posicao e relativa a ele (o centro do painel)
		botao_canto.position = r_canto.size / 2.0


## Aplica as opcoes salvas (modo do stick e canhoto) depois do `_ready`: reconfigura o stick e refaz o layout sobre os insets atuais.
func aplicar_opcoes(novo_modo: ControlesToqueConfig.ModoStick, novo_canhoto: bool) -> void:
	modo = novo_modo
	_configurar_stick()
	aplicar_layout(_insets, novo_canhoto)


## Retangulos reais dos controles `{stick, ataque, slot}` (px logicos), para teste e para a integracao no Ringue.
func rects() -> Dictionary:
	return {
		"stick": Rect2(stick.position, stick.size),
		"ataque": Rect2(fundo_ataque.position, fundo_ataque.size),
		"slot": Rect2(fundo_esquiva.position, fundo_esquiva.size),
	}


func _atualizar_visibilidade() -> void:
	var por_flag: bool = fonte_flag_debug.call()
	var por_dispositivo: bool = fonte_dispositivo_toque.call()
	var vai_aparecer: bool = por_flag or por_dispositivo or _toque_real_na_sessao
	if visible and not vai_aparecer:
		soltar_tudo()
	visible = vai_aparecer


func _input(evento: InputEvent) -> void:
	if not _toque_real_na_sessao and (evento is InputEventScreenTouch or evento is InputEventScreenDrag):
		# O motor marca o toque emulado do mouse com o device de emulacao: clique de mouse nao e toque real.
		if evento.device != InputEvent.DEVICE_ID_EMULATION:
			_toque_real_na_sessao = true
			_atualizar_visibilidade()
	# Tecla ou controle fisico que passa a segurar uma acao que esta camada segurava: a acao deixa de ser nossa (d7).
	if evento is InputEventKey or evento is InputEventJoypadButton or evento is InputEventJoypadMotion:
		for acao: String in ACOES_JOGO:
			if _nossas.get(acao, false) and evento.is_action_pressed(acao):
				_nossas[acao] = false


func _physics_process(_delta: float) -> void:
	if not _ativo:
		return
	var vetor: Vector2 = Vector2(
		Input.get_action_strength(ACAO_DIREITA) - Input.get_action_strength(ACAO_ESQUERDA),
		Input.get_action_strength(ACAO_BAIXO) - Input.get_action_strength(ACAO_CIMA)
	)
	_setor = StickDirecao.setor(vetor, _setor)
	var direcao: Vector2i = StickDirecao.direcao(_setor)
	_aplicar(UI_DIREITA, direcao.x > 0)
	_aplicar(UI_ESQUERDA, direcao.x < 0)
	_aplicar(UI_BAIXO, direcao.y > 0)
	_aplicar(UI_CIMA, direcao.y < 0)
	var quer_ataque: bool = _ataque_pendente or Input.is_action_pressed(ACAO_ATAQUE_TOQUE)
	_ataque_pendente = false
	_aplicar(ACAO_ATAQUE, quer_ataque)
	var quer_esquiva: bool = _esquiva_pendente or Input.is_action_pressed(ACAO_ESQUIVA_TOQUE)
	_esquiva_pendente = false
	_aplicar(ACAO_ESQUIVA, quer_esquiva)
	var quer_canto: bool = _canto_pendente or Input.is_action_pressed(ACAO_CANTO_TOQUE)
	_canto_pendente = false
	_aplicar(ACAO_CANTO, quer_canto)


## Pressiona so se ninguem a segura; solta so o que esta camada pressionou (ADR 0007 d7).
func _aplicar(acao: String, quer: bool) -> void:
	var nossa: bool = _nossas.get(acao, false)
	if quer:
		if not Input.is_action_pressed(acao):
			Input.action_press(acao)
			_nossas[acao] = true
	elif nossa:
		Input.action_release(acao)
		_nossas[acao] = false


## Solta as 6 acoes de jogo que esta camada segura e zera o estado do stick (perda de foco, pausa, fim da luta).
## Acao segurada pelo teclado nao e tocada. Tambem solta as acoes privadas lidas dos nos nativos.
func soltar_tudo() -> void:
	for acao: String in ACOES_JOGO:
		if _nossas.get(acao, false):
			Input.action_release(acao)
		_nossas[acao] = false
	for privada: String in ACOES_PRIVADAS:
		Input.action_release(privada)
	# Canto: fora de `ACOES_JOGO` (as listas de contrato nao mudam); solta a sua acao e a privada dele
	if _nossas.get(ACAO_CANTO, false):
		Input.action_release(ACAO_CANTO)
	_nossas[ACAO_CANTO] = false
	Input.action_release(ACAO_CANTO_TOQUE)
	_canto_pendente = false
	_mostrar_ataque(false)
	_mostrar_esquiva(false)
	_ataque_pendente = false
	_esquiva_pendente = false
	_setor = StickDirecao.PARADO


## Espelha `Jogador.set_terminou`/`Inimigo.set_terminou`: o Ringue chama ao fim da luta; terminada, a camada solta tudo e para.
func set_terminou(terminou: bool) -> void:
	_ativo = not terminou
	if terminou:
		soltar_tudo()


func _notification(que: int) -> void:
	if (
		que == NOTIFICATION_APPLICATION_FOCUS_OUT
		or que == NOTIFICATION_WM_WINDOW_FOCUS_OUT
		or que == NOTIFICATION_PAUSED
	):
		soltar_tudo()
