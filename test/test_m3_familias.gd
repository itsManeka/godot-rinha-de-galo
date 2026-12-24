extends GutTest

# M3: familias da granja (`Familias`) e a familia de cada raca do catalogo (`Galo.familia`). Dados puros: sem cena, sem save.


func test_toda_raca_comum_do_catalogo_tem_uma_familia_valida() -> void:
	for galo: Galo in GaloManager.catalogo:
		if galo.especial or galo.fora_do_plantel:
			continue
		assert_true(Familias.valida(galo.familia), "%s tem familia valida (%s)" % [galo.get_raca(), galo.familia])


func test_especial_e_fora_do_plantel_nao_tem_familia() -> void:
	# 04-galos.md: os "Galos" especiais e de chefe nao estao em familia nenhuma (ficam fora da banca).
	for galo: Galo in GaloManager.catalogo:
		if galo.especial or galo.fora_do_plantel:
			assert_eq(galo.familia, "", "%s (especial) sem familia" % galo.get_raca())


func test_contagem_de_racas_comuns_por_familia_segue_o_doc() -> void:
	# 04-galos.md, tabela de familias, so as racas que ja estao no catalogo.
	var esperado: Dictionary = {
		Familias.PRATA_DA_CASA: 3, Familias.DA_GRANJA: 4, Familias.PESOS_PESADOS: 3,
		Familias.MESTRES_DO_ORIENTE: 2, Familias.TURMA_DO_ESPORTE: 3, Familias.CORTE_DOS_PENACHOS: 5,
		Familias.OCULTAS: 0,
	}
	for familia: String in esperado:
		var total: int = 0
		for galo: Galo in GaloManager.catalogo:
			if not galo.especial and not galo.fora_do_plantel and galo.familia == familia:
				total += 1
		assert_eq(total, int(esperado[familia]), "racas comuns de %s" % familia)


func test_sao_sete_familias_na_ordem_da_granja() -> void:
	assert_eq(Familias.TODAS.size(), 7, "sete familias")
	assert_eq(Familias.TODAS[0], Familias.PRATA_DA_CASA, "a primeira e a Prata da Casa")
	assert_eq(Familias.TODAS[6], Familias.OCULTAS, "a ultima e as Ocultas")


func test_familia_vazia_ou_desconhecida_nao_e_valida() -> void:
	assert_false(Familias.valida(""), "vazia nao e familia")
	assert_false(Familias.valida("tres_patas"), "familia inventada nao e valida")
	assert_eq(Familias.icone("tres_patas"), "", "sem icone para familia desconhecida")


func test_icone_da_familia_aponta_para_o_ovo_da_granja() -> void:
	assert_eq(Familias.icone(Familias.DA_GRANJA), "res://assets/granja/ovo_da_granja.png", "icone do ovo da familia")


func test_cada_familia_tem_nome_e_dom_com_texto() -> void:
	for familia: String in Familias.TODAS:
		assert_ne(Familias.nome(familia), "", "%s tem nome" % familia)
		assert_ne(Familias.dom_nome(familia), "", "%s tem nome de Dom" % familia)
		assert_ne(Familias.dom_texto(familia), "", "%s tem texto de Dom" % familia)


func test_roçado_e_folego_aceleram_roçar_so_os_seus() -> void:
	assert_eq(Familias.fator_rocar(Familias.PESOS_PESADOS), Familias.FATOR_ROCAR_ROCADO, "Roçado roça mais rapido")
	assert_eq(Familias.fator_rocar(Familias.TURMA_DO_ESPORTE), Familias.FATOR_FOLEGO, "Folego vale para roçar")
	assert_eq(Familias.fator_rocar(Familias.PRATA_DA_CASA), 1.0, "Faro nao acelera roçar")
	assert_eq(Familias.fator_rocar(""), 1.0, "sem familia: tempo normal")


func test_folego_acelera_qualquer_trabalho_e_colheita_so_da_granja() -> void:
	assert_eq(Familias.fator_trabalho(Familias.TURMA_DO_ESPORTE), Familias.FATOR_FOLEGO, "Folego acelera qualquer trabalho")
	assert_eq(Familias.fator_trabalho(Familias.PESOS_PESADOS), 1.0, "Roçado nao acelera ciscar")
	assert_eq(Familias.fator_colheita(Familias.DA_GRANJA), Familias.FATOR_COLHEITA, "Colheita aumenta o milho")
	assert_eq(Familias.fator_colheita(Familias.OCULTAS), 1.0, "sem Colheita: milho normal")


func test_choco_acelera_so_a_chocadeira_das_ocultas() -> void:
	assert_eq(Familias.fator_chocadeira(Familias.OCULTAS), Familias.FATOR_CHOCO, "Choco acelera a chocadeira")
	assert_eq(Familias.fator_chocadeira(Familias.DA_GRANJA), 1.0, "outra familia: chocadeira normal")


func test_so_faro_pode_ciscar() -> void:
	assert_true(Familias.pode_ciscar(Familias.PRATA_DA_CASA), "Faro cisca")
	assert_false(Familias.pode_ciscar(Familias.TURMA_DO_ESPORTE), "outra familia nao cisca")
	assert_false(Familias.pode_ciscar(""), "sem familia nao cisca")


func test_mestre_e_charme_ficam_sem_efeito() -> void:
	for familia: String in [Familias.MESTRES_DO_ORIENTE, Familias.CORTE_DOS_PENACHOS]:
		assert_eq(Familias.fator_rocar(familia), 1.0, "%s nao acelera roçar" % familia)
		assert_eq(Familias.fator_trabalho(familia), 1.0, "%s nao acelera trabalho" % familia)
		assert_eq(Familias.fator_colheita(familia), 1.0, "%s nao muda a colheita" % familia)
		assert_eq(Familias.fator_chocadeira(familia), 1.0, "%s nao muda a chocadeira" % familia)
		assert_false(Familias.pode_ciscar(familia), "%s nao cisca" % familia)
