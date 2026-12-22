extends GutTest

# f684 T6: Loja (compra por toque, lista que rola), ReiDosGalos (5 campeoes) e LutaConcluida (so Inicio).
# O toque entra por um SubViewport proprio + push_input (a GUI do GUT come o evento de um Control filho direto).
# Valores esperados (160 -> 60, preco 100) sao os do roteiro `loja` e da economia do jogo, nao lidos do SUT.

const CENA_LOJA := "res://menus/Loja.tscn"
const CENA_REI := "res://menus/ReiDosGalos.tscn"
const CENA_RESULTADO := "res://menus/LutaConcluida.tscn"
const SALDO_INICIAL: float = 160.0
const SALDO_APOS_RACAO: float = 60.0
## f854 T5/T6: Loja e LutaConcluida estao no quadro 480x270 inteiro (sem a area segura legada de y 168 nem o deslocamento (80,45)).
const QUADRO_Y_MAX: float = 270.0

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
	vp.size = Quadro.tamanho()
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


func test_C317_lista_da_loja_rola_por_arraste_e_nada_interativo_passa_de_270_fora_do_scroll() -> void:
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
		assert_lte(controle.get_global_rect().end.y, QUADRO_Y_MAX, "C317: %s termina em y <= 270 fora do scroll" % controle.name)


func test_C318_rei_dos_galos_resolve_os_5_campeoes_sem_textura_nula() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	for fase: int in range(5):
		Global.campeao = fase
		var rei: Control = (load(CENA_REI) as PackedScene).instantiate() as Control
		add_child_autofree(rei)
		await get_tree().process_frame
		var campeao: TextureRect = rei.get_node("Campeao") as TextureRect
		var retrato_galo: TextureRect = rei.get_node("PainelGalo/Retrato") as TextureRect
		assert_not_null(campeao.texture, "C318: campeao %d tem textura de retrato" % fase)
		assert_true(((campeao.texture as AtlasTexture).atlas.resource_path).contains(String(Global.get_nome_campeao()).to_lower()), "C318: campeao %d usa o retrato do proprio nome" % fase)
		assert_not_null(retrato_galo.texture, "C318: galo do campeao %d resolve a textura" % fase)
		assert_ne((rei.get_node("Nome") as Label).text.strip_edges(), "", "C318: campeao %d tem nome" % fase)


## z_index absoluto do item (soma ate o ultimo ancestral com z_as_relative desligado).
func _z_efetivo(item: CanvasItem) -> int:
	var z: int = 0
	var atual: Node = item
	while atual is CanvasItem:
		var ci: CanvasItem = atual as CanvasItem
		z += ci.z_index
		if not ci.z_as_relative:
			break
		atual = atual.get_parent()
	return z


## Retangulo real do no no mundo: Sprite2D = get_rect() (ja considera frame) pela transformacao global; Control = get_global_rect().
func _rect_mundo(item: CanvasItem) -> Rect2:
	if item is Sprite2D:
		var sprite: Sprite2D = item as Sprite2D
		return sprite.get_global_transform() * sprite.get_rect()
	if item is Control:
		return (item as Control).get_global_rect()
	return Rect2()


func _em_ordem_da_arvore(raiz: Node) -> Array[CanvasItem]:
	var achados: Array[CanvasItem] = []
	var pilha: Array[Node] = [raiz]
	while not pilha.is_empty():
		var atual: Node = pilha.pop_back()
		if atual is CanvasItem and atual != raiz:
			achados.append(atual as CanvasItem)
		var filhos: Array[Node] = atual.get_children()
		filhos.reverse()
		pilha.append_array(filhos)
	return achados


## Nomes dos CanvasItem visiveis desenhados DEPOIS do `alvo` (ordem da arvore + z_index) cujo retangulo o cobre.
func _cobrem(raiz: Node, alvo: Control) -> Array[String]:
	var todos: Array[CanvasItem] = _em_ordem_da_arvore(raiz)
	var idx_alvo: int = todos.find(alvo)
	assert_gte(idx_alvo, 0, "%s esta na arvore" % alvo.name)
	var z_alvo: int = _z_efetivo(alvo)
	var rect_alvo: Rect2 = _rect_mundo(alvo)
	var cobrem: Array[String] = []
	for i: int in range(todos.size()):
		var item: CanvasItem = todos[i]
		if item == alvo or not item.is_visible_in_tree() or item.is_ancestor_of(alvo) or _em_rolagem(item):
			continue
		var z: int = _z_efetivo(item)
		if z < z_alvo or (z == z_alvo and i < idx_alvo):
			continue
		if _rect_mundo(item).intersects(rect_alvo):
			cobrem.append(String(raiz.get_path_to(item)))
	return cobrem


# f770 T7: filho de `ScrollContainer` (descricao do PainelGalo) e recortado pela janela da rolagem, que ja e conferida
# como no proprio; o retangulo do conteudo inteiro nao cobre nem recebe toque fora dela.
func _em_rolagem(item: Node) -> bool:
	var pai: Node = item.get_parent()
	while pai != null:
		if pai is ScrollContainer:
			return true
		pai = pai.get_parent()
	return false


func _rei_instanciado() -> Control:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.campeao = 0
	var rei: Control = (load(CENA_REI) as PackedScene).instantiate() as Control
	add_child_autofree(rei)
	await wait_seconds(1.0)
	return rei


func test_loja_nada_desenhado_depois_do_voltar_o_cobre() -> void:
	var loja: Control = (load(CENA_LOJA) as PackedScene).instantiate() as Control
	add_child_autofree(loja)
	await wait_seconds(1.0)
	var voltar: Control = loja.get_node("Voltar") as Control
	assert_eq(_cobrem(loja, voltar), [] as Array[String], "Loja: nada desenhado depois do Voltar intersecta o botao")


func test_rei_nada_desenhado_depois_de_voltar_e_lutar_os_cobre() -> void:
	var rei: Control = await _rei_instanciado()
	assert_eq(_cobrem(rei, rei.get_node("Voltar") as Control), [] as Array[String], "Rei: nada desenhado depois do Voltar o cobre")
	assert_eq(_cobrem(rei, rei.get_node("Lutar") as Control), [] as Array[String], "Rei: nada desenhado depois do Lutar o cobre")


func test_rei_painel_do_galo_nao_sobrepoe_wendel() -> void:
	var rei: Control = await _rei_instanciado()
	var wendel: Rect2 = _rect_mundo(rei.get_node("Campeao") as Control)
	var painel: Rect2 = _rect_mundo(rei.get_node("PainelGalo") as Control)
	assert_false(wendel.intersects(painel), "Rei: painel do galo %s nao sobrepoe Wendel %s" % [painel, wendel])


func test_luta_concluida_de_rua_mostra_revanche_e_continuar_com_alvo_minimo() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.set_dados_luta(Global.resultado.GANHOU, 100.0)
	var concluida: Control = (load(CENA_RESULTADO) as PackedScene).instantiate() as Control
	add_child_autofree(concluida)
	await get_tree().process_frame
	var botoes: Array[Node] = concluida.find_children("*", "BaseButton", true, false)
	assert_eq(botoes.size(), 2, "luta de rua: Revanche e Continuar")
	for no: Node in botoes:
		var botao: Button = no as Button
		assert_gte(botao.size.x, ControlesToqueConfig.ALVO, "%s largura >= ALVO" % botao.name)
		assert_gte(botao.size.y, ControlesToqueConfig.ALVO, "%s altura >= ALVO" % botao.name)
		assert_lte(botao.position.y + botao.size.y, QUADRO_Y_MAX, "%s termina em y <= 270" % botao.name)
	assert_not_null(concluida.get_node_or_null("VoltarMenu"), "Continuar presente")
	assert_not_null(concluida.get_node_or_null("Revanche"), "Revanche presente")
