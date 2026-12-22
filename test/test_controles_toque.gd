extends GutTest

# Cena ControlesToque (f681 T3): visibilidade, soltura de acoes, multitoque e acao do teclado intocada (ADR 0007).
# Toque entra por um SubViewport 320x180 (push_input em coordenadas locais): o viewport raiz do GUT nao entrega
# Input.parse_input_event a Control. Teclado e simulado com Input.action_press / _input direto no no.

const CENA: PackedScene = preload("res://toque/ControlesToque.tscn")
const ACOES_JOGO: Array[String] = ["ui_left", "ui_right", "ui_up", "ui_down", "ataque", "esquiva"]
const PRIVADAS: Array[String] = [
	"toque_esquerda", "toque_direita", "toque_cima", "toque_baixo", "toque_ataque", "toque_esquiva"
]
const QUADROS: int = 3
## Deslocamento do dedo que satura o stick (raio de clamp 6 px com a config atual).
const PUXAO: float = 8.0
const INSETS_ILUSTRACAO: Dictionary = {"esq": 24, "topo": 0, "dir": 24, "base": 12}

var _sub: SubViewport = null
var _cena: ControlesToque = null
var _vistos_na_janela: Array[InputEvent] = []


class FakeRingue:
	extends Node
	var terminou: bool = false
	var controles: ControlesToque = null

	func acabar() -> void:
		terminou = true
		controles.set_terminou(true)


## Conta os ticks de physics em que `ataque` acabou de ser pressionada (o que `Jogador._physics_process` le).
class SondaAtaque:
	extends Node
	var vistos: int = 0

	func _physics_process(_delta: float) -> void:
		if Input.is_action_just_pressed("ataque"):
			vistos += 1


func _monta(
	flag: bool = true,
	dispositivo: bool = false,
	modo: ControlesToqueConfig.ModoStick = ControlesToqueConfig.ModoStick.FLUTUANTE
) -> void:
	ControlesToque.esquecer_toque_real()
	_sub = SubViewport.new()
	_sub.size = Vector2i(320, 180)
	add_child_autofree(_sub)
	_cena = CENA.instantiate() as ControlesToque
	_cena.fonte_flag_debug = func() -> bool: return flag
	_cena.fonte_dispositivo_toque = func() -> bool: return dispositivo
	_cena.modo = modo
	_cena.fonte_metrica = func() -> Dictionary: return ControlesToqueConfig.METRICA_REFERENCIA
	_sub.add_child(_cena)


func _espera() -> void:
	await wait_physics_frames(QUADROS)


func _toque(indice: int, pos: Vector2, apertado: bool, dispositivo: int = 0) -> void:
	var ev: InputEventScreenTouch = InputEventScreenTouch.new()
	ev.device = dispositivo
	ev.index = indice
	ev.position = pos
	ev.pressed = apertado
	_sub.push_input(ev, true)


func _arrasto(indice: int, pos: Vector2, rel: Vector2, dispositivo: int = 0) -> void:
	var ev: InputEventScreenDrag = InputEventScreenDrag.new()
	ev.device = dispositivo
	ev.index = indice
	ev.position = pos
	ev.relative = rel
	_sub.push_input(ev, true)


func _centro_stick() -> Vector2:
	var pecas: Dictionary = _cena.rects()
	var r: Rect2 = pecas["stick"]
	return r.get_center()


func _centro_ataque() -> Vector2:
	var pecas: Dictionary = _cena.rects()
	var r: Rect2 = pecas["ataque"]
	return r.get_center()


func _pressionadas() -> Array[String]:
	var lista: Array[String] = []
	for acao: String in ACOES_JOGO:
		if Input.is_action_pressed(acao):
			lista.append(acao)
	return lista


func _tecla(tecla: Key, apertada: bool) -> InputEventKey:
	var ev: InputEventKey = InputEventKey.new()
	ev.keycode = tecla
	ev.physical_keycode = tecla
	ev.pressed = apertada
	return ev


## Conta os ticks em que `esquiva` acabou de ser pressionada (o que o `ControladorHumano` le).
class SondaEsquiva:
	extends Node
	var vistos: int = 0

	func _physics_process(_delta: float) -> void:
		if Input.is_action_just_pressed("esquiva"):
			vistos += 1


func _centro_esquiva() -> Vector2:
	var pecas: Dictionary = _cena.rects()
	var r: Rect2 = pecas["slot"]
	return r.get_center()


## Stick (dedo 0) puxado para a direita e ataque (dedo 1) apertado.
func _aperta_stick_e_ataque() -> void:
	var cs: Vector2 = _centro_stick()
	_toque(0, cs, true)
	_arrasto(0, cs + Vector2(PUXAO, 0), Vector2(PUXAO, 0))
	_toque(1, _centro_ataque(), true)
	await _espera()


func _ao_ver_na_janela(ev: InputEvent) -> void:
	_vistos_na_janela.append(ev)
	if ev is InputEventScreenTouch or ev is InputEventScreenDrag:
		_sub.push_input(ev, true)


func after_each() -> void:
	ControlesToque.esquecer_toque_real()
	get_tree().paused = false
	for acao: String in ACOES_JOGO:
		Input.action_release(acao)
	for acao: String in PRIVADAS:
		Input.action_release(acao)


func test_C237_toque_real_mostra_os_controles() -> void:
	_monta(false, false)
	assert_false(_cena.visible, "sem toque, sem flag e fora de celular: escondidos")
	_toque(0, Vector2(150, 20), true)
	assert_true(_cena.visible, "toque real (device 0) liga visible, nao so a opacidade")
	assert_true(_cena.is_visible_in_tree(), "visivel na arvore")
	assert_eq(_cena.modulate.a, 1.0, "a opacidade nao e o mecanismo")
	_monta(false, false)
	_arrasto(0, Vector2(150, 20), Vector2(3, 0))
	assert_true(_cena.visible, "o arrasto real tambem conta como toque real")
	_monta(false, true)
	assert_true(_cena.visible, "dispositivo de toque (stub de is_touchscreen_available) mostra os controles sem toque")


func test_C2373_dispositivo_de_toque_e_flag_mostram_os_controles_antes_do_primeiro_toque_e_desktop_segue_sem() -> void:
	_monta(true, false)
	assert_true(_cena.visible, "?toque=1: visiveis na abertura, antes de qualquer toque")
	_monta(false, true)
	assert_true(_cena.visible, "dispositivo de toque: visiveis na abertura, antes de qualquer toque")
	assert_true(_cena.is_visible_in_tree(), "visiveis na arvore")
	_monta(false, false)
	assert_false(_cena.visible, "desktop sem toque e sem flag: escondidos")
	assert_false(ControlesToque.dispositivo_de_toque(), "o GUT em desktop nao se declara dispositivo de toque (mouse emulado nao conta)")
	assert_true(ControlesToque.decide_toque_web(5), "web: navigator.maxTouchPoints=5 (int) e dispositivo de toque")


func test_decide_toque_web_aceita_int_float_bool_e_trata_null_e_outro_tipo_como_ausente() -> void:
	assert_false(ControlesToque.decide_toque_web(0), "int 0: sem toque")
	assert_true(ControlesToque.decide_toque_web(1), "int 1: toque")
	assert_true(ControlesToque.decide_toque_web(5), "int 5: toque")
	assert_true(ControlesToque.decide_toque_web(2.0), "float 2.0: toque")
	assert_false(ControlesToque.decide_toque_web(0.0), "float 0.0: sem toque")
	assert_true(ControlesToque.decide_toque_web(true), "bool true: toque")
	assert_false(ControlesToque.decide_toque_web(false), "bool false: sem toque")
	assert_false(ControlesToque.decide_toque_web(null), "null: ausente, sem erro")
	assert_false(ControlesToque.decide_toque_web("5"), "tipo inesperado: ausente, sem erro")


func test_o_toque_que_revela_os_controles_ja_move_o_stick_e_vale_para_a_proxima_luta() -> void:
	_monta(false, false)
	await _espera()
	var cs: Vector2 = _centro_stick()
	_toque(0, cs, true)
	assert_true(_cena.visible, "o toque real no stick revela os controles")
	_arrasto(0, cs + Vector2(PUXAO, 0), Vector2(PUXAO, 0))
	await _espera()
	assert_true(Input.is_action_pressed("ui_right"), "o mesmo dedo que revelou os controles ja move o stick (medido: o no nativo recebe o evento)")
	_toque(0, cs + Vector2(PUXAO, 0), false)
	await _espera()
	# proxima luta: cena nova, sem esquecer o toque real da sessao
	var anterior: SubViewport = _sub
	_sub = SubViewport.new()
	_sub.size = Vector2i(320, 180)
	add_child_autofree(_sub)
	_cena = CENA.instantiate() as ControlesToque
	_cena.fonte_flag_debug = func() -> bool: return false
	_cena.fonte_dispositivo_toque = func() -> bool: return false
	_sub.add_child(_cena)
	anterior.queue_free()
	assert_true(_cena.visible, "cena nova na mesma sessao ja nasce visivel depois de um toque real")
	ControlesToque.esquecer_toque_real()
	var limpa: ControlesToque = CENA.instantiate() as ControlesToque
	limpa.fonte_flag_debug = func() -> bool: return false
	limpa.fonte_dispositivo_toque = func() -> bool: return false
	_sub.add_child(limpa)
	assert_false(limpa.visible, "sessao sem toque real: controles escondidos")


func test_C238_mouse_teclado_controle_e_toque_emulado_nao_mostram_os_controles() -> void:
	_monta(false, false)
	var clique: InputEventMouseButton = InputEventMouseButton.new()
	clique.button_index = MOUSE_BUTTON_LEFT
	clique.pressed = true
	clique.position = Vector2(150, 20)
	_sub.push_input(clique, true)
	var mov: InputEventMouseMotion = InputEventMouseMotion.new()
	mov.position = Vector2(160, 20)
	mov.relative = Vector2(10, 0)
	_sub.push_input(mov, true)
	_sub.push_input(_tecla(KEY_RIGHT, true), true)
	var botao: InputEventJoypadButton = InputEventJoypadButton.new()
	botao.button_index = JOY_BUTTON_A
	botao.pressed = true
	_sub.push_input(botao, true)
	var eixo: InputEventJoypadMotion = InputEventJoypadMotion.new()
	eixo.axis = JOY_AXIS_LEFT_X
	eixo.axis_value = 1.0
	_sub.push_input(eixo, true)
	assert_false(_cena.visible, "mouse, tecla e controle fisico nao mostram os controles")
	_toque(0, Vector2(150, 20), true, InputEvent.DEVICE_ID_EMULATION)
	_arrasto(0, Vector2(160, 20), Vector2(10, 0), InputEvent.DEVICE_ID_EMULATION)
	await _espera()
	assert_false(_cena.visible, "clique emulado do mouse (device de emulacao) nao e toque real")
	_toque(0, Vector2(160, 20), false, InputEvent.DEVICE_ID_EMULATION)
	assert_eq(_pressionadas().size(), 0, "escondido nao injeta nenhuma acao")
	# o toque emulado que o PROPRIO motor gera a partir do mouse (project.godot: emulate_touch_from_mouse) tem esse device
	_vistos_na_janela.clear()
	get_window().window_input.connect(_ao_ver_na_janela)
	var clique_real: InputEventMouseButton = InputEventMouseButton.new()
	clique_real.button_index = MOUSE_BUTTON_LEFT
	clique_real.pressed = true
	clique_real.position = Vector2(20, 30)
	clique_real.global_position = clique_real.position
	clique_real.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(clique_real)
	Input.flush_buffered_events()
	await _espera()
	get_window().window_input.disconnect(_ao_ver_na_janela)
	var gerados: Array[InputEventScreenTouch] = []
	for ev: InputEvent in _vistos_na_janela:
		if ev is InputEventScreenTouch:
			gerados.append(ev)
	assert_gt(gerados.size(), 0, "o motor gerou um InputEventScreenTouch a partir do clique do mouse")
	for gerado: InputEventScreenTouch in gerados:
		assert_eq(gerado.device, InputEvent.DEVICE_ID_EMULATION, "o toque gerado pelo motor a partir do mouse carrega o device de emulacao")
	assert_false(_cena.visible, "o toque emulado gerado pelo motor, entregue aos controles, nao os mostra")
	clique_real.pressed = false
	Input.parse_input_event(clique_real)
	Input.flush_buffered_events()


func test_C239_flag_de_debug_mostra_os_controles_sem_toque_so_em_build_debug() -> void:
	_monta(true, false)
	assert_true(_cena.visible, "flag ligada: visible sem nenhum toque")
	_monta(false, false)
	assert_false(_cena.visible, "flag ausente: escondidos")
	assert_true(ControlesToque.decide_flag("1", true), "?toque=1 em debug liga")
	assert_true(ControlesToque.decide_flag("", true), "-- --toque (sem valor) em debug liga")
	assert_false(ControlesToque.decide_flag("1", false), "build release ignora a flag")
	assert_false(ControlesToque.decide_flag("", false), "release ignora a flag sem valor")
	assert_false(ControlesToque.decide_flag(null, true), "parametro ausente: desliga")
	assert_false(ControlesToque.decide_flag("0", true), "?toque=0 desliga")
	assert_false(ControlesToque.ler_flag_debug(), "o GUT roda sem o argumento -- --toque")


func test_C240_perda_de_foco_solta_as_acoes() -> void:
	_monta()
	await _espera()
	await _aperta_stick_e_ataque()
	assert_eq(_pressionadas(), ["ui_right", "ataque"] as Array[String], "antes da perda de foco: stick e ataque ativos")
	_cena.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	for acao: String in ACOES_JOGO:
		assert_false(Input.is_action_pressed(acao), "APPLICATION_FOCUS_OUT solta %s" % acao)
	await _espera()
	assert_eq(_pressionadas().size(), 0, "dedos ainda na tela mas sem novo evento: nada volta a ser pressionado")
	_toque(0, _centro_stick(), false)
	_toque(1, _centro_ataque(), false)
	await _espera()
	await _aperta_stick_e_ataque()
	assert_eq(_pressionadas(), ["ui_right", "ataque"] as Array[String], "novo toque volta a pressionar")
	_cena.notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	for acao: String in ACOES_JOGO:
		assert_false(Input.is_action_pressed(acao), "WM_WINDOW_FOCUS_OUT solta %s" % acao)


func test_C241_fim_da_luta_e_pausa_soltam_as_acoes() -> void:
	_monta()
	var ringue: FakeRingue = FakeRingue.new()
	ringue.controles = _cena
	add_child_autofree(ringue)
	await _espera()
	await _aperta_stick_e_ataque()
	assert_eq(_pressionadas(), ["ui_right", "ataque"] as Array[String], "antes do fim: ativos")
	ringue.acabar()
	assert_true(ringue.terminou, "fake do Ringue terminou")
	for acao: String in ACOES_JOGO:
		assert_false(Input.is_action_pressed(acao), "terminou solta %s" % acao)
	var cs: Vector2 = _centro_stick()
	_arrasto(0, cs + Vector2(PUXAO, 1), Vector2(0, 1))
	await _espera()
	assert_eq(_pressionadas().size(), 0, "terminada a luta, o dedo que segue na tela nao pressiona mais nada")
	# pausa: nova cena (a anterior terminou)
	_monta()
	await _espera()
	await _aperta_stick_e_ataque()
	assert_eq(_pressionadas(), ["ui_right", "ataque"] as Array[String], "antes da pausa: ativos")
	get_tree().paused = true
	var apos_pausa: Array[String] = _pressionadas()
	get_tree().paused = false
	assert_eq(apos_pausa.size(), 0, "pausar a arvore solta as acoes")


func test_C242_stick_e_ataque_juntos_e_terceiro_dedo_na_zona_ocupada_ignorado() -> void:
	_monta()
	await _espera()
	var cs: Vector2 = _centro_stick()
	var ca: Vector2 = _centro_ataque()
	await _aperta_stick_e_ataque()
	assert_true(Input.is_action_pressed("ui_right"), "dedo 0 no stick pressiona ui_right")
	assert_true(Input.is_action_pressed("ataque"), "dedo 1 no ataque, ao mesmo tempo, pressiona ataque")
	_toque(2, cs + Vector2(-3, 0), true)
	_arrasto(2, cs + Vector2(-PUXAO, 0), Vector2(-5, 0))
	await _espera()
	assert_true(Input.is_action_pressed("ui_right"), "3o dedo na zona do stick nao muda a direcao: ui_right segue")
	assert_false(Input.is_action_pressed("ui_left"), "3o dedo na zona do stick nao liga ui_left")
	assert_true(Input.is_action_pressed("ataque"), "3o dedo no stick nao solta o ataque")
	_toque(2, cs + Vector2(-PUXAO, 0), false)
	await _espera()
	assert_true(Input.is_action_pressed("ui_right"), "soltar o dedo extra nao solta o stick")
	_toque(3, ca + Vector2(1, 1), true)
	_toque(1, ca, false)
	await _espera()
	assert_false(Input.is_action_pressed("ataque"), "soltar o dedo 1 solta o ataque; o dedo extra na zona ocupada nao e adotado")
	assert_true(Input.is_action_pressed("ui_right"), "o stick segue com o dedo 0")
	_toque(3, ca + Vector2(1, 1), false)
	_toque(0, cs + Vector2(PUXAO, 0), false)
	await _espera()
	assert_eq(_pressionadas().size(), 0, "soltar o dedo 0 zera o stick")


func test_C243_acao_segurada_pelo_teclado_nao_e_solta_pela_camada_de_toque() -> void:
	_monta()
	await _espera()
	var cs: Vector2 = _centro_stick()
	var ca: Vector2 = _centro_ataque()
	# teclado ja segurava antes do toque
	Input.action_press("ui_right")
	Input.action_press("ataque")
	_toque(0, cs, true)
	_arrasto(0, cs + Vector2(PUXAO, 0), Vector2(PUXAO, 0))
	_toque(1, ca, true)
	await _espera()
	_toque(0, cs + Vector2(PUXAO, 0), false)
	_toque(1, ca, false)
	await _espera()
	assert_true(Input.is_action_pressed("ui_right"), "soltar o stick nao solta ui_right segurada pelo teclado (ADR 0007 d7)")
	assert_true(Input.is_action_pressed("ataque"), "soltar o botao nao solta ataque segurada pelo teclado (ADR 0007 d7)")
	Input.action_release("ui_right")
	Input.action_release("ataque")
	# a camada segurava e o teclado assume depois: a acao deixa de ser dela
	_toque(0, cs, true)
	_arrasto(0, cs + Vector2(0, -PUXAO), Vector2(0, -PUXAO))
	await _espera()
	assert_true(Input.is_action_pressed("ui_up"), "stick pressiona ui_up quando ninguem a segura")
	_cena._input(_tecla(KEY_UP, true))
	_toque(0, cs + Vector2(0, -PUXAO), false)
	await _espera()
	assert_true(Input.is_action_pressed("ui_up"), "teclado passou a segurar ui_up: soltar o stick nao a solta")
	# sem teclado, soltar o stick solta
	Input.action_release("ui_up")
	_toque(0, cs, true)
	_arrasto(0, cs + Vector2(0, PUXAO), Vector2(0, PUXAO))
	await _espera()
	assert_true(Input.is_action_pressed("ui_down"), "stick pressiona ui_down")
	_toque(0, cs + Vector2(0, PUXAO), false)
	await _espera()
	assert_false(Input.is_action_pressed("ui_down"), "sem teclado, soltar o stick solta ui_down")


func test_C244_botao_de_esquiva_ocupa_o_slot_e_pressiona_so_esquiva() -> void:
	_monta()
	await _espera()
	var botoes: Array[String] = []
	for filho: Node in _cena.get_children():
		if filho is TouchScreenButton:
			botoes.append(String((filho as TouchScreenButton).action))
	botoes.sort()
	assert_eq(botoes, ["toque_ataque", "toque_esquiva"] as Array[String], "dois botoes: ataque e esquiva")
	var pecas: Dictionary = ControlesToqueConfig.layout_dp(SafeArea.zerados())
	var esperado: Rect2 = pecas["slot"]
	var fundo: Panel = _cena.fundo_esquiva
	assert_eq(Rect2(fundo.position, fundo.size), esperado, "arte da esquiva no rect do slot")
	assert_eq(_cena.botao_esquiva.position, esperado.get_center(), "forma tocavel centrada no rect do slot")
	_toque(0, esperado.get_center(), true)
	await _espera()
	assert_eq(_pressionadas(), ["esquiva"] as Array[String], "tocar a esquiva pressiona so a esquiva")
	_toque(0, esperado.get_center(), false)
	await _espera()
	assert_eq(_pressionadas().size(), 0, "soltar o botao solta a esquiva")


func test_toque_curto_na_esquiva_dentro_de_um_tick_e_visto_uma_vez() -> void:
	_monta()
	await _espera()
	var sonda: SondaEsquiva = SondaEsquiva.new()
	_sub.add_child(sonda)
	_sub.move_child(sonda, 0)
	await _espera()
	assert_eq(sonda.vistos, 0, "sem toque nenhuma esquiva")
	_toque(1, _centro_esquiva(), true)
	_toque(1, _centro_esquiva(), false)
	await _espera()
	assert_eq(sonda.vistos, 1, "toque mais curto que 1 tick ainda vira 1 esquiva")
	assert_false(Input.is_action_pressed("esquiva"), "depois do toque curto a esquiva esta solta")
	await _espera()
	assert_eq(sonda.vistos, 1, "o toque curto nao se repete")


func test_segurar_o_ataque_no_toque_mantem_ataque_pressionado_e_chega_ao_controlador() -> void:
	_monta()
	await _espera()
	_toque(1, _centro_ataque(), true)
	await _espera()
	var controlador: ControladorHumano = ControladorHumano.new()
	for i: int in range(60):
		await get_tree().physics_frame
		assert_true(Input.is_action_pressed("ataque"), "tick %d segurando: ataque segue pressionado" % i)
		assert_true(controlador.comando(null, null, 1.0 / 60.0).atacar, "tick %d: o controlador humano pede ataque" % i)
	_toque(1, _centro_ataque(), false)
	await _espera()
	assert_false(controlador.comando(null, null, 1.0 / 60.0).atacar, "soltar o dedo solta o ataque (dispara o carregado)")


func test_esquiva_do_toque_e_solta_por_perda_de_foco_e_fim_da_luta() -> void:
	_monta()
	await _espera()
	_toque(1, _centro_esquiva(), true)
	await _espera()
	assert_true(Input.is_action_pressed("esquiva"), "antes da perda de foco: esquiva ativa")
	_cena.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_false(Input.is_action_pressed("esquiva"), "perda de foco solta a esquiva")
	_toque(1, _centro_esquiva(), false)
	await _espera()
	_toque(1, _centro_esquiva(), true)
	await _espera()
	assert_true(Input.is_action_pressed("esquiva"), "novo toque volta a pressionar")
	_cena.set_terminou(true)
	assert_false(Input.is_action_pressed("esquiva"), "fim da luta solta a esquiva")


func test_esquiva_segurada_pelo_teclado_nao_e_solta_pela_camada_de_toque() -> void:
	_monta()
	await _espera()
	Input.action_press("esquiva")
	_toque(1, _centro_esquiva(), true)
	await _espera()
	_toque(1, _centro_esquiva(), false)
	await _espera()
	assert_true(Input.is_action_pressed("esquiva"), "soltar o botao nao solta a esquiva do teclado (ADR 0007 d7)")


func test_toque_curto_no_ataque_dentro_de_um_tick_e_visto_pelo_jogador() -> void:
	_monta()
	await _espera()
	# Sonda ANTES da camada de toque na arvore, como o Jogador no Ringue.tscn (Jogador antes de ControlesToque, sem
	# process_physics_priority): ela le `is_action_just_pressed` um tick depois da camada, como o Jogador.
	var sonda: SondaAtaque = SondaAtaque.new()
	_sub.add_child(sonda)
	_sub.move_child(sonda, 0)
	await _espera()
	assert_eq(sonda.vistos, 0, "sem toque nenhum ataque e visto")
	_toque(1, _centro_ataque(), true)
	_toque(1, _centro_ataque(), false)
	await _espera()
	assert_eq(sonda.vistos, 1, "toque que aperta e solta antes do proximo tick de physics e visto 1 vez como ataque novo")
	assert_false(Input.is_action_pressed("ataque"), "depois do toque curto o ataque volta a ser solto")
	await _espera()
	assert_eq(sonda.vistos, 1, "o toque curto nao vira ataque repetido")


func test_toque_segurado_no_ataque_e_visto_pelo_jogador_na_ordem_do_ringue() -> void:
	_monta()
	await _espera()
	var sonda: SondaAtaque = SondaAtaque.new()
	_sub.add_child(sonda)
	_sub.move_child(sonda, 0)
	await _espera()
	_toque(1, _centro_ataque(), true)
	await _espera()
	assert_eq(sonda.vistos, 1, "toque segurado, com a sonda antes da camada, e visto 1 vez como ataque novo")
	assert_true(Input.is_action_pressed("ataque"), "segurado: o ataque segue pressionado")
	_toque(1, _centro_ataque(), false)
	await _espera()
	assert_eq(sonda.vistos, 1, "soltar nao gera ataque novo")


func test_propriedades_do_stick_e_do_botao_vem_da_config() -> void:
	_monta()
	await _espera()
	var stick: VirtualJoystick = _cena.stick
	assert_eq(stick.joystick_mode, VirtualJoystick.JOYSTICK_DYNAMIC, "modo padrao flutuante vira DYNAMIC")
	assert_eq(stick.joystick_size, ControlesToqueConfig.stick_px(), "joystick_size")
	assert_eq(stick.tip_size, ControlesToqueConfig.tip_px(), "tip_size")
	assert_almost_eq(stick.clampzone_ratio, ControlesToqueConfig.clamp_px() / ControlesToqueConfig.stick_px(), 0.0001, "clampzone_ratio = px / tamanho")
	assert_almost_eq(stick.deadzone_ratio, ControlesToqueConfig.DEADZONE_RATIO, 0.0001, "deadzone_ratio")
	assert_ne(stick.visibility_mode, VirtualJoystick.VISIBILITY_WHEN_TOUCHED, "base sempre visivel (ADR 0007 d1)")
	assert_eq(_cena.botao_ataque.visibility_mode, TouchScreenButton.VISIBILITY_ALWAYS, "nunca TOUCHSCREEN_ONLY")
	var forma: RectangleShape2D = _cena.botao_ataque.shape as RectangleShape2D
	var lado_ataque: float = ControlesToqueConfig.ataque_px()
	assert_eq(forma.size, Vector2(lado_ataque, lado_ataque), "forma do ataque = lado do ataque em dp (32 px na referencia)")
	_monta(true, false, ControlesToqueConfig.ModoStick.FIXO)
	assert_eq(_cena.stick.joystick_mode, VirtualJoystick.JOYSTICK_FIXED, "modo fixo vira FIXED")


func test_acoes_privadas_ficam_no_input_map_sem_tecla_e_fora_das_ui() -> void:
	_monta()
	await _espera()
	for acao: String in PRIVADAS:
		assert_true(InputMap.has_action(acao), "%s registrada no input map" % acao)
		assert_eq(InputMap.action_get_events(acao).size(), 0, "%s sem tecla" % acao)
		assert_false(ACOES_JOGO.has(acao), "%s fora das acoes do jogo" % acao)
	assert_eq(_cena.stick.action_left, "toque_esquerda", "stick aponta para acao privada")
	assert_eq(_cena.stick.action_right, "toque_direita", "stick aponta para acao privada")
	assert_eq(_cena.stick.action_up, "toque_cima", "stick aponta para acao privada")
	assert_eq(_cena.stick.action_down, "toque_baixo", "stick aponta para acao privada")
	assert_eq(String(_cena.botao_ataque.action), "toque_ataque", "ataque aponta para acao privada")
	assert_eq(String(_cena.botao_esquiva.action), "toque_esquiva", "esquiva aponta para acao privada")


func test_stick_quantiza_em_oito_setores_com_histerese_pela_cena() -> void:
	_monta()
	await _espera()
	var cs: Vector2 = _centro_stick()
	_toque(0, cs, true)
	_arrasto(0, cs + Vector2.from_angle(deg_to_rad(15.0)) * PUXAO, Vector2(PUXAO, 2))
	await _espera()
	assert_eq(_pressionadas(), ["ui_right"] as Array[String], "15 graus: so direita (nao liga o eixo y como o no nativo)")
	_arrasto(0, cs + Vector2.from_angle(deg_to_rad(30.0)) * PUXAO, Vector2(-1, 2))
	await _espera()
	assert_eq(_pressionadas(), ["ui_right"] as Array[String], "30 graus vindo da direita: histerese segura a direita")
	_arrasto(0, cs + Vector2.from_angle(deg_to_rad(40.0)) * PUXAO, Vector2(-1, 2))
	await _espera()
	assert_eq(_pressionadas(), ["ui_right", "ui_down"] as Array[String], "40 graus: diagonal")
	_arrasto(0, cs + Vector2.from_angle(deg_to_rad(21.0)) * PUXAO, Vector2(1, -1))
	await _espera()
	assert_eq(_pressionadas(), ["ui_right", "ui_down"] as Array[String], "21 graus (antes da fronteira de 22,5): histerese mantem a diagonal")
	_arrasto(0, cs + Vector2.from_angle(deg_to_rad(10.0)) * PUXAO, Vector2(1, -1))
	await _espera()
	assert_eq(_pressionadas(), ["ui_right"] as Array[String], "10 graus: volta a direita")
	_toque(0, cs + Vector2.from_angle(deg_to_rad(10.0)) * PUXAO, false)


func test_layout_vem_da_config_e_aplicar_layout_e_idempotente_e_espelha_no_canhoto() -> void:
	_monta()
	await _espera()
	var zerados: Dictionary = ControlesToqueConfig.layout_dp(SafeArea.zerados())
	assert_eq(_cena.rects(), zerados, "rects dos nos = layout da config com insets zerados")
	_cena.aplicar_layout(INSETS_ILUSTRACAO, false)
	var uma_vez: Dictionary = _cena.rects()
	_cena.aplicar_layout(INSETS_ILUSTRACAO, false)
	assert_eq(_cena.rects(), uma_vez, "aplicar de novo da a mesma posicao (nunca acumula)")
	assert_eq(uma_vez, ControlesToqueConfig.layout_dp(INSETS_ILUSTRACAO, false), "insets 24,0,24,12 vindos da config")
	_cena.aplicar_layout(INSETS_ILUSTRACAO, true)
	assert_eq(_cena.rects(), ControlesToqueConfig.layout_dp(INSETS_ILUSTRACAO, true), "canhoto espelha os tres")
	var ataque: Rect2 = _cena.rects()["ataque"]
	assert_eq(_cena.botao_ataque.position, ataque.get_center(), "o botao de ataque acompanha o rect")


## Monta a cena lendo `metrica` no `_ready` (fonte injetada), como o ambiente de um aparelho.
func _monta_com_metrica(metrica: Dictionary) -> void:
	ControlesToque.esquecer_toque_real()
	_sub = SubViewport.new()
	_sub.size = Vector2i(320, 180)
	add_child_autofree(_sub)
	_cena = CENA.instantiate() as ControlesToque
	_cena.fonte_flag_debug = func() -> bool: return true
	_cena.fonte_dispositivo_toque = func() -> bool: return false
	_cena.fonte_metrica = func() -> Dictionary: return metrica
	_sub.add_child(_cena)


func _confere_tamanhos(metrica: Dictionary, rotulo: String) -> void:
	var stick_lado: float = ControlesToqueConfig.stick_px(metrica)
	var ataque_lado: float = ControlesToqueConfig.ataque_px(metrica)
	var slot_lado: float = ControlesToqueConfig.slot_px(metrica)
	var pecas: Dictionary = _cena.rects()
	assert_eq((pecas["stick"] as Rect2).size, Vector2(stick_lado, stick_lado), "%s: rect do stick" % rotulo)
	assert_eq(_cena.stick.joystick_size, stick_lado, "%s: joystick_size do stick" % rotulo)
	assert_eq(_cena.stick.tip_size, ControlesToqueConfig.tip_px(metrica), "%s: tip_size" % rotulo)
	assert_almost_eq(
		_cena.stick.clampzone_ratio, ControlesToqueConfig.clamp_px(metrica) / stick_lado, 0.0001, "%s: clampzone_ratio" % rotulo
	)
	assert_eq((pecas["ataque"] as Rect2).size, Vector2(ataque_lado, ataque_lado), "%s: rect do ataque" % rotulo)
	var forma: RectangleShape2D = _cena.botao_ataque.shape as RectangleShape2D
	assert_eq(forma.size, (pecas["ataque"] as Rect2).size, "%s: a forma tocavel acompanha o rect do ataque" % rotulo)
	assert_eq((pecas["slot"] as Rect2).size, Vector2(slot_lado, slot_lado), "%s: rect do slot" % rotulo)
	var forma_esquiva: RectangleShape2D = _cena.botao_esquiva.shape as RectangleShape2D
	assert_eq(forma_esquiva.size, (pecas["slot"] as Rect2).size, "%s: a forma tocavel da esquiva acompanha o rect" % rotulo)


func test_C2324_depois_do_ready_stick_ataque_e_slot_tem_o_tamanho_do_layout_dp() -> void:
	var metrica: Dictionary = {"dpr": 3.0, "fator": 2.0}
	_monta_com_metrica(metrica)
	await _espera()
	_confere_tamanhos(metrica, "dpr 3,0 fator 2,0")
	var forma: RectangleShape2D = _cena.botao_ataque.shape as RectangleShape2D
	assert_ne(forma.size, Vector2(24.0, 24.0), "a forma do ataque nao e mais o 24x24 fixo")
	assert_eq(_cena.rects(), ControlesToqueConfig.layout_dp(SafeArea.zerados(), false, metrica), "posicoes = layout_dp")


func test_botao_de_esquiva_fica_visivel_com_os_controles_no_rect_do_layout() -> void:
	var metrica: Dictionary = {"dpr": 3.0, "fator": 2.0}
	_monta_com_metrica(metrica)
	await _espera()
	assert_true(_cena.visible, "fixture: os controles estao visiveis (flag de debug)")
	assert_true(_cena.fundo_esquiva.is_visible_in_tree(), "arte da esquiva visivel")
	assert_true(_cena.botao_esquiva.is_visible_in_tree(), "botao de esquiva ativo")
	var esperado: Rect2 = ControlesToqueConfig.layout_dp(SafeArea.zerados(), false, metrica)["slot"]
	assert_gt(esperado.size.x, 0.0, "fixture: o rect do slot no layout nao e zero")
	assert_eq(_cena.rects()["slot"], esperado, "a esquiva fica no rect do slot")


func test_C2325_novo_fator_e_novo_dpr_refazem_stick_forma_do_ataque_e_slot() -> void:
	_monta_com_metrica({"dpr": 2.0, "fator": 2.0})
	await _espera()
	var fator_novo: Dictionary = {"dpr": 2.0, "fator": 1.5}
	_cena.definir_metrica(fator_novo)
	_cena.aplicar_layout(SafeArea.zerados(), false)
	_confere_tamanhos(fator_novo, "fator novo")
	var dpr_novo: Dictionary = {"dpr": 3.75, "fator": 1.5}
	_cena.definir_metrica(dpr_novo)
	_cena.aplicar_layout(SafeArea.zerados(), false)
	_confere_tamanhos(dpr_novo, "dpr novo")
	# sem metrica nova, vale a ultima (nao volta para a do _ready)
	_cena.aplicar_layout(SafeArea.zerados(), true)
	_confere_tamanhos(dpr_novo, "metrica guardada")
