extends GutTest

# f975 T2: a tela de resultado nao deixa o Espaco da luta pular o resultado. Eventos reais por `push_input` num
# SubViewport proprio, relogio injetado (ms) e `trocar_cena` espiao; nenhum handler e chamado direto.

const CENA_RESULTADO: String = "res://menus/LutaConcluida.tscn"
const APOSTA: float = 80.0
const ABERTURA_MS: int = 10000
const FOLGA: float = 5.0

var _dinheiro: float = 0.0
var _tipo_luta: Variant = null
var _feitos: Dictionary = {}
var _galo: Galo = null
var _agora: int = ABERTURA_MS
var _destinos: Array[String] = []
var _vp: SubViewport = null
var _cena: Control = null


func before_each() -> void:
	_dinheiro = Dados.dinheiro
	_tipo_luta = Global.tipo_luta_iniciado
	_feitos = Global.feitos_luta
	_galo = Global.galo_selecionado
	Global.galo_selecionado = null
	Global.feitos_luta = {}
	_agora = ABERTURA_MS
	_destinos = []
	_vp = SubViewport.new()
	_vp.size = Quadro.tamanho()
	add_child_autofree(_vp)
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.set_dados_luta(Global.resultado.PERDEU, APOSTA)
	# Derrota na rua paga 0: o saldo da abertura paga a revanche e sobra a folga
	Dados.dinheiro = _entrada() + FOLGA


func after_each() -> void:
	Dados.dinheiro = _dinheiro
	Global.tipo_luta_iniciado = _tipo_luta
	Global.feitos_luta = _feitos
	Global.galo_selecionado = _galo


func _entrada() -> float:
	return Balanceamento.padrao().entrada_rinha


func _abre() -> void:
	_cena = (load(CENA_RESULTADO) as PackedScene).instantiate() as Control
	_cena.set("relogio_ms", func() -> int: return _agora)
	_cena.set("trocar_cena", func(destino: String) -> void: _destinos.append(destino))
	_vp.add_child(_cena)
	await wait_process_frames(2)


func _passou(ms: int) -> void:
	_agora = ABERTURA_MS + ms


func _botao(nome: String) -> Button:
	return _cena.get_node(nome) as Button


func _tecla(codigo: Key, apertada: bool, eco: bool = false) -> void:
	var ev: InputEventKey = InputEventKey.new()
	ev.keycode = codigo
	ev.physical_keycode = codigo
	ev.pressed = apertada
	ev.echo = eco
	_vp.push_input(ev, true)


func _bate(codigo: Key) -> void:
	_tecla(codigo, true)
	_tecla(codigo, false)


func _leva_o_foco_a_revanche() -> void:
	_bate(KEY_LEFT)
	assert_eq(_vp.gui_get_focus_owner(), _botao("Revanche"), "fixture: a seta levou o foco a Revanche")


func _mouse(pos: Vector2, apertado: bool) -> void:
	var ev: InputEventMouseButton = InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = apertado
	ev.position = pos
	ev.global_position = pos
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if apertado else 0
	_vp.push_input(ev, true)


func _arrasta(pos: Vector2) -> void:
	var ev: InputEventMouseMotion = InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	_vp.push_input(ev, true)


func test_C2423_aceitar_apertado_antes_da_tela_nao_troca_ao_soltar() -> void:
	_tecla(KEY_SPACE, true)
	await _abre()
	assert_eq(_vp.gui_get_focus_owner(), _botao("VoltarMenu"), "C2423: foco em Continuar")
	_passou(900)
	_tecla(KEY_SPACE, false)
	assert_eq(_destinos.size(), 0, "C2423: soltar o que foi apertado antes da tela nao troca")


func test_C2424_aperto_aos_599_ms_nao_troca_e_aos_600_ms_troca_na_soltura() -> void:
	await _abre()
	_passou(599)
	_tecla(KEY_SPACE, true)
	_passou(900)
	_tecla(KEY_SPACE, false)
	assert_eq(_destinos.size(), 0, "C2424: apertado aos 599 ms nao troca")
	_passou(600)
	_tecla(KEY_SPACE, true)
	assert_eq(_destinos.size(), 0, "C2424: nada no aperto")
	_tecla(KEY_SPACE, false)
	assert_eq(_destinos.size(), 1, "C2424: apertado aos 600 ms troca uma vez na soltura")
	assert_eq(_destinos[0] if not _destinos.is_empty() else "", _cena.get("destino"), "C2424: vai ao destino")


func test_C2425_revanche_solta_de_aperto_anterior_a_tela_nao_troca_nem_cobra() -> void:
	_tecla(KEY_SPACE, true)
	await _abre()
	_leva_o_foco_a_revanche()
	_passou(900)
	_tecla(KEY_SPACE, false)
	assert_eq(_destinos.size(), 0, "C2425: antes de abrir nao troca")
	assert_eq(Dados.get_dinheiro(), _entrada() + FOLGA, "C2425: antes de abrir nao cobra")


func test_C2425_revanche_apertada_dentro_da_janela_nao_troca_nem_cobra() -> void:
	await _abre()
	_leva_o_foco_a_revanche()
	_passou(599)
	_tecla(KEY_SPACE, true)
	_passou(900)
	_tecla(KEY_SPACE, false)
	assert_eq(_destinos.size(), 0, "C2425: dentro da janela nao troca")
	assert_eq(Dados.get_dinheiro(), _entrada() + FOLGA, "C2425: dentro da janela nao cobra")


func test_C2425_revanche_apertada_depois_da_janela_troca_e_cobra_uma_vez() -> void:
	await _abre()
	_leva_o_foco_a_revanche()
	_passou(600)
	_bate(KEY_SPACE)
	assert_eq(_destinos, [Global.CENA_RINGUE] as Array[String], "C2425: depois da janela troca uma vez")
	assert_eq(Dados.get_dinheiro(), FOLGA, "C2425: a entrada e cobrada uma vez")


func test_C2426_espaco_segurado_com_eco_depois_da_janela_nao_troca() -> void:
	await _abre()
	_passou(300)
	_tecla(KEY_SPACE, true)
	_passou(700)
	_tecla(KEY_SPACE, true, true)
	_tecla(KEY_SPACE, true, true)
	_tecla(KEY_SPACE, false)
	assert_eq(_destinos.size(), 0, "C2426: o eco da tecla segurada nao arma o botao")


func test_C2427_apertos_dentro_da_janela_nao_ficam_pendentes() -> void:
	await _abre()
	for i: int in 5:
		_passou(100 + i * 100)
		_bate(KEY_SPACE)
	_passou(2000)
	await wait_process_frames(2)
	assert_eq(_destinos.size(), 0, "C2427: nada pendente depois da janela")
	_bate(KEY_SPACE)
	assert_eq(_destinos.size(), 1, "C2427: o sexto aperto, novo, troca uma vez")


func test_C2428_enter_e_enter_do_numerico_seguem_a_guarda() -> void:
	await _abre()
	for codigo: Key in [KEY_ENTER, KEY_KP_ENTER] as Array[Key]:
		_passou(599)
		_destinos.clear()
		_bate(codigo)
		assert_eq(_destinos.size(), 0, "C2428: %s dentro da janela" % OS.get_keycode_string(codigo))
		_passou(600)
		_bate(codigo)
		assert_eq(_destinos.size(), 1, "C2428: %s depois da janela" % OS.get_keycode_string(codigo))


func test_C2429_mouse_aos_0_ms_aperta_sem_trocar_e_troca_ao_soltar() -> void:
	await _abre()
	var continuar: Button = _botao("VoltarMenu")
	var centro: Vector2 = continuar.get_global_rect().get_center()
	_mouse(centro, true)
	assert_eq(continuar.get_draw_mode(), BaseButton.DRAW_PRESSED, "C2429: desenhado apertado")
	assert_eq(_destinos.size(), 0, "C2429: nada no aperto")
	_mouse(centro, false)
	assert_eq(_destinos.size(), 1, "C2429: soltar dentro troca uma vez")


func test_C2430_continuar_arrastado_para_fora_cancela() -> void:
	await _abre()
	var fora: Vector2 = Vector2(10.0, 10.0)
	_mouse(_botao("VoltarMenu").get_global_rect().get_center(), true)
	_arrasta(fora)
	assert_eq(_destinos.size(), 0, "C2430: Continuar antes de soltar")
	_mouse(fora, false)
	assert_eq(_destinos.size(), 0, "C2430: Continuar solto fora nao troca")


func test_C2430_revanche_arrastada_para_fora_cancela() -> void:
	await _abre()
	var fora: Vector2 = Vector2(10.0, 10.0)
	_mouse(_botao("Revanche").get_global_rect().get_center(), true)
	_arrasta(fora)
	assert_eq(_destinos.size(), 0, "C2430: Revanche antes de soltar")
	_mouse(fora, false)
	assert_eq(_destinos.size(), 0, "C2430: Revanche solta fora nao troca")
