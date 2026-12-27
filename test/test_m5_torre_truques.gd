extends GutTest

# M5, fase 8: o circulo que encolhe, as cinco trapacas, o chefe Tigrinho (cashback, prorrogacao, Despertar) e os Dons
# das racas novas.

var _visual_antes: bool = false


func before_each() -> void:
	_visual_antes = Lutador.sem_visual
	Lutador.sem_visual = true
	GeometriaRingue.definir_fator_raio(1.0)


func after_each() -> void:
	Lutador.sem_visual = _visual_antes
	GeometriaRingue.definir_fator_raio(1.0)


func _lutador(raca: String) -> Lutador:
	var galo: Lutador = autofree(Lutador.new())
	galo.configurar(GaloManager.get_galo_por_raca(raca), Controlador.new(), Balanceamento.padrao())
	galo.fisica_manual = true
	galo.centro_do_ringue = Vector2.ZERO
	return galo


# [jogador, rival com o truque]
func _par(truque: String, raca_do_rival: String = "Leghorn") -> Array[Lutador]:
	var jogador: Lutador = _lutador(Dados.RACA_INICIAL)
	var rival: Lutador = _lutador(raca_do_rival)
	jogador.oponente = rival
	rival.truque = TruqueChefe.criar(truque)
	rival.truque.preparar(rival)
	rival.oponente = jogador
	return [jogador, rival]


func test_o_circulo_encolhe_ate_o_minimo() -> void:
	assert_almost_eq(RegraRingue.encolher(1.0, 60.0), 0.75, 0.001)
	assert_almost_eq(RegraRingue.encolher(1.0, 30.0, 2.0), 0.75, 0.001)
	assert_eq(RegraRingue.encolher(1.0, 600.0), RegraRingue.TORRE_MINIMO)


func test_relogio_cupom_bonus_e_clausula() -> void:
	assert_eq(TruqueChefe.criar("relogio").tempo_da_luta(60), 45)
	assert_eq(TruqueChefe.criar("clausula").ritmo_do_encolhimento(), 2.0)
	var cupom: Array[Lutador] = _par("cupom")
	cupom[1].truque.ao_passo(cupom[1], 1.0)
	assert_eq(cupom[1].fator_folego_da_trapaca, 2.0)
	var bonus: Array[Lutador] = _par("bonus")
	watch_signals(bonus[1].truque)
	bonus[1].truque.ao_passo(bonus[1], 1.0)
	assert_eq(bonus[0].tontura, 30.0)
	assert_signal_emitted(bonus[1].truque, "avisou")


func test_o_galo_de_aluguel_chega_reforcado() -> void:
	var limpo: Lutador = _lutador("Leghorn")
	var par: Array[Lutador] = _par("relogio")
	assert_gt(par[1].forca, limpo.forca)
	assert_gt(par[1].resistencia, limpo.resistencia)


func test_a_previsao_so_pega_o_golpe_repetido() -> void:
	var par: Array[Lutador] = _par("previsao", "Marans")
	par[1].truque.ao_passo(par[1], 1.0)
	par[0].ataques_iniciados = 5
	par[0].golpes_carregados = 0
	assert_true(par[1].truque.preve(par[1], par[0], false), "so bicada: prevista")
	assert_false(par[1].truque.preve(par[1], par[0], true), "o carregado surpreende")


func test_o_tigrinho_reveza_as_trapacas_e_prorroga() -> void:
	var par: Array[Lutador] = _par("tigrinho", "Gato da Sorte")
	var tigrinho: TruqueChefe.Tigrinho = par[1].truque as TruqueChefe.Tigrinho
	watch_signals(tigrinho)
	tigrinho.ao_passo(par[1], 0.1)
	assert_signal_emitted_with_parameters(tigrinho, "cortou_o_relogio", [15])
	tigrinho.ao_passo(par[1], 9.0)
	assert_eq(par[1].fator_folego_da_trapaca, 2.0, "cupom")
	tigrinho.ao_passo(par[1], 9.0)
	assert_eq(par[1].fator_folego_da_trapaca, 1.0, "o cupom sai quando entra o bonus")
	assert_eq(par[0].tontura, 30.0)
	tigrinho.ao_passo(par[1], 30.0)
	assert_signal_emitted(tigrinho, "prorrogou")
	assert_true(tigrinho.pede_despertar())


func test_cashback_segura_a_saida_ate_o_despertar() -> void:
	var par: Array[Lutador] = _par("tigrinho", "Gato da Sorte")
	par[1].position = Vector2(400.0, 0.0)
	assert_true(par[1].truque.segura_saida(par[1], Vector2.ZERO))
	assert_eq(par[1].position, Vector2.ZERO)
	assert_true(par[1].truque.acabou_o_tempo(par[1]), "a casa prorroga")
	par[1].truque.despertar(par[1])
	assert_false(par[1].truque.segura_saida(par[1], Vector2.ZERO))
	assert_false(par[1].truque.acabou_o_tempo(par[1]))
	assert_eq(par[1].truque.modelo(par[1]), TruqueChefe.Tigrinho.MODELO_ERRO)
	assert_true(ResourceLoader.exists(TruqueChefe.Tigrinho.MODELO_ERRO))


func test_o_despertar_leva_a_conexao_ao_5() -> void:
	var galo: Lutador = _lutador(Dados.RACA_INICIAL)
	var forca: int = galo.forca
	galo.tontura = 60.0
	galo.canto_usado = true
	galo.despertar()
	assert_eq(galo.conexao_nivel, Conexao.NIVEL_DESPERTAR)
	assert_true(galo.garra_ativa)
	assert_eq(galo.garra, Canto.GARRA_MAXIMA)
	assert_false(galo.canto_usado)
	assert_eq(galo.tontura, 0.0)
	assert_gt(galo.forca, forca)
	var depois: int = galo.forca
	galo.despertar()
	assert_eq(galo.forca, depois, "uma vez so")


func test_dons_das_racas_novas() -> void:
	var australorp: Lutador = _lutador("Australorp")
	australorp.aplicar_conexao(2, true, false)
	assert_gt(australorp.folego_teto, australorp.bal.folego_max)
	var marans: Lutador = _lutador("Marans")
	marans.aplicar_conexao(3, true, true)
	assert_eq(marans.garra, 25.0)
	var wyandotte: Lutador = _lutador("Wyandotte")
	wyandotte.aplicar_conexao(2, true, false)
	wyandotte.estado = Lutador.Estado.ATORDOADO
	wyandotte.position = Vector2(GeometriaRingue.raio_colisao() + 2.0, 0.0)
	wyandotte._parar_na_borda()
	assert_lt(wyandotte.position.length(), GeometriaRingue.raio_colisao())
	wyandotte.position = Vector2(GeometriaRingue.raio_colisao() + 2.0, 0.0)
	wyandotte._parar_na_borda()
	assert_gt(wyandotte.position.length(), GeometriaRingue.raio_colisao(), "so uma vez por luta")


func test_o_simulador_joga_a_luta_do_chefe_ate_o_fim() -> void:
	var resumo: Dictionary = SimuladorLuta.serie(
		GaloManager.get_galo_por_raca(Dados.RACA_INICIAL), GaloManager.get_galo_por_raca("Gato da Sorte"), 3, 4, 4, 7,
		null, "tigrinho", {"conexao_a": 4, "regra": RegraRingue.TORRE}
	)
	assert_eq(int(resumo["vitorias_a"]) + int(resumo["vitorias_b"]) + int(resumo["empates"]), 4)
	assert_eq(GeometriaRingue.fator_raio(), 1.0, "o simulador devolve o ringue inteiro")
