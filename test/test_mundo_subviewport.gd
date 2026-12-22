extends GutTest
## Mundo em SubViewport com as variantes A (fator fracionario), B (fator inteiro) e OFF (sem container) (f851 T5).
## Entrada: o viewport raiz do GUT nao entrega toque a Control; o container e os controles vao dentro de um SubViewport de
## teste e o evento entra por `push_input(ev, true)` (coordenadas locais), como em `test_controles_toque`.
## Render dos galos (3 SubViewport por galo) so existe com janela: no headless o trecho fica pending (rode sem `--headless`).

const CENA_RINGUE: String = "res://Ringue.tscn"
const GALO_RHODE: String = "res://dados/galos/rhode_island_red.tres"
const GALO_PLYMOUTH: String = "res://dados/galos/plymouth_rock.tres"
const QUADRO: Vector2 = Vector2(480.0, 270.0)
const VARIANTES: Array[MundoSubViewport.Variante] = [
	MundoSubViewport.Variante.A, MundoSubViewport.Variante.B, MundoSubViewport.Variante.OFF
]
const COM_CONTAINER: Array[MundoSubViewport.Variante] = [MundoSubViewport.Variante.A, MundoSubViewport.Variante.B]
const PRIVADAS: Array[String] = ["toque_esquerda", "toque_direita", "toque_cima", "toque_baixo", "toque_ataque"]
## Mesmos numeros do `test_baseline_mecanica` (C257): distancia ao centro [maior que nao sai, menor que sai].
const SAIDA_JOGADOR: Array[int] = [90, 91]
const TOL: float = 0.01

const JANELA_PADRAO: Vector2i = Vector2i(960, 540)
## C484: janela mais larga que 16:9 (915x412 css a dpr 3,5) e mais alta (1440x1080).
const JANELA_LARGA: Vector2i = Vector2i(3202, 1442)
const JANELA_ALTA: Vector2i = Vector2i(1440, 1080)
const CENA_MENU: String = "res://menus/MenuIniciar.tscn"

var _tecla_pressionada: bool = false
var _janela_anterior: Vector2i = Vector2i.ZERO


class Sonda:
	extends Node
	var recebidos: Array[InputEvent] = []

	func _input(evento: InputEvent) -> void:
		recebidos.append(evento)

	func do_tipo(tipo: Variant) -> Array[InputEvent]:
		var achados: Array[InputEvent] = []
		for ev: InputEvent in recebidos:
			if is_instance_of(ev, tipo):
				achados.append(ev)
		return achados


func before_each() -> void:
	Global.set_galo_selecionado(load(GALO_RHODE) as Galo)
	Global.set_galo_inimigo(load(GALO_PLYMOUTH) as Galo)
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	ControlesToque.esquecer_toque_real()
	_tecla_pressionada = false
	_janela_anterior = get_tree().root.size


func after_each() -> void:
	get_tree().paused = false
	# o raiz nao vaza para outra suite: stretch e aspecto do projeto (integer, keep) e a janela da suite
	get_tree().root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	get_tree().root.size = _janela_anterior
	Input.action_release("ui_right")
	if _tecla_pressionada:
		Input.parse_input_event(_tecla(false))
		Input.flush_buffered_events()
	for acao: String in PRIVADAS:
		Input.action_release(acao)
	for acao: String in ControlesToque.ACOES_JOGO:
		Input.action_release(acao)
	ControlesToque.esquecer_toque_real()
	Global.set_galo_selecionado(null)
	Global.set_galo_inimigo(null)
	Global.set_tipo_luta_iniciado(null)


func _sub_teste() -> SubViewport:
	var sub: SubViewport = SubViewport.new()
	sub.size = Vector2i(QUADRO)
	add_child_autofree(sub)
	return sub


## Ringue na variante pedida dentro de um SubViewport de teste (o pai que receberia o wrapper), com a mudanca de pai ja feita.
func _ringue_em(sub: SubViewport, variante: MundoSubViewport.Variante) -> Ringue:
	var r: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	r.variante_mundo = variante
	sub.add_child(r)
	await wait_physics_frames(3)
	return r


func _ringue(variante: MundoSubViewport.Variante) -> Ringue:
	var r: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	r.variante_mundo = variante
	add_child_autofree(r)
	await wait_physics_frames(3)
	r.jogador.terminou = true
	r.inimigo.terminou = true
	r.timer_terminou.stop()
	return r


func _toque(sub: SubViewport, indice: int, pos: Vector2, apertado: bool) -> void:
	var ev: InputEventScreenTouch = InputEventScreenTouch.new()
	ev.index = indice
	ev.position = pos
	ev.pressed = apertado
	sub.push_input(ev, true)


func _arrasto(sub: SubViewport, indice: int, pos: Vector2, rel: Vector2) -> void:
	var ev: InputEventScreenDrag = InputEventScreenDrag.new()
	ev.index = indice
	ev.position = pos
	ev.relative = rel
	sub.push_input(ev, true)


func _tecla(apertada: bool) -> InputEventKey:
	var ev: InputEventKey = InputEventKey.new()
	ev.keycode = KEY_RIGHT
	ev.physical_keycode = KEY_RIGHT
	ev.pressed = apertada
	return ev


## Teleporta o galo ao centro, espera o contato registrar, leva-o a `d` px do centro e devolve se a luta terminou
## (a mesma sequencia do `test_baseline_mecanica`).
func _saiu(r: Ringue, galo: CharacterBody2D, d: int) -> bool:
	r.terminou = false
	r.resultado_luta = null
	galo.global_position = Vector2(240.0, 133.0)
	await wait_physics_frames(3)
	r.timer_terminou.stop()
	r.terminou = false
	galo.global_position = Vector2(240.0 + d, 133.0)
	await wait_physics_frames(3)
	r.timer_terminou.stop()
	return r.terminou


# --- C471: chave unica ---------------------------------------------------------------------------------------------


func test_C471_chave_unica_escolhe_a_variante_e_valor_invalido_cai_no_padrao() -> void:
	assert_eq(MundoSubViewport.PADRAO, MundoSubViewport.Variante.A, "padrao registrado: A (decisao do dono no portao T7)")
	var nativo: Dictionary = {
		"--mundo=A": MundoSubViewport.Variante.A,
		"--mundo=B": MundoSubViewport.Variante.B,
		"--mundo=off": MundoSubViewport.Variante.OFF,
		"--mundo=b": MundoSubViewport.Variante.B,
	}
	for arg: String in nativo:
		var v: MundoSubViewport.Variante = MundoSubViewport.variante_de_ambiente(false, true, PackedStringArray([arg]), null)
		assert_eq(v, nativo[arg], "nativo debug: %s" % arg)
	var web: Dictionary = {"A": MundoSubViewport.Variante.A, "B": MundoSubViewport.Variante.B, "off": MundoSubViewport.Variante.OFF}
	for valor: String in web:
		var vw: MundoSubViewport.Variante = MundoSubViewport.variante_de_ambiente(true, true, PackedStringArray(), valor)
		assert_eq(vw, web[valor], "web debug: ?mundo=%s" % valor)
	for invalido: Variant in ["zzz", "", "C", "AB", null, 7]:
		assert_eq(MundoSubViewport.variante_de(invalido), MundoSubViewport.PADRAO, "valor invalido %s cai no padrao" % str(invalido))
	var ausente: MundoSubViewport.Variante = MundoSubViewport.variante_de_ambiente(false, true, PackedStringArray(), null)
	assert_eq(ausente, MundoSubViewport.PADRAO, "sem a chave: padrao")
	var release: MundoSubViewport.Variante = MundoSubViewport.variante_de_ambiente(false, false, PackedStringArray(["--mundo=A"]), null)
	assert_eq(release, MundoSubViewport.PADRAO, "release ignora a chave")


# --- C472: fator fracionario (A) x inteiro (B) ---------------------------------------------------------------------


func test_C472_variante_A_preenche_a_janela_e_B_usa_fator_inteiro_com_barras() -> void:
	# Fixtures de `01-medidas-resolucoes.md` (480x270): [janela css, dpr, fator P2 (A), fator P1 (B)].
	var casos: Array = [
		[Vector2(853.0, 355.0), 1.5, 1.97, 1.0],
		[Vector2(915.0, 412.0), 3.5, 5.34, 5.0],
		[Vector2(824.0, 384.0), 3.75, 5.33, 5.0],
		[Vector2(1280.0, 720.0), 1.5, 4.0, 4.0],
	]
	for caso: Array in casos:
		var css: Vector2 = caso[0]
		var dpr: float = SafeAreaFonte.dpr_de(true, func() -> Variant: return caso[1])
		var janela: Vector2 = MundoSubViewport.fisica(css, dpr)
		var fa: float = MundoSubViewport.fator(MundoSubViewport.Variante.A, janela, QUADRO)
		var fb: float = MundoSubViewport.fator(MundoSubViewport.Variante.B, janela, QUADRO)
		assert_almost_eq(fa, float(caso[2]), TOL, "A fracionario em %s dpr %s" % [css, dpr])
		assert_eq(fb, float(caso[3]), "B inteiro em %s dpr %s" % [css, dpr])
		var tam_a: Vector2 = MundoSubViewport.tamanho_na_tela(MundoSubViewport.Variante.A, janela, QUADRO)
		var tam_b: Vector2 = MundoSubViewport.tamanho_na_tela(MundoSubViewport.Variante.B, janela, QUADRO)
		var folga_a: float = minf(janela.x - tam_a.x, janela.y - tam_a.y)
		assert_almost_eq(folga_a, 0.0, 0.001, "A preenche a janela no eixo limitante em %s dpr %s" % [css, dpr])
		assert_eq(tam_b, QUADRO * fb, "B = quadro x fator inteiro em %s dpr %s" % [css, dpr])
		assert_lte(tam_b.x, tam_a.x + 0.001, "B nunca passa de A (barras em B)")
	var janela_s23: Vector2 = MundoSubViewport.fisica(Vector2(915.0, 412.0), 3.5)
	var a: MundoSubViewport.Montagem = MundoSubViewport.criar(MundoSubViewport.Variante.A, janela_s23, QUADRO)
	var b: MundoSubViewport.Montagem = MundoSubViewport.criar(MundoSubViewport.Variante.B, janela_s23, QUADRO)
	assert_eq(a.container.scale.x, 1.0, "container A na escala 1: o raiz fracionario (aplicar_raiz) ja amplia pelo fator da variante")
	assert_eq(b.container.scale.x, 1.0, "container B: a escala inteira do raiz basta")
	assert_eq(a.mundo.size, Vector2i(480, 270), "mundo A: 480x270")
	assert_eq(b.mundo.size, Vector2i(480, 270), "mundo B: 480x270")
	a.raiz.free()
	b.raiz.free()


func test_C472_estado_real_do_raiz_A_fracionario_preenche_B_inteiro_e_restaura() -> void:
	# O raiz do projeto e `integer` e so desenha o quadro (barras fora). A troca o `content_scale_stretch` em runtime (sob a
	# flag) e restaura ao sair; B nao mexe. Janela fora de proporcao inteira: 1280x533 (853x355 css a dpr 1,5, `01-medidas`).
	var raiz: Window = get_tree().root
	var tamanho_anterior: Vector2i = raiz.size
	var stretch_anterior: Window.ContentScaleStretch = raiz.content_scale_stretch
	assert_eq(ProjectSettings.get_setting("display/window/stretch/scale_mode"), "integer", "project.godot: integer (nao alterado)")
	raiz.size = Vector2i(1280, 533)
	await get_tree().process_frame
	var sub_b: SubViewport = _sub_teste()
	var rb: Ringue = await _ringue_em(sub_b, MundoSubViewport.Variante.B)
	await get_tree().process_frame
	assert_eq(raiz.content_scale_stretch, Window.CONTENT_SCALE_STRETCH_INTEGER, "B nao muda o raiz")
	assert_almost_eq(raiz.get_final_transform().get_scale().y, 1.0, TOL, "B: raiz em fator inteiro 1 (barras)")
	rb.free()
	await get_tree().process_frame
	var sub_a: SubViewport = _sub_teste()
	var ra: Ringue = await _ringue_em(sub_a, MundoSubViewport.Variante.A)
	await get_tree().process_frame
	assert_eq(raiz.content_scale_stretch, Window.CONTENT_SCALE_STRETCH_FRACTIONAL, "A: raiz em stretch fracionario")
	var escala: float = raiz.get_final_transform().get_scale().y
	assert_almost_eq(escala, 533.0 / 270.0, TOL, "A: escala real do raiz = janela / quadro (fracionaria)")
	assert_almost_eq(QUADRO.y * escala, float(raiz.size.y), 0.5, "A: o mundo preenche a altura da janela")
	assert_eq(ra.mundo.container.scale, Vector2.ONE, "A: container na escala 1 dentro do raiz fracionario")
	ra.free()
	await get_tree().process_frame
	assert_eq(raiz.content_scale_stretch, stretch_anterior, "ao sair da A o raiz volta ao stretch anterior")
	raiz.size = tamanho_anterior
	await get_tree().process_frame


func test_f862_T2_raiz_vai_a_fracionario_keep_sob_b_e_off_so_com_janela_menor_que_o_quadro() -> void:
	var raiz: Window = get_tree().root
	for variante: MundoSubViewport.Variante in [MundoSubViewport.Variante.B, MundoSubViewport.Variante.OFF]:
		var rotulo: String = MundoSubViewport.nome_de(variante)
		raiz.size = Vector2i(960, 540)
		await get_tree().process_frame
		assert_false(MundoSubViewport.aplicar_raiz(raiz, variante), "%s: razao >= 1 nao mexe no raiz" % rotulo)
		assert_eq(raiz.content_scale_stretch, Window.CONTENT_SCALE_STRETCH_INTEGER, "%s: raiz segue integer" % rotulo)
		raiz.size = Vector2i(400, 225)
		await get_tree().process_frame
		var tomou: bool = MundoSubViewport.aplicar_raiz(raiz, variante)
		assert_true(tomou, "%s: razao < 1 toma um uso do raiz" % rotulo)
		assert_eq(raiz.content_scale_stretch, Window.CONTENT_SCALE_STRETCH_FRACTIONAL, "%s: raiz fracionario" % rotulo)
		assert_eq(raiz.content_scale_aspect, Window.CONTENT_SCALE_ASPECT_KEEP, "%s: raiz keep (barras, sem expand)" % rotulo)
		MundoSubViewport.restaurar_raiz(raiz, tomou)
		assert_eq(raiz.content_scale_stretch, Window.CONTENT_SCALE_STRETCH_INTEGER, "%s: restaura o stretch do projeto" % rotulo)
		assert_eq(raiz.content_scale_aspect, Window.CONTENT_SCALE_ASPECT_KEEP, "%s: restaura o aspecto do projeto" % rotulo)


# --- C467: entrada atravessa o container ---------------------------------------------------------------------------


func test_C467_toque_e_mouse_atravessam_o_container_com_posicao_no_espaco_do_mundo() -> void:
	# [variante, janela css, dpr, escala esperada do container]
	var casos: Array = [
		[MundoSubViewport.Variante.B, Vector2(915.0, 412.0), 3.5, 1.0],
		[MundoSubViewport.Variante.A, Vector2(853.0, 355.0), 1.5, 1.0],
	]
	for caso: Array in casos:
		var sub: SubViewport = _sub_teste()
		var janela: Vector2 = MundoSubViewport.fisica(caso[1], caso[2])
		var m: MundoSubViewport.Montagem = MundoSubViewport.criar(caso[0], janela, QUADRO)
		var sonda: Sonda = Sonda.new()
		m.mundo.add_child(sonda)
		sub.add_child(m.raiz)
		await wait_physics_frames(2)
		var escala: float = caso[3]
		assert_almost_eq(m.container.scale.x, escala, 0.01, "escala do container da variante")
		var onde: Vector2 = Vector2(100.0, 50.0)
		_toque(sub, 0, onde, true)
		_toque(sub, 0, onde, false)
		var clique: InputEventMouseButton = InputEventMouseButton.new()
		clique.button_index = MOUSE_BUTTON_LEFT
		clique.position = onde
		clique.pressed = true
		sub.push_input(clique, true)
		var solto: InputEventMouseButton = clique.duplicate() as InputEventMouseButton
		solto.pressed = false
		sub.push_input(solto, true)
		var toques: Array[InputEvent] = sonda.do_tipo(InputEventScreenTouch)
		var cliques: Array[InputEvent] = sonda.do_tipo(InputEventMouseButton)
		assert_gt(toques.size(), 0, "InputEventScreenTouch chegou ao no sonda dentro do SubViewport (%s)" % MundoSubViewport.nome_de(caso[0]))
		assert_gt(cliques.size(), 0, "InputEventMouseButton chegou ao no sonda dentro do SubViewport (%s)" % MundoSubViewport.nome_de(caso[0]))
		for ev: InputEvent in toques:
			var t: InputEventScreenTouch = ev as InputEventScreenTouch
			assert_almost_eq(t.position.x, onde.x / escala, 0.1, "posicao x do toque no espaco do mundo")
			assert_almost_eq(t.position.y, onde.y / escala, 0.1, "posicao y do toque no espaco do mundo")
		for ev: InputEvent in cliques:
			var c: InputEventMouseButton = ev as InputEventMouseButton
			assert_almost_eq(c.position.x, onde.x / escala, 0.1, "posicao x do clique no espaco do mundo")
			assert_almost_eq(c.position.y, onde.y / escala, 0.1, "posicao y do clique no espaco do mundo")


# --- C468: controles fora do mundo ---------------------------------------------------------------------------------


func test_C468_controles_de_toque_e_pausa_ficam_fora_do_mundo_e_respondem_nas_variantes_A_e_B() -> void:
	for variante: MundoSubViewport.Variante in COM_CONTAINER:
		var rotulo: String = MundoSubViewport.nome_de(variante)
		var sub: SubViewport = _sub_teste()
		var r: Ringue = await _ringue_em(sub, variante)
		assert_not_null(r.mundo, "%s: montagem criada" % rotulo)
		var mundo: SubViewport = r.mundo.mundo
		assert_true(mundo.is_ancestor_of(r), "%s: o Ringue esta dentro do SubViewport" % rotulo)
		assert_false(mundo.is_ancestor_of(r.controles), "%s: ControlesToque fora do mundo" % rotulo)
		assert_false(mundo.is_ancestor_of(r.botao_pausa), "%s: botao de pausa fora do mundo" % rotulo)
		assert_false(mundo.is_ancestor_of(r.overlay_pausa), "%s: overlay de pausa fora do mundo" % rotulo)
		assert_eq(r.mundo.raiz.get_parent(), sub, "%s: o wrapper ocupa o lugar do Ringue no pai" % rotulo)
		r.controles.visible = true
		await wait_physics_frames(2)
		# pausa: toque pressionado no centro do botao
		var rect_pausa: Rect2 = Rect2(r.botao_pausa.position, r.botao_pausa.size)
		_toque(sub, 0, rect_pausa.get_center(), true)
		_toque(sub, 0, rect_pausa.get_center(), false)
		assert_true(get_tree().paused, "%s: o toque no botao de pausa pausa a luta" % rotulo)
		r.retomar()
		# stick: toque no centro e arrasto para a direita; ataque: toque no centro do botao
		var pecas: Dictionary = r.controles.rects()
		var stick: Rect2 = pecas["stick"]
		var ataque: Rect2 = pecas["ataque"]
		_toque(sub, 1, stick.get_center(), true)
		_arrasto(sub, 1, stick.get_center() + Vector2(8.0, 0.0), Vector2(8.0, 0.0))
		_toque(sub, 2, ataque.get_center(), true)
		await wait_physics_frames(3)
		assert_gt(Input.get_action_strength("toque_direita"), 0.0, "%s: o stick fora do mundo recebe o toque" % rotulo)
		assert_true(Input.is_action_pressed("toque_ataque"), "%s: o botao de ataque fora do mundo recebe o toque" % rotulo)
		_toque(sub, 1, stick.get_center(), false)
		_toque(sub, 2, ataque.get_center(), false)
		r.controles.soltar_tudo()


# --- C469: teclado e acoes nao passam pelo container ---------------------------------------------------------------


func test_C469_acoes_e_teclado_funcionam_com_o_container_ativo() -> void:
	for variante: MundoSubViewport.Variante in COM_CONTAINER:
		var rotulo: String = MundoSubViewport.nome_de(variante)
		var sub: SubViewport = _sub_teste()
		var r: Ringue = await _ringue_em(sub, variante)
		assert_not_null(r.mundo, "%s: container ativo" % rotulo)
		await get_tree().process_frame
		Input.action_press("ui_right")
		assert_true(Input.is_action_pressed("ui_right"), "%s: is_action_pressed com a acao" % rotulo)
		assert_true(Input.is_action_just_pressed("ui_right"), "%s: is_action_just_pressed com a acao" % rotulo)
		Input.action_release("ui_right")
		assert_false(Input.is_action_pressed("ui_right"), "%s: acao solta" % rotulo)
		_tecla_pressionada = true
		Input.parse_input_event(_tecla(true))
		Input.flush_buffered_events()
		assert_true(Input.is_action_pressed("ui_right"), "%s: a tecla real aperta ui_right" % rotulo)
		Input.parse_input_event(_tecla(false))
		Input.flush_buffered_events()
		_tecla_pressionada = false
		assert_false(Input.is_action_pressed("ui_right"), "%s: tecla solta" % rotulo)


# --- C470: filtro Nearest ------------------------------------------------------------------------------------------


func test_C470_filtro_nearest_lido_no_container_e_no_subviewport_e_o_projeto_nao_mudou() -> void:
	for variante: MundoSubViewport.Variante in COM_CONTAINER:
		var rotulo: String = MundoSubViewport.nome_de(variante)
		var sub: SubViewport = _sub_teste()
		var r: Ringue = await _ringue_em(sub, variante)
		var container: SubViewportContainer = r.mundo.container
		assert_eq(container.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "%s: filtro do container lido = Nearest" % rotulo)
		assert_eq(
			r.mundo.mundo.canvas_item_default_texture_filter,
			Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST,
			"%s: filtro padrao dos itens do SubViewport lido = Nearest (o SubViewport nasce Linear)" % rotulo
		)
		var visual: GaloVisual = r.jogador.visual
		assert_eq(visual.sprite.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "%s: sprite do galo segue Nearest" % rotulo)
	var cfg: ConfigFile = ConfigFile.new()
	assert_eq(cfg.load("res://project.godot"), OK, "project.godot lido")
	assert_eq(
		cfg.get_value("rendering", "textures/canvas_textures/default_texture_filter", -1),
		0,
		"default_texture_filter do projeto continua 0 (Nearest) no arquivo"
	)
	assert_eq(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter"), 0, "setting do projeto Nearest")


# --- C465: luta monta nas 3 configuracoes; galos aninhados ---------------------------------------------------------


func test_C465_luta_monta_e_galos_renderizam_nas_3_configuracoes() -> void:
	for variante: MundoSubViewport.Variante in VARIANTES:
		var rotulo: String = MundoSubViewport.nome_de(variante)
		var r: Ringue = await _ringue(variante)
		assert_eq(r.mundo == null, variante == MundoSubViewport.Variante.OFF, "%s: container so fora do OFF" % rotulo)
		for galo: Node in [r.jogador, r.inimigo]:
			var visual: GaloVisual = (galo as Jogador).visual if galo is Jogador else (galo as Inimigo).visual
			assert_not_null(visual, "%s: o galo tem GaloVisual" % rotulo)
			if variante != MundoSubViewport.Variante.OFF:
				assert_true(r.mundo.mundo.is_ancestor_of(visual), "%s: GaloVisual dentro do SubViewport do mundo" % rotulo)
			if DisplayServer.get_name() == "headless":
				continue
			assert_not_null(visual.quadro, "%s: quadro montado" % rotulo)
			var internos: int = 0
			for filho: Node in visual.quadro.get_children():
				if filho is SubViewport:
					internos += 1
					if variante != MundoSubViewport.Variante.OFF:
						assert_true(r.mundo.mundo.is_ancestor_of(filho), "%s: SubViewport do galo aninhado no mundo" % rotulo)
			assert_eq(internos, 3, "%s: 3 SubViewport por galo (cor, ids, final)" % rotulo)
			await wait_physics_frames(3)
			var textura: Texture2D = visual.quadro.textura()
			assert_gt(textura.get_width(), 0, "%s: textura do galo valida" % rotulo)
			assert_not_null(textura.get_image(), "%s: a textura do galo devolve imagem" % rotulo)
	if DisplayServer.get_name() == "headless":
		pending("render dos 3 SubViewport por galo so com janela (GaloVisual nao monta o quadro no headless)")


# --- C466: mecanica identica nas 3 configuracoes -------------------------------------------------------------------


func test_C466_ring_out_e_geometria_iguais_ao_baseline_nas_3_configuracoes() -> void:
	for variante: MundoSubViewport.Variante in VARIANTES:
		var rotulo: String = MundoSubViewport.nome_de(variante)
		var r: Ringue = await _ringue(variante)
		if variante != MundoSubViewport.Variante.OFF:
			assert_true(r.mundo.mundo.is_ancestor_of(r), "%s: o Ringue (areas, galos, camera) esta no SubViewport do mundo" % rotulo)
		var ringue: Area2D = r.get_node("Ringue") as Area2D
		var limite: Area2D = r.get_node("LimiteIA") as Area2D
		assert_eq((ringue.get_node("AreaRingue") as CollisionShape2D).global_position, Vector2(240.0, 133.0), "%s: centro do ringue" % rotulo)
		assert_eq(((ringue.get_node("AreaRingue") as CollisionShape2D).shape as CircleShape2D).radius, 80.0, "%s: AreaRingue r=80" % rotulo)
		assert_eq(((limite.get_node("AreaLimiteIA") as CollisionShape2D).shape as CircleShape2D).radius, 64.0, "%s: LimiteIA r=64" % rotulo)
		var dentro: bool = await _saiu(r, r.jogador, SAIDA_JOGADOR[0])
		assert_false(dentro, "%s: a %d px do centro o jogador ainda esta no ringue" % [rotulo, SAIDA_JOGADOR[0]])
		var fora: bool = await _saiu(r, r.jogador, SAIDA_JOGADOR[1])
		assert_true(fora, "%s: a %d px do centro o jogador saiu" % [rotulo, SAIDA_JOGADOR[1]])
		assert_eq(r.resultado_luta, Global.resultado.PERDEU, "%s: jogador fora -> PERDEU" % rotulo)
		assert_true(r.faixa_fim.visible, "%s: K.O! visivel" % rotulo)


# --- T8: variante A padrao, sem barras, quadro = retangulo seguro -------------------------------------------------------


func _janela(tamanho: Vector2i) -> void:
	get_tree().root.size = tamanho
	await get_tree().process_frame


## Retangulo de um `Control` do mundo na tela (px do raiz): transform do mundo + origem do container (escala 1).
func _na_tela(no: Control, mundo: MundoSubViewport.Montagem) -> Rect2:
	var local: Rect2 = no.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, no.size)
	return Rect2(local.position + mundo.container.position, local.size)


func test_C473_chave_unica_monta_a_luta_nos_3_estados_e_o_sem_container_e_alcancavel_como_padrao() -> void:
	for variante: MundoSubViewport.Variante in VARIANTES:
		var rotulo: String = MundoSubViewport.nome_de(variante)
		var r: Ringue = await _ringue(variante)
		assert_true(r.is_inside_tree(), "%s: a luta montou" % rotulo)
		assert_not_null(r.jogador.visual, "%s: o galo do jogador tem GaloVisual" % rotulo)
		assert_not_null(r.inimigo.visual, "%s: o galo do inimigo tem GaloVisual" % rotulo)
		assert_eq(r.mundo == null, variante == MundoSubViewport.Variante.OFF, "%s: container so fora do estado sem container" % rotulo)
	# Constante do padrao = OFF: nem flag nem variante injetada, e a luta monta sem container
	var off: MundoSubViewport.Variante = MundoSubViewport.Variante.OFF
	assert_eq(MundoSubViewport.variante_de_ambiente(false, true, PackedStringArray(), null, off), off, "padrao OFF: sem flag")
	assert_eq(MundoSubViewport.variante_de("zzz", off), off, "padrao OFF: valor invalido")
	assert_eq(MundoSubViewport.variante_de_ambiente(false, true, PackedStringArray(["--mundo=A"]), null, off), MundoSubViewport.Variante.A, "a flag segue valendo sobre o padrao")
	var r_off: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	r_off.padrao_mundo = off
	add_child_autofree(r_off)
	await wait_physics_frames(3)
	assert_null(r_off.mundo, "padrao OFF: a luta monta sem container")
	assert_true(r_off.jogador.is_inside_tree(), "padrao OFF: o galo esta na arvore")


func test_C474_gatilho_por_fps_aciona_so_abaixo_do_piso_do_adr_0010() -> void:
	assert_eq(MundoSubViewport.PISO_FPS_ATUAL, 30.0, "piso do atual = 30 (ADR 0010)")
	assert_eq(MundoSubViewport.PISO_FPS_MINIMO, 20.0, "piso do minimo = 20 (ADR 0010)")
	assert_false(MundoSubViewport.plano_b_por_fps(30.0, 20.0), "fronteira exata (atual 30, minimo 20) nao aciona o plano B")
	assert_true(MundoSubViewport.plano_b_por_fps(29.9, 60.0), "atual 29,9 aciona o plano B")
	assert_true(MundoSubViewport.plano_b_por_fps(60.0, 19.0), "minimo 19 aciona o plano B")
	assert_false(MundoSubViewport.plano_b_por_fps(60.0, 52.0), "medida do celular (atual 60, minimo 52) nao aciona o plano B")
	assert_false(MundoSubViewport.plano_b_por_fps(122.0, 43.0), "medida do PC (atual 122, minimo 43) nao aciona o plano B")


func test_C475_gatilho_por_filtro_ou_entrada_aciona_o_plano_b_e_sem_falha_nao() -> void:
	var nearest: int = CanvasItem.TEXTURE_FILTER_NEAREST
	var nearest_mundo: int = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	assert_false(MundoSubViewport.plano_b_por_falha(nearest, nearest_mundo, true), "sem falha: nao aciona")
	assert_true(MundoSubViewport.plano_b_por_falha(CanvasItem.TEXTURE_FILTER_LINEAR, nearest_mundo, true), "filtro do container != Nearest aciona")
	assert_true(MundoSubViewport.plano_b_por_falha(nearest, Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR, true), "filtro do mundo != Nearest aciona")
	assert_true(MundoSubViewport.plano_b_por_falha(nearest, nearest_mundo, false), "falha de entrada aciona")
	assert_false(MundoSubViewport.plano_b_acionado(60.0, 52.0, nearest, nearest_mundo, true), "fps bom e sem falha: nao aciona")
	assert_true(MundoSubViewport.plano_b_acionado(29.0, 52.0, nearest, nearest_mundo, true), "so o fps baixo aciona")
	assert_true(MundoSubViewport.plano_b_acionado(60.0, 52.0, nearest, nearest_mundo, false), "so a falha de entrada aciona")
	# Montagem real da A: filtros lidos do container e do mundo seguem Nearest, o gatilho nao dispara
	var m: MundoSubViewport.Montagem = MundoSubViewport.criar(MundoSubViewport.Variante.A, Vector2(960.0, 540.0), QUADRO)
	assert_false(
		MundoSubViewport.plano_b_por_falha(m.container.texture_filter, m.mundo.canvas_item_default_texture_filter, true),
		"montagem A real: filtros Nearest, sem gatilho"
	)
	m.raiz.free()


func test_C483_padrao_da_chave_unica_e_A_com_flag_ausente_ou_invalida_e_B_e_off_seguem_pela_flag() -> void:
	var sem_flag: MundoSubViewport.Variante = MundoSubViewport.variante_de_ambiente(false, true, PackedStringArray(), null)
	assert_eq(sem_flag, MundoSubViewport.Variante.A, "sem flag: variante A")
	assert_eq(MundoSubViewport.variante_de("zzz"), MundoSubViewport.Variante.A, "valor invalido: variante A")
	assert_eq(MundoSubViewport.variante_de_ambiente(false, true, PackedStringArray(["--mundo=B"]), null), MundoSubViewport.Variante.B, "mundo=B segue montando a luta")
	assert_eq(MundoSubViewport.variante_de_ambiente(false, true, PackedStringArray(["--mundo=off"]), null), MundoSubViewport.Variante.OFF, "mundo=off segue montando a luta")
	assert_eq(MundoSubViewport.forcada, -1, "fixture: nenhuma variante forcada pela suite")
	var r: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(r)
	await wait_physics_frames(3)
	assert_not_null(r.mundo, "luta sem flag: monta o container")
	assert_eq(r.mundo.variante, MundoSubViewport.Variante.A, "luta sem flag: monta a variante A")
	assert_eq(get_tree().root.content_scale_aspect, Window.CONTENT_SCALE_ASPECT_EXPAND, "variante A: o raiz em expand")


func test_C484_variante_A_sem_barras_a_area_visivel_cobre_a_janela_mais_larga_e_mais_alta_que_16_9() -> void:
	var raiz: Window = get_tree().root
	for janela: Vector2i in [JANELA_LARGA, JANELA_ALTA]:
		await _janela(JANELA_PADRAO)
		var sub: SubViewport = _sub_teste()
		var r: Ringue = await _ringue_em(sub, MundoSubViewport.Variante.A)
		await _janela(janela)
		var rotulo: String = "janela %s" % janela
		assert_eq(raiz.content_scale_aspect, Window.CONTENT_SCALE_ASPECT_EXPAND, "%s: aspect expand efetivo no raiz" % rotulo)
		var visivel: Rect2 = raiz.get_visible_rect()
		var escala: Vector2 = raiz.get_final_transform().get_scale()
		assert_almost_eq(visivel.size.x * escala.x, float(janela.x), 1.0, "%s: a area visivel cobre a largura inteira da janela" % rotulo)
		assert_almost_eq(visivel.size.y * escala.y, float(janela.y), 1.0, "%s: a area visivel cobre a altura inteira da janela" % rotulo)
		assert_gte(visivel.size.x, QUADRO.x - TOL, "%s: largura visivel >= 480" % rotulo)
		assert_gte(visivel.size.y, QUADRO.y - TOL, "%s: altura visivel >= 270" % rotulo)
		var folga: float = minf(absf(visivel.size.x - QUADRO.x), absf(visivel.size.y - QUADRO.y))
		assert_almost_eq(folga, 0.0, 0.5, "%s: um eixo visivel exatamente no do quadro" % rotulo)
		assert_eq(visivel.position, Vector2.ZERO, "%s: o motor estende a area visivel a partir de (0,0)" % rotulo)
		var calculada: Rect2 = Quadro.area_visivel()
		assert_almost_eq(calculada.size.x, visivel.size.x, 0.5, "%s: Quadro.area_visivel() = a area lida do raiz (x)" % rotulo)
		assert_almost_eq(calculada.size.y, visivel.size.y, 0.5, "%s: Quadro.area_visivel() = a area lida do raiz (y)" % rotulo)
		r.free()
		await get_tree().process_frame


func test_C485_retangulo_seguro_480x270_centrado_na_area_visivel_e_o_deslocamento_legado_parte_dele() -> void:
	var sub: SubViewport = _sub_teste()
	var r: Ringue = await _ringue_em(sub, MundoSubViewport.Variante.A)
	await _janela(JANELA_PADRAO)
	assert_eq(Quadro.retangulo_seguro(), Rect2(0.0, 0.0, QUADRO.x, QUADRO.y), "janela 16:9: Rect2(0,0,480,270)")
	assert_eq(LayoutLegado.deslocamento(), Vector2(80.0, 45.0), "janela 16:9: deslocamento (80,45)")
	for janela: Vector2i in [JANELA_LARGA, JANELA_ALTA]:
		await _janela(janela)
		var rotulo: String = "janela %s" % janela
		var visivel: Rect2 = Quadro.area_visivel()
		var seguro: Rect2 = Quadro.retangulo_seguro()
		assert_eq(seguro.size, QUADRO, "%s: o retangulo seguro tem o tamanho do quadro" % rotulo)
		assert_almost_eq(seguro.get_center().x, visivel.get_center().x, 0.51, "%s: seguro centrado na area visivel (x)" % rotulo)
		assert_almost_eq(seguro.get_center().y, visivel.get_center().y, 0.51, "%s: seguro centrado na area visivel (y)" % rotulo)
		assert_true(visivel.grow(0.01).encloses(seguro), "%s: o seguro cabe na area visivel" % rotulo)
		assert_eq(LayoutLegado.deslocamento(), seguro.position + Vector2(80.0, 45.0), "%s: deslocamento = origem do seguro + (80,45)" % rotulo)
		assert_eq(SafeAreaFonte.retangulo_seguro(), seguro, "%s: SafeAreaFonte expoe o mesmo retangulo seguro" % rotulo)
	r.free()
	await get_tree().process_frame


func test_C486_itens_chave_ficam_dentro_do_retangulo_seguro_na_janela_larga() -> void:
	for janela: Vector2i in [JANELA_LARGA, JANELA_ALTA]:
		await _janela(JANELA_PADRAO)
		var r: Ringue = await _ringue(MundoSubViewport.Variante.A)
		await _janela(janela)
		await wait_physics_frames(2)
		var rotulo: String = "janela %s" % janela
		var seguro: Rect2 = Quadro.retangulo_seguro()
		var itens: Dictionary = {
			"Stick": r.controles.stick.get_global_rect(),
			"Ataque": r.controles.fundo_ataque.get_global_rect(),
			"Retomar": r.botao_retomar.get_global_rect(),
		}
		for nome: String in itens:
			assert_true(seguro.encloses(itens[nome]), "%s: %s %s dentro do seguro %s" % [rotulo, nome, itens[nome], seguro])
		# Excecao do HUD de luta (f855 T7b, adendo do ADR 0011): placas, Tempo e pausa ficam na borda da area visivel
		# (fora do seguro na janela larga), inteiros dentro dela e a 4 px da borda
		var visivel: Rect2 = Quadro.area_visivel()
		var hud: Dictionary = {
			"botao de pausa": r.botao_pausa.get_global_rect(),
			"HUD placa do jogador": _na_tela(r.hud_luta.placa_jogador, r.mundo),
			"HUD placa do rival": _na_tela(r.hud_luta.placa_rival, r.mundo),
			"HUD Tempo": _na_tela(r.label_tempo, r.mundo),
		}
		for nome: String in hud:
			assert_true(visivel.grow(0.51).encloses(hud[nome]), "%s: %s %s dentro da area visivel %s" % [rotulo, nome, hud[nome], visivel])
		var placa: Rect2 = hud["HUD placa do jogador"]
		var pausa: Rect2 = hud["botao de pausa"]
		assert_almost_eq(placa.position.x, visivel.position.x + Ringue.HUD_MARGEM, 0.51, "%s: placa a 4 px da borda esquerda da area visivel" % rotulo)
		assert_almost_eq(pausa.end.x, visivel.end.x - Ringue.HUD_MARGEM, 0.51, "%s: pausa a 4 px da borda direita da area visivel" % rotulo)
		var anel: CollisionShape2D = r.get_node("Ringue/AreaRingue") as CollisionShape2D
		var centro: Vector2 = anel.get_global_transform_with_canvas().origin + r.mundo.container.position
		var raio: float = (anel.shape as CircleShape2D).radius
		var caixa_anel: Rect2 = Rect2(centro - Vector2(raio, raio), Vector2(raio, raio) * 2.0)
		assert_true(seguro.encloses(caixa_anel), "%s: anel do ringue %s dentro do seguro %s" % [rotulo, caixa_anel, seguro])
		r.free()
		await get_tree().process_frame


# C505/C517 (f855 T7b): HUD montado na variante A, em janela larga e fracionaria, com e sem inset: placa do jogador na origem da
# area visivel + inset + 4, pausa a 4 px da borda direita (- inset direito) e 4 px abaixo da placa do rival, Tempo no centro do
# topo, tudo dentro da area visivel, exato
func test_C517_hud_montado_encosta_nas_bordas_da_area_visivel_sem_folga_na_janela_larga() -> void:
	var insets_anteriores: Dictionary = GameState.safe_insets
	var casos: Array[Dictionary] = [SafeArea.zerados(), {"esq": 10, "topo": 6, "dir": 7, "base": 0}]
	for janela: Vector2i in [JANELA_LARGA, Vector2i(1601, 721)]:
		for insets: Dictionary in casos:
			await _janela(JANELA_PADRAO)
			GameState.safe_insets = insets
			var r: Ringue = await _ringue(MundoSubViewport.Variante.A)
			await _janela(janela)
			await wait_physics_frames(2)
			# A mudanca de janela reemite os insets do aparelho (0 no desktop): o inset de teste entra pelo sinal da safe area
			GameState.safe_area_mudou.emit(insets)
			var rotulo: String = "janela %s inset %s" % [janela, str(insets)]
			var visivel: Rect2 = Quadro.area_visivel()
			var placa: Rect2 = _na_tela(r.hud_luta.placa_jogador, r.mundo)
			var rival: Rect2 = _na_tela(r.hud_luta.placa_rival, r.mundo)
			var tempo: Rect2 = _na_tela(r.label_tempo, r.mundo)
			var pausa: Rect2 = r.botao_pausa.get_global_rect()
			var topo: float = float(insets["topo"])
			assert_almost_eq(placa.position.x, visivel.position.x + float(insets["esq"]) + 4.0, 0.001, "%s: placa a 4 px da borda esquerda + inset" % rotulo)
			assert_almost_eq(placa.position.y, visivel.position.y + topo + 4.0, 0.001, "%s: placa a 4 px do topo + inset" % rotulo)
			assert_almost_eq(pausa.end.x, visivel.end.x - float(insets["dir"]) - 4.0, 0.001, "%s: pausa a 4 px da borda direita da area visivel (- inset)" % rotulo)
			assert_almost_eq(pausa.position.y - rival.end.y, 4.0, 0.001, "%s: pausa 4 px abaixo da placa do rival" % rotulo)
			var centro_x: float = floorf((visivel.position.x + float(insets["esq"]) + visivel.end.x - float(insets["dir"])) / 2.0)
			assert_almost_eq(tempo.get_center().x, centro_x, 0.001, "%s: Tempo no centro entre os insets" % rotulo)
			assert_almost_eq(tempo.position.y, placa.position.y + 2.0, 0.001, "%s: Tempo 2 px abaixo do topo das placas" % rotulo)
			for caixa: Rect2 in [placa, rival, tempo, pausa]:
				assert_true(visivel.encloses(caixa), "%s: %s inteira na area visivel %s" % [rotulo, caixa, visivel])
			r.free()
			await get_tree().process_frame
	GameState.safe_insets = insets_anteriores


func test_C487_fundos_cobrem_a_area_visivel_inteira_na_janela_larga() -> void:
	var raiz: Window = get_tree().root
	await _janela(JANELA_LARGA)
	var menu: Control = (load(CENA_MENU) as PackedScene).instantiate() as Control
	add_child_autofree(menu)
	await wait_seconds(0.4)
	var visivel: Rect2 = Quadro.area_visivel()
	assert_gt(visivel.size.x, QUADRO.x, "fixture: a janela larga alarga a area visivel")
	var fundo_menu: Control = menu.get_node("Fundo") as Control
	assert_true(fundo_menu.get_global_rect().grow(0.5).encloses(visivel), "Fundo do menu inicial %s cobre a area visivel %s" % [fundo_menu.get_global_rect(), visivel])
	menu.free()
	await get_tree().process_frame
	var r: Ringue = await _ringue(MundoSubViewport.Variante.A)
	await wait_physics_frames(2)
	var fundo_mundo: Rect2 = _na_tela(r.fundo_arena, r.mundo)
	assert_true(fundo_mundo.grow(0.5).encloses(Rect2(raiz.get_visible_rect())), "Fundo do mundo %s cobre a area visivel %s" % [fundo_mundo, raiz.get_visible_rect()])
