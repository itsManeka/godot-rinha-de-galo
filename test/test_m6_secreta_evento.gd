extends GutTest

## M6, itens 4, 5 e 6: a luta secreta, o evento como dado e o mapa depois do fim.

var _save_antes: String = ""


func before_each() -> void:
	_save_antes = Dados.caminho_save
	Dados.caminho_save = "user://test_m6_secreta.json"
	Dados._estado_inicial()


func after_each() -> void:
	DirAccess.remove_absolute(Dados.caminho_save)
	Dados.caminho_save = _save_antes
	Dados._estado_inicial()
	Global.luta_campanha = null


func _acabar(com_reliquias: bool) -> void:
	if com_reliquias:
		Dados.granja["reliquias"] = Array(LotesRegras.RELIQUIAS)
	Dados.posjogo = PosJogo.concluir(Dados.posjogo, Dados.reliquias())


func test_secreta_pede_historia_e_doze_reliquias() -> void:
	Dados.granja["reliquias"] = Array(LotesRegras.RELIQUIAS)
	assert_false(Dados.luta_secreta_aberta(), "sem o fim da historia")
	Dados.granja["reliquias"] = []
	_acabar(false)
	assert_false(Dados.luta_secreta_aberta(), "sem as reliquias")
	_acabar(true)
	assert_true(Dados.luta_secreta_aberta())


func test_vencer_poe_o_prata_no_plantel_mesmo_cheio() -> void:
	_acabar(true)
	while not Dados.plantel_cheio():
		Dados.galos.append(GaloManager.get_galo_por_raca("Malaio"))
	var antes: int = Dados.galos.size()
	Dados.registra_vitoria_pos_jogo(LutaSecreta.luta())
	Dados.registra_vitoria_pos_jogo(LutaSecreta.luta())
	assert_eq(Dados.galos.size(), antes + 1)
	assert_true(Dados.racas_do_plantel().has(LutaSecreta.RACA))
	assert_false(Dados.luta_secreta_aberta())


func test_dialogo_curto_e_truque_do_auge() -> void:
	var luta: LutaPosJogo = LutaSecreta.luta()
	assert_between(luta.falas_antes.size(), 3, 4)
	var truque: TruqueChefe.Fantasma = TruqueChefe.criar(luta.truque) as TruqueChefe.Fantasma
	assert_lt(truque.duracao_do_cansaco, TruqueChefe.Fantasma.CANSACO)


func test_evento_e_so_dado() -> void:
	var evento: EventoDef = EventoCatalogo.por_id("circuito_etapa_zero")
	assert_not_null(evento)
	assert_eq(evento.lutas.size(), 3)
	assert_eq(evento.regra_ringue, RegraRingue.AMPLIFICADORES)
	for luta: LutaDef in evento.lutas:
		assert_not_null(GaloManager.get_galo_por_raca(luta.raca), luta.raca)
	var segunda: LutaPosJogo = evento.luta(1)
	assert_eq(segunda.indice, 1)
	assert_eq(segunda.ringue, "palco")
	assert_null(evento.luta(3))


func test_janela_de_datas_do_evento() -> void:
	var evento: EventoDef = EventoDef.new()
	assert_true(evento.ativo("2030-01-01"), "sem janela, sempre")
	evento.inicio = "2027-03-01"
	evento.fim = "2027-03-31"
	assert_false(evento.ativo("2027-02-28"))
	assert_true(evento.ativo("2027-03-31"))
	assert_false(evento.ativo("2027-04-01"))


func test_evento_anda_em_ordem_e_paga_o_premio_uma_vez() -> void:
	var evento: EventoDef = EventoCatalogo.TODOS[0]
	Dados.registra_vitoria_pos_jogo(evento.luta(2))
	assert_eq(PosJogo.lutas_do_evento(Dados.posjogo, evento.id), 0, "nao pula")
	var dinheiro: float = Dados.get_dinheiro()
	for i: int in 3:
		Dados.registra_vitoria_pos_jogo(evento.luta(i))
	assert_eq(Dados.get_dinheiro(), dinheiro + evento.premio_dinheiro)
	Dados.registra_vitoria_pos_jogo(evento.luta(2))
	assert_eq(Dados.get_dinheiro(), dinheiro + evento.premio_dinheiro)
	var lido: Dictionary = PosJogo.de_dicionario(SaveUsuario.bloco(Dados.caminho_save, Dados.BLOCO_POSJOGO))
	assert_eq(PosJogo.lutas_do_evento(lido, evento.id), 3)


func test_mapa_depois_do_fim_da_os_quatro_lugares_e_o_resumo() -> void:
	for bairro: BairroDef in CampanhaDef.padrao().bairros:
		Dados.introducoes_vistas.append(bairro.id)
		for luta: LutaDef in bairro.lutas:
			Dados.lutas_vencidas.append(luta.id)
	_acabar(false)
	var tela: Control = add_child_autofree((load(Global.CENA_CAMPANHA) as PackedScene).instantiate()) as Control
	var cartao: CartaoPosJogo = tela.find_child("CartaoPosJogo", true, false) as CartaoPosJogo
	assert_not_null(cartao)
	assert_eq(cartao.botoes.size(), 4)
	assert_true(cartao.rotulo_resumo.text.begins_with("Coroas 0/7 · Álbum "))
	assert_false((tela.get("botao_lutar") as Button).visible)
	assert_not_null(tela.get_node_or_null("MarcoDoEvento"))
	var destinos: Array[String] = []
	tela.set("trocar_cena", func(cena: String) -> void: destinos.append(cena))
	for id: String in [CartaoPosJogo.FLIPERAMA, CartaoPosJogo.SINDICATO, CartaoPosJogo.EVENTO]:
		cartao.escolhido.emit(id)
	assert_eq(destinos, [Global.CENA_DEFESA, Global.CENA_ALBUM, Global.CENA_EVENTO] as Array[String])


func test_alvos_de_debug_do_pos_jogo() -> void:
	for alvo: String in ["defesa_lista", "luta_defesa_wilk", "granja_coroas", "mapa_pos_jogo", "luta_evento"]:
		assert_false(TelaDebug.decide(alvo, true).is_empty(), alvo)
	assert_true(TelaDebug.decide("luta_defesa_tigrinho", true).is_empty())
