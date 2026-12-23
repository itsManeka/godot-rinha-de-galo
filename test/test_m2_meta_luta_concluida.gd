extends GutTest

## M2 (Frente B): linhas da Conexao na tela de resultado: o que o galo gostou (com as chaves do contrato ou o
## fallback), o destaque de subida de nivel e a area livre onde elas ficam (sem brigar com placa, ovo e botoes).

const LUTA_CONCLUIDA := preload("res://menus/LutaConcluida.gd")
const QUADRO: Rect2 = Rect2(0.0, 0.0, 480.0, 270.0)


func _galo(temperamento: String) -> Galo:
	var galo: Galo = Galo.new()
	galo.raca = "Índio Combatente"
	galo.temperamento = temperamento
	return galo


func test_l1_gosto_do_veloz_sem_chaves_usa_as_esquivas() -> void:
	var gosto: Dictionary = LUTA_CONCLUIDA.gosto_da_luta(_galo("veloz"), {"esquivas": 3})
	assert_eq(str(gosto["gosto"]), Gosto.ESQUIVA, "veloz gosta de esquiva")
	assert_eq(int(gosto["feitos"]), 3, "conta as esquivas")


func test_l2_gosto_do_pesado_sem_chaves_usa_os_pesados() -> void:
	var gosto: Dictionary = LUTA_CONCLUIDA.gosto_da_luta(_galo("pesado"), {"pesados": 2})
	assert_eq(str(gosto["gosto"]), Gosto.CARREGADO, "pesado gosta de golpe carregado")
	assert_eq(int(gosto["feitos"]), 2, "conta os pesados")


func test_l3_chaves_do_contrato_vencem_o_fallback() -> void:
	var feitos: Dictionary = {"gosto": Gosto.SEQUENCIA, "feitos_do_gosto": 2, "esquivas": 9}
	var gosto: Dictionary = LUTA_CONCLUIDA.gosto_da_luta(_galo("veloz"), feitos)
	assert_eq(str(gosto["gosto"]), Gosto.SEQUENCIA, "a chave publicada manda")
	assert_eq(int(gosto["feitos"]), 2, "a contagem publicada manda")


func test_l4_galo_nulo_e_temperamento_que_nao_conta_nada() -> void:
	var sem_galo: Dictionary = LUTA_CONCLUIDA.gosto_da_luta(null, {})
	assert_eq(str(sem_galo["gosto"]), Gosto.PADRAO, "sem galo cai no padrao")
	assert_eq(int(sem_galo["feitos"]), 0, "sem feito, zero")
	var contra: Dictionary = LUTA_CONCLUIDA.gosto_da_luta(_galo("contra_atacador"), {"esquivas": 9})
	assert_eq(int(contra["feitos"]), 0, "contra-atacador nao conta esquiva como feito")


func test_l5_linha_do_resultado_do_gosto() -> void:
	assert_eq(Gosto.texto_do_resultado(Gosto.ESQUIVA, 3), "Ele gostou: 3 esquivas limpas (+6)", "plural com pontos")
	assert_eq(Gosto.texto_do_resultado(Gosto.ESQUIVA, 1), "Ele gostou: 1 esquiva limpa (+2)", "singular com pontos")
	assert_eq(Gosto.texto_do_resultado(Gosto.ESQUIVA, 0), "", "sem feito, sem linha")


func test_l6_destaque_de_subida_diz_o_que_destravou() -> void:
	assert_eq(Conexao.texto_de_subida(3), "Conexão: Sintonia! Destravou: Garra e Canto", "nivel 3")
	assert_eq(Conexao.texto_destrava_em(3), "destrava na Conexão 3", "aviso do que falta")


func test_destravou_nivel_2_diz_o_nome_do_dom_e_nivel_3_o_canto() -> void:
	var anterior: Galo = Global.get_galo_selecionado()
	Global.set_galo_selecionado(_galo("contra_atacador"))
	Global.get_galo_selecionado().raca = "Índio Combatente"
	assert_eq(LUTA_CONCLUIDA._texto_destravou(Conexao.NIVEL_DOM), "Dom: Teimosia", "marco 2: o nome do Dom da raca")
	assert_eq(LUTA_CONCLUIDA._texto_destravou(Conexao.NIVEL_GARRA), "Canto: Espelho", "marco 3: o Canto do temperamento")
	Global.get_galo_selecionado().raca = "Galo Sem Dom Na Tabela"
	assert_true(LUTA_CONCLUIDA._texto_destravou(Conexao.NIVEL_DOM).begins_with("Destravou: "), "raca sem Dom cai na tabela")
	Global.set_galo_selecionado(anterior)


func test_l7_areas_novas_ficam_no_quadro_sem_bater_em_nada() -> void:
	var fixas: Array[Rect2] = [
		LUTA_CONCLUIDA.PLACA_DA_LUTA, LUTA_CONCLUIDA.AREA_OVO, LUTA_CONCLUIDA.AREA_MOTIVO,
		LUTA_CONCLUIDA.BOTAO_UNICO, LUTA_CONCLUIDA.BOTAO_REVANCHE, LUTA_CONCLUIDA.BOTAO_CONTINUAR,
	]
	var nova: Rect2 = LUTA_CONCLUIDA.AREA_PLACA_CONEXAO
	assert_true(QUADRO.encloses(nova), "a placa da Conexao cabe no quadro logico 480x270: %s" % nova)
	for fixa: Rect2 in fixas:
		assert_false(nova.intersects(fixa), "a placa da Conexao %s nao encosta na fixa %s" % [nova, fixa])
	assert_true(nova.position.x >= 370.0, "a placa fica na coluna da direita, fora da placa central")
