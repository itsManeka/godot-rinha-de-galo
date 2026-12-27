extends GutTest

# Banca da Dona Neide (prateleira e ficha do ovo), familia na ficha do Galo e os Dons aplicados no milharal e na
# chocadeira, mais a reserva de galo entre milharal e lote.

const CENA_LOJA: String = "res://menus/Loja.tscn"
const CENA_AVIARIO: String = "res://menus/Aviario.tscn"
const SALDO: float = 400.0
const FICHA: GDScript = preload("res://menus/PainelGalo.gd")

var _dinheiro: float = 0.0
var _galos: Array[Galo] = []
var _granja: Dictionary = {}
var _ovos: PackedStringArray = []
var _vencidas: PackedStringArray = []


func before_each() -> void:
	_dinheiro = Dados.dinheiro
	_galos = Dados.galos.duplicate()
	_granja = Dados.granja.duplicate(true)
	_ovos = Dados.ovos.duplicate()
	_vencidas = Dados.lutas_vencidas.duplicate()
	# Granja ganha: a banca vende o que a historia apresentou ate ali
	var feitas: PackedStringArray = []
	for id_bairro: String in ["beco", "sarjeta", "granja_lenora"]:
		for luta: LutaDef in Campanha.bairro_por_id(CampanhaDef.padrao(), id_bairro).lutas:
			feitas.append(luta.id)
	Dados.lutas_vencidas = feitas
	Dados.granja = GranjaRegras.estado_inicial(EstruturaDef.catalogo(), Dados.agora())
	Dados.ovos.clear()
	Dados.dinheiro = SALDO
	_plantel(["indio_combatente", "polonesa"])


func after_each() -> void:
	Dados.dinheiro = _dinheiro
	Dados.galos.clear()
	Dados.galos.append_array(_galos)
	Dados.granja = _granja
	Dados.ovos.clear()
	Dados.ovos.append_array(_ovos)
	Dados.lutas_vencidas = _vencidas


func _plantel(nomes: Array) -> void:
	Dados.galos.clear()
	for nome: String in nomes:
		Dados.galos.append((load("res://dados/galos/%s.tres" % nome) as Galo).duplicate() as Galo)


func _raca(indice: int) -> String:
	return Dados.galos[indice].get_raca()


func _loja() -> Loja:
	var loja: Loja = (load(CENA_LOJA) as PackedScene).instantiate() as Loja
	add_child_autofree(loja)
	return loja


func _situacoes(loja: Loja) -> Dictionary:
	var situacoes: Dictionary = {}
	for linha: Dictionary in loja.vitrine():
		situacoes[str(linha["familia"])] = str(linha["situacao"])
	return situacoes


func test_prateleira_desenha_os_sete_ovos_no_estado_certo() -> void:
	var loja: Loja = _loja()
	var situacoes: Dictionary = _situacoes(loja)
	assert_eq(situacoes.size(), 7, "sete familias")
	assert_eq(situacoes[Familias.CORTE_DOS_PENACHOS], BancaRegras.SITUACAO_TEM_TODAS, "a unica da Corte ja e nossa")
	assert_eq(situacoes[Familias.OCULTAS], BancaRegras.SITUACAO_EM_BREVE)
	assert_eq(situacoes[Familias.MESTRES_DO_ORIENTE], BancaRegras.SITUACAO_A_VENDA)
	for familia: String in Familias.TODAS:
		var item: Button = loja.itens[familia]
		var arte: TextureRect = item.get_node("Arte") as TextureRect
		assert_eq(arte.size, arte.texture.get_size() * 2.0, "%s em escala inteira 2x" % familia)
		var preco: Label = item.get_node("Etiqueta/Preco") as Label
		var a_venda: bool = situacoes[familia] == BancaRegras.SITUACAO_A_VENDA
		var na_estante: bool = situacoes[familia] != BancaRegras.SITUACAO_EM_BREVE
		assert_eq(item.visible, na_estante, "%s: so o que ja chegou fica na estante" % familia)
		if na_estante:
			assert_eq((item.get_node("Etiqueta/Moeda") as Control).visible, a_venda, "%s: moeda so no que se vende" % familia)
		assert_eq(preco.text.is_valid_int(), a_venda, "%s: etiqueta '%s'" % [familia, preco.text])
	assert_false((loja.itens[Familias.OCULTAS] as Button).visible, "a familia que nao chegou nao aparece")
	assert_eq((loja.itens[Familias.CORTE_DOS_PENACHOS].get_node("Etiqueta/Preco") as Label).text, "já tem todas")


func test_tocar_item_fora_de_venda_nao_abre_ficha() -> void:
	var loja: Loja = _loja()
	loja.tocar_item(Familias.OCULTAS)
	assert_null(loja.ficha)
	loja.tocar_item(Familias.CORTE_DOS_PENACHOS)
	assert_null(loja.ficha)


func test_comprar_pela_ficha_desconta_e_poe_o_ovo_no_estoque() -> void:
	var loja: Loja = _loja()
	loja.tocar_item(Familias.MESTRES_DO_ORIENTE)
	assert_not_null(loja.ficha, "a ficha abre")
	assert_eq((loja.ficha.find_child("Nome", true, false) as Label).text, Familias.nome(Familias.MESTRES_DO_ORIENTE))
	assert_eq(Dados.ovos.size(), 0, "abrir nao compra")
	var preco: float = loja.preco_do_ovo()
	loja.ficha.botao_comprar.pressed.emit()
	assert_eq(Dados.get_dinheiro(), SALDO - preco, "desconta o preco")
	assert_eq(Dados.ovos.size(), 1, "um ovo no estoque")
	assert_eq(loja.rotulo_ovos.text, "x1")
	assert_not_null(loja.get_node_or_null("Voo"), "o ovo voa para o estoque")
	assert_null(loja.ficha, "a ficha fecha")


func test_sem_saldo_o_comprar_fica_desligado_e_nada_muda() -> void:
	Dados.dinheiro = 1.0
	var loja: Loja = _loja()
	loja.tocar_item(Familias.MESTRES_DO_ORIENTE)
	assert_true(loja.ficha.botao_comprar.disabled)
	assert_string_contains(loja.ficha.botao_comprar.text, "Falta dinheiro")
	assert_eq(loja.mensagem.text, Loja.FALA_SEM_DINHEIRO)
	loja.comprar(Familias.MESTRES_DO_ORIENTE)
	assert_eq(Dados.get_dinheiro(), 1.0)
	assert_eq(Dados.ovos.size(), 0)


func test_ficha_do_galo_mostra_a_familia_e_especial_nao() -> void:
	var aviario: Node = (load(CENA_AVIARIO) as PackedScene).instantiate()
	add_child_autofree(aviario)
	await get_tree().process_frame
	var painel: Panel = aviario.get("painel_galo") as Panel
	painel.call("alternar_vinculo")
	await get_tree().process_frame
	var nome: Label = painel.find_child("VinculoFamilia", true, false) as Label
	var dom: Label = painel.find_child("VinculoFamiliaDom", true, false) as Label
	assert_true(nome.visible, "cartao da familia a vista")
	var familia: String = Dados.galos[0].familia
	assert_eq(nome.text, "%s: %s" % [Familias.nome(familia), Familias.dom_nome(familia)])
	assert_eq(dom.text, Familias.dom_texto(familia))
	assert_lte(dom.get_line_count() * dom.get_line_height(), int(dom.size.y) + 2, "o Dom cabe sem cortar")
	assert_eq(dom.get_visible_line_count(), dom.get_line_count())


func test_dom_de_toda_familia_cabe_na_faixa() -> void:
	var aviario: Node = (load(CENA_AVIARIO) as PackedScene).instantiate()
	add_child_autofree(aviario)
	await get_tree().process_frame
	var painel: Panel = aviario.get("painel_galo") as Panel
	painel.call("alternar_vinculo")
	var nome: Label = painel.find_child("VinculoFamilia", true, false) as Label
	var dom: Label = painel.find_child("VinculoFamiliaDom", true, false) as Label
	for familia: String in Familias.TODAS:
		nome.text = "%s: %s" % [Familias.nome(familia), Familias.dom_nome(familia)]
		dom.text = Familias.dom_texto(familia)
		await get_tree().process_frame
		var largura: float = nome.get_theme_font("font").get_string_size(
			nome.text, HORIZONTAL_ALIGNMENT_LEFT, -1, nome.get_theme_font_size("font_size")
		).x
		assert_lte(largura, FICHA.AREA_NOME_FAMILIA.size.x, "%s: nome cabe (%s)" % [familia, nome.text])
		assert_lte(dom.get_line_count(), 2, "%s: Dom em ate duas linhas" % familia)


func test_galo_no_lote_nao_conta_no_milharal() -> void:
	_plantel(["indio_combatente", "brahma", "leghorn"])
	# Milharal no ultimo nivel: as vagas nao sao o limite
	var milharal: EstruturaDef = load("res://dados/granja/milharal.tres") as EstruturaDef
	(Dados.granja["niveis"] as Dictionary)[EstruturaDef.MILHARAL] = milharal.nivel_maximo()
	Dados.define_trabalhando(2)
	assert_eq(int(Dados.granja["trabalhando"]), 2, "um galo fica livre para lutar")
	assert_eq(Dados.roca_lote("lote_01", _raca(0)), "")
	assert_eq(int(Dados.granja["trabalhando"]), 2, "ainda sobram dois fora do lote")
	assert_eq(Dados.roca_lote("lote_02", _raca(1)), "")
	assert_eq(int(Dados.granja["trabalhando"]), 1, "so o leghorn pode trabalhar")
	Dados.define_trabalhando(3)
	assert_eq(int(Dados.granja["trabalhando"]), 1, "o teto respeita os lotes")


func test_colheita_e_folego_aumentam_o_milho() -> void:
	var catalogo: Array[EstruturaDef] = EstruturaDef.catalogo()
	_plantel(["brahma", "polonesa"])
	Dados.define_trabalhando(1)
	var base: float = GranjaRegras.producao_por_hora(Dados.granja, catalogo)
	assert_false(Dados.granja.has(GranjaRegras.CHAVE_BONUS_MILHO), "sem Dom de milho nao ha bonus")
	_plantel(["leghorn", "polonesa"])
	Dados.define_trabalhando(1)
	var familia: String = Dados.galos[0].familia
	assert_almost_eq(
		GranjaRegras.producao_por_hora(Dados.granja, catalogo), base * Familias.fator_colheita(familia), 0.001
	)
	_plantel(["american_game", "polonesa"])
	Dados.define_trabalhando(1)
	assert_almost_eq(
		GranjaRegras.producao_por_hora(Dados.granja, catalogo),
		base / Familias.fator_trabalho(Familias.TURMA_DO_ESPORTE),
		0.001
	)


func test_choco_das_ocultas_encurta_a_chocadeira() -> void:
	assert_eq(Dados.fator_da_chocadeira(), 1.0)
	Dados.galos[1].familia = Familias.OCULTAS
	assert_eq(Dados.fator_da_chocadeira(), Familias.fator_chocadeira(Familias.OCULTAS))
	assert_lt(Dados.fator_da_chocadeira(), 1.0)
