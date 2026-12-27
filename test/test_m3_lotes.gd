extends GutTest

# M3: lotes de mato (`LotesRegras`): desbloqueio por fama, roçar e ciscar com tempo real (com e sem Dom), offline,
# lista fixa e ordenada de achados, efeito de cada achado e leitura tolerante do bloco `granja.lotes`. Funcoes puras.

const AGORA: int = 1000
const LOTE_PERTO: String = "lote_01"
const LOTE_LONGE: String = "lote_12"


func test_inicial_tem_os_doze_lotes_em_mato() -> void:
	var lotes: Dictionary = LotesRegras.inicial()
	assert_eq(lotes.size(), 12, "doze lotes")
	for id: String in lotes.keys():
		assert_eq(str((lotes[id] as Dictionary)["estado"]), LotesRegras.ESTADO_MATO, "%s comeca em mato" % id)


func test_fama_libera_o_lote_mais_perto_e_trava_o_mais_longe() -> void:
	assert_true(LotesRegras.desbloqueado(LOTE_PERTO, 0), "lote 1 sem fama")
	assert_false(LotesRegras.desbloqueado(LOTE_LONGE, 0), "lote 12 pede fama")
	assert_true(LotesRegras.desbloqueado(LOTE_LONGE, 10), "lote 12 libera com fama 10")
	assert_false(LotesRegras.desbloqueado("lote_99", 99), "lote inexistente nunca libera")


func test_rocar_lote_bloqueado_por_fama_mostra_a_fama_exigida() -> void:
	var resultado: Dictionary = LotesRegras.rocar(LotesRegras.inicial(), LOTE_LONGE, "Leghorn", Familias.PRATA_DA_CASA, 9, AGORA)
	assert_eq(str(resultado["motivo"]), "Falta fama: 10.", "motivo diz a fama que falta")
	assert_eq(str((resultado["lotes"][LOTE_LONGE] as Dictionary)["estado"]), LotesRegras.ESTADO_MATO, "nada comecou")


func test_rocar_sem_galo_ou_lote_desconhecido_nao_comeca() -> void:
	var sem_galo: Dictionary = LotesRegras.rocar(LotesRegras.inicial(), LOTE_PERTO, "", "", 0, AGORA)
	assert_eq(str(sem_galo["motivo"]), LotesRegras.MOTIVO_SEM_GALO, "sem galo: motivo")
	var desconhecido: Dictionary = LotesRegras.rocar(LotesRegras.inicial(), "lote_99", "Leghorn", "", 0, AGORA)
	assert_eq(str(desconhecido["motivo"]), LotesRegras.MOTIVO_LOTE, "lote desconhecido: motivo")


func test_tempo_de_rocar_vai_de_30_min_a_8_h_pela_distancia() -> void:
	assert_eq(LotesRegras.segundos_rocar(1, ""), 1800, "lote mais perto: 30 min")
	assert_eq(LotesRegras.segundos_rocar(12, ""), 28800, "lote mais longe: 8 h")
	assert_eq(LotesRegras.segundos_rocar(0, ""), 1800, "distancia abaixo do minimo vira a mais perto")
	assert_eq(LotesRegras.segundos_rocar(99, ""), 28800, "distancia acima do maximo vira a mais longe")


func test_rocado_e_folego_encurtam_o_roçar() -> void:
	assert_eq(LotesRegras.segundos_rocar(1, Familias.PESOS_PESADOS), 1350, "Roçado: 25% mais rapido")
	assert_eq(LotesRegras.segundos_rocar(1, Familias.TURMA_DO_ESPORTE), 1620, "Folego: 10% mais rapido")
	assert_eq(LotesRegras.segundos_rocar(1, Familias.PRATA_DA_CASA), 1800, "Faro nao muda roçar")


func test_ciscar_vai_de_2_h_a_8_h_e_folego_encurta() -> void:
	assert_eq(LotesRegras.segundos_ciscar(1, Familias.PRATA_DA_CASA), 7200, "lote mais perto: 2 h")
	assert_eq(LotesRegras.segundos_ciscar(12, Familias.PRATA_DA_CASA), 28800, "lote mais longe: 8 h")
	assert_eq(LotesRegras.segundos_ciscar(1, Familias.TURMA_DO_ESPORTE), 6480, "Folego: 10% mais rapido")


func test_roçar_termina_sozinho_com_o_relogio_e_libera_o_galo() -> void:
	var lotes: Dictionary = LotesRegras.rocar(LotesRegras.inicial(), LOTE_PERTO, "Leghorn", Familias.PRATA_DA_CASA, 0, AGORA)["lotes"]
	assert_eq(LotesRegras.estado_em(lotes[LOTE_PERTO], AGORA + 1799), LotesRegras.ESTADO_ROCANDO, "um segundo antes: rocando")
	assert_eq(LotesRegras.estado_em(lotes[LOTE_PERTO], AGORA + 1800), LotesRegras.ESTADO_LIMPO, "no instante: limpo")
	assert_true(LotesRegras.galo_ocupado(lotes, "Leghorn", AGORA + 10), "galo ocupado enquanto roca")
	var depois: Dictionary = LotesRegras.atualizar(lotes, AGORA + 5000)
	assert_eq(str((depois[LOTE_PERTO] as Dictionary)["estado"]), LotesRegras.ESTADO_LIMPO, "offline: limpo ao reabrir")
	assert_false(LotesRegras.galo_ocupado(depois, "Leghorn", AGORA + 5000), "galo livre depois de roçar")


func test_galo_ocupado_nao_pega_duas_tarefas() -> void:
	var lotes: Dictionary = LotesRegras.rocar(LotesRegras.inicial(), LOTE_PERTO, "Leghorn", Familias.PRATA_DA_CASA, 0, AGORA)["lotes"]
	var segundo: Dictionary = LotesRegras.rocar(lotes, "lote_02", "Leghorn", Familias.PRATA_DA_CASA, 0, AGORA)
	assert_eq(str(segundo["motivo"]), LotesRegras.MOTIVO_GALO_OCUPADO, "mesmo galo em dois lotes: recusa")
	var outro: Dictionary = LotesRegras.rocar(lotes, "lote_02", "Shamo", Familias.MESTRES_DO_ORIENTE, 0, AGORA)
	assert_eq(str(outro["motivo"]), "", "outro galo pode roçar o segundo lote")


func test_ciscar_exige_lote_limpo_e_galo_com_faro() -> void:
	var lotes: Dictionary = LotesRegras.inicial()
	var em_mato: Dictionary = LotesRegras.ciscar(lotes, LOTE_PERTO, "Leghorn", Familias.PRATA_DA_CASA, 0, AGORA)
	assert_eq(str(em_mato["motivo"]), LotesRegras.MOTIVO_MATO, "lote em mato nao cisca")
	var limpo: Dictionary = LotesRegras.inicial()
	limpo[LOTE_PERTO] = {"estado": LotesRegras.ESTADO_LIMPO, "galo": "", "fim": 0, "achados": 0}
	var sem_faro: Dictionary = LotesRegras.ciscar(limpo, LOTE_PERTO, "Shamo", Familias.MESTRES_DO_ORIENTE, 0, AGORA)
	assert_eq(str(sem_faro["motivo"]), LotesRegras.MOTIVO_SEM_FARO, "so Faro cisca")


func test_achados_saem_em_ordem_fixa_e_acabam() -> void:
	var lotes: Dictionary = LotesRegras.rocar(LotesRegras.inicial(), LOTE_PERTO, "Leghorn", Familias.PRATA_DA_CASA, 0, AGORA)["lotes"]
	var agora: int = AGORA + 1800
	var esperado: Array = ["moedas", "bugiganga:pedra_pintada", "reliquia:r01"]
	for item_esperado: String in esperado:
		var ciscou: Dictionary = LotesRegras.ciscar(lotes, LOTE_PERTO, "Leghorn", Familias.PRATA_DA_CASA, 0, agora)
		assert_eq(str(ciscou["motivo"]), "", "ciscar %s" % item_esperado)
		lotes = ciscou["lotes"]
		agora += 7200
		var recolhido: Dictionary = LotesRegras.recolher(lotes, LOTE_PERTO, agora)
		assert_eq(str(recolhido["achado"]), item_esperado, "o proximo achado da lista")
		lotes = recolhido["lotes"]
	assert_eq(LotesRegras.restantes(LOTE_PERTO, lotes), 0, "lista acabou: nada mais a achar")
	var acabou: Dictionary = LotesRegras.ciscar(lotes, LOTE_PERTO, "Leghorn", Familias.PRATA_DA_CASA, 0, agora)
	assert_eq(str(acabou["motivo"]), LotesRegras.MOTIVO_ESGOTADO, "lote esgotado nao cisca mais")


func test_recolher_sem_achado_pronto_nao_faz_nada() -> void:
	var recolhido: Dictionary = LotesRegras.recolher(LotesRegras.inicial(), LOTE_PERTO, AGORA)
	assert_eq(str(recolhido["motivo"]), LotesRegras.MOTIVO_NADA_A_RECOLHER, "mato: nada para recolher")
	assert_eq(str(recolhido["achado"]), "", "sem item")


func test_faltam_conta_os_achados_que_sobram() -> void:
	assert_eq(LotesRegras.restantes(LOTE_PERTO, LotesRegras.inicial()), 3, "lote novo: tres achados")
	assert_eq(LotesRegras.achados_do_lote(LOTE_PERTO).size(), 3, "a lista do lote tem tres itens")
	assert_eq(LotesRegras.restantes("lote_99", LotesRegras.inicial()), 0, "lote inexistente: zero")


func test_efeito_de_cada_tipo_de_achado() -> void:
	assert_eq(float(LotesRegras.efeito("moedas")["dinheiro"]), LotesRegras.VALOR_MOEDAS, "moedas: dinheiro")
	assert_eq(float(LotesRegras.efeito("saco_milho")["milho"]), LotesRegras.VALOR_SACO_MILHO, "saco de milho: milho")
	assert_eq(str(LotesRegras.efeito("ovo_enterrado")["ovo"]), Ovos.MISTERIOSO, "ovo enterrado: ovo misterioso")
	assert_eq(str(LotesRegras.efeito("bugiganga:sino")["enfeite"]), "bugiganga:sino", "bugiganga: enfeite")
	assert_eq(str(LotesRegras.efeito("reliquia:r03")["reliquia"]), "reliquia:r03", "reliquia: album")
	assert_eq(float(LotesRegras.efeito("tesouro_inventado")["dinheiro"]), 0.0, "item desconhecido nao rende nada")


func test_item_valido_so_aceita_o_catalogo() -> void:
	assert_true(LotesRegras.item_valido("moedas"), "moedas")
	assert_true(LotesRegras.item_valido("bugiganga:estrela"), "bugiganga do catalogo")
	assert_false(LotesRegras.item_valido("bugiganga:xyz"), "bugiganga fora do catalogo")
	assert_false(LotesRegras.item_valido("reliquia:r99"), "reliquia fora das doze")
	assert_false(LotesRegras.item_valido(""), "vazio nao e item")


func test_save_sem_o_bloco_sai_com_doze_lotes_em_mato() -> void:
	var lidos: Dictionary = LotesRegras.de_dicionario(null, AGORA)
	assert_eq(lidos.size(), 12, "migracao: doze lotes")
	assert_eq(str((lidos[LOTE_LONGE] as Dictionary)["estado"]), LotesRegras.ESTADO_MATO, "lote novo comeca em mato")


func test_save_invalido_vira_mato_e_tarefa_sem_galo_tambem() -> void:
	var bruto: Dictionary = {
		"lote_01": {"estado": "voando", "galo": "Leghorn", "fim": 5000, "achados": 0},
		"lote_02": {"estado": "rocando", "galo": "", "fim": 5000, "achados": 0},
	}
	var lidos: Dictionary = LotesRegras.de_dicionario(bruto, AGORA)
	assert_eq(str((lidos["lote_01"] as Dictionary)["estado"]), LotesRegras.ESTADO_MATO, "estado fora da lista: mato")
	assert_eq(str((lidos["lote_02"] as Dictionary)["estado"]), LotesRegras.ESTADO_MATO, "roçando sem galo: mato")


func test_save_corta_fim_absurdo_e_achados_acima_do_total() -> void:
	var bruto: Dictionary = {
		"lote_01": {"estado": "ciscando", "galo": "Leghorn", "fim": 99999999, "achados": 99},
	}
	var entrada: Dictionary = LotesRegras.de_dicionario(bruto, AGORA)["lote_01"]
	assert_eq(int(entrada["fim"]), AGORA + LotesRegras.TETO_TAREFA_S, "fim cortado no teto da tarefa")
	assert_eq(int(entrada["achados"]), 3, "achados cortados no total do lote")


func test_save_com_tarefa_que_terminou_offline_vira_o_estado_de_espera() -> void:
	var bruto: Dictionary = {
		"lote_01": {"estado": "rocando", "galo": "Leghorn", "fim": AGORA - 10, "achados": 0},
		"lote_02": {"estado": "ciscando", "galo": "Leghorn", "fim": AGORA - 10, "achados": 1},
	}
	var lidos: Dictionary = LotesRegras.de_dicionario(bruto, AGORA)
	assert_eq(str((lidos["lote_01"] as Dictionary)["estado"]), LotesRegras.ESTADO_LIMPO, "roçou offline: limpo")
	assert_eq(str((lidos["lote_02"] as Dictionary)["estado"]), LotesRegras.ESTADO_ACHADO, "ciscou offline: achado")


func test_migracao_e_idempotente() -> void:
	var bruto: Dictionary = {
		"lote_01": {"estado": "limpo", "galo": "", "fim": 0, "achados": 2},
		"lote_03": {"estado": "rocando", "galo": "Shamo", "fim": AGORA + 600, "achados": 0},
	}
	var uma_vez: Dictionary = LotesRegras.de_dicionario(bruto, AGORA)
	assert_eq(LotesRegras.de_dicionario(uma_vez, AGORA), uma_vez, "ler o resultado de novo nao muda nada")


func test_enfeites_e_reliquias_do_save_so_guardam_o_que_existe_e_sem_repetir() -> void:
	assert_eq(LotesRegras.enfeites_de(["bugiganga:pedra_pintada", "bugiganga:pedra_pintada", "bugiganga:xyz", 5]),
		["bugiganga:pedra_pintada"], "enfeite: so conhecido, sem repetir")
	assert_eq(LotesRegras.reliquias_de(["reliquia:r01", "reliquia:r01", "reliquia:r99", "moedas"]),
		["reliquia:r01"], "reliquia: so do catalogo, sem repetir")
	assert_eq(LotesRegras.enfeites_de(null), [], "ausente: lista vazia")
	assert_eq(LotesRegras.reliquias_de("nao e lista"), [], "tipo errado: lista vazia")
