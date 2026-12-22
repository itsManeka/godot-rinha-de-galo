extends GutTest

# LutaConcluida: fundo, placa de ganhos e Inicio em cta. Valores esperados sao literais da economia do jogo (pote 80:
# vitoria sem feitos paga cache 30 + 10% do pote = 38, empate o cache de 10, derrota 0), nao lidos do SUT.
# O toque entra por um SubViewport proprio + push_input (a GUI do GUT come o evento de um Control filho direto).

const CENA_RESULTADO := "res://menus/LutaConcluida.tscn"
const CENA_MENU := "res://menus/MenuIniciar.tscn"
const APOSTA: float = 80.0
const ALVO_MINIMO: float = 24.0
# f854 T6: quadro 480x270 inteiro (luta_concluida.yaml): Inicio 144x48 centrado em x 240, placa de ganhos em y 112.
const ALVO_TELA_FIXA: float = 34.0
const QUADRO_X_MAX: float = 480.0
const QUADRO_Y_MAX: float = 270.0
const PLACA_Y: float = 68.0
const CENTRO_INICIO: Vector2 = Vector2(316.0, 232.0)

var _dinheiro: float = 0.0
var _tipo_luta: Variant = null
var _feitos: Dictionary = {}


func before_each() -> void:
	_dinheiro = Dados.dinheiro
	_tipo_luta = Global.tipo_luta_iniciado
	_feitos = Global.feitos_luta
	Global.feitos_luta = {}
	Dados.dinheiro = 0.0


func after_each() -> void:
	Dados.dinheiro = _dinheiro
	Global.tipo_luta_iniciado = _tipo_luta
	Global.feitos_luta = _feitos


func _pago(resultado: int) -> float:
	return PagamentoLuta.luta_de_rua(resultado, APOSTA, {}, Balanceamento.padrao())["total"]


func _instancia_resultado(resultado: int) -> Control:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.set_dados_luta(resultado, APOSTA)
	var cena: Control = (load(CENA_RESULTADO) as PackedScene).instantiate() as Control
	add_child_autofree(cena)
	await get_tree().process_frame
	return cena


func _mouse(vp: SubViewport, pos: Vector2, apertado: bool) -> void:
	var ev: InputEventMouseButton = InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = apertado
	ev.position = pos
	ev.global_position = pos
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if apertado else 0
	vp.push_input(ev, true)


func _toca(vp: SubViewport, pos: Vector2) -> void:
	_mouse(vp, pos, true)
	_mouse(vp, pos, false)
	await get_tree().process_frame


func test_C365_vitoria_paga_e_exibe_o_mesmo_valor() -> void:
	var cena: Control = await _instancia_resultado(Global.resultado.GANHOU)
	var pago: float = _pago(Global.resultado.GANHOU)
	assert_eq(pago, 38.0, "C365: vitoria com pote 80 paga 38.0")
	assert_eq(Dados.get_dinheiro(), 38.0, "C365: o saldo recebe os 38.0 pagos")
	var exibido: Label = cena.get_node("GanhosValor") as Label
	assert_eq(exibido.text, "38,00", "C365: GanhosValor mostra 38,00 (formatado com virgula)")
	assert_eq(exibido.text, Formato.dinheiro(pago), "C365: valor exibido = valor pago")
	assert_eq((cena.get_node("Titulo") as Label).text, "Vitória!", "C365: titulo da vitoria")


func test_C366_derrota_paga_e_exibe_o_mesmo_valor() -> void:
	var cena: Control = await _instancia_resultado(Global.resultado.PERDEU)
	var pago: float = _pago(Global.resultado.PERDEU)
	assert_eq(pago, 0.0, "C366: derrota com aposta 80 paga 0.0")
	assert_eq(Dados.get_dinheiro(), 0.0, "C366: o saldo recebe os 0.0 pagos")
	var exibido: Label = cena.get_node("GanhosValor") as Label
	assert_eq(exibido.text, "0,00", "C366: GanhosValor mostra 0,00")
	assert_eq(exibido.text, Formato.dinheiro(pago), "C366: valor exibido = valor pago")
	assert_eq((cena.get_node("Titulo") as Label).text, "Derrota!", "C366: titulo da derrota")


func test_C367_empate_paga_e_exibe_o_mesmo_valor() -> void:
	var cena: Control = await _instancia_resultado(Global.resultado.EMPATE)
	var pago: float = _pago(Global.resultado.EMPATE)
	assert_eq(pago, 10.0, "C367: empate paga o cache de 10.0")
	assert_eq(Dados.get_dinheiro(), 10.0, "C367: o saldo recebe os 10.0 pagos")
	var exibido: Label = cena.get_node("GanhosValor") as Label
	assert_eq(exibido.text, "10,00", "C367: GanhosValor mostra 10,00")
	assert_eq(exibido.text, Formato.dinheiro(pago), "C367: valor exibido = valor pago")
	assert_eq((cena.get_node("Titulo") as Label).text, "Empate!", "C367: titulo do empate")


func test_C368_continuar_e_cta_tocavel_ao_lado_da_revanche() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.set_dados_luta(Global.resultado.GANHOU, APOSTA)
	var vp: SubViewport = SubViewport.new()
	vp.size = Quadro.tamanho()
	add_child_autofree(vp)
	var cena: Control = (load(CENA_RESULTADO) as PackedScene).instantiate() as Control
	vp.add_child(cena)
	await wait_seconds(0.3)
	var botoes: Array[Node] = cena.find_children("*", "BaseButton", true, false)
	assert_eq(botoes.size(), 2, "C368: luta de rua tem Revanche e Continuar")
	var inicio: Button = cena.get_node("VoltarMenu") as Button
	assert_eq(inicio.theme_type_variation, &"Cta", "C368: Inicio usa a variacao cta do tema")
	assert_gte(inicio.size.x, ALVO_MINIMO, "C368: Inicio largura >= alvo minimo")
	assert_gte(inicio.size.y, ALVO_MINIMO, "C368: Inicio altura >= alvo minimo")
	assert_lte(inicio.position.x + inicio.size.x, QUADRO_X_MAX, "C368: Inicio termina em x <= 480")
	assert_lte(inicio.position.y + inicio.size.y, QUADRO_Y_MAX, "C368: Inicio termina em y <= 270")
	assert_eq(inicio.position + inicio.size / 2.0, CENTRO_INICIO, "C368: centro do Continuar em (316, 232), abaixo da placa do resumo")
	await _toca(vp, inicio.get_global_rect().get_center())
	await get_tree().process_frame
	await get_tree().process_frame
	var atual: Node = get_tree().current_scene
	assert_not_null(atual, "C368: o toque no Inicio trocou a cena")
	if atual != null:
		assert_eq(atual.scene_file_path, CENA_MENU, "C368: o toque no Inicio leva ao menu")
		atual.queue_free()
		get_tree().current_scene = null


# Revanche: a regra e pura (`info_revanche`) e `prepara_revanche` cobra a entrada so na luta de rua.
func test_revanche_de_rua_cobra_a_entrada_e_volta_ao_ringue_com_o_mesmo_galo() -> void:
	var galo_antes: Galo = Global.galo_selecionado
	var galo: Galo = Dados.galos[0]
	Global.set_galo_selecionado(galo)
	var cena: Control = await _instancia_resultado(Global.resultado.PERDEU)
	var entrada: float = Balanceamento.padrao().entrada_rinha
	Dados.dinheiro = entrada + 5.0
	assert_eq(cena.call("prepara_revanche"), Global.CENA_RINGUE, "revanche leva direto ao ringue")
	assert_eq(Dados.get_dinheiro(), 5.0, "cobra a entrada uma vez")
	assert_same(Global.get_galo_selecionado(), galo, "mesmo galo")
	assert_eq(cena.call("prepara_revanche"), "", "sem saldo nao prepara")
	assert_eq(Dados.get_dinheiro(), 5.0, "sem saldo nada e cobrado")
	Global.galo_selecionado = galo_antes


func test_revanche_sem_dinheiro_nasce_desligada_com_o_motivo() -> void:
	var cena: Control = await _instancia_resultado(Global.resultado.PERDEU)
	var revanche: Button = cena.get_node("Revanche") as Button
	assert_true(revanche.disabled, "saldo 0: revanche desligada")
	assert_eq((cena.get_node("Motivo") as Label).text, "Falta dinheiro: entrada R$ 20,00")


func test_regra_da_revanche_por_tipo_e_resultado() -> void:
	var casos: Array[Array] = [
		[Global.tipo_luta.RINHA, Global.resultado.GANHOU, 100.0, false, true, true],
		[Global.tipo_luta.RINHA, Global.resultado.PERDEU, 19.0, false, true, false],
		[Global.tipo_luta.RINHA, Global.resultado.EMPATE, 20.0, false, true, true],
		[Global.tipo_luta.CAMPANHA, Global.resultado.PERDEU, 0.0, true, true, true],
		[Global.tipo_luta.CAMPANHA, Global.resultado.EMPATE, 0.0, true, true, true],
		[Global.tipo_luta.CAMPANHA, Global.resultado.GANHOU, 500.0, true, false, false],
		[Global.tipo_luta.CAMPANHA, Global.resultado.PERDEU, 0.0, false, false, false],
		[Global.tipo_luta.REI_DOS_GALOS, Global.resultado.PERDEU, 500.0, false, false, false],
	]
	var script: GDScript = load("res://menus/LutaConcluida.gd") as GDScript
	for caso: Array in casos:
		var info: Dictionary = script.call("info_revanche", caso[0], caso[1], caso[2], caso[3])
		assert_eq([info["visivel"], info["disponivel"]], [caso[4], caso[5]], "revanche %s" % str(caso))


func test_revanche_da_campanha_derrotada_tenta_a_mesma_luta_sem_falas_e_sem_cobrar() -> void:
	var luta_antes: LutaDef = Global.luta_campanha
	var luta: LutaDef = CampanhaDef.padrao().bairros[0].lutas[0]
	Global.prepara_luta_campanha(luta)
	Global.set_dados_luta(Global.resultado.PERDEU, APOSTA)
	var cena: Control = (load(CENA_RESULTADO) as PackedScene).instantiate() as Control
	var destinos: Array[String] = []
	cena.set("trocar_cena", func(destino: String) -> void: destinos.append(destino))
	add_child_autofree(cena)
	await get_tree().process_frame
	Dados.dinheiro = 0.0
	(cena.get_node("Revanche") as Button).pressed.emit()
	(cena.get_node("Revanche") as Button).pressed.emit()
	assert_eq(destinos, [Global.CENA_RINGUE] as Array[String], "um toque so, direto no ringue (sem dialogo)")
	assert_same(Global.luta_campanha, luta, "mesma luta")
	assert_eq(Dados.get_dinheiro(), 0.0, "campanha nao cobra entrada")
	Global.luta_campanha = luta_antes


func test_luta_concluida_titulo_cabe_na_caixa_em_todas_as_frases() -> void:
	var frases: Array[Array] = [
		[Global.tipo_luta.RINHA, Global.resultado.GANHOU],
		[Global.tipo_luta.RINHA, Global.resultado.PERDEU],
		[Global.tipo_luta.RINHA, Global.resultado.EMPATE],
		[Global.tipo_luta.REI_DOS_GALOS, Global.resultado.REI_DOS_GALOS],
		[Global.tipo_luta.REI_DOS_GALOS, Global.resultado.PERDEU],
	]
	for par: Array in frases:
		Global.set_tipo_luta_iniciado(par[0])
		Global.set_dados_luta(par[1], APOSTA)
		var cena: Control = (load(CENA_RESULTADO) as PackedScene).instantiate() as Control
		add_child(cena)
		await get_tree().process_frame
		var titulo: Label = cena.get_node("Titulo") as Label
		var fonte: Font = titulo.get_theme_font("font")
		var tamanho: int = titulo.get_theme_font_size("font_size")
		var altura: float = fonte.get_multiline_string_size(titulo.text, HORIZONTAL_ALIGNMENT_CENTER, titulo.size.x, tamanho).y
		assert_lte(altura, titulo.size.y, "C2285: titulo '%s' cabe nas 72 px da caixa (texto %s px)" % [titulo.text, altura])
		assert_gte(titulo.position.x, 0.0, "C2285: titulo '%s' dentro do quadro (x >= 0)" % titulo.text)
		assert_lte(titulo.position.x + titulo.size.x, QUADRO_X_MAX, "C2285: titulo '%s' dentro do quadro (x fim <= 480)" % titulo.text)
		assert_lte(titulo.position.y + titulo.size.y, PLACA_Y, "C2285: caixa do titulo '%s' termina acima da placa (y 112)" % titulo.text)
		assert_eq(titulo.size.y, 72.0, "C2285: caixa do titulo '%s' tem 72 px (o quadro novo)" % titulo.text)
		var e_rei: bool = par[1] == Global.resultado.REI_DOS_GALOS
		assert_true(not e_rei or titulo.text.count("\n") == 1, "C2285: a frase do Rei quebra em 2 linhas inteiras")
		assert_true(not e_rei or altura > tamanho * 1.5, "C2285: a frase do Rei ocupa 2 linhas (%s px)" % altura)
		remove_child(cena)
		cena.free()


func test_C2286_inicio_com_34_de_lado_raiz_menuiniciar_sinal_ligado_e_ganhos_presentes() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.set_dados_luta(Global.resultado.GANHOU, APOSTA)
	var cena: Control = (load(CENA_RESULTADO) as PackedScene).instantiate() as Control
	add_child_autofree(cena)
	await get_tree().process_frame
	assert_eq(cena.name, &"MenuIniciar", "C2286: a raiz continua MenuIniciar")
	assert_not_null(cena.get_node_or_null("Ganhos"), "C2286: Ganhos presente")
	assert_not_null(cena.get_node_or_null("GanhosValor"), "C2286: GanhosValor presente")
	var inicio: Button = cena.get_node("VoltarMenu") as Button
	assert_gte(inicio.size.x, ALVO_TELA_FIXA, "C2286: Inicio largura >= 34 (%s)" % inicio.size.x)
	assert_gte(inicio.size.y, ALVO_TELA_FIXA, "C2286: Inicio altura >= 34 (%s)" % inicio.size.y)
	assert_true(inicio.button_down.is_connected(Callable(cena, "_on_VoltarMenu_button_down")), "C2286: button_down do Inicio segue conectado")
