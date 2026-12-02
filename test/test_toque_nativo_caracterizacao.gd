extends GutTest

# Caracterizacao dos nos nativos VirtualJoystick e TouchScreenButton (Godot 4.7.2) frente ao ADR 0007 (f681 T2).
# Cada teste registra o que o no FAZ; quando difere do ADR a mensagem comeca com "LACUNA".
# Eventos de toque entram por um SubViewport de 320x180 (push_input em coordenadas locais). Medido: no viewport raiz
# do GUT (-s, janela 64x64) Input.parse_input_event de toque/mouse nao moveu o no (causa nao isolada).

const ACOES: Array[String] = ["ui_left", "ui_right", "ui_up", "ui_down"]
const ZONA_MORTA: float = 0.4

var _sub: SubViewport = null
var _joy: VirtualJoystick = null
var _vistos_na_janela: Array[String] = []


func _monta(modo: VirtualJoystick.JoystickMode, zona_morta: float = ZONA_MORTA) -> void:
	_sub = SubViewport.new()
	_sub.size = Vector2i(320, 180)
	add_child_autofree(_sub)
	_joy = VirtualJoystick.new()
	_joy.joystick_mode = modo
	_joy.deadzone_ratio = zona_morta
	_joy.position = Vector2(10, 90)
	_joy.size = Vector2(80, 80)
	_sub.add_child(_joy)


func _botao_ataque() -> TouchScreenButton:
	var botao: TouchScreenButton = TouchScreenButton.new()
	botao.action = "ataque"
	var forma: RectangleShape2D = RectangleShape2D.new()
	forma.size = Vector2(24, 24)
	botao.shape = forma
	botao.position = Vector2(280, 140)
	_sub.add_child(botao)
	return botao


func _toque(indice: int, pos: Vector2, apertado: bool) -> void:
	var ev: InputEventScreenTouch = InputEventScreenTouch.new()
	ev.index = indice
	ev.position = pos
	ev.pressed = apertado
	_sub.push_input(ev, true)


func _arrasto(indice: int, pos: Vector2, rel: Vector2) -> void:
	var ev: InputEventScreenDrag = InputEventScreenDrag.new()
	ev.index = indice
	ev.position = pos
	ev.relative = rel
	_sub.push_input(ev, true)


func _tecla(tecla: Key, apertada: bool) -> void:
	var ev: InputEventKey = InputEventKey.new()
	ev.keycode = tecla
	ev.physical_keycode = tecla
	ev.pressed = apertada
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _espera() -> void:
	await wait_process_frames(2)


func _ativas() -> Array[String]:
	var lista: Array[String] = []
	for acao: String in ACOES:
		if Input.is_action_pressed(acao):
			lista.append(acao)
	return lista


func _centro() -> Vector2:
	return _joy.get_global_rect().get_center()


func after_each() -> void:
	_tecla(KEY_RIGHT, false)
	_tecla(KEY_SPACE, false)
	for acao: String in ACOES:
		Input.action_release(acao)
	Input.action_release("ataque")
	_vistos_na_janela.clear()


func test_C228_deslocamento_do_dedo_pressiona_as_ui_do_lado_deslocado() -> void:
	_monta(VirtualJoystick.JOYSTICK_FIXED)
	await _espera()
	var c: Vector2 = _centro()
	_toque(0, c, true)
	_arrasto(0, c + Vector2(40, 0), Vector2(40, 0))
	await _espera()
	assert_eq(_ativas(), ["ui_right"] as Array[String], "dedo a direita -> so ui_right")
	_arrasto(0, c + Vector2(-40, 0), Vector2(-80, 0))
	await _espera()
	assert_eq(_ativas(), ["ui_left"] as Array[String], "dedo a esquerda -> so ui_left")
	_arrasto(0, c + Vector2(0, -40), Vector2(40, -40))
	await _espera()
	assert_eq(_ativas(), ["ui_up"] as Array[String], "dedo acima -> so ui_up")
	_arrasto(0, c + Vector2(0, 40), Vector2(0, 80))
	await _espera()
	assert_eq(_ativas(), ["ui_down"] as Array[String], "dedo abaixo -> so ui_down")
	_arrasto(0, c + Vector2(30, -30), Vector2(30, -70))
	await _espera()
	assert_eq(_ativas(), ["ui_right", "ui_up"] as Array[String], "diagonal -> duas acoes")
	_toque(0, c, false)


func test_C229_dedo_dentro_da_zona_morta_nao_pressiona_nenhuma_ui() -> void:
	_monta(VirtualJoystick.JOYSTICK_FIXED)
	await _espera()
	var c: Vector2 = _centro()
	assert_almost_eq(_joy.deadzone_ratio, ZONA_MORTA, 0.0001, "zona morta definida pelo teste")
	_toque(0, c, true)
	await _espera()
	assert_eq(_ativas().size(), 0, "dedo recem pousado no centro -> nenhuma ui")
	# raio morto = deadzone_ratio * joystick_size / 2 = 0.4 * 100 / 2 = 20 px
	_arrasto(0, c + Vector2(19, 0), Vector2(19, 0))
	await _espera()
	assert_eq(_ativas().size(), 0, "19 px < raio morto de 20 px -> nenhuma ui")
	_arrasto(0, c + Vector2(14, 14), Vector2(-5, 14))
	await _espera()
	assert_eq(_ativas().size(), 0, "diagonal de raio 19,8 px -> nenhuma ui (zona morta radial)")
	_arrasto(0, c + Vector2(21, 0), Vector2(7, -14))
	await _espera()
	assert_eq(_ativas(), ["ui_right"] as Array[String], "21 px > raio morto -> ui_right")
	_toque(0, c, false)


func test_C230_soltar_o_dedo_zera_as_quatro_ui() -> void:
	_monta(VirtualJoystick.JOYSTICK_FIXED)
	await _espera()
	var c: Vector2 = _centro()
	_toque(0, c, true)
	_arrasto(0, c + Vector2(30, 30), Vector2(30, 30))
	await _espera()
	assert_eq(_ativas(), ["ui_right", "ui_down"] as Array[String], "antes de soltar: diagonal pressionada")
	_toque(0, c + Vector2(30, 30), false)
	await _espera()
	assert_eq(_ativas().size(), 0, "soltar o dedo zera as 4 ui")
	for acao: String in ACOES:
		assert_false(Input.is_action_pressed(acao), "%s solta" % acao)


func test_C231_stick_e_ataque_juntos_e_dedo_extra_na_zona_ocupada_ignorado() -> void:
	_monta(VirtualJoystick.JOYSTICK_DYNAMIC)
	var botao: TouchScreenButton = _botao_ataque()
	await _espera()
	_toque(0, Vector2(40, 130), true)
	_arrasto(0, Vector2(80, 130), Vector2(40, 0))
	_toque(1, Vector2(292, 152), true)
	await _espera()
	assert_eq(_ativas(), ["ui_right"] as Array[String], "dedo 0 no stick")
	assert_true(Input.is_action_pressed("ataque"), "dedo 1 no ataque, ao mesmo tempo")
	assert_true(botao.is_pressed(), "TouchScreenButton.is_pressed com o dedo 1")
	# 3o dedo na zona do stick, arrastando para o lado oposto: ignorado
	_toque(2, Vector2(30, 130), true)
	_arrasto(2, Vector2(5, 130), Vector2(-25, 0))
	await _espera()
	assert_eq(_ativas(), ["ui_right"] as Array[String], "dedo extra no stick nao muda a direcao")
	_toque(2, Vector2(5, 130), false)
	await _espera()
	assert_eq(_ativas(), ["ui_right"] as Array[String], "soltar o dedo extra nao solta o stick")
	# dedo extra no botao: o no acompanha so o 1o dedo; soltar o 1o solta a acao mesmo com o extra em cima
	_toque(3, Vector2(290, 150), true)
	_toque(1, Vector2(292, 152), false)
	await _espera()
	assert_false(Input.is_action_pressed("ataque"), "soltar o dedo 1 solta o ataque; dedo extra nao e adotado")
	_toque(3, Vector2(290, 150), false)
	_toque(0, Vector2(80, 130), false)


func test_C232_acao_do_teclado_nao_e_solta_pelo_no_nativo_ao_soltar_o_dedo() -> void:
	_monta(VirtualJoystick.JOYSTICK_FIXED)
	var botao: TouchScreenButton = _botao_ataque()
	await _espera()
	var c: Vector2 = _centro()
	_tecla(KEY_RIGHT, true)
	assert_true(Input.is_action_pressed("ui_right"), "teclado: ui_right pressionada")
	_toque(0, c, true)
	_arrasto(0, c + Vector2(30, 0), Vector2(30, 0))
	_toque(0, c + Vector2(30, 0), false)
	await _espera()
	# ADR 0007 d7 pede true (tecla ainda segurada); o no nativo solta a acao.
	assert_false(Input.is_action_pressed("ui_right"), "LACUNA ADR 0007 d7: o stick nativo solta ui_right segurada pelo teclado")
	_tecla(KEY_SPACE, true)
	assert_true(Input.is_action_pressed("ataque"), "teclado: ataque pressionada")
	_toque(1, Vector2(292, 152), true)
	_toque(1, Vector2(292, 152), false)
	await _espera()
	assert_false(botao.is_pressed(), "botao solto depois do toque")
	assert_false(Input.is_action_pressed("ataque"), "LACUNA ADR 0007 d7: o TouchScreenButton nativo solta ataque segurada pelo teclado")


func test_C233_fronteira_parado_setor_sem_histerese_e_sem_setores_de_45_graus() -> void:
	_monta(VirtualJoystick.JOYSTICK_FIXED)
	await _espera()
	var c: Vector2 = _centro()
	_toque(0, c, true)
	_arrasto(0, c + Vector2(30, 0), Vector2(30, 0))
	await _espera()
	assert_eq(_ativas(), ["ui_right"] as Array[String], "x=30, y=0 -> so direita")
	_arrasto(0, c + Vector2(30, 0.2), Vector2(0, 0.2))
	await _espera()
	assert_eq(_ativas(), ["ui_right", "ui_down"] as Array[String], "LACUNA ADR 0007 d2: 0,4 grau ja liga ui_down (nao ha setores de 45 graus)")
	_arrasto(0, c + Vector2(30, 4), Vector2(0, 3.8))
	_arrasto(0, c + Vector2(30, 0.2), Vector2(0, -3.8))
	await _espera()
	assert_true(Input.is_action_pressed("ui_down"), "voltando a 0,2 px, ui_down segue ligada")
	_arrasto(0, c + Vector2(30, 0), Vector2(0, -0.2))
	await _espera()
	assert_false(Input.is_action_pressed("ui_down"), "LACUNA ADR 0007 d2: liga e desliga na mesma fronteira (y=0): sem histerese")
	_arrasto(0, c + Vector2(1, 40), Vector2(-29, 40))
	await _espera()
	assert_eq(_ativas(), ["ui_right", "ui_down"] as Array[String], "dedo quase todo abaixo (x=1) ainda liga ui_right: zona morta so radial, eixo a eixo sem quantizar")
	# fronteira parado <-> setor: sobe a 21 px (liga) e volta a 19 px (desliga) no mesmo raio de 20 px
	_arrasto(0, c + Vector2(21, 0), Vector2(20, -40))
	await _espera()
	assert_true(Input.is_action_pressed("ui_right"), "21 px: setor ligado")
	_arrasto(0, c + Vector2(19, 0), Vector2(-2, 0))
	await _espera()
	assert_false(Input.is_action_pressed("ui_right"), "LACUNA ADR 0007 d2: volta a 19 px desliga no mesmo raio (20 px): sem histerese radial")
	_toque(0, c, false)


func test_C234_joystick_mode_fixed_e_dynamic_cobrem_os_dois_modos() -> void:
	var padrao: VirtualJoystick = VirtualJoystick.new()
	assert_eq(padrao.joystick_mode, VirtualJoystick.JOYSTICK_FIXED, "default nativo e FIXED")
	assert_ne(VirtualJoystick.JOYSTICK_FIXED, VirtualJoystick.JOYSTICK_DYNAMIC, "FIXED e DYNAMIC sao modos distintos")
	assert_ne(VirtualJoystick.JOYSTICK_FOLLOWING, VirtualJoystick.JOYSTICK_DYNAMIC, "FOLLOWING existe e nao e usado pelo ADR")
	padrao.free()
	# FIXED: o centro e o da base; um toque no canto conta como deslocamento em relacao ao centro
	_monta(VirtualJoystick.JOYSTICK_FIXED)
	await _espera()
	_toque(0, Vector2(12, 92), true)
	_arrasto(0, Vector2(52, 92), Vector2(40, 0))
	await _espera()
	assert_eq(_ativas(), ["ui_right", "ui_up"] as Array[String], "FIXED mede o dedo contra o centro da base")
	_toque(0, Vector2(52, 92), false)
	_toque(0, Vector2(250, 40), true)
	_arrasto(0, Vector2(290, 40), Vector2(40, 0))
	await _espera()
	assert_eq(_ativas().size(), 0, "FIXED ignora toque fora do controle")
	_toque(0, Vector2(290, 40), false)
	_joy.queue_free()
	await _espera()
	# DYNAMIC: a origem e onde o dedo pousa dentro do controle
	_joy = VirtualJoystick.new()
	_joy.joystick_mode = VirtualJoystick.JOYSTICK_DYNAMIC
	_joy.deadzone_ratio = ZONA_MORTA
	_joy.position = Vector2(10, 90)
	_joy.size = Vector2(80, 80)
	_sub.add_child(_joy)
	await _espera()
	_toque(0, Vector2(15, 100), true)
	_arrasto(0, Vector2(55, 100), Vector2(40, 0))
	await _espera()
	assert_eq(_ativas(), ["ui_right"] as Array[String], "DYNAMIC: +40 px do ponto de toque -> ui_right")
	_arrasto(0, Vector2(15, 100), Vector2(-40, 0))
	await _espera()
	assert_eq(_ativas().size(), 0, "DYNAMIC: de volta ao ponto de toque -> parado")
	_toque(0, Vector2(15, 100), false)
	_toque(0, Vector2(250, 40), true)
	_arrasto(0, Vector2(290, 40), Vector2(40, 0))
	await _espera()
	assert_eq(_ativas().size(), 0, "DYNAMIC ignora toque fora do controle")
	_toque(0, Vector2(290, 40), false)


func _ao_ver_na_janela(ev: InputEvent) -> void:
	_vistos_na_janela.append(ev.get_class())
	if ev is InputEventScreenTouch or ev is InputEventScreenDrag:
		_sub.push_input(ev, true)


func test_C235_toque_emulado_do_mouse_move_o_no_quando_visivel() -> void:
	assert_true(ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse"), "project.godot liga a emulacao de toque pelo mouse")
	_monta(VirtualJoystick.JOYSTICK_DYNAMIC)
	_joy.position = Vector2.ZERO
	_joy.size = Vector2(320, 180)
	await _espera()
	get_window().window_input.connect(_ao_ver_na_janela)
	var botao_mouse: InputEventMouseButton = InputEventMouseButton.new()
	botao_mouse.button_index = MOUSE_BUTTON_LEFT
	botao_mouse.pressed = true
	botao_mouse.position = Vector2(20, 30)
	botao_mouse.global_position = botao_mouse.position
	botao_mouse.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(botao_mouse)
	Input.flush_buffered_events()
	var mov: InputEventMouseMotion = InputEventMouseMotion.new()
	mov.position = Vector2(60, 30)
	mov.global_position = mov.position
	mov.relative = Vector2(40, 0)
	mov.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(mov)
	Input.flush_buffered_events()
	await _espera()
	assert_true(_vistos_na_janela.has("InputEventScreenTouch"), "o motor gera InputEventScreenTouch a partir do clique")
	assert_true(_vistos_na_janela.has("InputEventScreenDrag"), "o motor gera InputEventScreenDrag a partir do mouse arrastado")
	assert_eq(_ativas(), ["ui_right"] as Array[String], "toque emulado entregue ao no move o stick")
	botao_mouse.pressed = false
	Input.parse_input_event(botao_mouse)
	Input.flush_buffered_events()
	await _espera()
	assert_eq(_ativas().size(), 0, "soltar o mouse zera as ui")
	get_window().window_input.disconnect(_ao_ver_na_janela)
	# no invisivel: o mesmo toque emulado nao move
	_joy.visible = false
	var toque_oculto: InputEventScreenTouch = InputEventScreenTouch.new()
	toque_oculto.index = 0
	toque_oculto.position = Vector2(20, 30)
	toque_oculto.pressed = true
	_sub.push_input(toque_oculto, true)
	_arrasto(0, Vector2(80, 30), Vector2(60, 0))
	await _espera()
	assert_eq(_ativas().size(), 0, "no com visible=false nao reage ao toque")
	_toque(0, Vector2(80, 30), false)


func test_C236_visibility_mode_do_touchscreenbutton_e_defaults_do_stick_no_contexto_do_motor() -> void:
	var botao: TouchScreenButton = TouchScreenButton.new()
	assert_eq(botao.visibility_mode, TouchScreenButton.VISIBILITY_ALWAYS, "default do botao e ALWAYS")
	botao.free()
	_monta(VirtualJoystick.JOYSTICK_FIXED)
	var so_toque: TouchScreenButton = TouchScreenButton.new()
	so_toque.visibility_mode = TouchScreenButton.VISIBILITY_TOUCHSCREEN_ONLY
	_sub.add_child(so_toque)
	await _espera()
	# O motor devolve true para is_touchscreen_available com emulate_touch_from_mouse ligado (project.godot:67):
	# em desktop e em web sem toque o botao TOUCHSCREEN_ONLY fica visivel. O caso com e sem hasTouch no
	# navegador so se mede no export web (game-smoke), nao no GUT.
	assert_true(DisplayServer.is_touchscreen_available(), "com a emulacao ligada o motor diz que ha tela de toque")
	assert_true(so_toque.is_visible_in_tree(), "LACUNA ADR 0007 d9: TOUCHSCREEN_ONLY nao esconde o botao no contexto emulado")
	var padrao: VirtualJoystick = VirtualJoystick.new()
	assert_eq(padrao.visibility_mode, VirtualJoystick.VISIBILITY_ALWAYS, "VirtualJoystick nao tem modo so-toque: default ALWAYS")
	assert_eq(padrao.deadzone_ratio, 0.0, "default nativo deadzone_ratio")
	assert_eq(padrao.joystick_size, 100.0, "default nativo joystick_size")
	assert_eq(padrao.tip_size, 50.0, "default nativo tip_size")
	assert_eq(padrao.clampzone_ratio, 1.0, "default nativo clampzone_ratio")
	padrao.free()
