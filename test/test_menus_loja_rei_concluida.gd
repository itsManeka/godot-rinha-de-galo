extends GutTest

# f684 T6: Loja (compra por toque, lista que rola), ReiDosGalos (5 campeoes) e LutaConcluida (so Inicio).
# O toque entra por um SubViewport proprio + push_input (a GUI do GUT come o evento de um Control filho direto).
# Valores esperados (160 -> 60, preco 100) sao os do roteiro `loja` e da economia do jogo, nao lidos do SUT.

const CENA_LOJA := "res://menus/Loja.tscn"
const CENA_REI := "res://menus/ReiDosGalos.tscn"
const CENA_RESULTADO := "res://menus/LutaConcluida.tscn"
const SALDO_INICIAL: float = 160.0
const SALDO_APOS_RACAO: float = 60.0
const AREA_Y_MAX: float = 168.0

var _dinheiro: float = 0.0
var _racao: int = 0
var _tipo_luta: Variant = null
var _campeao: int = -1
var _galo_inimigo: Galo = null


func before_each() -> void:
	_dinheiro = Dados.dinheiro
	_racao = Dados.qtd_racao_especial
	_tipo_luta = Global.tipo_luta_iniciado
	_campeao = Global.campeao
	_galo_inimigo = Global.galo_inimigo
	Dados.dinheiro = SALDO_INICIAL


func after_each() -> void:
	Dados.dinheiro = _dinheiro
	Dados.qtd_racao_especial = _racao
	Global.tipo_luta_iniciado = _tipo_luta
	Global.campeao = _campeao
	Global.galo_inimigo = _galo_inimigo


func _loja_em_viewport() -> Dictionary:
	var vp: SubViewport = SubViewport.new()
	vp.size = Vector2i(320, 180)
	add_child_autofree(vp)
	var loja: Control = (load(CENA_LOJA) as PackedScene).instantiate() as Control
	vp.add_child(loja)
	await wait_seconds(0.3)
	return {"vp": vp, "loja": loja}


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


func _arrasta(vp: SubViewport, de: Vector2, dy: float) -> void:
	var toque: InputEventScreenTouch = InputEventScreenTouch.new()
	toque.index = 0
	toque.position = de
	toque.pressed = true
	vp.push_input(toque, true)
	_mouse(vp, de, true)
	var passos: int = 4
	var pos: Vector2 = de
	for i: int in range(passos):
		pos += Vector2(0, dy / passos)
		var drag: InputEventScreenDrag = InputEventScreenDrag.new()
		drag.index = 0
		drag.position = pos
		drag.relative = Vector2(0, dy / passos)
		vp.push_input(drag, true)
		var motion: InputEventMouseMotion = InputEventMouseMotion.new()
		motion.position = pos
		motion.global_position = pos
		motion.relative = Vector2(0, dy / passos)
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		vp.push_input(motion, true)
		await get_tree().process_frame
	var solta: InputEventScreenTouch = InputEventScreenTouch.new()
	solta.index = 0
	solta.position = pos
	solta.pressed = false
	vp.push_input(solta, true)
	_mouse(vp, pos, false)
	await get_tree().process_frame


func test_C316_compra_de_racao_por_toque_leva_160_para_60_e_sem_saldo_nao_muda() -> void:
	var cena: Dictionary = await _loja_em_viewport()
	var vp: SubViewport = cena["vp"] as SubViewport
	var loja: Control = cena["loja"] as Control
	var rolagem: ScrollContainer = loja.get_node("ItemList/Rolagem") as ScrollContainer
	var racao: Button = loja.get_node("ItemList/Rolagem/VBoxContainer/HBoxContainer3/Racao") as Button
	rolagem.ensure_control_visible(racao)
	await get_tree().process_frame
	await get_tree().process_frame
	var alvo: Vector2 = racao.get_global_rect().get_center()
	await _toca(vp, alvo)
	assert_eq(Dados.get_dinheiro(), SALDO_APOS_RACAO, "C316: toque na Racao leva dinheiro 160 -> 60")
	await _toca(vp, alvo)
	assert_eq(Dados.get_dinheiro(), SALDO_APOS_RACAO, "C316: segundo toque sem saldo nao muda o dinheiro")
	assert_eq((loja.get_node("Mensagem") as Label).text, "Dinheiro insuficiente.", "C316: mensagem de saldo insuficiente")


func test_C317_lista_da_loja_rola_por_arraste_e_nada_interativo_passa_de_168_fora_do_scroll() -> void:
	var cena: Dictionary = await _loja_em_viewport()
	var vp: SubViewport = cena["vp"] as SubViewport
	var loja: Control = cena["loja"] as Control
	var rolagem: ScrollContainer = loja.get_node("ItemList/Rolagem") as ScrollContainer
	var barra: VScrollBar = rolagem.get_v_scroll_bar()
	assert_gt(barra.max_value, barra.page, "C317: conteudo da lista maior que a area visivel")
	assert_eq(rolagem.scroll_vertical, 0, "C317: lista abre no topo")
	var galo: Button = loja.get_node("ItemList/Rolagem/VBoxContainer/HBoxContainer/Galo") as Button
	await _arrasta(vp, galo.get_global_rect().get_center(), -24.0)
	assert_gt(rolagem.scroll_vertical, 0, "C317: arraste muda scroll_vertical")
	assert_eq(Dados.get_dinheiro(), SALDO_INICIAL, "C317: arraste sobre o item nao compra")
	var interativos: Array[Node] = loja.find_children("*", "BaseButton", true, false)
	interativos.append_array(loja.find_children("*", "LineEdit", true, false))
	assert_gt(interativos.size(), 0, "C317: achou os controles interativos da Loja")
	for no: Node in interativos:
		if rolagem.is_ancestor_of(no):
			continue
		var controle: Control = no as Control
		assert_lte(controle.get_global_rect().end.y, AREA_Y_MAX, "C317: %s termina em y <= 168 fora do scroll" % controle.name)


func test_C318_rei_dos_galos_resolve_os_5_campeoes_sem_textura_nula() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	for fase: int in range(5):
		Global.campeao = fase
		var rei: Control = (load(CENA_REI) as PackedScene).instantiate() as Control
		add_child_autofree(rei)
		await get_tree().process_frame
		var personagem: Sprite2D = rei.get_node("Personagem") as Sprite2D
		var galo: Sprite2D = rei.get_node("Galo") as Sprite2D
		assert_not_null(personagem.texture, "C318: campeao %d tem textura de personagem" % fase)
		assert_eq(personagem.frame, fase, "C318: campeao %d usa o quadro %d" % [fase, fase])
		assert_not_null(galo.texture, "C318: galo do campeao %d resolve a textura" % fase)
		assert_ne((rei.get_node("Nome") as Label).text.strip_edges(), "", "C318: campeao %d tem nome" % fase)


func test_luta_concluida_mostra_so_inicio_com_alvo_minimo() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.set_dados_luta(Global.resultado.GANHOU, 100.0)
	var concluida: Control = (load(CENA_RESULTADO) as PackedScene).instantiate() as Control
	add_child_autofree(concluida)
	await get_tree().process_frame
	var botoes: Array[Node] = concluida.find_children("*", "BaseButton", true, false)
	assert_eq(botoes.size(), 1, "LutaConcluida tem um unico botao")
	var inicio: Button = botoes[0] as Button
	assert_eq(inicio.name, &"VoltarMenu", "o botao e o Inicio")
	assert_gte(inicio.size.x, ControlesToqueConfig.ALVO, "Inicio largura >= ALVO")
	assert_gte(inicio.size.y, ControlesToqueConfig.ALVO, "Inicio altura >= ALVO")
	assert_lte(inicio.position.y + inicio.size.y, AREA_Y_MAX, "Inicio termina em y <= 168")
