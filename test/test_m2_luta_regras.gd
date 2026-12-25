extends GutTest

## Regras puras da Frente A (M2): Gosto, Canto, Dom, minuto final e trena. Sem cena, sem arvore.

var _bal: Balanceamento = null


func before_each() -> void:
	_bal = Balanceamento.padrao()


func after_each() -> void:
	GeometriaRingue.definir_fator_raio(1.0)


func test_gosto_texto_do_resultado_vazio_sem_feito() -> void:
	assert_eq(Gosto.texto_do_resultado(Gosto.ESQUIVA, 0), "", "sem feito nenhum: linha vazia")


func test_gosto_texto_do_resultado_plural_com_pontos() -> void:
	assert_eq(Gosto.texto_do_resultado(Gosto.ESQUIVA, 3), "Ele gostou: 3 esquivas limpas (+6)", "3 esquivas: +6")


func test_gosto_texto_do_resultado_singular() -> void:
	assert_eq(Gosto.texto_do_resultado(Gosto.REVIDE, 1), "Ele gostou: 1 revide (+2)", "singular do revide")


func test_gosto_do_temperamento_padrao_e_revide() -> void:
	assert_eq(Gosto.do_temperamento(""), Gosto.REVIDE, "temperamento vazio luta como contra-atacador")
	assert_eq(Gosto.do_temperamento("veloz"), Gosto.ESQUIVA, "veloz gosta de esquiva")


func test_canto_do_temperamento_e_padrao_espelho() -> void:
	assert_eq(Canto.do_temperamento(""), Canto.ESPELHO, "temperamento vazio: espelho")
	assert_eq(Canto.do_temperamento("pesado"), Canto.PISAO, "pesado: pisao")
	assert_eq(Canto.do_temperamento("agressivo"), Canto.RAJADA, "agressivo: rajada")


func test_canto_grito_sorteia_da_lista_do_tiao_e_da_lenora() -> void:
	var com_tiao: String = Canto.grito(Canto.RASANTE, 0, true)
	assert_true(Canto.GRITOS_DO_TIAO[Canto.RASANTE].has(com_tiao), "grito do Tiao vem da lista do rasante")
	var sem_tiao: String = Canto.grito(Canto.RASANTE, 0, false)
	assert_eq(sem_tiao, "Rasante do chá de boldo. Pronto, falei.", "sem o Tiao grita a Dona Lenora")


func test_canto_grito_sorteio_negativo_nao_quebra() -> void:
	var grito: String = Canto.grito(Canto.PISAO, -7, true)
	assert_true(Canto.GRITOS_DO_TIAO[Canto.PISAO].has(grito), "sorteio negativo cai na lista (abs)")


func test_canto_garra_presa_entre_zero_e_cheia() -> void:
	assert_eq(Canto.soma_garra(90.0, 25.0), Canto.GARRA_MAXIMA, "passa do maximo: presa na cheia")
	assert_eq(Canto.soma_garra(3.0, -20.0), 0.0, "desconto abaixo de zero: presa em zero")
	assert_true(Canto.garra_cheia(Canto.GARRA_MAXIMA), "cheia exatamente no maximo")


func test_canto_fator_do_reforco() -> void:
	assert_eq(Canto.fator(false), 1.0, "sem reforco o Canto e o base")
	assert_eq(Canto.fator(true), Canto.REFORCO, "com reforco e o multiplicador")


func test_dom_sem_vinculo_e_neutro() -> void:
	var mods: Dictionary = Dom.modificadores("Rhode Island Red", false)
	assert_eq(mods[Dom.CUSTO_BICADA], 1.0, "sem Dom: custo de bicada neutro")
	assert_eq(mods[Dom.POSTURA], -1.0, "sem Dom: postura desligada")


func test_dom_ativo_e_reforco_trocam_o_valor() -> void:
	assert_eq(Dom.modificadores("Rhode Island Red", true, false)[Dom.CUSTO_BICADA], 0.75, "Dom: bicada custa 0.75")
	assert_eq(Dom.modificadores("Rhode Island Red", true, true)[Dom.CUSTO_BICADA], 0.6, "reforco: bicada custa 0.6")


func test_dom_raca_fora_da_tabela_e_neutra() -> void:
	assert_false(Dom.tem("Galo sem Dom"), "raca fora da tabela nao tem Dom")
	assert_eq(Dom.modificadores("Galo sem Dom", true)[Dom.REGEN], 1.0, "sem linha, o Dom nao mexe em nada")


func test_dom_forca_por_derrota_limitada_a_tres() -> void:
	var mods: Dictionary = Dom.modificadores("Índio Combatente", true)
	# 0.04 por derrota: 3 derrotas = +12%; a 5a derrota nao soma mais
	assert_eq(Dom.forca_com_derrotas(100, mods, 3), 112, "3 derrotas: +12%")
	assert_eq(Dom.forca_com_derrotas(100, mods, 5), 112, "5 derrotas ainda contam como 3")
	assert_eq(Dom.forca_com_derrotas(100, mods, 0), 100, "sem derrota a forca fica igual")


func test_minuto_final_comeca_com_o_fator_neutro() -> void:
	assert_eq(GeometriaRingue.fator_minuto_final(0.0, 60.0, _bal), 1.0, "no comeco da luta o raio e inteiro")
	assert_eq(GeometriaRingue.fator_minuto_final(44.9, 60.0, _bal), 1.0, "antes dos ultimos 15 s, inteiro")


func test_minuto_final_encolhe_vinte_por_cento_em_tres_segundos() -> void:
	assert_almost_eq(GeometriaRingue.fator_minuto_final(46.5, 60.0, _bal), 0.9, 0.0001, "metade dos 3 s: 90%")
	assert_almost_eq(GeometriaRingue.fator_minuto_final(63.0, 60.0, _bal), 0.8, 0.0001, "fim do encolhimento: 80%")
	assert_almost_eq(GeometriaRingue.fator_minuto_final(90.0, 60.0, _bal), 0.8, 0.0001, "depois continua em 80%")


func test_trena_decide_pelo_mais_perto_do_centro() -> void:
	assert_eq(GeometriaRingue.decide_trena(10.0, 12.0, 20.0, 40.0, _bal), 1, "diferenca 2 de tontura: A mais perto")
	assert_eq(GeometriaRingue.decide_trena(10.0, 12.0, 40.0, 20.0, _bal), -1, "B mais perto")


func test_trena_sem_decisao_com_tontura_longe_ou_distancia_igual() -> void:
	assert_eq(GeometriaRingue.decide_trena(0.0, 30.0, 20.0, 40.0, _bal), 0, "diferenca de tontura >= 5: sem trena")
	assert_eq(GeometriaRingue.decide_trena(10.0, 10.0, 20.0, 20.5, _bal), 0, "distancia empatada (< 1 px): empate")
