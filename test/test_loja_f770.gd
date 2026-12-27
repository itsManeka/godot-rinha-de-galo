extends GutTest

# f770 T9: Loja na composicao da f760 (vendedor, balcao, balao, placa). O toque entra por um SubViewport proprio +
# push_input (a GUI do GUT come o evento de um Control filho direto). Literais esperados (160 -> 60, preco 100,
# 160 + 500 = 660) sao os da economia do jogo, nao lidos do SUT.

const CENA_LOJA := "res://menus/Loja.tscn"
const CENA_MENU := "res://menus/MenuIniciar.tscn"
const SALDO_INICIAL: float = 160.0
const SALDO_APOS_RACAO: float = 60.0
const SALDO_RICO: float = 1000.0
# f854 T5: Loja no quadro 480x270 da yaml aprovada (esteira-sprites/jogos/rinha-de-galo/telas/loja.yaml). Literais da yaml/da T1.
const QUADRO: Vector2 = Vector2(480, 270)
const FOLGA_PRECO_BORDA_MIN: float = 8.0
const LADO_ICONE_RACAO: float = 32.0
# Piso WCAG AA para texto normal (decisao 4); fundo do campo = pixel de campo-normal.png medido na T1 (#fffaec).
const CONTRASTE_MIN: float = 4.5
const FUNDO_CAMPO_HTML: String = "fffaec"
const EPS: float = 0.001

var _dinheiro: float = 0.0
var _racao: int = 0
var _galos: Array[Galo] = []


func before_each() -> void:
	_dinheiro = Dados.dinheiro
	_racao = Dados.qtd_racao_especial
	_galos = Dados.galos.duplicate()
	Dados.dinheiro = SALDO_INICIAL


func after_each() -> void:
	Dados.dinheiro = _dinheiro
	Dados.qtd_racao_especial = _racao
	Dados.galos.clear()
	Dados.galos.append_array(_galos)


func _loja_em_viewport() -> Dictionary:
	var vp: SubViewport = SubViewport.new()
	vp.size = Vector2i(QUADRO)
	add_child_autofree(vp)
	var loja: Control = (load(CENA_LOJA) as PackedScene).instantiate() as Control
	loja.set("parametro_cheats", "1")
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


## Retangulo real do no no mundo: Sprite2D = get_rect() (ja considera a regiao) pela transformacao global; Control = get_global_rect().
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
		if item == alvo or not item.is_visible_in_tree() or item.is_ancestor_of(alvo):
			continue
		var z: int = _z_efetivo(item)
		if z < z_alvo or (z == z_alvo and i < idx_alvo):
			continue
		if _rect_mundo(item).intersects(rect_alvo):
			cobrem.append(String(raiz.get_path_to(item)))
	return cobrem


func test_C361_voltar_e_o_ultimo_desenhado_nada_o_cobre_e_o_toque_leva_ao_menu() -> void:
	var cena: Dictionary = await _loja_em_viewport()
	var vp: SubViewport = cena["vp"] as SubViewport
	var loja: Control = cena["loja"] as Control
	var voltar: Control = loja.get_node("Voltar") as Control
	for nome_no: String in ["Vendedor", "Balcao", "Balao", "ItemList"]:
		assert_not_null(loja.get_node_or_null(nome_no), "C361: %s existe na composicao" % nome_no)
	assert_eq(_cobrem(loja, voltar), [] as Array[String], "C361: nada desenhado depois do Voltar intersecta o botao")
	assert_eq(loja.get_child(loja.get_child_count() - 1), voltar, "C361: Voltar e o ultimo na ordem de desenho")
	await _toca(vp, voltar.get_global_rect().get_center())
	await get_tree().process_frame
	await get_tree().process_frame
	var atual: Node = get_tree().current_scene
	assert_not_null(atual, "C361: o toque no Voltar trocou a cena")
	if atual != null:
		assert_eq(atual.scene_file_path, CENA_MENU, "C361: o toque no Voltar leva ao menu")
		atual.queue_free()
		get_tree().current_scene = null


func test_C362_compra_de_racao_leva_160_para_60_e_atualiza_a_mensagem_sem_saldo_nao_compra() -> void:
	var cena: Dictionary = await _loja_em_viewport()
	var vp: SubViewport = cena["vp"] as SubViewport
	var loja: Control = cena["loja"] as Control
	var racao: Button = loja.get_node("ItemList/Racao") as Button
	var mensagem: Label = loja.get_node("Mensagem") as Label
	var racao_antes: int = Dados.qtd_racao_especial
	await _toca(vp, racao.get_global_rect().get_center())
	await get_tree().process_frame
	assert_eq(Dados.get_dinheiro(), SALDO_INICIAL, "C362: tocar o item so abre a ficha")
	var comprar: Button = loja.find_child("Comprar", true, false) as Button
	await _toca(vp, comprar.get_global_rect().get_center())
	assert_eq(Dados.get_dinheiro(), SALDO_APOS_RACAO, "C362: Comprar na ficha da Racao leva dinheiro 160 -> 60")
	assert_eq(Dados.qtd_racao_especial, racao_antes + 1, "C362: a compra soma 1 racao")
	assert_eq(mensagem.text, "Comprou ração especial.", "C362: Mensagem do vendedor atualizada")
	assert_eq((loja.get_node("SeuDinheiro") as Label).text, "60,00", "C362: saldo exibido atualizado")
	await get_tree().process_frame
	await _toca(vp, racao.get_global_rect().get_center())
	await get_tree().process_frame
	comprar = loja.find_child("Comprar", true, false) as Button
	assert_true(comprar.disabled, "C362: sem saldo o Comprar fica desligado")
	await _toca(vp, comprar.get_global_rect().get_center())
	assert_eq(Dados.get_dinheiro(), SALDO_APOS_RACAO, "C362: sem saldo o dinheiro fica inalterado")
	assert_eq(Dados.qtd_racao_especial, racao_antes + 1, "C362: sem saldo nao soma racao")
	assert_eq(mensagem.text, "Dinheiro insuficiente.", "C362: a mensagem diz que nao ha saldo")


func test_C363_arraste_sobre_a_racao_nao_compra_e_toque_curto_compra() -> void:
	Dados.dinheiro = SALDO_RICO
	var cena: Dictionary = await _loja_em_viewport()
	var vp: SubViewport = cena["vp"] as SubViewport
	var loja: Control = cena["loja"] as Control
	var racao: Button = loja.get_node("ItemList/Racao") as Button
	await _arrasta(vp, racao.get_global_rect().get_center(), -14.0)
	assert_eq(Dados.get_dinheiro(), SALDO_RICO, "C363: arraste sobre o item nao compra")
	# Mesmo que o aparelho entregue o `pressed` depois do arraste, o item so abre a ficha
	racao.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(Dados.get_dinheiro(), SALDO_RICO, "C363: pressed no item nao compra")
	var comprar: Button = loja.find_child("Comprar", true, false) as Button
	await _toca(vp, comprar.get_global_rect().get_center())
	assert_eq(Dados.get_dinheiro(), SALDO_RICO - 100.0, "C363: toque curto no Comprar compra a Racao")


func test_f770_prateleira_sem_rolagem_com_os_oito_itens_inteiros_a_vista() -> void:
	var cena: Dictionary = await _loja_em_viewport()
	var loja: Control = cena["loja"] as Control
	assert_eq(loja.find_children("*", "ScrollContainer", true, false).size(), 0, "f770: nada para rolar")
	var estante: Rect2 = (loja.get_node("ItemList") as Control).get_global_rect()
	var itens: Array[Node] = loja.get_node("ItemList").find_children("*", "Button", false, false)
	assert_eq(itens.size(), Familias.TODAS.size() + 1, "f770: sete ovos e a racao")
	for no: Node in itens:
		var area: Rect2 = (no as Control).get_global_rect()
		assert_true(estante.encloses(area), "f770: %s %s inteiro dentro da prateleira" % [no.name, area])


func test_f770_preco_de_cada_item_cabe_na_etiqueta() -> void:
	var cena: Dictionary = await _loja_em_viewport()
	var loja: Control = cena["loja"] as Control
	var precos: Array[Node] = loja.get_node("ItemList").find_children("Preco", "Label", true, false)
	assert_eq(precos.size(), Familias.TODAS.size() + 1, "f770: um preco por item")
	for no: Node in precos:
		var preco: Label = no as Label
		var texto: float = preco.get_theme_font("font").get_string_size(
			preco.text, HORIZONTAL_ALIGNMENT_LEFT, -1, preco.get_theme_font_size("font_size")
		).x
		assert_lte(texto, preco.size.x, "f770: texto %s cabe na etiqueta (%s)" % [preco.text, preco.size.x])
		var etiqueta: Control = preco.get_parent() as Control
		assert_true(etiqueta.get_global_rect().grow(EPS).encloses(preco.get_global_rect()), "f770: preco dentro da etiqueta")


func test_C364_campo_cheat_mais_ok_aplica_o_cheat_com_saldo_em_virgula() -> void:
	var loja: Control = (load(CENA_LOJA) as PackedScene).instantiate() as Control
	loja.set("parametro_cheats", "1")
	add_child_autofree(loja)
	await get_tree().process_frame
	loja.call("aplica_visibilidade_cheats", true)
	(loja.get_node("CheatCodes") as LineEdit).text = "macacoagiota"
	(loja.get_node("Cheat") as Button).button_down.emit()
	assert_eq(Dados.get_dinheiro(), SALDO_INICIAL + 500.0, "C364: o cheat soma 500 ao saldo")
	assert_eq((loja.get_node("SeuDinheiro") as Label).text, "660,00", "C364: saldo exibido com virgula")
	assert_eq((loja.get_node("Mensagem") as Label).text, "Adicionou R$ 500,00.", "C364: mensagem do cheat com virgula")


func _linear(canal: float) -> float:
	return canal / 12.92 if canal <= 0.03928 else pow((canal + 0.055) / 1.055, 2.4)


func _luminancia(cor: Color) -> float:
	return 0.2126 * _linear(cor.r) + 0.7152 * _linear(cor.g) + 0.0722 * _linear(cor.b)


func _contraste(a: Color, b: Color) -> float:
	var clara: float = maxf(_luminancia(a), _luminancia(b))
	var escura: float = minf(_luminancia(a), _luminancia(b))
	return (clara + 0.05) / (escura + 0.05)


# C2281 [mutacao]: o texto de CheatCodes (cor do tema do campo na cena instanciada) sobre o fundo de campo-normal.png
# passa o piso WCAG AA de 4,5:1. O fundo e o pixel medido na T1, nao a cor da cena; Color(0.5,0.5,0.5) da ~3,8 e reprova.
func test_C2281_texto_do_cheat_codes_tem_contraste_minimo_de_4_5_sobre_o_fundo_do_campo() -> void:
	var cena: Dictionary = await _loja_em_viewport()
	var loja: Control = cena["loja"] as Control
	var campo: LineEdit = loja.get_node_or_null("CheatCodes") as LineEdit
	assert_not_null(campo, "C2281: CheatCodes existe no build debug")
	if campo == null:
		return
	var fundo: Color = Color.html(FUNDO_CAMPO_HTML)
	var textura: Image = (load("res://assets/ui/campo-normal.png") as Texture2D).get_image()
	assert_eq(textura.get_pixel(textura.get_width() / 2, textura.get_height() / 2).to_html(false), FUNDO_CAMPO_HTML, "C2281: o miolo de campo-normal.png e o fundo medido na T1")
	var texto: Color = campo.get_theme_color("font_color")
	var razao: float = _contraste(texto, fundo)
	assert_gte(razao, CONTRASTE_MIN, "C2281: contraste do texto de CheatCodes %s sobre o campo >= %s" % [razao, CONTRASTE_MIN])
	assert_lt(_contraste(Color(0.5, 0.5, 0.5), fundo), CONTRASTE_MIN, "C2281: controle negativo: cinza 0,5 sobre o campo fica abaixo do piso")


# C2282 [mutacao]: folga >= 8 px do preco da Racao a borda do botao e o icone de 32x32 inteiro dentro dele.
func test_C2282_racao_tem_folga_de_8_px_do_preco_a_borda_e_o_icone_cabe_no_botao() -> void:
	var cena: Dictionary = await _loja_em_viewport()
	var loja: Control = cena["loja"] as Control
	var botao: Rect2 = (loja.get_node("ItemList/Racao") as Control).get_global_rect()
	var preco: Rect2 = (loja.get_node("ItemList/Racao/Etiqueta/Preco") as Control).get_global_rect()
	var arte: TextureRect = loja.get_node("ItemList/Racao/Arte") as TextureRect
	var area_icone: Rect2 = arte.get_global_rect()
	var folga: float = botao.end.y - preco.end.y
	assert_gte(folga, FOLGA_PRECO_BORDA_MIN - EPS, "C2282: folga do preco a borda inferior do botao Racao %s >= %s" % [folga, FOLGA_PRECO_BORDA_MIN])
	assert_eq(arte.texture.get_size(), Vector2.ONE * LADO_ICONE_RACAO, "C2282: saco da racao mede 32x32")
	assert_eq(area_icone.size, Vector2.ONE * LADO_ICONE_RACAO * 2.0, "C2282: desenhado em escala inteira 2x")
	assert_true(botao.grow(EPS).encloses(area_icone), "C2282: saco %s inteiro dentro do botao Racao %s" % [area_icone, botao])


# C2379 [mutacao] (f857 T5, D8): o aro do foco da Racao nao passa do corpo do item: o item da prateleira usa so o
# contorno, sem margem de expansao.
func test_C2379_foco_da_racao_nao_passa_do_corpo_do_item() -> void:
	var cena: Dictionary = await _loja_em_viewport()
	var loja: Control = cena["loja"] as Control
	var racao: Button = loja.get_node("ItemList/Racao") as Button
	var aro: StyleBoxFlat = racao.get_theme_stylebox("focus") as StyleBoxFlat
	for lado: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		assert_eq(aro.get_expand_margin(lado), 0.0, "C2379: aro do foco da Racao sem expansao")
	assert_false(aro.draw_center, "C2379: o foco e so o contorno, por dentro do corpo do item")


# C2283 [mutacao]: raiz na origem do retangulo seguro (sem o deslocamento legado 80,45) e nenhum no interativo fora do quadro.
func test_C2283_loja_no_quadro_novo_raiz_na_origem_e_nenhum_interativo_fora_de_480_por_270() -> void:
	var cena: Dictionary = await _loja_em_viewport()
	var loja: Control = cena["loja"] as Control
	assert_true((loja.get_node("Fundo") as FundoLegado).quadro_novo, "C2283: FundoLegado.quadro_novo ligado")
	assert_eq(loja.position, Quadro.retangulo_seguro().position, "C2283: raiz na origem do retangulo seguro")
	assert_ne(loja.position, Vector2(80, 45), "C2283: sem o deslocamento legado (80,45)")
	assert_eq((loja.get_node("Voltar") as Control).position, Vector2(24, 214), "C2283: Voltar na caixa da yaml aprovada (24,214)")
	var quadro: Rect2 = Rect2(Vector2.ZERO, QUADRO).grow(EPS)
	var interativos: Array[Control] = []
	var pilha: Array[Node] = [loja]
	while not pilha.is_empty():
		var atual: Node = pilha.pop_back()
		if atual != loja and (atual is BaseButton or atual is LineEdit) and (atual as Control).is_visible_in_tree():
			interativos.append(atual as Control)
		pilha.append_array(atual.get_children())
	assert_gte(interativos.size(), 2, "C2283: Loja tem a Racao, o Voltar e os do cheat (%s)" % interativos.size())
	for no: Control in interativos:
		assert_true(quadro.encloses(no.get_global_rect()), "C2283: %s %s dentro de 0-480 x 0-270" % [no.name, no.get_global_rect()])
