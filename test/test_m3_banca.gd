extends GutTest

# M3: banca da Dona Neide (`BancaRegras`) e o ovo de familia (`Ovos`: id `familia:<familia>:<raca>`). Dados puros do
# catalogo real (`GaloManager.catalogo`): nao repete raca, familia esgotada, preco, saldo insuficiente.


func _catalogo() -> Array:
	return GaloManager.catalogo


func _comuns() -> PackedStringArray:
	return GaloManager.racas_comuns()


func _vazio() -> PackedStringArray:
	return PackedStringArray()


func test_sem_nada_apresentado_todas_as_familias_estao_em_breve() -> void:
	for familia: String in Familias.TODAS:
		assert_eq(BancaRegras.situacao(familia, _vazio(), _vazio(), _catalogo()), BancaRegras.SITUACAO_EM_BREVE, "%s em breve" % familia)


func test_familia_com_raca_apresentada_e_nao_possuida_esta_a_venda() -> void:
	var raca: String = BancaRegras.raca_da_familia(Familias.PRATA_DA_CASA, _vazio(), _comuns(), _catalogo())
	assert_eq(raca, "Índio Combatente", "primeira da familia na ordem do catalogo")
	assert_eq(BancaRegras.situacao(Familias.PRATA_DA_CASA, _vazio(), _comuns(), _catalogo()), BancaRegras.SITUACAO_A_VENDA, "a venda")


func test_nao_repete_raca_que_o_jogador_ja_tem() -> void:
	var possuidas: PackedStringArray = PackedStringArray(["Índio Combatente"])
	assert_eq(BancaRegras.raca_da_familia(Familias.PRATA_DA_CASA, possuidas, _comuns(), _catalogo()), "Canela-Preta",
		"pula a que ja tem e oferece a proxima")


func test_familia_esgotada_mostra_voce_tem_todas() -> void:
	var possuidas: PackedStringArray = PackedStringArray(["Índio Combatente", "Canela-Preta", "Peloco", "Barbuda"])
	assert_eq(BancaRegras.raca_da_familia(Familias.PRATA_DA_CASA, possuidas, _comuns(), _catalogo()), "", "nada a vender")
	assert_eq(BancaRegras.situacao(Familias.PRATA_DA_CASA, possuidas, _comuns(), _catalogo()),
		BancaRegras.SITUACAO_TEM_TODAS, "voce ja tem todas")


func test_raca_nao_apresentada_nao_entra_na_venda() -> void:
	var apresentadas: PackedStringArray = PackedStringArray(["Canela-Preta"])
	assert_eq(BancaRegras.raca_da_familia(Familias.PRATA_DA_CASA, _vazio(), apresentadas, _catalogo()), "Canela-Preta",
		"so a apresentada")
	assert_eq(BancaRegras.situacao(Familias.DA_GRANJA, _vazio(), apresentadas, _catalogo()), BancaRegras.SITUACAO_EM_BREVE,
		"familia sem raca apresentada: em breve")


func test_especiais_e_fora_do_plantel_nunca_sao_vendidas() -> void:
	var apresentadas: PackedStringArray = PackedStringArray(["Galo 16 Bits", "Raposa", "e-Galo"])
	assert_eq(BancaRegras.situacao(Familias.OCULTAS, _vazio(), apresentadas, _catalogo()), BancaRegras.SITUACAO_EM_BREVE,
		"ocultas: especiais e fora do plantel nao entram na banca")


func test_vitrine_segue_a_ordem_das_familias_e_traz_a_raca_so_a_venda() -> void:
	var linhas: Array = BancaRegras.vitrine(_vazio(), _comuns(), _catalogo())
	assert_eq(linhas.size(), 7, "uma linha por familia")
	assert_eq(str((linhas[0] as Dictionary)["familia"]), Familias.PRATA_DA_CASA, "ordem da granja")
	assert_eq(str((linhas[6] as Dictionary)["situacao"]), BancaRegras.SITUACAO_A_VENDA, "ocultas tem o Ayam Cemani")
	assert_eq(str((linhas[6] as Dictionary)["raca"]), "Ayam Cemani")
	var sem_estrada: Array = BancaRegras.vitrine(_vazio(), PackedStringArray(["Leghorn"]), _catalogo())
	assert_eq(str((sem_estrada[6] as Dictionary)["situacao"]), BancaRegras.SITUACAO_EM_BREVE, "ocultas em breve")
	assert_eq(str((sem_estrada[6] as Dictionary)["raca"]), "", "familia em breve nao mostra raca")


func test_compra_pede_familia_a_venda_e_dinheiro_suficiente() -> void:
	var preco: float = BancaRegras.PRECO_OVO_FAMILIA
	assert_eq(BancaRegras.motivo_compra_ovo(BancaRegras.SITUACAO_EM_BREVE, 9999.0, preco), BancaRegras.MOTIVO_SEM_OVO,
		"familia em breve nao vende")
	assert_eq(BancaRegras.motivo_compra_ovo(BancaRegras.SITUACAO_A_VENDA, preco - 1.0, preco), BancaRegras.MOTIVO_DINHEIRO,
		"saldo um centavo abaixo: falta dinheiro")
	assert_eq(BancaRegras.motivo_compra_ovo(BancaRegras.SITUACAO_A_VENDA, preco, preco), "", "saldo exato compra")


func test_racao_exige_saldo() -> void:
	assert_eq(BancaRegras.motivo_compra_racao(10.0, 100.0), BancaRegras.MOTIVO_DINHEIRO, "sem saldo")
	assert_eq(BancaRegras.motivo_compra_racao(100.0, 100.0), "", "saldo exato compra")
	assert_eq(BancaRegras.motivo_compra_racao(0.0, 0.0), "", "preco zero (caso degenerado) compra")


func test_preco_do_ovo_e_positivo_e_coerente_com_as_lutas() -> void:
	# Cachê de vitoria = 30 (Balanceamento), 5 a 8 lutas
	assert_gt(BancaRegras.PRECO_OVO_FAMILIA, 0.0, "preco positivo")
	assert_between(BancaRegras.PRECO_OVO_FAMILIA, 30.0 * 5.0, 30.0 * 8.0 + 100.0, "entre 5 e 8 lutas de cachê")


func test_ovo_de_familia_guarda_a_raca_no_id() -> void:
	var id: String = Ovos.de_familia(Familias.DA_GRANJA, "Plymouth Rock")
	assert_eq(id, "familia:da_granja:Plymouth Rock", "id com familia e raca")
	assert_true(Ovos.valido(id), "ovo valido")
	assert_eq(Ovos.raca_que_nasce(id, _vazio()), "Plymouth Rock", "nasce a raca do id")
	assert_eq(Ovos.segundos(id), Ovos.SEGUNDOS_MISTERIOSO, "chocadeira: uma hora")
	assert_eq(Ovos.nome(id), "Ovo: Da Granja", "nome do ovo mostra a familia")


func test_ovo_de_familia_com_raca_de_outra_familia_nao_e_valido() -> void:
	assert_false(Ovos.valido(Ovos.de_familia(Familias.PRATA_DA_CASA, "Plymouth Rock")), "raca de outra familia")
	assert_false(Ovos.valido(Ovos.de_familia(Familias.OCULTAS, "Galo 16 Bits")), "especial nao choca como familia")
	assert_false(Ovos.valido("familia:tres_patas:Leghorn"), "familia inexistente")
	assert_false(Ovos.valido("familia:prata_da_casa"), "id sem raca")


func test_vitrine_e_a_mesma_para_o_mesmo_estado() -> void:
	var um: Array = BancaRegras.vitrine(PackedStringArray(["Brahma"]), _comuns(), _catalogo())
	var dois: Array = BancaRegras.vitrine(PackedStringArray(["Brahma"]), _comuns(), _catalogo())
	assert_eq(um, dois, "mesmo estado, mesma vitrine (sem sorteio)")
