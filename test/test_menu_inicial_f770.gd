extends GutTest

# f770 T5: MenuIniciar na composicao da f760 (4 modos 64x64, Aviario em foco com `cta`, engrenagem de Opcoes no canto
# inferior direito, placa de descricao e saldo). O toque entra por um SubViewport proprio + push_input (a GUI do GUT
# come o evento de um Control filho direto). Posicoes e literais esperados sao os da YAML aprovada, nao lidos do SUT.

const CENA_MENU := "res://menus/MenuIniciar.tscn"
const DESTINO_AVIARIO := "res://menus/Aviario.tscn"
const DESTINO_LOJA := "res://menus/Loja.tscn"
const DESTINO_SELECAO := "res://menus/SelecionarGalo.tscn"
const DESTINO_OPCOES := "res://menus/Opcoes.tscn"
const TEXTURA_CTA_FOCO := "res://assets/ui/cta-foco.png"
const TEXTURA_BOTAO_NORMAL := "res://assets/ui/botao-normal.png"
const SALDO_INICIAL: float = 160.0
const AREA_X_MIN: float = 24.0
const AREA_X_MAX: float = 296.0
const AREA_Y_MAX: float = 168.0
## A YAML esta em 320x180; no quadro 480x270 a cena legada fica centralizada e o retangulo GLOBAL soma (80, 45) (f851).
const DESLOC: Vector2 = Vector2(80, 45)

# nome do no -> posicao (x, y) da YAML; tamanho 64x64
const MODOS: Dictionary = {
	"Aviario": Vector2(26, 42),
	"Comprar": Vector2(94, 42),
	"Rinha": Vector2(162, 42),
	"Mestre": Vector2(230, 42),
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
		"Aviario": {"x": 26.0, "texto": "Visualize e gerencie seus galos."},
		"Comprar": {"x": 94.0, "texto": "Compre galos novos ou ração para aumentar o poder de seus galos."},
		"Rinha": {"x": 162.0, "texto": "Aposte R$"},
		"Mestre": {"x": 230.0, "texto": "Derrote os 5 campeões e seus galos especiais e seja o Rei dos Galos."},
	}
	for nome_modo: String in ["Comprar", "Rinha", "Mestre", "Aviario"]:
		(menu.get_node("GridContainer/%s" % nome_modo) as TextureButton).grab_focus()
		await get_tree().process_frame
		assert_eq(menu.get("modo_selecionado"), nome_modo, "C350: %s fica selecionado ao receber o foco" % nome_modo)
		assert_true(placa.visible, "C350: a placa aparece com %s selecionado" % nome_modo)
		assert_eq(placa.get_global_rect().position, Vector2(esperado[nome_modo]["x"], 110.0) + DESLOC, "C350: a placa fica sob o card %s" % nome_modo)
		var texto: String = esperado[nome_modo]["texto"]
		if nome_modo == "Rinha":
			assert_true(descricao.text.begins_with(texto), "C350: a descricao da Rinha comeca com 'Aposte R$'")
		else:
			assert_eq(descricao.text, texto, "C350: a descricao de %s acompanha a selecao" % nome_modo)


func test_C348_opcoes_tem_alvo_minimo_dentro_da_area_e_nao_cobre_nada() -> void:
	var cena: Dictionary = await _menu_em_viewport()
	var menu: Control = cena["menu"] as Control
	var botao: Button = menu.get_node("Opcoes") as Button
	var rect: Rect2 = botao.get_global_rect()
	assert_gte(rect.size.x, ControlesToqueConfig.ALVO, "C348: Opcoes largura >= ALVO")
	assert_gte(rect.size.y, ControlesToqueConfig.ALVO, "C348: Opcoes altura >= ALVO")
	assert_gte(rect.position.x, AREA_X_MIN + DESLOC.x, "C348: Opcoes x >= 24")
	assert_lte(rect.end.x, AREA_X_MAX + DESLOC.x, "C348: Opcoes x fim <= 296")
	assert_lte(rect.end.y, AREA_Y_MAX + DESLOC.y, "C348: Opcoes y fim <= 168")
	assert_eq(rect.position, Vector2(264, 134) + DESLOC, "C348: engrenagem no canto inferior direito (264,134)")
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
		assert_eq(rect.position, MODOS[nome_modo] + DESLOC, "C349: %s na posicao da YAML" % nome_modo)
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
	assert_eq(placa, Rect2(Vector2(24, 125) + DESLOC, Vector2(236, 28)), "C350: a placa e a da YAML (x 24-260)")
	assert_true(placa.encloses(rolagem.get_global_rect()), "C350: a area da descricao fica dentro da placa")
	# O texto da Rinha tem 3 linhas e a placa 28 px: nao cabe parado, entao rola dentro da placa (nunca vaza dela).
	menu.call("selecionar", "Rinha")
	await get_tree().process_frame
	await get_tree().process_frame
	var texto: float = descricao.get_line_count() * descricao.get_line_height()
	assert_gt(texto, placa.size.y, "C350: o texto da Rinha (%s) e mais alto que a placa (%s)" % [texto, placa.size.y])
	assert_gte(rolagem.get_v_scroll_bar().max_value, texto, "C350: a rolagem alcanca o texto inteiro da Rinha")
	assert_eq(rolagem.scroll_vertical, 0, "C350: a descricao abre no topo")
	for nome_modo: String in MODOS:
		menu.call("selecionar", nome_modo)
		await get_tree().process_frame
		assert_true(placa.encloses(rolagem.get_global_rect()), "C350: a descricao de %s fica dentro da placa" % nome_modo)
	assert_false(placa.intersects((menu.get_node("Opcoes") as Control).get_global_rect()), "C350: a placa nao cobre a engrenagem")
