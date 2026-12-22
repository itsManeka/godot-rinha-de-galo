extends GutTest

# PagamentoLuta (ADR 0013: o jogador nunca aposta). Vitoria paga cache mais a gorjeta da torcida (fracao do pote por
# feito de estilo), empate so o cache de empate, derrota nada. Esperados sao literais do balanceamento (30, 10, 5000),
# independentes do .tres.

const POTE: float = 100.0


func _bal() -> Balanceamento:
	return Balanceamento.padrao()


func _paga(resultado: Variant, pote: float, feitos: Dictionary) -> Dictionary:
	return PagamentoLuta.luta_de_rua(resultado, pote, feitos, _bal())


func test_C77_vitoria_sem_feitos_paga_cache_30_mais_10_por_cento_do_pote() -> void:
	var p: Dictionary = _paga(Global.resultado.GANHOU, POTE, {"duracao": 50.0})
	assert_eq(p["cache"], 30.0, "cache da vitoria")
	assert_almost_eq(float(p["gorjeta"]), 10.0, 0.0001, "gorjeta base = 10% do pote")
	assert_almost_eq(float(p["total"]), 40.0, 0.0001, "total = cache + gorjeta")


func test_C78_empate_paga_so_o_cache_de_10() -> void:
	var p: Dictionary = _paga(Global.resultado.EMPATE, POTE, {"duracao": 5.0, "virada": true, "pesados": 3})
	assert_eq(p, {"cache": 10.0, "gorjeta": 0.0, "total": 10.0}, "empate sem gorjeta, mesmo com feitos")


func test_C79_derrota_paga_zero() -> void:
	for pote: float in [100.0, 87.35]:
		var p: Dictionary = _paga(Global.resultado.PERDEU, pote, {"duracao": 5.0, "esquivas": 4})
		assert_eq(p, {"cache": 0.0, "gorjeta": 0.0, "total": 0.0}, "derrota com pote %s paga 0" % str(pote))


func test_C80_rei_dos_galos_paga_5000() -> void:
	assert_eq(PagamentoLuta.rei_dos_galos(_bal()), 5000.0, "Rei dos Galos paga 5000")


func test_C81_gorjeta_soma_os_feitos_sobre_o_pote_nao_redondo() -> void:
	# 0,10 base + 0,15 rapida + 0,15 virada + 2 x 0,03 + 3 x 0,02 = 0,52
	var feitos: Dictionary = {"duracao": 10.0, "virada": true, "pesados": 2, "esquivas": 3}
	var p: Dictionary = _paga(Global.resultado.GANHOU, 87.35, feitos)
	assert_almost_eq(float(p["gorjeta"]), 87.35 * 0.52, 0.0001, "gorjeta = pote x fracao dos feitos")
	assert_almost_eq(float(p["total"]), 30.0 + 87.35 * 0.52, 0.0001, "total com gorjeta")


func test_vitoria_paga_gorjeta_sem_o_chamador_informar_vitoria_e_sem_mudar_os_feitos() -> void:
	var feitos: Dictionary = {"vitoria": false, "duracao": 50.0}
	var p: Dictionary = _paga(Global.resultado.GANHOU, POTE, feitos)
	assert_almost_eq(float(p["gorjeta"]), 10.0, 0.0001, "o resultado manda: GANHOU paga gorjeta")
	assert_eq(feitos, {"vitoria": false, "duracao": 50.0}, "o dicionario do chamador nao e alterado")


func test_vitoria_com_pote_zero_paga_so_o_cache() -> void:
	var p: Dictionary = _paga(Global.resultado.GANHOU, 0.0, {})
	assert_eq(p, {"cache": 30.0, "gorjeta": 0.0, "total": 30.0}, "sem pote nao ha gorjeta")


func test_feitos_em_texto_lista_cada_feito_premiado_na_ordem() -> void:
	var feitos: Dictionary = {"vitoria": true, "duracao": 12.0, "virada": true, "pesados": 2, "esquivas": 1}
	assert_eq(
		PagamentoLuta.feitos_em_texto(feitos, _bal()),
		PackedStringArray(["vitória relâmpago", "virada", "2 golpe(s) carregado(s)", "1 esquiva(s)"]),
		"os quatro feitos"
	)


func test_feitos_em_texto_no_limite_do_tempo_e_vazio_sem_feito_ou_sem_vitoria() -> void:
	assert_eq(PagamentoLuta.feitos_em_texto({"vitoria": true, "duracao": 20.0}, _bal()), PackedStringArray(["vitória relâmpago"]), "20 s ainda e relampago")
	assert_eq(PagamentoLuta.feitos_em_texto({"vitoria": true, "duracao": 20.1}, _bal()).size(), 0, "acima de 20 s nao")
	assert_eq(PagamentoLuta.feitos_em_texto({"vitoria": true}, _bal()).size(), 0, "sem duracao nao ha relampago")
	assert_eq(PagamentoLuta.feitos_em_texto({"vitoria": false, "duracao": 1.0, "virada": true, "pesados": 5}, _bal()).size(), 0, "sem vitoria nada")
	assert_eq(PagamentoLuta.feitos_em_texto({}, _bal()).size(), 0, "dicionario vazio")
