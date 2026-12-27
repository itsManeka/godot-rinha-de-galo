extends GutTest

# M4: o truque `continue` do Wendel (primeira saida volta ao centro mais tonto, a segunda perde), o padrao fixo do
# Galo 16 Bits e o simulador aplicando o truque.

var _visual_antes: bool = false


func before_each() -> void:
	_visual_antes = Lutador.sem_visual
	Lutador.sem_visual = true


func after_each() -> void:
	Lutador.sem_visual = _visual_antes


func _lutador(raca: String, x: float) -> Lutador:
	var lutador: Lutador = autofree(Lutador.new())
	lutador.configurar(GaloManager.get_galo_por_raca(raca), Controlador.new())
	lutador.fisica_manual = true
	lutador.centro_do_ringue = Vector2.ZERO
	lutador.position = Vector2(x, 0.0)
	return lutador


func test_primeira_saida_volta_ao_centro_mais_tonto_e_a_segunda_nao_segura() -> void:
	var truque: TruqueChefe = TruqueChefe.criar(TruqueChefe.CONTINUE)
	var chefe: Lutador = _lutador("Galo 16 Bits", 200.0)
	chefe.oponente = _lutador("Índio Combatente", -90.0)
	chefe.tontura = 40.0
	watch_signals(truque)
	assert_true(truque.segura_saida(chefe, Vector2.ZERO))
	assert_eq(chefe.position, Vector2.ZERO)
	assert_almost_eq(chefe.tontura, 40.0 + TruqueChefe.Continue.TONTURA_EXTRA, 0.01)
	assert_eq(chefe.velocidade, Vector2.ZERO)
	assert_signal_emit_count(truque, "continuou", 1)
	chefe.position = Vector2(200.0, 0.0)
	assert_false(truque.segura_saida(chefe, Vector2.ZERO), "so uma ficha")
	assert_signal_emit_count(truque, "continuou", 1)


func test_rival_em_cima_do_centro_vai_para_a_marca_de_entrada() -> void:
	var truque: TruqueChefe = TruqueChefe.criar(TruqueChefe.CONTINUE)
	var chefe: Lutador = _lutador("Galo 16 Bits", 200.0)
	var rival: Lutador = _lutador("Índio Combatente", 3.0)
	chefe.oponente = rival
	truque.segura_saida(chefe, Vector2.ZERO)
	assert_almost_eq(rival.position.x, -GeometriaRingue.DISTANCIA_ENTRADA, 0.01)


func _roda_padrao(passos: int) -> Array[String]:
	var ia: ControladorPadrao = ControladorPadrao.new(Temperamento.por_id("veloz"), NivelIA.por_numero(3))
	ia.centro_do_ringue = Vector2.ZERO
	var chefe: Lutador = _lutador("Galo 16 Bits", 30.0)
	var alvo: Lutador = _lutador("Índio Combatente", -30.0)
	chefe.controlador = ia
	chefe.oponente = alvo
	var trilha: Array[String] = []
	var ultimo: int = -1
	for i: int in passos:
		var cmd: Comando = ia.comando(chefe, alvo, 1.0 / 60.0)
		chefe.passo(cmd, 1.0 / 60.0)
		if ia.passo_atual != ultimo:
			ultimo = ia.passo_atual
			trilha.append("%d@%d" % [ultimo, i])
	return trilha


func test_padrao_fixo_avanca_bica_bica_recua_carrega_e_se_repete_igual() -> void:
	var primeira: Array[String] = _roda_padrao(900)
	assert_eq(primeira, _roda_padrao(900), "sem sorteio: a mesma luta duas vezes")
	var ordem: Array[int] = []
	for item: String in primeira:
		ordem.append(int(item.get_slice("@", 0)))
	assert_gte(ordem.size(), 10, "o ciclo roda pelo menos duas vezes")
	assert_eq(ordem.slice(0, 10), [0, 1, 2, 3, 4, 0, 1, 2, 3, 4])


func test_simulador_aplica_o_continue() -> void:
	var jogador: Galo = GaloManager.get_galo_por_raca("Índio Combatente")
	var chefe: Galo = GaloManager.get_galo_por_raca("Galo 16 Bits")
	var diferentes: int = 0
	for semente: int in 40:
		var opcoes: Dictionary = {"conexao_a": 3, "trena": true, "minuto_final": true}
		var a: Dictionary = SimuladorLuta.lutar(jogador, chefe, 3, 3, semente, null, null, "", opcoes)
		var b: Dictionary = SimuladorLuta.lutar(jogador, chefe, 3, 3, semente, null, null, TruqueChefe.CONTINUE, opcoes)
		diferentes += 1 if a.hash() != b.hash() else 0
	assert_gt(diferentes, 0, "o truque muda o resultado da medicao")
