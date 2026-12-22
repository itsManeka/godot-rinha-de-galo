extends GutTest

# f862 T6: o rotulo do botao apertado desce `rotulo_desce` (ui.json, peca `botao`) px logicos. O Button centraliza o
# conteudo na caixa de content_margin do estado: top +3 sem baixar o bottom desceria so 1,5 px, entao a soma vertical
# de margens do pressed tem de ser igual a do normal (tema e overrides locais de MenuIniciar/Opcoes/Loja).
# Na Loja so `Cheat` e `Voltar` sao peca `botao`; as linhas de compra sao peca `linha` e nao descem.
# O render (C2255) exige GPU/janela: no GUT headless marca `pending`.

const CENA_LOJA: String = "res://menus/Loja.tscn"
const BOTOES_LOJA: Array[String] = ["Cheat", "Voltar"]
const LINHAS_LOJA: Array[String] = [
	"ItemList/Rolagem/VBoxContainer/HBoxContainer/Galo",
	"ItemList/Rolagem/VBoxContainer/HBoxContainer2/GaloEsp",
	"ItemList/Rolagem/VBoxContainer/HBoxContainer3/Racao",
]
const UI_JSON: String = "res://assets/ui/ui.json"
const TEMA: String = "res://tema.tres"
const CENAS_COM_OVERRIDE: Array[String] = ["res://menus/MenuIniciar.tscn", "res://menus/Opcoes.tscn"]
const MAGENTA: Color = Color(1.0, 0.0, 1.0, 1.0)
const QUADROS_ESPERA: int = 4


func _rotulo_desce() -> int:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(UI_JSON))
	assert_true(dados is Dictionary, "ui.json e um objeto JSON")
	return int(((dados as Dictionary)["pecas"] as Dictionary)["botao"]["rotulo_desce"])


func _tema() -> Theme:
	var tema: Theme = load(TEMA) as Theme
	assert_not_null(tema, "tema.tres carrega como Theme")
	return tema


func _sem_gpu() -> bool:
	return DisplayServer.get_name() == "headless"


func _soma_vertical(sb: StyleBox) -> float:
	return sb.get_content_margin(SIDE_TOP) + sb.get_content_margin(SIDE_BOTTOM)


func _botoes(raiz: Node) -> Array[Button]:
	var achados: Array[Button] = []
	var pilha: Array[Node] = [raiz]
	while not pilha.is_empty():
		var atual: Node = pilha.pop_back()
		if atual is Button:
			achados.append(atual as Button)
		for filho: Node in atual.get_children():
			pilha.append(filho)
	return achados


func test_C2238_pressed_do_tema_desce_o_rotulo_o_valor_de_rotulo_desce_do_ui_json() -> void:
	var tema: Theme = _tema()
	var normal: StyleBox = tema.get_stylebox("normal", "Button")
	var pressed: StyleBox = tema.get_stylebox("pressed", "Button")
	var delta: float = pressed.get_content_margin(SIDE_TOP) - normal.get_content_margin(SIDE_TOP)
	assert_eq(_rotulo_desce(), 3, "ui.json: rotulo_desce da peca botao = 3")
	assert_eq(delta, float(_rotulo_desce()), "C2238: content_margin_top do pressed - normal = rotulo_desce (%s)" % delta)


func test_C2239_soma_vertical_de_margens_do_pressed_igual_a_do_normal_no_tema() -> void:
	var tema: Theme = _tema()
	var normal: StyleBox = tema.get_stylebox("normal", "Button")
	var pressed: StyleBox = tema.get_stylebox("pressed", "Button")
	assert_eq(_soma_vertical(pressed), _soma_vertical(normal), "C2239: soma top+bottom do pressed = a do normal (tamanho minimo nao cresce)")


func test_C2240_botoes_de_menu_e_opcoes_tem_delta_efetivo_3_e_botao_sem_override_herda_3() -> void:
	var conferidos: int = 0
	for caminho: String in CENAS_COM_OVERRIDE:
		var raiz: Control = (load(caminho) as PackedScene).instantiate() as Control
		add_child_autofree(raiz)
		await get_tree().process_frame
		for botao: Button in _botoes(raiz):
			# O botao de destaque (`Cta`, montado por codigo no menu) usa a peca propria do kit, cujo apertado nao desce
			# o rotulo; a regra do delta 3 e da peca `botao`.
			if botao.theme_type_variation == &"Cta":
				continue
			# Botao escondido num container (a Granja antes de abrir) nao passa pelo layout: sem retangulo a conferir
			if not botao.is_visible_in_tree():
				continue
			var normal: StyleBox = botao.get_theme_stylebox("normal")
			var pressed: StyleBox = botao.get_theme_stylebox("pressed")
			var rotulo: String = "%s/%s" % [caminho.get_file(), raiz.get_path_to(botao)]
			var delta: float = pressed.get_content_margin(SIDE_TOP) - normal.get_content_margin(SIDE_TOP)
			assert_eq(delta, 3.0, "C2240: %s delta efetivo do pressed = 3 (nao somado 2x), lido %s" % [rotulo, delta])
			assert_eq(_soma_vertical(pressed), _soma_vertical(normal), "C2240: %s soma vertical igual" % rotulo)
			# as margens do normal/pressed nao podem inflar o botao alem do retangulo da cena (coordenadas do smoke)
			assert_eq(botao.size.y, botao.offset_bottom - botao.offset_top, "C2240: %s altura = a da cena (o minimo nao cresceu)" % rotulo)
			conferidos += 1
	assert_gt(conferidos, 0, "C2240: a varredura encontrou botoes")
	var herdeiro: Button = Button.new()
	add_child_autofree(herdeiro)
	var d: float = herdeiro.get_theme_stylebox("pressed").get_content_margin(SIDE_TOP) - herdeiro.get_theme_stylebox("normal").get_content_margin(SIDE_TOP)
	assert_eq(d, 3.0, "C2240: botao sem override herda delta 3 do tema")


func test_C2407_loja_ok_e_voltar_descem_3_px_e_linhas_de_compra_nao_descem() -> void:
	var raiz: Control = (load(CENA_LOJA) as PackedScene).instantiate() as Control
	add_child_autofree(raiz)
	await get_tree().process_frame
	for caminho: String in BOTOES_LOJA:
		var botao: Button = raiz.get_node(caminho) as Button
		var normal: StyleBox = botao.get_theme_stylebox("normal")
		var pressed: StyleBox = botao.get_theme_stylebox("pressed")
		var delta: float = pressed.get_content_margin(SIDE_TOP) - normal.get_content_margin(SIDE_TOP)
		assert_eq(delta, float(_rotulo_desce()), "C2407: %s delta efetivo do pressed = 3, lido %s" % [caminho, delta])
		assert_eq(_soma_vertical(pressed), _soma_vertical(normal), "C2407: %s soma vertical igual" % caminho)
		assert_eq(botao.size.y, botao.offset_bottom - botao.offset_top, "C2407: %s altura = a da cena" % caminho)
	for caminho: String in LINHAS_LOJA:
		var linha: Button = raiz.get_node(caminho) as Button
		var delta_linha: float = linha.get_theme_stylebox("pressed").get_content_margin(SIDE_TOP) - linha.get_theme_stylebox("normal").get_content_margin(SIDE_TOP)
		assert_eq(delta_linha, 0.0, "C2407: %s e peca linha (rotulo_desce 0), lido %s" % [caminho, delta_linha])


## Primeira e ultima linha (y) dos pixels magenta dentro do retangulo; {} se nao ha nenhum.
static func bbox_vertical(imagem: Image, area: Rect2i) -> Dictionary:
	var topo: int = -1
	var base: int = -1
	var limite: Rect2i = area.intersection(Rect2i(Vector2i.ZERO, imagem.get_size()))
	for y: int in range(limite.position.y, limite.end.y):
		for x: int in range(limite.position.x, limite.end.x):
			var c: Color = imagem.get_pixel(x, y)
			if c.r > 0.8 and c.b > 0.8 and c.g < 0.3:
				if topo < 0:
					topo = y
				base = y
				break
	if topo < 0:
		return {}
	return {"topo": topo, "base": base}


func test_C2255_voltar_de_opcoes_normal_x_apertado_rotulo_desce_3_px_renderizado() -> void:
	if _sem_gpu():
		pending("headless: render real exige GPU/janela (rode sem --headless sob o lock)")
		return
	var vp: SubViewport = SubViewport.new()
	vp.size = Vector2i(480, 270)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child_autofree(vp)
	var raiz: Control = (load("res://menus/Opcoes.tscn") as PackedScene).instantiate() as Control
	vp.add_child(raiz)
	var voltar: Button = raiz.get_node("Voltar") as Button
	for estado: String in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color"]:
		voltar.add_theme_color_override(estado, MAGENTA)
	voltar.add_theme_constant_override("outline_size", 0)
	voltar.toggle_mode = true
	await wait_process_frames(QUADROS_ESPERA)
	await wait_seconds(1.0)
	var area: Rect2i = Rect2i(voltar.get_global_rect())
	voltar.set_pressed_no_signal(false)
	await wait_process_frames(QUADROS_ESPERA)
	var area_n: Rect2i = Rect2i(voltar.get_global_rect())
	var normal: Dictionary = bbox_vertical(vp.get_texture().get_image(), area_n)
	voltar.set_pressed_no_signal(true)
	await wait_process_frames(QUADROS_ESPERA)
	var area_p: Rect2i = Rect2i(voltar.get_global_rect())
	var apertado: Dictionary = bbox_vertical(vp.get_texture().get_image(), area_p)
	assert_eq(area_n.position, area_p.position, "C2255: o botao nao se moveu entre as capturas (%s x %s)" % [area_n, area_p])
	assert_false(normal.is_empty(), "C2255: rotulo magenta achado no normal")
	assert_false(apertado.is_empty(), "C2255: rotulo magenta achado no apertado")
	if normal.is_empty() or apertado.is_empty():
		return
	var desce_topo: int = int(apertado["topo"]) - int(normal["topo"])
	var desce_base: int = int(apertado["base"]) - int(normal["base"])
	gut.p("C2255: bbox normal %s apertado %s area %s" % [normal, apertado, area])
	assert_eq(desce_topo, 3, "C2255: topo do rotulo desce 3 px logicos (lido %d)" % desce_topo)
	assert_eq(desce_base, 3, "C2255: base do rotulo desce 3 px logicos (lido %d)" % desce_base)
