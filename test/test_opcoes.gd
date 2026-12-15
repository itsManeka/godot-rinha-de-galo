extends GutTest

# f684 T7: cena Opcoes (modo do stick e canhoto salvos), Voltar no canto inferior esquerdo e acesso por toque a partir do
# MenuIniciar. O save e o temporario do pre-run do GUT (`Dados.caminho_save`); o real nunca e tocado.

const CENA_OPCOES := "res://menus/Opcoes.tscn"
const CENA_MENU := "res://menus/MenuIniciar.tscn"
const SAVE_REAL: String = "user://save.json"
const AREA_X_MIN: float = 24.0
const AREA_Y_MAX: float = 168.0
const AREA_X_MAX: float = 296.0
## Cenas legadas ficam centralizadas no quadro 480x270 (f851): o retangulo GLOBAL de um no soma o deslocamento (80, 45).
const DESLOC_X: float = 80.0
const DESLOC_Y: float = 45.0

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
	assert_gte(voltar.position.x, AREA_X_MIN, "C322: Voltar.position.x >= 24 (area segura)")
	assert_lte(voltar.position.y + voltar.size.y, AREA_Y_MAX, "C322: Voltar termina em y <= 168")
	assert_lt(centro.x, ControlesToqueConfig.logico().x / 2.0, "C322: centro do Voltar na metade esquerda")
	assert_gt(centro.y, ControlesToqueConfig.logico().y / 2.0, "C322: centro do Voltar na metade inferior")
	assert_gte(voltar.size.x, ControlesToqueConfig.ALVO, "C322: Voltar largura >= ALVO")
	assert_gte(voltar.size.y, ControlesToqueConfig.ALVO, "C322: Voltar altura >= ALVO")
	voltar.button_down.emit()
	assert_eq(_destinos.pop_front(), CENA_MENU, "C322: tocar Voltar troca para o MenuIniciar")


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
	assert_gte(botao.size.x, ControlesToqueConfig.ALVO, "C322: Opcoes largura >= ALVO")
	assert_gte(botao.size.y, ControlesToqueConfig.ALVO, "C322: Opcoes altura >= ALVO")
	assert_gte(botao.position.y, sobre.position.y + sobre.size.y, "C322: Opcoes fica abaixo do Sobre, sem sobrepor (canto inferior direito)")
	assert_eq(botao.position.x, sobre.position.x, "C322: Opcoes na mesma coluna do Sobre")
	botao.button_down.emit()
	assert_eq(_destinos.pop_front(), CENA_OPCOES, "C322: tocar Opcoes abre a cena de Opcoes")


func test_C322_opcoes_nao_cobre_titulo_sobre_modos_placa_nem_dinheiro() -> void:
	var menu: Control = (load(CENA_MENU) as PackedScene).instantiate() as Control
	add_child_autofree(menu)
	await wait_seconds(0.6)
	var botao: Button = menu.get_node("Opcoes") as Button
	var rect: Rect2 = botao.get_global_rect()
	assert_gte(rect.position.x, AREA_X_MIN + DESLOC_X, "C322: Opcoes dentro da area segura (x >= 24)")
	assert_gte(rect.position.y, 0.0, "C322: Opcoes nao sai pelo topo")
	assert_lte(rect.end.y, AREA_Y_MAX + DESLOC_Y, "C322: Opcoes termina em y <= 168")
	assert_lte(rect.end.x, AREA_X_MAX + DESLOC_X, "C322: Opcoes termina em x <= 296")
	assert_gte(rect.size.x, ControlesToqueConfig.ALVO, "C322: Opcoes largura >= ALVO")
	assert_gte(rect.size.y, ControlesToqueConfig.ALVO, "C322: Opcoes altura >= ALVO")
	var titulo: Rect2 = (menu.get_node("Logo") as Control).get_global_rect()
	assert_false(rect.intersects(titulo), "C322: Opcoes %s nao cobre o titulo %s" % [str(rect), str(titulo)])
	var sobre: Rect2 = (menu.get_node("Sobre") as Control).get_global_rect()
	assert_false(rect.intersects(sobre), "C322: Opcoes nao cobre o Sobre")
	for nome_modo: String in ["Aviario", "Comprar", "Rinha", "Mestre"]:
		var modo: Rect2 = (menu.get_node("GridContainer/%s" % nome_modo) as Control).get_global_rect()
		assert_false(rect.intersects(modo), "C322: Opcoes nao cobre o modo %s" % nome_modo)
	for nome_no: String in ["PlacaDescricao", "Dinheiro", "LabelDinheiro"]:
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
