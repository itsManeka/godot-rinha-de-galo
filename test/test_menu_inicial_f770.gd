extends GutTest

# f770 T5 / f852 T5: MenuIniciar no quadro 480x270 (4 modos 64x64, Aviario em foco com `cta`, engrenagem de Opcoes no topo
# ao lado do Sobre, placa de descricao de largura inteira e saldo). O toque entra por um SubViewport proprio + push_input (a GUI do GUT
# come o evento de um Control filho direto). Posicoes e literais esperados sao os da YAML aprovada, nao lidos do SUT.

const CENA_MENU := "res://menus/MenuIniciar.tscn"
const DESTINO_AVIARIO := "res://menus/Aviario.tscn"
const DESTINO_LOJA := "res://menus/Loja.tscn"
const DESTINO_SELECAO := "res://menus/SelecionarGalo.tscn"
const DESTINO_OPCOES := "res://menus/Opcoes.tscn"
const TEXTURA_CTA_FOCO := "res://assets/ui/cta-foco.png"
const TEXTURA_BOTAO_NORMAL := "res://assets/ui/botao-normal.png"
const SALDO_INICIAL: float = 160.0
const AREA_X_MIN: float = 0.0
const AREA_X_MAX: float = 480.0
const AREA_Y_MIN: float = 0.0
const AREA_Y_MAX: float = 270.0
## D4 (docs/design/resolucao-logica/index.md:126, ADR 0011 itens 6-8): alvo da tela fixa 34 px (48 dp no pior caso) e 8 px entre vizinhos.
## Nunca `ControlesToqueConfig.ALVO` (24): passaria com botao de 30 px.
const ALVO_TELA_FIXA: float = 34.0
const SEPARACAO_TELA_FIXA: float = 8.0
## YAML aprovada (menu_inicial.yaml:11): logo x24,y4, escala 1; o PNG tem quadro 264x100.
const LOGO_POS: Vector2 = Vector2(24, 4)
const LOGO_QUADRO: Vector2 = Vector2(264, 100)
## menu_inicial.yaml:13-14: Sobre e Opcoes (botao_hud 34x34, 8 px entre si).
const SOBRE_POS: Vector2 = Vector2(380, 12)
const OPCOES_POS: Vector2 = Vector2(422, 12)
## Com `quadro_novo` ligado no Fundo a raiz fica na origem do retangulo seguro (f852 T5a), sem o (80,45) legado.

# nome do no -> posicao (x, y) da YAML (menu_inicial.yaml:16-23); tamanho 64x64
const MODOS: Dictionary = {
	"Aviario": Vector2(100, 116),
	"Comprar": Vector2(172, 116),
	"Rinha": Vector2(244, 116),
	"Mestre": Vector2(316, 116),
}

var _destinos: Array[String] = []
var _dinheiro: float = 0.0
var _tipo_luta: Variant = null
var _campeao: int = -1


func before_each() -> void:
	_destinos.clear()
	_dinheiro = Dados.dinheiro
	_tipo_luta = Global.tipo_luta_iniciado
	_campeao = Global.campeao
	Dados.dinheiro = SALDO_INICIAL


func after_each() -> void:
	Dados.dinheiro = _dinheiro
	Global.tipo_luta_iniciado = _tipo_luta
	Global.campeao = _campeao


func _menu_em_viewport() -> Dictionary:
	var vp: SubViewport = SubViewport.new()
	vp.size = Quadro.tamanho()
	add_child_autofree(vp)
	var menu: Control = (load(CENA_MENU) as PackedScene).instantiate() as Control
	menu.set("trocar_cena", func(destino: String) -> void: _destinos.append(destino))
	vp.add_child(menu)
	await wait_seconds(0.6)
	return {"vp": vp, "menu": menu}


func _origem() -> Vector2:
	return Quadro.retangulo_seguro().position


func _tinta_do_logo(logo: TextureRect) -> Rect2:
	var imagem: Image = logo.texture.get_image()
	if imagem.is_compressed():
		imagem.decompress()
	return Rect2(imagem.get_used_rect())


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


func _textura_do_fundo(menu: Control, nome_modo: String) -> String:
	var fundo: Panel = menu.get_node("Fundo%s" % nome_modo) as Panel
	var estilo: StyleBoxTexture = fundo.get_theme_stylebox("panel") as StyleBoxTexture
	return estilo.texture.resource_path


func test_C347_aviario_esta_em_foco_inicial_com_fundo_cta_e_os_outros_em_botao_normal() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	assert_true((menu.get_node("GridContainer/Aviario") as TextureButton).has_focus(), "C347: Aviario nasce com o foco")
	assert_eq(menu.get("modo_selecionado"), "Aviario", "C347: o modo selecionado inicial e o Aviario")
	assert_eq(_textura_do_fundo(menu, "Aviario"), TEXTURA_CTA_FOCO, "C347: o fundo do Aviario e o cta em foco")
	for nome_modo: String in ["Comprar", "Rinha", "Mestre"]:
		assert_eq(_textura_do_fundo(menu, nome_modo), TEXTURA_BOTAO_NORMAL, "C347: %s em botao normal" % nome_modo)
	(menu.get_node("GridContainer/Comprar") as TextureButton).grab_focus()
	assert_eq(_textura_do_fundo(menu, "Comprar"), TEXTURA_CTA_FOCO, "C347: o foco leva o cta para a Loja")
	assert_eq(_textura_do_fundo(menu, "Aviario"), TEXTURA_BOTAO_NORMAL, "C347: o Aviario volta ao botao normal")


func test_C347_card_selecionado_usa_o_estilo_focus_do_cta_com_anel_e_imagem_sem_clarear() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var tema_cta: StyleBoxTexture = ThemeDB.get_project_theme().get_stylebox("focus", "Cta") as StyleBoxTexture
	assert_not_null(tema_cta, "C347: o tema tem o estilo focus da peca Cta")
	var fundo: Panel = menu.get_node("FundoAviario") as Panel
	var estilo: StyleBoxTexture = fundo.get_theme_stylebox("panel") as StyleBoxTexture
	assert_eq(estilo.texture, tema_cta.texture, "C347: o fundo do card selecionado e a textura do focus do Cta")
	assert_eq(estilo.texture_margin_left, tema_cta.texture_margin_left, "C347: mesma margem 9-patch do focus do Cta")
	assert_eq(estilo.texture_margin_bottom, tema_cta.texture_margin_bottom, "C347: mesma margem inferior do focus do Cta")
	assert_gt(estilo.expand_margin_left, 0.0, "C347: o anel de foco passa da imagem opaca (esquerda)")
	assert_gt(estilo.expand_margin_top, 0.0, "C347: o anel de foco passa da imagem opaca (topo)")
	assert_gt(estilo.expand_margin_right, 0.0, "C347: o anel de foco passa da imagem opaca (direita)")
	assert_gt(estilo.expand_margin_bottom, 0.0, "C347: o anel de foco passa da imagem opaca (base)")
	assert_eq(tema_cta.expand_margin_top, 0.0, "C347: o recurso do tema (de todas as telas) nao foi alterado")
	var imagem: TextureButton = menu.get_node("GridContainer/Aviario") as TextureButton
	assert_lte(imagem.self_modulate.r, 1.1, "C347: a imagem em foco nao clareia (a ref mostra a cor original da imagem)")
	assert_lte(imagem.self_modulate.g, 1.1, "C347: a imagem em foco nao clareia (verde)")
	var normal: StyleBoxTexture = (menu.get_node("FundoComprar") as Panel).get_theme_stylebox("panel") as StyleBoxTexture
	assert_eq(normal.expand_margin_top, 0.0, "C347: so o card selecionado ganha anel")


func test_C350_placa_do_rotulo_e_a_descricao_acompanham_cada_um_dos_4_modos() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var placa: Control = menu.get_node("PlacaRotulo") as Control
	var descricao: Label = menu.get_node("RolagemDescricao/Descricao") as Label
	var esperado: Dictionary = {
		"Aviario": {"x": 100.0, "texto": "Visualize e gerencie seus galos."},
		"Comprar": {"x": 172.0, "texto": "Compre galos novos ou ração para aumentar o poder de seus galos."},
		"Rinha": {"x": 244.0, "texto": "Entrada de R$"},
		"Mestre": {"x": 316.0, "texto": "Derrote os 5 campeões e seus galos especiais e seja o Rei dos Galos."},
	}
	for nome_modo: String in ["Comprar", "Rinha", "Mestre", "Aviario"]:
		(menu.get_node("GridContainer/%s" % nome_modo) as TextureButton).grab_focus()
		await get_tree().process_frame
		assert_eq(menu.get("modo_selecionado"), nome_modo, "C350: %s fica selecionado ao receber o foco" % nome_modo)
		assert_true(placa.visible, "C350: a placa aparece com %s selecionado" % nome_modo)
		assert_eq(placa.get_global_rect().position, Vector2(esperado[nome_modo]["x"], 184.0) + _origem(), "C350: a placa fica sob o card %s" % nome_modo)
		var texto: String = esperado[nome_modo]["texto"]
		if nome_modo == "Rinha":
			assert_true(descricao.text.begins_with(texto), "C350: a descricao da Rinha comeca com 'Entrada de R$'")
		else:
			assert_eq(descricao.text, texto, "C350: a descricao de %s acompanha a selecao" % nome_modo)


func test_C348_opcoes_tem_alvo_minimo_dentro_da_area_e_nao_cobre_nada() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var botao: Button = menu.get_node("Opcoes") as Button
	var rect: Rect2 = botao.get_global_rect()
	var origem: Vector2 = _origem()
	assert_gte(rect.size.x, ALVO_TELA_FIXA, "C348: Opcoes largura >= 34 (D4, ADR 0011 item 8)")
	assert_gte(rect.size.y, ALVO_TELA_FIXA, "C348: Opcoes altura >= 34 (D4, ADR 0011 item 8)")
	assert_gte(rect.position.x, AREA_X_MIN + origem.x, "C348: Opcoes x >= 0")
	assert_lte(rect.end.x, AREA_X_MAX + origem.x, "C348: Opcoes x fim <= 480")
	assert_gte(rect.position.y, AREA_Y_MIN + origem.y, "C348: Opcoes y >= 0")
	assert_lte(rect.end.y, AREA_Y_MAX + origem.y, "C348: Opcoes y fim <= 270")
	assert_eq(rect.position, OPCOES_POS + origem, "C348: engrenagem no topo, ao lado do Sobre (422,12; ADR 0011 item 7)")
	assert_not_null(botao.icon, "C348: o botao Opcoes mostra o icone da engrenagem")
	assert_eq(botao.text, "", "C348: o icone substitui o texto")
	assert_false(rect.intersects((menu.get_node("Logo") as Control).get_global_rect()), "C348: Opcoes nao cobre o Logo")
	assert_false(rect.intersects((menu.get_node("Sobre") as Control).get_global_rect()), "C348: Opcoes nao cobre o Sobre")
	for nome_modo: String in MODOS:
		var modo: Rect2 = (menu.get_node("GridContainer/%s" % nome_modo) as Control).get_global_rect()
		assert_false(rect.intersects(modo), "C348: Opcoes nao cobre o modo %s" % nome_modo)


func test_C349_modos_nas_posicoes_da_yaml_e_cada_toque_leva_a_fase_esperada() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var vp: SubViewport = cena["vp"] as SubViewport
	var menu: Control = cena["menu"] as Control
	var destinos: Dictionary = {
		"Aviario": DESTINO_AVIARIO,
		"Comprar": DESTINO_LOJA,
		"Rinha": DESTINO_SELECAO,
		"Mestre": DESTINO_SELECAO,
	}
	for nome_modo: String in MODOS:
		var rect: Rect2 = (menu.get_node("GridContainer/%s" % nome_modo) as Control).get_global_rect()
		assert_eq(rect.position, MODOS[nome_modo] + _origem(), "C349: %s na posicao da YAML" % nome_modo)
		assert_eq(rect.size, Vector2(64, 64), "C349: %s 64x64" % nome_modo)
		_destinos.clear()
		await _toca(vp, rect.get_center())
		assert_eq(_destinos.pop_front(), destinos[nome_modo], "C349: tocar %s leva a %s" % [nome_modo, destinos[nome_modo]])
	assert_eq(Global.tipo_luta_iniciado, Global.tipo_luta.REI_DOS_GALOS, "C349: o ultimo toque (Rei) deixa o tipo de luta REI")
	_destinos.clear()
	await _toca(vp, (menu.get_node("Opcoes") as Control).get_global_rect().get_center())
	assert_eq(_destinos.pop_front(), DESTINO_OPCOES, "C349: tocar a engrenagem abre Opcoes")


func test_C350_placa_e_saldo_com_virgula_e_o_texto_da_rinha_cabe_na_placa() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var placa: Rect2 = (menu.get_node("PlacaDescricao") as Control).get_global_rect()
	var rolagem: ScrollContainer = menu.get_node("RolagemDescricao") as ScrollContainer
	var descricao: Label = menu.get_node("RolagemDescricao/Descricao") as Label
	assert_eq((menu.get_node("Dinheiro") as Label).text, "160,00", "C350: o saldo aparece como 160,00")
	assert_eq(placa, Rect2(Vector2(24, 216) + _origem(), Vector2(432, 28)), "C350: a placa e a da YAML, largura inteira (x 24-456)")
	assert_true(placa.encloses(rolagem.get_global_rect()), "C350: a area da descricao fica dentro da placa")
	# Com a placa de largura inteira (432) o texto da Rinha cabe em 2 linhas dentro dos 28 px; se passar disso, rola dentro da placa.
	menu.call("selecionar", "Rinha")
	await get_tree().process_frame
	await get_tree().process_frame
	var texto: float = descricao.get_line_count() * descricao.get_line_height()
	assert_lte(texto, placa.size.y, "C350: o texto da Rinha (%s) cabe na placa de largura inteira (%s)" % [texto, placa.size.y])
	assert_gte(rolagem.get_v_scroll_bar().max_value, texto, "C350: a rolagem alcanca o texto inteiro da Rinha")
	assert_eq(rolagem.scroll_vertical, 0, "C350: a descricao abre no topo")
	for nome_modo: String in MODOS:
		menu.call("selecionar", nome_modo)
		await get_tree().process_frame
		assert_true(placa.encloses(rolagem.get_global_rect()), "C350: a descricao de %s fica dentro da placa" % nome_modo)
	assert_false(placa.intersects((menu.get_node("Opcoes") as Control).get_global_rect()), "C350: a placa nao cobre a engrenagem")


func test_C2217_logo_empilhado_em_escala_1_sem_expand_nem_stretch() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var logo: TextureRect = menu.get_node("Logo") as TextureRect
	assert_eq(logo.texture.resource_path, "res://assets/composicao/ilustracoes/logo_empilhado.png", "C2217: o Logo usa logo_empilhado.png (ADR 0011 item 6)")
	assert_eq(logo.size, logo.texture.get_size(), "C2217: Logo com size == texture.get_size() (escala 1, sem fracionar; ADR 0011 item 6)")
	assert_eq(logo.size, LOGO_QUADRO, "C2217: o quadro do logo e 264x100 (logo_empilhado.yaml)")
	assert_eq(logo.get_global_rect().position, LOGO_POS + _origem(), "C2217: o Logo em x24,y4 (menu_inicial.yaml:11)")
	assert_eq(logo.expand_mode, TextureRect.EXPAND_KEEP_SIZE, "C2217: sem expand_mode=1 (escala 1)")
	assert_eq(logo.stretch_mode, TextureRect.STRETCH_SCALE, "C2217: sem stretch_mode=4 (escala 1)")


func test_C2218_sobre_e_opcoes_na_faixa_do_logo_sem_tocar_a_tinta_e_a_8_px_entre_si() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var logo: TextureRect = menu.get_node("Logo") as TextureRect
	var sobre: Rect2 = (menu.get_node("Sobre") as Control).get_global_rect()
	var opcoes: Rect2 = (menu.get_node("Opcoes") as Control).get_global_rect()
	var logo_rect: Rect2 = logo.get_global_rect()
	var tinta_local: Rect2 = _tinta_do_logo(logo)
	assert_gt(tinta_local.size.x, 0.0, "C2218: o logo tem tinta")
	var tinta: Rect2 = Rect2(logo_rect.position + tinta_local.position, tinta_local.size)
	for par: Array in [["Sobre", sobre], ["Opcoes", opcoes]]:
		var nome: String = par[0]
		var rect: Rect2 = par[1]
		assert_gte(rect.position.y, logo_rect.position.y, "C2218: %s com topo dentro da faixa vertical do Logo (ADR 0011 item 7)" % nome)
		assert_lte(rect.position.y, logo_rect.end.y, "C2218: %s com topo dentro da faixa vertical do Logo (ADR 0011 item 7)" % nome)
		assert_false(rect.intersects(tinta), "C2218: %s nao toca a tinta do logo (medida pela tinta, nao pelo quadro 264x100)" % nome)
	assert_eq(opcoes.position.x - sobre.end.x, SEPARACAO_TELA_FIXA, "C2218: 8 px entre Sobre e Opcoes (ADR 0011 item 8)")
	assert_eq(opcoes.position.y, sobre.position.y, "C2218: Sobre e Opcoes na mesma linha")
	assert_eq(sobre.position, SOBRE_POS + _origem(), "C2218: Sobre em 380,12 (menu_inicial.yaml:13)")


func test_C2218_corr1_icones_sobre_e_opcoes_com_expand_3_e_texture_margin_da_arte_nos_4_estados() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	for nome: String in ["Sobre", "Opcoes"]:
		var botao: Button = menu.get_node(nome) as Button
		for estado: String in ["normal", "hover", "pressed", "focus"]:
			var caixa: StyleBoxTexture = botao.get_theme_stylebox(estado) as StyleBoxTexture
			assert_not_null(caixa, "C2218: %s/%s e StyleBoxTexture" % [nome, estado])
			if caixa == null:
				continue
			assert_eq(
				[caixa.expand_margin_left, caixa.expand_margin_top, caixa.expand_margin_right, caixa.expand_margin_bottom],
				[3.0, 3.0, 3.0, 3.0],
				"C2218: %s/%s expand_margin = folga 3 do PNG" % [nome, estado]
			)
			assert_eq(
				[caixa.texture_margin_left, caixa.texture_margin_top, caixa.texture_margin_right, caixa.texture_margin_bottom],
				[17.0, 17.0, 17.0, 19.0],
				"C2218: %s/%s texture_margin = 17/17/17/19 intacto" % [nome, estado]
			)


func test_C2219_modos_placas_e_dinheiro_nas_posicoes_literais_da_yaml_aprovada() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var origem: Vector2 = _origem()
	for nome_modo: String in MODOS:
		var modo: Rect2 = (menu.get_node("GridContainer/%s" % nome_modo) as Control).get_global_rect()
		assert_eq(modo, Rect2(MODOS[nome_modo] + origem, Vector2(64, 64)), "C2219: %s em x/y e 64x64 da YAML (menu_inicial.yaml:16-23)" % nome_modo)
		var fundo: Rect2 = (menu.get_node("Fundo%s" % nome_modo) as Control).get_global_rect()
		assert_eq(fundo, modo, "C2219: o fundo de %s cobre exatamente o modo" % nome_modo)
	var rotulos: Dictionary = {"Aviario_": 100.0, "Comprar_": 172.0, "Rinha_": 244.0, "Mestre_": 316.0}
	for nome_rotulo: String in rotulos:
		var rotulo: Rect2 = (menu.get_node("GridContainer/%s" % nome_rotulo) as Control).get_global_rect()
		assert_eq(rotulo.position, Vector2(rotulos[nome_rotulo], 191.0) + origem, "C2219: rotulo %s em y191 da YAML (menu_inicial.yaml:26-29)" % nome_rotulo)
	var placa_rotulo: Rect2 = (menu.get_node("PlacaRotulo") as Control).get_global_rect()
	assert_eq(placa_rotulo, Rect2(Vector2(100, 184) + origem, Vector2(64, 24)), "C2219: placa do rotulo do Aviario em 100,184 64x24 (menu_inicial.yaml:25)")
	var placa: Rect2 = (menu.get_node("PlacaDescricao") as Control).get_global_rect()
	assert_eq(placa, Rect2(Vector2(24, 216) + origem, Vector2(432, 28)), "C2219: placa da descricao com largura inteira 432 (nao os 236 de antes; menu_inicial.yaml:31)")
	var rolagem: Rect2 = (menu.get_node("RolagemDescricao") as Control).get_global_rect()
	assert_eq(rolagem, Rect2(Vector2(40, 216) + origem, Vector2(400, 28)), "C2219: area do texto da descricao em 40,216 400x28 (menu_inicial.yaml:32)")
	var rotulo_saldo: Rect2 = (menu.get_node("LabelDinheiro") as Control).get_global_rect()
	assert_eq(rotulo_saldo.position, Vector2(25, 252) + origem, "C2219: 'Dinheiro (R$):' em 25,252 (menu_inicial.yaml:34)")
	var saldo: Rect2 = (menu.get_node("Dinheiro") as Control).get_global_rect()
	assert_eq(saldo.position, Vector2(104, 244) + origem, "C2219: valor do dinheiro em 104,244 (caixa de 20 px da fonte 15 ancorada na base 264; menu_inicial.yaml:35 era 252 com fonte 10)")
	assert_eq(menu.get_node("Sobre").size, Vector2(34, 34), "C2219: Sobre 34x34")
	assert_eq(menu.get_node("Opcoes").size, Vector2(34, 34), "C2219: Opcoes 34x34")


func test_C2220_separacao_do_grid_e_distancia_real_entre_modos_vizinhos_ao_menos_8() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var grade: GridContainer = menu.get_node("GridContainer") as GridContainer
	assert_gte(grade.get_theme_constant("h_separation"), int(SEPARACAO_TELA_FIXA), "C2220: h_separation >= 8 (ADR 0011 item 8; era 4)")
	assert_gte(grade.get_theme_constant("v_separation"), int(SEPARACAO_TELA_FIXA), "C2220: v_separation >= 8 (ADR 0011 item 8; era 5)")
	var anterior: Rect2 = Rect2()
	var primeiro: bool = true
	for nome_modo: String in MODOS:
		var modo: Rect2 = (menu.get_node("GridContainer/%s" % nome_modo) as Control).get_global_rect()
		if not primeiro:
			assert_gte(modo.position.x - anterior.end.x, SEPARACAO_TELA_FIXA, "C2220: distancia real entre %s e o modo vizinho >= 8 (ADR 0011 item 8)" % nome_modo)
		anterior = modo
		primeiro = false


func test_C2222_cena_sem_logo_compacto_com_quadro_novo_ligado_e_caminhos_de_no_preservados() -> void:
	var texto: String = FileAccess.get_file_as_string(CENA_MENU)
	assert_false(texto.contains("logo_compacto"), "C2222: MenuIniciar.tscn nao cita logo_compacto")
	assert_true(texto.contains("logo_empilhado.png"), "C2222: MenuIniciar.tscn cita logo_empilhado.png")
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	assert_true((menu.get_node("Fundo") as FundoLegado).quadro_novo, "C2222: o Fundo liga a opcao quadro_novo (T5a)")
	for caminho: String in [
		"Logo", "Sobre", "Opcoes", "Infos", "Infos/Fechar", "Infos/FundoSobre", "PlacaRotulo", "PlacaDescricao",
		"RolagemDescricao/Descricao", "Dinheiro", "LabelDinheiro", "GridContainer/Aviario", "GridContainer/Comprar",
		"GridContainer/Rinha", "GridContainer/Mestre", "Infos/Link1J", "Infos/LinkJT", "Infos/LinkLJ", "Infos/LinkiM",
	]:
		assert_not_null(menu.get_node_or_null(caminho), "C2222: o no %s continua no mesmo caminho" % caminho)


## f862 T7 / C2254: o saldo (`Dinheiro`) fica dentro da area segura que a ponte publica (`safe.*`), no caso da base do aparelho.
## f857 T4: o menu consome `safe.base` (saldo sobe acima do inset). A base e injetada pelo caminho real
## (`GameState.fonte_safe_insets` + `recalcular_safe_area` -> `safe_area_mudou`, como C206); `_area_segura_publicada` so
## calcula o retangulo esperado. Controle negativo sintetico encostado na base.
const EPS: float = 0.001
const SAFE_BASE_CASO_COMUM: int = 6
const SAFE_BASE_FIXTURE_FORA: int = 8


func _insets_com_base(base: int) -> Dictionary:
	return {"esq": 0, "topo": 0, "dir": 0, "base": base}


func _area_segura_publicada(insets: Dictionary) -> Rect2:
	var quadro: Vector2 = Quadro.logico()
	var esq: float = float(insets["esq"])
	var topo: float = float(insets["topo"])
	var dir: float = float(insets["dir"])
	var base: float = float(insets["base"])
	return Rect2(esq, topo, quadro.x - esq - dir, quadro.y - topo - base)


func test_C2254_dinheiro_do_menu_fica_dentro_da_area_segura_com_a_base_do_aparelho() -> void:
	var fonte_antiga: Callable = GameState.fonte_safe_insets
	var insets_antigos: Dictionary = GameState.safe_insets
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	GameState.fonte_safe_insets = func() -> Dictionary: return _insets_com_base(SAFE_BASE_CASO_COMUM)
	GameState.recalcular_safe_area()
	assert_eq(int(GameState.safe_insets["base"]), SAFE_BASE_CASO_COMUM, "C2254: a ponte publica safe.base %s" % SAFE_BASE_CASO_COMUM)
	var global: Rect2 = (menu.get_node("Dinheiro") as Control).get_global_rect()
	var rect: Rect2 = Rect2(global.position - _origem(), global.size)
	var area: Rect2 = _area_segura_publicada(GameState.safe_insets)
	assert_true(area.grow(EPS).encloses(rect), "C2254: Dinheiro %s dentro da area segura %s com safe.base %s" % [rect, area, SAFE_BASE_CASO_COMUM])
	# controle negativo sintetico: um retangulo encostado na base do quadro (y 270) nao cabe com a base publicada de 8 px
	var encostado: Rect2 = Rect2(104, Quadro.logico().y - 12.0, 40, 12)
	var area_fixture: Rect2 = _area_segura_publicada(_insets_com_base(SAFE_BASE_FIXTURE_FORA))
	assert_false(area_fixture.grow(EPS).encloses(encostado), "C2254: retangulo na base do quadro reprova com safe.base %s (o teste detecta a base cortada)" % SAFE_BASE_FIXTURE_FORA)
	GameState.fonte_safe_insets = fonte_antiga
	GameState.recalcular_safe_area()
	GameState.safe_insets = insets_antigos


## f857 T4 / C2375 / C2376: o menu consome `safe.base` pelo caminho de producao (fonte da ponte -> `recalcular_safe_area` ->
## `safe_area_mudou`), sem setar area segura a mao: com base N > 0 o saldo sobe acima do inset; com insets 0 fica onde estava.
const SAFE_BASE_ALTA: int = 30
const SALDO_TOPO_PADRAO: float = 252.0
const SALDO_FUNDO_PADRAO: float = 264.0


func _saldo_rect(menu: Control, no: String) -> Rect2:
	var global: Rect2 = (menu.get_node(no) as Control).get_global_rect()
	return Rect2(global.position - _origem(), global.size)


func test_C2375_saldo_sobe_acima_do_inset_inferior_e_com_insets_zero_fica_onde_estava() -> void:
	var fonte_antiga: Callable = GameState.fonte_safe_insets
	var insets_antigos: Dictionary = GameState.safe_insets
	GameState.fonte_safe_insets = func() -> Dictionary: return _insets_com_base(0)
	GameState.recalcular_safe_area()
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	for no: String in ["Dinheiro", "LabelDinheiro"]:
		var zero: Rect2 = _saldo_rect(menu, no)
		if no == "LabelDinheiro":
			assert_eq(zero.position.y, SALDO_TOPO_PADRAO, "C2375: %s com insets 0 fica no topo de hoje (252)" % no)
		else:
			assert_eq(zero.position.y, SALDO_FUNDO_PADRAO - zero.size.y, "C2375: %s (fonte 15) com insets 0 fica ancorado no fundo de hoje (264)" % no)
		assert_eq(zero.end.y, SALDO_FUNDO_PADRAO, "C2375: %s com insets 0 fica no fundo de hoje (264)" % no)
	GameState.fonte_safe_insets = func() -> Dictionary: return _insets_com_base(SAFE_BASE_ALTA)
	GameState.recalcular_safe_area()
	var limite: float = Quadro.logico().y - float(SAFE_BASE_ALTA)
	for no: String in ["Dinheiro", "LabelDinheiro"]:
		var alto: Rect2 = _saldo_rect(menu, no)
		assert_lte(alto.end.y, limite + EPS, "C2375: %s acima do inset inferior %s (fundo %s)" % [no, SAFE_BASE_ALTA, alto.end.y])
	var rotulo_alto: Label = menu.get_node("LabelDinheiro") as Label
	var valor_alto: Label = menu.get_node("Dinheiro") as Label
	var base_rotulo: float = _saldo_rect(menu, "LabelDinheiro").position.y + rotulo_alto.get_theme_font("font").get_ascent(rotulo_alto.get_theme_font_size("font_size"))
	var base_valor: float = _saldo_rect(menu, "Dinheiro").position.y + valor_alto.get_theme_font("font").get_ascent(valor_alto.get_theme_font_size("font_size"))
	assert_almost_eq(base_valor, base_rotulo, EPS, "C2375: linha de base do Dinheiro = linha de base do LabelDinheiro com base %s (valor %s, rotulo %s)" % [SAFE_BASE_ALTA, base_valor, base_rotulo])
	GameState.fonte_safe_insets = func() -> Dictionary: return _insets_com_base(0)
	GameState.recalcular_safe_area()
	assert_eq(_saldo_rect(menu, "Dinheiro").end.y, SALDO_FUNDO_PADRAO, "C2375: voltando a insets 0 o saldo volta ao fundo de hoje")
	GameState.fonte_safe_insets = fonte_antiga
	GameState.recalcular_safe_area()
	GameState.safe_insets = insets_antigos


func test_C2375_menu_aberto_com_base_ja_publicada_posiciona_o_saldo_no_ready() -> void:
	var fonte_antiga: Callable = GameState.fonte_safe_insets
	var insets_antigos: Dictionary = GameState.safe_insets
	GameState.fonte_safe_insets = func() -> Dictionary: return _insets_com_base(SAFE_BASE_ALTA)
	GameState.recalcular_safe_area()
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	assert_lte(_saldo_rect(menu, "Dinheiro").end.y, Quadro.logico().y - float(SAFE_BASE_ALTA) + EPS, "C2375: saldo acima do inset ao abrir o menu")
	GameState.fonte_safe_insets = fonte_antiga
	GameState.recalcular_safe_area()
	GameState.safe_insets = insets_antigos


## f857 T4 / C2377: decisao do dono (G-EXCECAO 2026-12-20, D4): o valor do Dinheiro sobe a font_size 15 (1,5x dos rotulos
## vizinhos de 10), mantendo a FonteTextoPlaca, e o texto cabe na caixa do saldo (nao corta, nao invade os vizinhos).
func test_C2377_dinheiro_sobe_a_fonte_15_um_degrau_acima_dos_rotulos_e_cabe_na_caixa() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var saldo: Label = menu.get_node("Dinheiro") as Label
	var vizinho: Label = menu.get_node("GridContainer/Aviario_") as Label
	var tamanho_vizinho: int = vizinho.get_theme_font_size("font_size")
	var tamanho_saldo: int = saldo.get_theme_font_size("font_size")
	assert_eq(tamanho_saldo, 15, "C2377: Dinheiro com font_size 15 (decisao D4 do dono)")
	assert_gt(tamanho_saldo, tamanho_vizinho, "C2377: Dinheiro acima do tamanho dos rotulos vizinhos (%s)" % tamanho_vizinho)
	# f857 T4 (corr3): a fonte do valor e um FontVariation que embrulha a FonteTextoPlaca (spacing_bottom -2 para a linha de base do rotulo)
	assert_eq((saldo.get_theme_font("font") as FontVariation).base_font, vizinho.get_theme_font("font"), "C2377: Dinheiro mantem a fonte do menu (FonteTextoPlaca por baixo)")
	var largura: float = saldo.get_theme_font("font").get_string_size(saldo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_saldo).x
	assert_lte(largura, saldo.size.x, "C2377: o valor (%s px) cabe na caixa do saldo (%s px)" % [largura, saldo.size.x])
	var minimo: Vector2 = saldo.get_combined_minimum_size()
	assert_lte(minimo.y, saldo.size.y, "C2377: a caixa do saldo (%s) cabe o minimo do Label (%s), sem crescer sobre a base" % [saldo.size.y, minimo.y])
	assert_eq(saldo.get_global_rect().end.y - _origem().y, SALDO_FUNDO_PADRAO, "C2377: a base da caixa do valor segue no fundo do saldo (264)")


## f857 T4 (correcao 4) / C2375: decisao do dono (G-EXCECAO): com safe.base N > 0 o saldo sobe e a placa da descricao, a grade
## dos modos e a placa do rotulo sobem o mesmo tanto, sem sobreposicao entre saldo, placa, grade e logo. N medio = 12 (sobe 6).
const SAFE_BASE_MEDIA: int = 12
const SUBIDA_MEDIA: float = 6.0


func test_C2375_bloco_de_baixo_sobe_com_o_saldo_sem_sobreposicao_com_base_media() -> void:
	var fonte_antiga: Callable = GameState.fonte_safe_insets
	var insets_antigos: Dictionary = GameState.safe_insets
	GameState.fonte_safe_insets = func() -> Dictionary: return _insets_com_base(SAFE_BASE_MEDIA)
	GameState.recalcular_safe_area()
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var limite: float = Quadro.logico().y - float(SAFE_BASE_MEDIA)
	var nomes: Array[String] = ["Dinheiro", "LabelDinheiro", "PlacaDescricao", "RolagemDescricao", "GridContainer", "PlacaRotulo", "Logo"]
	var rects: Dictionary = {}
	for no: String in nomes:
		rects[no] = _saldo_rect(menu, no)
	for no: String in ["Dinheiro", "LabelDinheiro", "PlacaDescricao", "RolagemDescricao", "GridContainer", "PlacaRotulo"]:
		var r: Rect2 = rects[no]
		assert_lte(r.end.y, limite + EPS, "C2375: %s acima do inset inferior %s (fundo %s)" % [no, SAFE_BASE_MEDIA, r.end.y])
	assert_almost_eq((rects["PlacaDescricao"] as Rect2).position.y, 216.0 - SUBIDA_MEDIA, EPS, "C2375: a placa da descricao sobe o mesmo que o saldo (6 px)")
	assert_almost_eq((rects["GridContainer"] as Rect2).position.y, 116.0 - SUBIDA_MEDIA, EPS, "C2375: a grade dos modos sobe o mesmo que o saldo (6 px)")
	assert_almost_eq((rects["Dinheiro"] as Rect2).end.y, SALDO_FUNDO_PADRAO - SUBIDA_MEDIA, EPS, "C2375: o saldo sobe 6 px com base %s" % SAFE_BASE_MEDIA)
	var pares: Array[Array] = [["Dinheiro", "PlacaDescricao"], ["LabelDinheiro", "PlacaDescricao"], ["Dinheiro", "GridContainer"], ["PlacaDescricao", "GridContainer"], ["PlacaRotulo", "PlacaDescricao"], ["GridContainer", "Logo"], ["PlacaRotulo", "Logo"]]
	for par: Array in pares:
		var a: Rect2 = rects[par[0]]
		var b: Rect2 = rects[par[1]]
		assert_false(a.intersects(b), "C2375: %s e %s nao se sobrepoem com base %s (%s x %s)" % [par[0], par[1], SAFE_BASE_MEDIA, a, b])
	GameState.fonte_safe_insets = fonte_antiga
	GameState.recalcular_safe_area()
	GameState.safe_insets = insets_antigos


## f857 T4 (correcao 4) / C2375: o bloco sobe pelo sinal com o menu ja aberto (caminho real, sem reabrir), e volta a 0 no mesmo
## menu. N alto (SAFE_BASE_ALTA): saldo, placa e grade sem interseccao entre si e acima do inset. O logo fica fora desta checagem:
## com N 30 a grade invade a caixa do logo (ver test_C2375_bloco_de_baixo_no_limite_sem_encostar_no_logo e o relatorio).
func test_C2375_bloco_de_baixo_sem_sobreposicao_com_base_alta_pelo_sinal_com_menu_aberto() -> void:
	var fonte_antiga: Callable = GameState.fonte_safe_insets
	var insets_antigos: Dictionary = GameState.safe_insets
	GameState.fonte_safe_insets = func() -> Dictionary: return _insets_com_base(0)
	GameState.recalcular_safe_area()
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	assert_almost_eq((menu.get_node("PlacaDescricao") as Control).get_global_rect().position.y - _origem().y, 216.0, EPS, "C2375: placa da descricao em 216 com insets 0 (sinal ainda nao disparado)")
	GameState.fonte_safe_insets = func() -> Dictionary: return _insets_com_base(SAFE_BASE_ALTA)
	GameState.recalcular_safe_area()
	var limite: float = Quadro.logico().y - float(SAFE_BASE_ALTA)
	var nomes: Array[String] = ["Dinheiro", "LabelDinheiro", "PlacaDescricao", "GridContainer", "PlacaRotulo"]
	var rects: Dictionary = {}
	for no: String in nomes:
		rects[no] = _saldo_rect(menu, no)
		assert_lte((rects[no] as Rect2).end.y, limite + EPS, "C2375: %s acima do inset %s com menu aberto (fundo %s)" % [no, SAFE_BASE_ALTA, (rects[no] as Rect2).end.y])
	var pares: Array[Array] = [["Dinheiro", "PlacaDescricao"], ["LabelDinheiro", "PlacaDescricao"], ["Dinheiro", "GridContainer"], ["PlacaDescricao", "GridContainer"], ["PlacaRotulo", "PlacaDescricao"]]
	for par: Array in pares:
		var a: Rect2 = rects[par[0]]
		var b: Rect2 = rects[par[1]]
		assert_false(a.intersects(b), "C2375: %s e %s nao se sobrepoem com base %s (%s x %s)" % [par[0], par[1], SAFE_BASE_ALTA, a, b])
	GameState.fonte_safe_insets = func() -> Dictionary: return _insets_com_base(0)
	GameState.recalcular_safe_area()
	assert_almost_eq((menu.get_node("PlacaDescricao") as Control).get_global_rect().position.y - _origem().y, 216.0, EPS, "C2375: voltando a insets 0 no mesmo menu a placa volta a 216")
	assert_almost_eq((menu.get_node("GridContainer") as Control).get_global_rect().position.y - _origem().y, 116.0, EPS, "C2375: voltando a insets 0 no mesmo menu a grade volta a 116")
	GameState.fonte_safe_insets = fonte_antiga
	GameState.recalcular_safe_area()
	GameState.safe_insets = insets_antigos


## f857 T4 (correcao 4) / C2375: limite de N sem a grade/anel do cta encostar na caixa do logo (quadro 264x100, logo em y 4..104).
## Medido: tinta do logo termina em y 97; anel do cta em foco fica 3 px acima do fundo (113 com insets 0). Sobe s = N - 6 px:
## anel em 113 - s >= 104 (caixa do logo) -> s <= 9 -> N <= 15. Com N 15 o anel encosta na caixa, nao na tinta.
const SAFE_BASE_LIMITE: int = 15


func test_C2375_bloco_de_baixo_no_limite_sem_encostar_no_logo() -> void:
	var fonte_antiga: Callable = GameState.fonte_safe_insets
	var insets_antigos: Dictionary = GameState.safe_insets
	GameState.fonte_safe_insets = func() -> Dictionary: return _insets_com_base(SAFE_BASE_LIMITE)
	GameState.recalcular_safe_area()
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var logo_caixa: Rect2 = _saldo_rect(menu, "Logo")
	var tinta: Rect2 = _tinta_do_logo(menu.get_node("Logo") as TextureRect)
	var tinta_global: Rect2 = Rect2(logo_caixa.position + tinta.position, tinta.size)
	var fundo: Panel = menu.get_node("FundoAviario") as Panel
	var anel: float = (fundo.get_theme_stylebox("panel") as StyleBoxTexture).expand_margin_top
	var anel_top: float = _saldo_rect(menu, "FundoAviario").position.y - anel
	assert_gte(anel_top, logo_caixa.end.y - EPS, "C2375: o anel do cta em foco (%s) nao entra na caixa do logo (fim %s) com base %s" % [anel_top, logo_caixa.end.y, SAFE_BASE_LIMITE])
	assert_gte(anel_top, tinta_global.end.y, "C2375: o anel do cta nao encosta na tinta do logo (fim %s) com base %s" % [tinta_global.end.y, SAFE_BASE_LIMITE])
	var grade: Rect2 = _saldo_rect(menu, "GridContainer")
	assert_false(grade.intersects(logo_caixa), "C2375: a grade nao cruza a caixa do logo com base %s" % SAFE_BASE_LIMITE)
	GameState.fonte_safe_insets = fonte_antiga
	GameState.recalcular_safe_area()
	GameState.safe_insets = insets_antigos
