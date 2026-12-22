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
	var rolagem: ScrollContainer = loja.get_node("ItemList/Rolagem") as ScrollContainer
	var racao: Button = loja.get_node("ItemList/Rolagem/VBoxContainer/HBoxContainer3/Racao") as Button
	var mensagem: Label = loja.get_node("Mensagem") as Label
	var racao_antes: int = Dados.qtd_racao_especial
	rolagem.ensure_control_visible(racao)
	await get_tree().process_frame
	await get_tree().process_frame
	var alvo: Vector2 = racao.get_global_rect().get_center()
	await _toca(vp, alvo)
	assert_eq(Dados.get_dinheiro(), SALDO_APOS_RACAO, "C362: toque na Racao leva dinheiro 160 -> 60")
	assert_eq(Dados.qtd_racao_especial, racao_antes + 1, "C362: a compra soma 1 racao")
	assert_eq(mensagem.text, "Comprou ração especial.", "C362: Mensagem do vendedor atualizada")
	assert_eq((loja.get_node("SeuDinheiro") as Label).text, "60,00", "C362: saldo exibido atualizado")
	await _toca(vp, alvo)
	assert_eq(Dados.get_dinheiro(), SALDO_APOS_RACAO, "C362: sem saldo o dinheiro fica inalterado")
	assert_eq(Dados.qtd_racao_especial, racao_antes + 1, "C362: sem saldo nao soma racao")
	assert_eq(mensagem.text, "Dinheiro insuficiente.", "C362: a mensagem diz que nao ha saldo")


func test_C363_lista_rola_por_arraste_arraste_nao_compra_e_toque_curto_compra() -> void:
	Dados.dinheiro = SALDO_RICO
	var cena: Dictionary = await _loja_em_viewport()
	var vp: SubViewport = cena["vp"] as SubViewport
	var loja: Control = cena["loja"] as Control
	var rolagem: ScrollContainer = loja.get_node("ItemList/Rolagem") as ScrollContainer
	var galo: Button = loja.get_node("ItemList/Rolagem/VBoxContainer/HBoxContainer/Galo") as Button
	var racao: Button = loja.get_node("ItemList/Rolagem/VBoxContainer/HBoxContainer3/Racao") as Button
	var galos_antes: int = Dados.galos.size()
	assert_eq(rolagem.scroll_vertical, 0, "C363: lista abre no topo")
	# Arraste curto: o dedo solta ainda sobre o Galo (40 px de altura), entao so o `_arrastou` impede a compra.
	await _arrasta(vp, galo.get_global_rect().get_center(), -14.0)
	var barra: VScrollBar = rolagem.get_v_scroll_bar()
	assert_gt(rolagem.scroll_vertical, 0, "C363: arraste muda scroll_vertical (max %s page %s rolagem %s)" % [barra.max_value, barra.page, rolagem.size])
	assert_eq(Dados.get_dinheiro(), SALDO_RICO, "C363: arraste sobre o item nao compra")
	# Aparelho que entrega o `pressed` ao soltar o dedo sobre o item depois do arraste: o gesto nao compra.
	galo.pressed.emit()
	assert_eq(Dados.get_dinheiro(), SALDO_RICO, "C363: pressed depois de um arraste nao compra")
	assert_eq(Dados.galos.size(), galos_antes, "C363: arraste nao adiciona galo")
	rolagem.ensure_control_visible(racao)
	await get_tree().process_frame
	await get_tree().process_frame
	await _toca(vp, racao.get_global_rect().get_center())
	assert_eq(Dados.get_dinheiro(), SALDO_RICO - 100.0, "C363: toque curto apos o arraste compra a Racao")
	rolagem.scroll_vertical = 0
	await get_tree().process_frame
	await get_tree().process_frame
	await _toca(vp, galo.get_global_rect().get_center())
	assert_eq(Dados.galos.size(), galos_antes + 1, "C363: toque curto no Galo compra um galo")


func test_f770_barra_vertical_da_rolagem_nao_e_desenhada_e_a_lista_ainda_rola() -> void:
	var cena: Dictionary = await _loja_em_viewport()
	var loja: Control = cena["loja"] as Control
	var rolagem: ScrollContainer = loja.get_node("ItemList/Rolagem") as ScrollContainer
	assert_eq(rolagem.vertical_scroll_mode, ScrollContainer.SCROLL_MODE_SHOW_NEVER, "f770: modo vertical = show never")
	assert_false(rolagem.get_v_scroll_bar().visible, "f770: a barra vertical nao e desenhada")
	var barra: VScrollBar = rolagem.get_v_scroll_bar()
	assert_gt(barra.max_value, barra.page, "f770: a lista ainda tem o que rolar (max %s page %s)" % [barra.max_value, barra.page])
	rolagem.scroll_vertical = 10
	await get_tree().process_frame
	assert_gt(rolagem.scroll_vertical, 0, "f770: scroll_vertical muda por codigo")
	rolagem.scroll_vertical = 0


func test_f770_galo_especial_aleatorio_cabe_na_placa_com_a_largura_da_barra_devolvida() -> void:
	var cena: Dictionary = await _loja_em_viewport()
	var loja: Control = cena["loja"] as Control
	var rolagem: ScrollContainer = loja.get_node("ItemList/Rolagem") as ScrollContainer
	var caixa: VBoxContainer = loja.get_node("ItemList/Rolagem/VBoxContainer") as VBoxContainer
	var botao: Button = loja.get_node("ItemList/Rolagem/VBoxContainer/HBoxContainer2/GaloEsp") as Button
	assert_eq(caixa.size.x, rolagem.size.x, "f770: itens usam a largura inteira da Rolagem (caixa %s rolagem %s)" % [caixa.size.x, rolagem.size.x])
	var estilo: StyleBox = botao.get_theme_stylebox("normal")
	var util: float = botao.size.x - estilo.get_margin(SIDE_LEFT) - estilo.get_margin(SIDE_RIGHT)
	var texto: float = botao.get_theme_font("font").get_string_size(botao.text, HORIZONTAL_ALIGNMENT_LEFT, -1, botao.get_theme_font_size("font_size")).x
	assert_lte(texto, util, "f770: texto %s cabe na largura util %s do botao" % [texto, util])
	assert_gte(botao.size.x, rolagem.size.x - 0.5, "f770: botao com a largura toda da Rolagem")


func test_C364_campo_cheat_mais_ok_aplica_o_cheat_com_saldo_em_virgula() -> void:
	var loja: Control = (load(CENA_LOJA) as PackedScene).instantiate() as Control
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
	var base: String = "ItemList/Rolagem/VBoxContainer/HBoxContainer3/"
	var botao: Rect2 = (loja.get_node(base + "Racao") as Control).get_global_rect()
	var preco: Rect2 = (loja.get_node(base + "Preco") as Control).get_global_rect()
	var icone: Sprite2D = loja.get_node(base + "IconeRacao") as Sprite2D
	var area_icone: Rect2 = icone.get_global_transform() * icone.get_rect()
	var linha: Rect2 = (loja.get_node("ItemList/Rolagem/VBoxContainer/HBoxContainer3") as Control).get_global_rect()
	assert_gte(linha.size.y, botao.size.y - EPS, "C2282: a linha da Racao (%s) comporta o botao (%s) sem estourar" % [linha.size.y, botao.size.y])
	var folga: float = minf(botao.end.y, linha.end.y) - preco.end.y
	assert_gte(folga, FOLGA_PRECO_BORDA_MIN - EPS, "C2282: folga do preco a borda inferior do botao Racao %s >= %s" % [folga, FOLGA_PRECO_BORDA_MIN])
	assert_eq(area_icone.size, Vector2(LADO_ICONE_RACAO, LADO_ICONE_RACAO), "C2282: IconeRacao mede 32x32")
	assert_true(botao.grow(EPS).encloses(area_icone), "C2282: IconeRacao %s inteiro dentro do botao Racao %s" % [area_icone, botao])


# Altura OPACA desenhada de um botao num estado: retangulo do Control acrescido das margens de expansao do StyleBox
# desse estado, menos a borda transparente da propria textura (bbox de alfa > 0,5, em px da textura = px logicas: a
# borda de 2 px cai nas quinas de 8 px, sem escala). O Control mede 40 nos 3 botoes; o desenho e que diverge.
func _altura_opaca_desenhada(botao: Button, estado: String) -> float:
	var estilo: StyleBoxTexture = botao.get_theme_stylebox(estado) as StyleBoxTexture
	assert_not_null(estilo, "C2379: %s tem StyleBoxTexture no estado %s" % [botao.name, estado])
	if estilo == null:
		return -1.0
	var imagem: Image = estilo.texture.get_image()
	var topo_opaco: int = imagem.get_height()
	var base_opaca: int = -1
	for y: int in range(imagem.get_height()):
		for x: int in range(imagem.get_width()):
			if imagem.get_pixel(x, y).a > 0.5:
				topo_opaco = mini(topo_opaco, y)
				base_opaca = maxi(base_opaca, y)
	var borda_topo: float = float(topo_opaco)
	var borda_base: float = float(imagem.get_height() - 1 - base_opaca)
	var desenhado: Rect2 = botao.get_global_rect().grow_individual(
		estilo.get_expand_margin(SIDE_LEFT),
		estilo.get_expand_margin(SIDE_TOP),
		estilo.get_expand_margin(SIDE_RIGHT),
		estilo.get_expand_margin(SIDE_BOTTOM)
	)
	return desenhado.size.y - borda_topo - borda_base


# C2379 [mutacao] (f857 T5, D8): o botao Racao tem a altura dos irmaos Galo e GaloEsp. Compara a altura OPACA desenhada
# do item focado (StyleBox de foco) com a do irmao normal: o aro do foco nao pode passar do corpo do item.
func test_C2379_racao_tem_a_mesma_altura_dos_irmaos_da_loja() -> void:
	var cena: Dictionary = await _loja_em_viewport()
	var loja: Control = cena["loja"] as Control
	var base: String = "ItemList/Rolagem/VBoxContainer/"
	var botoes: Dictionary = {
		"Galo": loja.get_node(base + "HBoxContainer/Galo") as Button,
		"GaloEsp": loja.get_node(base + "HBoxContainer2/GaloEsp") as Button,
		"Racao": loja.get_node(base + "HBoxContainer3/Racao") as Button,
	}
	var altura_racao_foco: float = _altura_opaca_desenhada(botoes["Racao"] as Button, "focus")
	for irmao: String in ["Galo", "GaloEsp"]:
		var altura_irmao: float = _altura_opaca_desenhada(botoes[irmao] as Button, "normal")
		assert_eq(altura_racao_foco, altura_irmao, "C2379: altura opaca desenhada do Racao (foco) %s igual a do %s (normal) %s" % [altura_racao_foco, irmao, altura_irmao])
	for nome: String in ["Galo", "GaloEsp", "Racao"]:
		var normal: float = _altura_opaca_desenhada(botoes[nome] as Button, "normal")
		var foco: float = _altura_opaca_desenhada(botoes[nome] as Button, "focus")
		assert_eq(foco, normal, "C2379: %s com foco tem a mesma altura opaca do proprio normal (%s x %s)" % [nome, foco, normal])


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
	assert_gte(interativos.size(), 5, "C2283: Loja tem Galo, GaloEsp, Racao, Voltar e os do cheat (%s)" % interativos.size())
	for no: Control in interativos:
		assert_true(quadro.encloses(no.get_global_rect()), "C2283: %s %s dentro de 0-480 x 0-270" % [no.name, no.get_global_rect()])
