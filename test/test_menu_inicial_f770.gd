extends GutTest

# MenuIniciar no quadro 480x270 como tela de titulo (ADR 0013): botao grande da campanha em foco, os outros modos numa
# fileira de botoes com icone (a Granja so depois de aberta), saldo no topo ao lado da engrenagem de Opcoes e a linha de
# descricao embaixo. O toque entra por um SubViewport proprio + push_input (a GUI do GUT come o evento de um Control filho
# direto). Posicoes e literais esperados sao os do layout aprovado, nao lidos do SUT.

const CENA_MENU := "res://menus/MenuIniciar.tscn"
const DESTINO_AVIARIO := "res://menus/Aviario.tscn"
const DESTINO_LOJA := "res://menus/Loja.tscn"
const DESTINO_SELECAO := "res://menus/SelecionarGalo.tscn"
const DESTINO_OPCOES := "res://menus/Opcoes.tscn"
const FONTE_TEXTO := "res://menus/fontes/FonteTextoPlaca.tres"
const SALDO_INICIAL: float = 160.0
const AREA_X_MIN: float = 0.0
const AREA_X_MAX: float = 480.0
const AREA_Y_MIN: float = 0.0
const AREA_Y_MAX: float = 270.0
## D4 (docs/design/resolucao-logica/index.md:126, ADR 0011 itens 6-8): alvo da tela fixa 34 px (48 dp no pior caso) e 8 px entre vizinhos.
## Nunca `ControlesToqueConfig.ALVO` (24): passaria com botao de 30 px.
const ALVO_TELA_FIXA: float = 34.0
const SEPARACAO_TELA_FIXA: float = 8.0
## Logo x24,y4, escala 1; o PNG tem quadro 264x100.
const LOGO_POS: Vector2 = Vector2(24, 4)
const LOGO_QUADRO: Vector2 = Vector2(264, 100)
## Opcoes (botao_hud 34x34, no canto do topo).
const OPCOES_POS: Vector2 = Vector2(422, 12)
## Com `quadro_novo` ligado no Fundo a raiz fica na origem do retangulo seguro (f852 T5a), sem o (80,45) legado.

## Fileira com a granja fechada: nome do no -> posicao (x, y); 88x69.
const MODOS: Dictionary = {
	"Rinha": Vector2(52, 170),
	"Mestre": Vector2(148, 170),
	"Aviario": Vector2(244, 170),
	"Comprar": Vector2(340, 170),
}
const MODO_TAMANHO: Vector2 = Vector2(88, 69)
const ROTULOS: Dictionary = {"Rinha": "Luta de rua", "Mestre": "Rei dos Galos", "Aviario": "Aviário", "Comprar": "Loja"}
const CAMPANHA_RECT: Rect2 = Rect2(56, 118, 230, 46)
const PLACA_RECT: Rect2 = Rect2(24, 242, 432, 22)
const GRADE_TOPO: float = 170.0

var _destinos: Array[String] = []
var _dinheiro: float = 0.0
var _tipo_luta: Variant = null
var _campeao: int = -1
var _vencidas: PackedStringArray = PackedStringArray()
var _prologo: bool = false


func before_each() -> void:
	_destinos.clear()
	_dinheiro = Dados.dinheiro
	_tipo_luta = Global.tipo_luta_iniciado
	_campeao = Global.campeao
	_vencidas = Dados.lutas_vencidas
	_prologo = Dados.prologo_visto
	Dados.dinheiro = SALDO_INICIAL
	Dados.lutas_vencidas = PackedStringArray()
	Dados.prologo_visto = true


func after_each() -> void:
	Dados.dinheiro = _dinheiro
	Global.tipo_luta_iniciado = _tipo_luta
	Global.campeao = _campeao
	Dados.lutas_vencidas = _vencidas
	Dados.prologo_visto = _prologo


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


func _modo(menu: Control, nome: String) -> Button:
	return menu.get_node("GridContainer/%s" % nome) as Button


func test_C347_botao_da_campanha_nasce_em_foco_como_destaque_e_os_modos_sao_botoes_comuns() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var campanha: Button = menu.get_node("Campanha") as Button
	assert_true(campanha.has_focus(), "C347: a campanha nasce com o foco")
	assert_eq(menu.get("modo_selecionado"), "Campanha", "C347: o modo selecionado inicial e a campanha")
	assert_eq(campanha.theme_type_variation, &"Cta", "C347: botao principal em destaque")
	assert_eq(campanha.text, "Continuar história", "C347: prologo visto e granja fechada: so a campanha")
	for nome_modo: String in MODOS:
		assert_ne(_modo(menu, nome_modo).theme_type_variation, &"Cta", "C347: %s e botao comum" % nome_modo)
		assert_eq(_modo(menu, nome_modo).text, ROTULOS[nome_modo], "C347: rotulo de %s" % nome_modo)
		assert_not_null(_modo(menu, nome_modo).icon, "C347: %s com icone" % nome_modo)
	assert_false(_modo(menu, "Granja").visible, "C347: a granja fechada nao aparece")


func test_C347_primeira_vez_diz_jogar_e_o_foco_usa_o_estilo_do_destaque() -> void:
	Dados.prologo_visto = false
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var campanha: Button = menu.get_node("Campanha") as Button
	assert_eq(campanha.text, "Jogar", "C347: antes do prologo")
	var tema_cta: StyleBox = ThemeDB.get_project_theme().get_stylebox("focus", "Cta")
	assert_not_null(tema_cta, "C347: o tema tem o estilo focus da peca Cta")
	assert_eq(campanha.get_theme_stylebox("focus"), tema_cta, "C347: o foco do principal e o do Cta")
	assert_ne(_modo(menu, "Comprar").get_theme_stylebox("focus"), tema_cta, "C347: os modos usam o foco comum")


func test_C347_granja_aberta_entra_na_fileira_centrada() -> void:
	Dados.lutas_vencidas = PackedStringArray([CampanhaDef.padrao().bairros[0].lutas[0].id])
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var granja: Button = _modo(menu, "Granja")
	assert_true(granja.visible, "a granja aberta aparece")
	assert_eq((menu.get_node("GridContainer") as Control).get_global_rect().position - _origem(), Vector2(4, GRADE_TOPO), "5 botoes centrados")
	assert_eq(granja.get_global_rect().size, MODO_TAMANHO)
	_destinos.clear()
	await _toca(cena["vp"] as SubViewport, granja.get_global_rect().get_center())
	assert_eq(_destinos.pop_front(), Global.CENA_GRANJA, "tocar Granja leva a granja")


## Rotulo e linha de descricao do botao principal conforme o destino (ADR 0013): com a granja aberta o botao e a base.
func test_C347_granja_aberta_rotulo_minha_granja_e_descricao_de_base() -> void:
	Dados.lutas_vencidas = PackedStringArray([CampanhaDef.padrao().bairros[0].lutas[0].id])
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var campanha: Button = menu.get_node("Campanha") as Button
	assert_eq(campanha.text, "Minha granja", "C347: com a granja aberta o botao principal diz Minha granja")
	var descricao: Label = menu.get_node("RolagemDescricao/Descricao") as Label
	assert_eq(descricao.text, "Sua base: daqui você parte para a próxima luta da história.", "C347: a descricao da campanha diz que a base e o ponto de partida")


## Sem a granja aberta o botao principal segue para a campanha e a descricao e a da historia.
func test_C347_sem_granja_a_descricao_da_campanha_e_a_historia() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var descricao: Label = menu.get_node("RolagemDescricao/Descricao") as Label
	assert_eq(descricao.text, "A história: conquiste a cidade bairro por bairro.", "C347: sem granja a descricao e a da historia")
	assert_eq((menu.get("botao_campanha") as Button).text, "Continuar história", "C347: sem granja o rotulo e Continuar história")


func test_C350_a_descricao_acompanha_o_foco_em_cada_botao() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var descricao: Label = menu.get_node("RolagemDescricao/Descricao") as Label
	var esperado: Dictionary = {
		"Aviario": "Visualize e gerencie seus galos.",
		"Comprar": "Compre galos novos ou ração para seus galos.",
		"Rinha": "Entrada de R$",
		"Mestre": "Derrote os 5 campeões e seja o Rei dos Galos.",
	}
	for nome_modo: String in ["Comprar", "Rinha", "Mestre", "Aviario"]:
		_modo(menu, nome_modo).grab_focus()
		await get_tree().process_frame
		assert_eq(menu.get("modo_selecionado"), nome_modo, "C350: %s fica selecionado ao receber o foco" % nome_modo)
		var texto: String = esperado[nome_modo]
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
	assert_eq(rect.position, OPCOES_POS + origem, "C348: engrenagem no canto do topo (422,12; ADR 0011 item 7)")
	assert_not_null(botao.icon, "C348: o botao Opcoes mostra o icone da engrenagem")
	assert_eq(botao.text, "", "C348: o icone substitui o texto")
	for nome: String in ["Logo", "Campanha", "FichaSaldo", "Dinheiro"]:
		assert_false(rect.intersects((menu.get_node(nome) as Control).get_global_rect()), "C348: Opcoes nao cobre %s" % nome)
	for nome_modo: String in MODOS:
		assert_false(rect.intersects(_modo(menu, nome_modo).get_global_rect()), "C348: Opcoes nao cobre o modo %s" % nome_modo)


func test_C349_modos_nas_posicoes_do_layout_e_cada_toque_leva_a_fase_esperada() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var vp: SubViewport = cena["vp"] as SubViewport
	var menu: Control = cena["menu"] as Control
	var destinos: Dictionary = {
		"Aviario": DESTINO_AVIARIO,
		"Comprar": DESTINO_LOJA,
		"Rinha": DESTINO_SELECAO,
		"Mestre": DESTINO_SELECAO,
	}
	await _toca(vp, (menu.get_node("Campanha") as Control).get_global_rect().get_center())
	assert_eq(_destinos.pop_front(), Global.CENA_CAMPANHA, "C349: tocar o botao principal leva a campanha")
	for nome_modo: String in ["Aviario", "Comprar", "Rinha", "Mestre"]:
		var rect: Rect2 = _modo(menu, nome_modo).get_global_rect()
		assert_eq(rect.position, MODOS[nome_modo] + _origem(), "C349: %s na posicao do layout" % nome_modo)
		assert_eq(rect.size, MODO_TAMANHO, "C349: %s 88x69" % nome_modo)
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
	assert_eq(placa, Rect2(PLACA_RECT.position + _origem(), PLACA_RECT.size), "C350: a placa e uma linha de largura inteira (x 24-456)")
	assert_true(placa.encloses(rolagem.get_global_rect()), "C350: a area da descricao fica dentro da placa")
	for nome_modo: String in ["Campanha", "Rinha", "Mestre", "Aviario", "Comprar"]:
		menu.call("selecionar", nome_modo)
		await get_tree().process_frame
		await get_tree().process_frame
		var texto: float = descricao.get_line_count() * descricao.get_line_height()
		assert_lte(texto, placa.size.y, "C350: o texto de %s (%s) cabe na placa (%s)" % [nome_modo, texto, placa.size.y])
		assert_eq(rolagem.scroll_vertical, 0, "C350: a descricao abre no topo")
		assert_true(placa.encloses(rolagem.get_global_rect()), "C350: a descricao de %s fica dentro da placa" % nome_modo)
	assert_false(placa.intersects((menu.get_node("Opcoes") as Control).get_global_rect()), "C350: a placa nao cobre a engrenagem")


func test_C2217_logo_empilhado_em_escala_1_sem_expand_nem_stretch() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var logo: TextureRect = menu.get_node("Logo") as TextureRect
	assert_eq(logo.texture.resource_path, "res://assets/composicao/ilustracoes/logo_empilhado.png", "C2217: o Logo usa logo_empilhado.png (ADR 0011 item 6)")
	assert_eq(logo.size, logo.texture.get_size(), "C2217: Logo com size == texture.get_size() (escala 1, sem fracionar; ADR 0011 item 6)")
	assert_eq(logo.size, LOGO_QUADRO, "C2217: o quadro do logo e 264x100 (logo_empilhado.yaml)")
	assert_eq(logo.get_global_rect().position, LOGO_POS + _origem(), "C2217: o Logo em x24,y4")
	assert_eq(logo.expand_mode, TextureRect.EXPAND_KEEP_SIZE, "C2217: sem expand_mode=1 (escala 1)")
	assert_eq(logo.stretch_mode, TextureRect.STRETCH_SCALE, "C2217: sem stretch_mode=4 (escala 1)")


func test_C2218_opcoes_na_faixa_do_logo_sem_tocar_a_tinta() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var logo: TextureRect = menu.get_node("Logo") as TextureRect
	var opcoes: Rect2 = (menu.get_node("Opcoes") as Control).get_global_rect()
	var logo_rect: Rect2 = logo.get_global_rect()
	var tinta_local: Rect2 = _tinta_do_logo(logo)
	assert_gt(tinta_local.size.x, 0.0, "C2218: o logo tem tinta")
	var tinta: Rect2 = Rect2(logo_rect.position + tinta_local.position, tinta_local.size)
	assert_gte(opcoes.position.y, logo_rect.position.y, "C2218: Opcoes com topo dentro da faixa vertical do Logo (ADR 0011 item 7)")
	assert_lte(opcoes.position.y, logo_rect.end.y, "C2218: Opcoes com topo dentro da faixa vertical do Logo (ADR 0011 item 7)")
	assert_false(opcoes.intersects(tinta), "C2218: Opcoes nao toca a tinta do logo (medida pela tinta, nao pelo quadro 264x100)")
	assert_eq(opcoes.position, OPCOES_POS + _origem(), "C2218: Opcoes em 422,12")


func test_C2218_corr1_icone_opcoes_com_expand_3_e_texture_margin_da_arte_nos_4_estados() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	for nome: String in ["Opcoes"]:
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


func test_C2219_botoes_placa_e_dinheiro_nas_posicoes_literais_do_layout() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var origem: Vector2 = _origem()
	assert_eq(_rect_no_quadro(menu, "Campanha"), CAMPANHA_RECT, "C2219: botao principal")
	for nome_modo: String in MODOS:
		var modo: Rect2 = _modo(menu, nome_modo).get_global_rect()
		assert_eq(modo, Rect2(MODOS[nome_modo] + origem, MODO_TAMANHO), "C2219: %s em x/y e 88x69" % nome_modo)
	assert_eq(_rect_no_quadro(menu, "PlacaDescricao"), PLACA_RECT, "C2219: placa da descricao com largura inteira 432")
	assert_eq(_rect_no_quadro(menu, "RolagemDescricao"), Rect2(32, 242, 416, 22), "C2219: area do texto da descricao")
	assert_eq(_rect_no_quadro(menu, "Dinheiro").position, Vector2(308, 20), "C2219: valor do dinheiro no topo, na ficha")
	assert_true(_rect_no_quadro(menu, "FichaSaldo").encloses(_rect_no_quadro(menu, "Moeda")), "C2219: a moeda fica na ficha")
	assert_false(_rect_no_quadro(menu, "FichaSaldo").intersects(_rect_no_quadro(menu, "Opcoes")), "C2219: a ficha nao encosta na engrenagem")
	assert_eq((menu.get_node("Opcoes") as Control).size, Vector2(34, 34), "C2219: Opcoes 34x34")


func test_C2220_separacao_do_grid_e_distancia_real_entre_modos_vizinhos_ao_menos_8() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var grade: GridContainer = menu.get_node("GridContainer") as GridContainer
	assert_gte(grade.get_theme_constant("h_separation"), int(SEPARACAO_TELA_FIXA), "C2220: h_separation >= 8 (ADR 0011 item 8)")
	var anterior: Rect2 = Rect2()
	var primeiro: bool = true
	for nome_modo: String in MODOS:
		var modo: Rect2 = _modo(menu, nome_modo).get_global_rect()
		if not primeiro:
			assert_gte(modo.position.x - anterior.end.x, SEPARACAO_TELA_FIXA, "C2220: distancia real entre %s e o modo vizinho >= 8 (ADR 0011 item 8)" % nome_modo)
			assert_eq(modo.position.y, anterior.position.y, "C2220: uma fileira so")
		anterior = modo
		primeiro = false
	var campanha: Rect2 = (menu.get_node("Campanha") as Control).get_global_rect()
	assert_gte(grade.get_global_rect().position.y - campanha.end.y, 6.0, "C2220: folga entre o principal e a fileira")


func test_C2222_cena_sem_logo_compacto_com_quadro_novo_ligado_e_caminhos_de_no_preservados() -> void:
	var texto: String = FileAccess.get_file_as_string(CENA_MENU)
	assert_false(texto.contains("logo_compacto"), "C2222: MenuIniciar.tscn nao cita logo_compacto")
	assert_true(texto.contains("logo_empilhado.png"), "C2222: MenuIniciar.tscn cita logo_empilhado.png")
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	assert_true((menu.get_node("Fundo") as FundoLegado).quadro_novo, "C2222: o Fundo liga a opcao quadro_novo (T5a)")
	for caminho: String in [
		"Logo", "Opcoes", "PlacaDescricao",
		"RolagemDescricao/Descricao", "Dinheiro", "FichaSaldo", "Moeda", "Campanha", "GridContainer/Aviario",
		"GridContainer/Comprar", "GridContainer/Rinha", "GridContainer/Mestre", "GridContainer/Granja",
	]:
		assert_not_null(menu.get_node_or_null(caminho), "C2222: o no %s no caminho esperado" % caminho)


## O saldo fica no topo (longe do inset inferior); o que sobe com `safe.base` e o bloco de baixo (principal, fileira e
## descricao), pelo caminho de producao (fonte da ponte -> `recalcular_safe_area` -> `safe_area_mudou`).
const EPS: float = 0.001
const SAFE_BASE_CASO_COMUM: int = 6
const SAFE_BASE_FIXTURE_FORA: int = 8
const SAFE_BASE_ALTA: int = 30
const BLOCO: Array[String] = ["Campanha", "GridContainer", "PlacaDescricao", "RolagemDescricao"]


func _insets_com_base(base: int) -> Dictionary:
	return {"esq": 0, "topo": 0, "dir": 0, "base": base}


func _area_segura_publicada(insets: Dictionary) -> Rect2:
	var quadro: Vector2 = Quadro.logico()
	var esq: float = float(insets["esq"])
	var topo: float = float(insets["topo"])
	var dir: float = float(insets["dir"])
	var base: float = float(insets["base"])
	return Rect2(esq, topo, quadro.x - esq - dir, quadro.y - topo - base)


func _rect_no_quadro(menu: Control, no: String) -> Rect2:
	var global: Rect2 = (menu.get_node(no) as Control).get_global_rect()
	return Rect2(global.position - _origem(), global.size)


func _publica_base(base: int) -> void:
	GameState.fonte_safe_insets = func() -> Dictionary: return _insets_com_base(base)
	GameState.recalcular_safe_area()


func test_C2254_dinheiro_do_menu_fica_dentro_da_area_segura_com_a_base_do_aparelho() -> void:
	var fonte_antiga: Callable = GameState.fonte_safe_insets
	var insets_antigos: Dictionary = GameState.safe_insets
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	_publica_base(SAFE_BASE_CASO_COMUM)
	assert_eq(int(GameState.safe_insets["base"]), SAFE_BASE_CASO_COMUM, "C2254: a ponte publica safe.base %s" % SAFE_BASE_CASO_COMUM)
	var rect: Rect2 = _rect_no_quadro(menu, "Dinheiro")
	var area: Rect2 = _area_segura_publicada(GameState.safe_insets)
	assert_true(area.grow(EPS).encloses(rect), "C2254: Dinheiro %s dentro da area segura %s com safe.base %s" % [rect, area, SAFE_BASE_CASO_COMUM])
	# controle negativo sintetico: um retangulo encostado na base do quadro (y 270) nao cabe com a base publicada de 8 px
	var encostado: Rect2 = Rect2(104, Quadro.logico().y - 12.0, 40, 12)
	var area_fixture: Rect2 = _area_segura_publicada(_insets_com_base(SAFE_BASE_FIXTURE_FORA))
	assert_false(area_fixture.grow(EPS).encloses(encostado), "C2254: retangulo na base do quadro reprova com safe.base %s (o teste detecta a base cortada)" % SAFE_BASE_FIXTURE_FORA)
	GameState.fonte_safe_insets = fonte_antiga
	GameState.recalcular_safe_area()
	GameState.safe_insets = insets_antigos


func test_C2375_menu_aberto_com_base_ja_publicada_posiciona_o_bloco_no_ready() -> void:
	var fonte_antiga: Callable = GameState.fonte_safe_insets
	var insets_antigos: Dictionary = GameState.safe_insets
	_publica_base(SAFE_BASE_ALTA)
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	for no: String in BLOCO:
		assert_lte(_rect_no_quadro(menu, no).end.y, Quadro.logico().y - float(SAFE_BASE_ALTA) + EPS, "C2375: %s acima do inset ao abrir o menu" % no)
	GameState.fonte_safe_insets = fonte_antiga
	GameState.recalcular_safe_area()
	GameState.safe_insets = insets_antigos


## N medio = 12: o bloco sobe 6 (a base padrao e 264) sem sobreposicao.
const SAFE_BASE_MEDIA: int = 12
const SUBIDA_MEDIA: float = 6.0


func test_C2375_bloco_de_baixo_sobe_junto_sem_sobreposicao_com_base_media() -> void:
	var fonte_antiga: Callable = GameState.fonte_safe_insets
	var insets_antigos: Dictionary = GameState.safe_insets
	_publica_base(SAFE_BASE_MEDIA)
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var limite: float = Quadro.logico().y - float(SAFE_BASE_MEDIA)
	for no: String in BLOCO:
		assert_lte(_rect_no_quadro(menu, no).end.y, limite + EPS, "C2375: %s acima do inset inferior %s" % [no, SAFE_BASE_MEDIA])
	assert_almost_eq(_rect_no_quadro(menu, "PlacaDescricao").position.y, PLACA_RECT.position.y - SUBIDA_MEDIA, EPS, "C2375: a placa da descricao sobe 6 px")
	assert_almost_eq(_rect_no_quadro(menu, "GridContainer").position.y, GRADE_TOPO - SUBIDA_MEDIA, EPS, "C2375: a grade dos modos sobe 6 px")
	assert_almost_eq(_rect_no_quadro(menu, "Campanha").position.y, CAMPANHA_RECT.position.y - SUBIDA_MEDIA, EPS, "C2375: o principal sobe 6 px")
	_confere_sem_sobreposicao(menu, [["PlacaDescricao", "GridContainer"], ["GridContainer", "Campanha"], ["Campanha", "Logo"], ["GridContainer", "Logo"]])
	GameState.fonte_safe_insets = fonte_antiga
	GameState.recalcular_safe_area()
	GameState.safe_insets = insets_antigos


func _confere_sem_sobreposicao(menu: Control, pares: Array) -> void:
	for par: Array in pares:
		var a: Rect2 = _rect_no_quadro(menu, str(par[0]))
		var b: Rect2 = _rect_no_quadro(menu, str(par[1]))
		assert_false(a.intersects(b), "C2375: %s e %s nao se sobrepoem (%s x %s)" % [par[0], par[1], a, b])


## O bloco sobe pelo sinal com o menu ja aberto e volta a 0 no mesmo menu. N alto: sem interseccao entre si e acima do
## inset. O logo fica fora desta checagem (ver o teste do limite).
func test_C2375_bloco_de_baixo_sem_sobreposicao_com_base_alta_pelo_sinal_com_menu_aberto() -> void:
	var fonte_antiga: Callable = GameState.fonte_safe_insets
	var insets_antigos: Dictionary = GameState.safe_insets
	_publica_base(0)
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	assert_almost_eq(_rect_no_quadro(menu, "PlacaDescricao").position.y, PLACA_RECT.position.y, EPS, "C2375: placa em 242 com insets 0")
	_publica_base(SAFE_BASE_ALTA)
	var limite: float = Quadro.logico().y - float(SAFE_BASE_ALTA)
	for no: String in BLOCO:
		assert_lte(_rect_no_quadro(menu, no).end.y, limite + EPS, "C2375: %s acima do inset %s com menu aberto" % [no, SAFE_BASE_ALTA])
	_confere_sem_sobreposicao(menu, [["PlacaDescricao", "GridContainer"], ["GridContainer", "Campanha"]])
	_publica_base(0)
	assert_almost_eq(_rect_no_quadro(menu, "PlacaDescricao").position.y, PLACA_RECT.position.y, EPS, "C2375: voltando a insets 0 no mesmo menu a placa volta a 242")
	assert_almost_eq(_rect_no_quadro(menu, "GridContainer").position.y, GRADE_TOPO, EPS, "C2375: voltando a insets 0 no mesmo menu a grade volta a 170")
	GameState.fonte_safe_insets = fonte_antiga
	GameState.recalcular_safe_area()
	GameState.safe_insets = insets_antigos


## Limite de N sem o botao principal entrar na caixa do logo (y 4..104): 118 - (N - 6) >= 104 -> N <= 20.
const SAFE_BASE_LIMITE: int = 20


func test_C2375_bloco_de_baixo_no_limite_sem_encostar_no_logo() -> void:
	var fonte_antiga: Callable = GameState.fonte_safe_insets
	var insets_antigos: Dictionary = GameState.safe_insets
	_publica_base(SAFE_BASE_LIMITE)
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var logo_caixa: Rect2 = _rect_no_quadro(menu, "Logo")
	var principal: Rect2 = _rect_no_quadro(menu, "Campanha")
	assert_gte(principal.position.y, logo_caixa.end.y - EPS, "C2375: o principal (%s) nao entra na caixa do logo (fim %s) com base %s" % [principal.position.y, logo_caixa.end.y, SAFE_BASE_LIMITE])
	_confere_sem_sobreposicao(menu, [["GridContainer", "Logo"]])
	GameState.fonte_safe_insets = fonte_antiga
	GameState.recalcular_safe_area()
	GameState.safe_insets = insets_antigos


## f857 T4 / C2377: decisao do dono (G-EXCECAO 2026-12-20, D4): o valor do Dinheiro em font_size 15, acima dos rotulos
## vizinhos, mantendo a FonteTextoPlaca, e o texto cabe na caixa do saldo (nao corta, nao invade os vizinhos).
func test_C2377_dinheiro_em_fonte_15_acima_dos_rotulos_e_cabe_na_caixa() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var saldo: Label = menu.get_node("Dinheiro") as Label
	var tamanho_vizinho: int = _modo(menu, "Aviario").get_theme_font_size("font_size")
	var tamanho_saldo: int = saldo.get_theme_font_size("font_size")
	assert_eq(tamanho_saldo, 15, "C2377: Dinheiro com font_size 15 (decisao D4 do dono)")
	assert_gt(tamanho_saldo, tamanho_vizinho, "C2377: Dinheiro acima do tamanho dos rotulos vizinhos (%s)" % tamanho_vizinho)
	# f857 T4 (corr3): a fonte do valor e um FontVariation que embrulha a FonteTextoPlaca
	assert_eq((saldo.get_theme_font("font") as FontVariation).base_font, load(FONTE_TEXTO), "C2377: Dinheiro mantem a fonte do menu (FonteTextoPlaca por baixo)")
	var largura: float = saldo.get_theme_font("font").get_string_size(saldo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_saldo).x
	assert_lte(largura, saldo.size.x, "C2377: o valor (%s px) cabe na caixa do saldo (%s px)" % [largura, saldo.size.x])
	var minimo: Vector2 = saldo.get_combined_minimum_size()
	assert_lte(minimo.y, saldo.size.y, "C2377: a caixa do saldo (%s) cabe o minimo do Label (%s)" % [saldo.size.y, minimo.y])
	assert_true(_rect_no_quadro(menu, "FichaSaldo").grow(EPS).encloses(_rect_no_quadro(menu, "Dinheiro")), "C2377: o valor fica dentro da ficha")
