extends GutTest

# Loja sem cheat a vista (so com `cheats=1` em build debug) e sem familia que ainda nao chegou na estante. O toque entra
# por um SubViewport proprio + push_input.

const CENA_LOJA: String = "res://menus/Loja.tscn"
const QUADRO: Vector2i = Vector2i(480, 270)
const SALDO: float = 400.0
const BAIRROS_ATE_A_GRANJA: Array[String] = ["beco", "sarjeta", "granja_lenora"]

var _dinheiro: float = 0.0
var _galos: Array[Galo] = []
var _ovos: PackedStringArray = []
var _vencidas: PackedStringArray = []


func before_each() -> void:
	_dinheiro = Dados.dinheiro
	_galos = Dados.galos.duplicate()
	_ovos = Dados.ovos.duplicate()
	_vencidas = Dados.lutas_vencidas.duplicate()
	Dados.dinheiro = SALDO
	Dados.lutas_vencidas = _lutas_ate_a_granja()


func after_each() -> void:
	Dados.dinheiro = _dinheiro
	Dados.galos.clear()
	Dados.galos.append_array(_galos)
	Dados.ovos.clear()
	Dados.ovos.append_array(_ovos)
	Dados.lutas_vencidas = _vencidas


func _lutas_ate_a_granja() -> PackedStringArray:
	var feitas: PackedStringArray = []
	for id_bairro: String in BAIRROS_ATE_A_GRANJA:
		for luta: LutaDef in Campanha.bairro_por_id(CampanhaDef.padrao(), id_bairro).lutas:
			feitas.append(luta.id)
	return feitas


func _todas_as_lutas() -> PackedStringArray:
	var feitas: PackedStringArray = []
	for bairro: BairroDef in CampanhaDef.padrao().bairros:
		for luta: LutaDef in bairro.lutas:
			feitas.append(luta.id)
	return feitas


func _loja(parametro: Variant = null, pai: Node = null) -> Loja:
	var loja: Loja = (load(CENA_LOJA) as PackedScene).instantiate() as Loja
	loja.parametro_cheats = parametro
	if pai == null:
		add_child_autofree(loja)
	else:
		pai.add_child(loja)
	return loja


func _em_breve(loja: Loja) -> Array[String]:
	var familias: Array[String] = []
	for linha: Dictionary in loja.vitrine():
		if str(linha["situacao"]) == BancaRegras.SITUACAO_EM_BREVE:
			familias.append(str(linha["familia"]))
	return familias


## Quantos dos dois nos de cheat (campo e botao) existem.
func _nos_de_cheat(loja: Loja) -> int:
	return int(loja.get_node_or_null("CheatCodes") != null) + int(loja.get_node_or_null("Cheat") != null)


func _toca(vp: SubViewport, pos: Vector2) -> void:
	for apertado: bool in [true, false]:
		var ev: InputEventMouseButton = InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = apertado
		ev.position = pos
		ev.global_position = pos
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if apertado else 0
		vp.push_input(ev, true)
	await get_tree().process_frame


func test_C2454_sem_o_parametro_1_a_loja_de_debug_abre_sem_os_nos_de_cheat() -> void:
	for parametro: Variant in [null, "", "0", "true"]:
		var loja: Loja = _loja(parametro)
		await get_tree().process_frame
		assert_eq(_nos_de_cheat(loja), 0, "C2454: sem cheat com o parametro '%s'" % str(parametro))


func test_C2455_com_o_parametro_1_os_nos_existem_e_o_cheat_soma_o_dinheiro() -> void:
	var loja: Loja = _loja("1")
	await get_tree().process_frame
	assert_eq(_nos_de_cheat(loja), 2, "C2455: CheatCodes e Cheat existem")
	if _nos_de_cheat(loja) != 2:
		return
	(loja.get_node("CheatCodes") as LineEdit).text = "macacoagiota"
	(loja.get_node("Cheat") as Button).button_down.emit()
	assert_eq(Dados.get_dinheiro(), SALDO + Balanceamento.padrao().cheat_dinheiro, "C2455: o cheat soma cheat_dinheiro")


func test_C2456_em_release_nem_o_parametro_liga_o_cheat() -> void:
	var loja: Loja = _loja("1")
	(loja.get_node("CheatCodes") as LineEdit).text = "macacoagiota"
	loja.aplica_visibilidade_cheats(false)
	loja._on_Cheat_button_down()
	assert_eq(Dados.get_dinheiro(), SALDO, "C2456: o handler em release nao muda o saldo")
	await get_tree().process_frame
	assert_eq(_nos_de_cheat(loja), 0, "C2456: os nos somem")
	var args: PackedStringArray = PackedStringArray(["--cheats=1"])
	assert_null(DebugArgs.param_de(false, false, args, null, "cheats"), "C2456: release nativo ignora --cheats=1")
	assert_null(DebugArgs.param_de(true, false, args, "1", "cheats"), "C2456: release web ignora ?cheats=1")


func test_C2457_familia_em_breve_nao_aparece_nao_foca_e_nao_responde_a_toque() -> void:
	var vp: SubViewport = SubViewport.new()
	vp.size = QUADRO
	add_child_autofree(vp)
	var loja: Loja = _loja(null, vp)
	await wait_seconds(0.3)
	var escondidas: Array[String] = _em_breve(loja)
	assert_gt(escondidas.size(), 0, "C2457: o cenario tem familia em breve")
	var focaveis: Array[Control] = []
	for botao: Button in loja.itens.values():
		if botao.visible:
			focaveis.append(botao)
	var vistos: Array[Control] = focaveis.duplicate()
	var indice: int = 0
	while indice < vistos.size():
		for lado: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			var vizinho: Control = vistos[indice].find_valid_focus_neighbor(lado)
			if vizinho != null and not vistos.has(vizinho):
				vistos.append(vizinho)
		indice += 1
	var mensagem: String = loja.mensagem.text
	for familia: String in escondidas:
		var item: Button = loja.itens[familia]
		assert_false(item.is_visible_in_tree(), "C2457: %s invisivel" % familia)
		assert_false(vistos.has(item), "C2457: as setas nunca chegam a %s" % familia)
		await _toca(vp, item.get_global_rect().get_center())
		assert_eq(loja.mensagem.text, mensagem, "C2457: toque em %s nao muda a mensagem" % familia)
		assert_eq(Dados.get_dinheiro(), SALDO, "C2457: toque em %s nao muda o saldo" % familia)
		assert_null(loja.ficha, "C2457: toque em %s nao abre ficha" % familia)


func test_C2458_esconder_nao_reacomoda_a_estante_e_a_familia_liberada_volta_no_lugar() -> void:
	Dados.lutas_vencidas = _todas_as_lutas()
	var completa: Loja = _loja()
	await wait_seconds(0.3)
	assert_eq(_em_breve(completa), [] as Array[String], "C2458: a campanha inteira libera todas as familias")
	var lugares: Dictionary = {}
	for id: String in completa.itens:
		lugares[id] = (completa.itens[id] as Button).global_position
	completa.visible = false

	Dados.lutas_vencidas = _lutas_ate_a_granja()
	var loja: Loja = _loja()
	await wait_seconds(0.3)
	var escondidas: Array[String] = _em_breve(loja)
	assert_gt(escondidas.size(), 0, "C2458: o cenario tem familia em breve")
	for id: String in loja.itens:
		var item: Button = loja.itens[id]
		if item.visible:
			assert_eq(item.global_position, lugares[id], "C2458: %s no mesmo lugar" % id)

	Dados.lutas_vencidas = _todas_as_lutas()
	loja.atualiza_vitrine()
	await get_tree().process_frame
	for familia: String in escondidas:
		var item: Button = loja.itens[familia]
		assert_true(item.visible, "C2458: %s liberada volta a aparecer" % familia)
		assert_eq(item.global_position, lugares[familia], "C2458: %s volta no lugar" % familia)
		assert_true((item.get_node("Etiqueta/Preco") as Label).text != "", "C2458: %s volta com etiqueta" % familia)
