extends GutTest

# f684 T7: cena Opcoes (modo do stick e canhoto salvos), Voltar no canto inferior esquerdo e acesso por toque a partir do
# MenuIniciar. O save e o temporario do pre-run do GUT (`Dados.caminho_save`); o real nunca e tocado.

const CENA_OPCOES := "res://menus/Opcoes.tscn"
const CENA_MENU := "res://menus/MenuIniciar.tscn"
const SAVE_REAL: String = "user://save.json"
## Opcoes (f852 T6): quadro 480x270 inteiro; Voltar (f857 T5) na caixa do Voltar da Loja: x >= 24, termina em y 258
const AREA_X_MIN: float = 24.0
const AREA_Y_MAX: float = 270.0
## MenuIniciar (f852): quadro 480x270 inteiro, raiz na origem do retangulo seguro; alvo fixo 34 px e 8 px entre vizinhos (D4).
const MENU_QUADRO: Vector2 = Vector2(480, 270)
const MENU_ALVO_TELA_FIXA: float = 34.0
const MENU_SEPARACAO_TELA_FIXA: float = 8.0
## Topo das maiusculas do rotulo num botao de 34 de altura (tela aprovada).
const MENU_ALVO_TELA_FIXA_ROTULO: float = 11.0
## Altura das maiusculas da ArkPixel10 (7 px nativos) no tamanho 20 (escala 2).
const CAIXA_MAIUSCULA_ARK_PIXEL_20: float = 14.0

var _destinos: Array[String] = []


func before_each() -> void:
	_destinos.clear()
	SaveUsuario.grava_opcoes(Dados.caminho_save, ControlesToqueConfig.MODO_PADRAO, ControlesToqueConfig.CANHOTO_PADRAO)


func after_each() -> void:
	SaveUsuario.grava_opcoes(Dados.caminho_save, ControlesToqueConfig.MODO_PADRAO, ControlesToqueConfig.CANHOTO_PADRAO)


func _opcoes() -> Control:
	var no: Control = (load(CENA_OPCOES) as PackedScene).instantiate() as Control
	no.set("trocar_cena", func(destino: String) -> void: _destinos.append(destino))
	add_child_autofree(no)
	await get_tree().process_frame
	return no


func _outro_modo() -> ControlesToqueConfig.ModoStick:
	var valores: Array = ControlesToqueConfig.ModoStick.values()
	var proximo: ControlesToqueConfig.ModoStick = valores[(valores.find(ControlesToqueConfig.MODO_PADRAO) + 1) % valores.size()]
	return proximo


func test_C322_voltar_fica_no_canto_inferior_esquerdo_e_leva_ao_menu() -> void:
	var opcoes: Control = await _opcoes()
	var voltar: Button = opcoes.get_node_or_null("Voltar") as Button
	assert_not_null(voltar, "C322: Opcoes tem Voltar")
	if voltar == null:
		return
	var centro: Vector2 = voltar.position + voltar.size / 2.0
	assert_gte(voltar.position.x, AREA_X_MIN, "C322: Voltar.position.x >= 24 (canto inferior esquerdo)")
	assert_lte(voltar.position.y + voltar.size.y, AREA_Y_MAX, "C322: Voltar termina em y <= 270")
	assert_lt(centro.x, ControlesToqueConfig.logico().x / 2.0, "C322: centro do Voltar na metade esquerda")
	assert_gt(centro.y, ControlesToqueConfig.logico().y / 2.0, "C322: centro do Voltar na metade inferior")
	assert_gte(voltar.size.x, ControlesToqueConfig.ALVO, "C322: Voltar largura >= ALVO")
	assert_gte(voltar.size.y, ControlesToqueConfig.ALVO, "C322: Voltar altura >= ALVO")
	voltar.button_down.emit()
	assert_eq(_destinos.pop_front(), CENA_MENU, "C322: tocar Voltar troca para o MenuIniciar")


func test_C2227_modo_canhoto_e_voltar_com_34_de_altura_gap_8_e_posicoes_da_yaml_aprovada() -> void:
	var opcoes: Control = await _opcoes()
	var modo: Button = opcoes.get_node("Modo") as Button
	var canhoto: Button = opcoes.get_node("Canhoto") as Button
	var voltar: Button = opcoes.get_node("Voltar") as Button
	for botao: Button in [modo, canhoto, voltar]:
		assert_gte(botao.size.y, MENU_ALVO_TELA_FIXA, "C2227: %s altura >= 34" % botao.name)
		assert_true(Rect2(Vector2.ZERO, MENU_QUADRO).encloses(Rect2(botao.position, botao.size)), "C2227: %s dentro de 480x270" % botao.name)
	assert_gte(canhoto.position.y - (modo.position.y + modo.size.y), MENU_SEPARACAO_TELA_FIXA, "C2227: gap >= 8 entre Modo e Canhoto")
	assert_eq(modo.position, Vector2(120, 88), "C2227: Modo na posicao da yaml aprovada")
	assert_eq(modo.size, Vector2(240, 34), "C2227: Modo 240x34 da yaml aprovada")
	assert_eq(canhoto.position, Vector2(120, 130), "C2227: Canhoto na posicao da yaml aprovada")
	assert_eq(canhoto.size, Vector2(240, 34), "C2227: Canhoto 240x34 da yaml aprovada")
	assert_eq(voltar.position, Vector2(24, 214), "C2227: Voltar na posicao do Voltar da Loja (f857 T5)")
	assert_eq(voltar.size, Vector2(72, 44), "C2227: Voltar 72x44 como o da Loja (f857 T5)")


func test_C2227_corr1_titulo_com_font_size_20_do_estilo_titulo_placa() -> void:
	var opcoes: Control = await _opcoes()
	var titulo: Label = opcoes.get_node("Titulo") as Label
	assert_eq(titulo.get_theme_font_size("font_size"), 20, "C2227: Titulo com font_size 20 (titulo_placa, escala 2)")


## f852 corr2: a esteira (`tela.py`) centra a altura das maiusculas (ArkPixel10: 'H' = 7 px nativos) na caixa do texto; o
## Label do Godot poe a linha inteira (ascent) a partir do topo. Com a fonte do tema o titulo caia 5 px logicos abaixo da
## tela aprovada; o `spacing_top` da FontVariation do Titulo sobe o glifo sem mexer na caixa da yaml (56, 20 de altura).
## Topo das maiusculas esperado = (20 - 14) / 2 = 3 px abaixo do topo da caixa (medido em tela-2x.png: tinta em y 118 = 56 + 3).
func test_C2227_corr2_titulo_com_topo_das_maiusculas_a_3_px_da_caixa_da_yaml() -> void:
	var opcoes: Control = await _opcoes()
	var titulo: Label = opcoes.get_node("Titulo") as Label
	var fonte: Font = titulo.get_theme_font("font")
	var tamanho: int = titulo.get_theme_font_size("font_size")
	var topo_maiusculas: float = fonte.get_ascent(tamanho) - CAIXA_MAIUSCULA_ARK_PIXEL_20
	assert_eq(topo_maiusculas, 3.0, "C2227 corr2: topo das maiusculas do titulo a 3 px do topo da caixa (como a tela aprovada)")
	assert_eq(titulo.position, Vector2(120, 56), "C2227 corr2: a caixa do Titulo segue na posicao da yaml")


## f852 corr3: o rotulo dos botoes (Button centra a linha inteira no miolo do estilo) fica 3 px logicos abaixo da tela
## aprovada com a fonte do tema; a FontVariation do rotulo sobe o glifo. Topo das maiusculas esperado = 11 px abaixo do topo
## do botao 34x34 (tela-2x.png: Modo y88 -> tinta em 99; o `Voltar` da tela esta no estado apertado, com o rotulo 3 px
## mais baixo, e o do jogo em repouso cai no mesmo 11 dos outros botoes de kit).
func test_C2227_corr3_rotulo_dos_botoes_com_topo_das_maiusculas_a_11_px_do_topo_do_botao() -> void:
	var opcoes: Control = await _opcoes()
	for nome: String in ["Modo", "Canhoto", "Voltar"]:
		var botao: Button = opcoes.get_node(nome) as Button
		var fonte: Font = botao.get_theme_font("font")
		var tamanho: int = botao.get_theme_font_size("font_size")
		var caixa: StyleBox = botao.get_theme_stylebox("normal")
		var conteudo_h: float = botao.size.y - caixa.get_margin(SIDE_TOP) - caixa.get_margin(SIDE_BOTTOM)
		var topo: float = caixa.get_margin(SIDE_TOP) + (conteudo_h - fonte.get_height(tamanho)) / 2.0 + fonte.get_ascent(tamanho) - 7.0
		# f857 T5: o Voltar tem 44 de altura (como o da Loja): a linha centrada desce (44 - 34) / 2 em relacao ao botao de 34.
		var esperado: float = MENU_ALVO_TELA_FIXA_ROTULO + (botao.size.y - MENU_ALVO_TELA_FIXA) / 2.0
		assert_eq(topo, esperado, "C2227 corr3: rotulo de %s com topo das maiusculas a %s px do topo do botao" % [nome, esperado])


func test_C2227_corr1_botoes_com_expand_3_e_texture_margin_da_arte_nos_4_estados() -> void:
	var opcoes: Control = await _opcoes()
	for nome: String in ["Modo", "Canhoto", "Voltar"]:
		var botao: Button = opcoes.get_node(nome) as Button
		for estado: String in ["normal", "hover", "pressed", "focus"]:
			var caixa: StyleBoxTexture = botao.get_theme_stylebox(estado) as StyleBoxTexture
			assert_not_null(caixa, "C2227: %s/%s e StyleBoxTexture" % [nome, estado])
			if caixa == null:
				continue
			# f857 T5 (corr1): o Voltar perde a folga de 3 (drawn = caixa do Control 72x44); a margem da arte segue a mesma.
			var folga: float = 0.0 if nome == "Voltar" else 3.0
			var margem_textura: Array = [17.0, 17.0, 17.0, 19.0]
			assert_eq(
				[caixa.expand_margin_left, caixa.expand_margin_top, caixa.expand_margin_right, caixa.expand_margin_bottom],
				[folga, folga, folga, folga],
				"C2227: %s/%s expand_margin = folga %s da arte" % [nome, estado, folga]
			)
			assert_eq(
				[caixa.texture_margin_left, caixa.texture_margin_top, caixa.texture_margin_right, caixa.texture_margin_bottom],
				margem_textura,
				"C2227: %s/%s texture_margin = %s intacto" % [nome, estado, margem_textura]
			)


func test_C322_opcoes_e_alcancavel_por_toque_no_menu_iniciar_ao_lado_do_sobre() -> void:
	var menu: Control = (load(CENA_MENU) as PackedScene).instantiate() as Control
	menu.set("trocar_cena", func(destino: String) -> void: _destinos.append(destino))
	add_child_autofree(menu)
	await get_tree().process_frame
	var botao: Button = menu.get_node_or_null("Opcoes") as Button
	assert_not_null(botao, "C322: MenuIniciar tem o botao Opcoes")
	if botao == null:
		return
	var sobre: Button = menu.get_node("Sobre") as Button
	assert_gte(botao.size.x, MENU_ALVO_TELA_FIXA, "C322: Opcoes largura >= 34 (D4)")
	assert_gte(botao.size.y, MENU_ALVO_TELA_FIXA, "C322: Opcoes altura >= 34 (D4)")
	assert_eq(botao.position.y, sobre.position.y, "C322: Opcoes na mesma linha do Sobre (faixa do logo, f852)")
	assert_gte(botao.position.x, sobre.position.x + sobre.size.x + MENU_SEPARACAO_TELA_FIXA, "C322: Opcoes ao lado do Sobre, a 8 px (ADR 0011 item 8)")
	botao.button_down.emit()
	assert_eq(_destinos.pop_front(), CENA_OPCOES, "C322: tocar Opcoes abre a cena de Opcoes")


func test_C322_opcoes_nao_cobre_titulo_sobre_modos_placa_nem_dinheiro() -> void:
	var menu: Control = (load(CENA_MENU) as PackedScene).instantiate() as Control
	add_child_autofree(menu)
	await wait_seconds(0.6)
	var botao: Button = menu.get_node("Opcoes") as Button
	var rect: Rect2 = botao.get_global_rect()
	var origem: Vector2 = Quadro.retangulo_seguro().position
	assert_gte(rect.position.x, origem.x, "C322: Opcoes dentro do quadro (x >= 0)")
	assert_gte(rect.position.y, origem.y, "C322: Opcoes nao sai pelo topo")
	assert_lte(rect.end.y, MENU_QUADRO.y + origem.y, "C322: Opcoes termina em y <= 270")
	assert_lte(rect.end.x, MENU_QUADRO.x + origem.x, "C322: Opcoes termina em x <= 480")
	assert_gte(rect.size.x, MENU_ALVO_TELA_FIXA, "C322: Opcoes largura >= 34 (D4)")
	assert_gte(rect.size.y, MENU_ALVO_TELA_FIXA, "C322: Opcoes altura >= 34 (D4)")
	var titulo: Rect2 = (menu.get_node("Logo") as Control).get_global_rect()
	assert_false(rect.intersects(titulo), "C322: Opcoes %s nao cobre o titulo %s" % [str(rect), str(titulo)])
	assert_gte(rect.position.y, titulo.position.y, "C322: Opcoes na faixa vertical do logo (topo)")
	assert_lte(rect.position.y, titulo.end.y, "C322: Opcoes na faixa vertical do logo (base)")
	var sobre: Rect2 = (menu.get_node("Sobre") as Control).get_global_rect()
	assert_false(rect.intersects(sobre), "C322: Opcoes nao cobre o Sobre")
	for nome_modo: String in ["Aviario", "Comprar", "Rinha", "Mestre"]:
		var modo: Rect2 = (menu.get_node("GridContainer/%s" % nome_modo) as Control).get_global_rect()
		assert_false(rect.intersects(modo), "C322: Opcoes nao cobre o modo %s" % nome_modo)
	for nome_no: String in ["PlacaDescricao", "Dinheiro", "FichaSaldo", "Campanha"]:
		var outro: Rect2 = (menu.get_node(nome_no) as Control).get_global_rect()
		assert_false(rect.intersects(outro), "C322: Opcoes nao cobre %s" % nome_no)


func test_tocar_modo_e_canhoto_grava_e_a_cena_reabre_com_os_valores() -> void:
	var opcoes: Control = await _opcoes()
	(opcoes.get_node("Modo") as Button).button_down.emit()
	(opcoes.get_node("Canhoto") as Button).button_down.emit()
	var salvo: Dictionary = SaveUsuario.le_opcoes(Dados.caminho_save)
	assert_eq(salvo["modo"], _outro_modo(), "o toque no Modo salva o proximo modo")
	assert_eq(salvo["canhoto"], not ControlesToqueConfig.CANHOTO_PADRAO, "o toque no Canhoto salva o valor invertido")
	assert_true((opcoes.get_node("Canhoto") as Button).text.ends_with("Sim"), "o texto do Canhoto acompanha o valor")
	var reaberta: Control = await _opcoes()
	assert_eq(reaberta.get("modo"), _outro_modo(), "a cena reaberta le o modo salvo")
	assert_eq(reaberta.get("canhoto"), not ControlesToqueConfig.CANHOTO_PADRAO, "a cena reaberta le o canhoto salvo")


func test_alternar_modo_percorre_todos_os_modos_e_volta_ao_primeiro() -> void:
	var opcoes: Control = await _opcoes()
	var vistos: Array = [opcoes.get("modo")]
	for i in ControlesToqueConfig.ModoStick.size():
		opcoes.call("alterna_modo")
		vistos.append(opcoes.get("modo"))
	assert_eq(vistos[vistos.size() - 1], vistos[0], "depois de uma volta o modo e o inicial")
	for valor: Variant in ControlesToqueConfig.ModoStick.values():
		assert_true(vistos.has(valor), "o modo %s aparece na volta" % str(valor))


func test_C321_alternar_opcoes_nao_toca_o_save_real() -> void:
	var existia: bool = FileAccess.file_exists(SAVE_REAL)
	var antes: String = FileAccess.get_file_as_string(SAVE_REAL) if existia else ""
	var opcoes: Control = await _opcoes()
	opcoes.call("alterna_modo")
	opcoes.call("alterna_canhoto")
	assert_ne(Dados.caminho_save, SAVE_REAL, "C321: o save do GUT e o temporario")
	assert_eq(FileAccess.file_exists(SAVE_REAL), existia, "C321: o save real segue como estava (existencia)")
	var depois: String = FileAccess.get_file_as_string(SAVE_REAL) if existia else ""
	assert_eq(depois, antes, "C321: o conteudo do save real nao muda")
