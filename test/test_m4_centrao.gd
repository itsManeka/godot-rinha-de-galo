extends GutTest

# M4: os dados do Centrao (em producao) nao entram na campanha jogavel; o lag do Viniboy; o rival comum com Canto
# ponta a ponta.

var _visual_antes: bool = false
var _antes: Dictionary = {}


func before_each() -> void:
	_visual_antes = Lutador.sem_visual
	_antes = {
		"tipo": Global.get_tipo_luta_iniciado(), "luta": Global.luta_campanha, "sel": Global.get_galo_selecionado(),
		"inimigo": Global.get_galo_inimigo(), "nivel": Global.nivel_ia,
	}


func after_each() -> void:
	Lutador.sem_visual = _visual_antes
	Global.set_tipo_luta_iniciado(_antes["tipo"])
	Global.luta_campanha = _antes["luta"]
	Global.set_galo_selecionado(_antes["sel"])
	Global.set_galo_inimigo(_antes["inimigo"])
	Global.nivel_ia = _antes["nivel"]


func _centrao() -> BairroDef:
	return CampanhaDef.padrao().bairros_em_producao[0]


func _luta(id: String) -> LutaDef:
	for luta: LutaDef in _centrao().lutas:
		if luta.id == id:
			return luta
	return null


func test_com_o_centrao_em_producao_a_campanha_jogavel_termina_na_fase_3() -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	assert_true(_centrao().em_producao)
	assert_eq(campanha.bairros[campanha.bairros.size() - 1].id, "vila_pintinho")
	var feitas: PackedStringArray = []
	for bairro: BairroDef in campanha.bairros:
		assert_false(bairro.em_producao, bairro.id)
		for luta: LutaDef in bairro.lutas:
			feitas.append(luta.id)
	assert_null(Campanha.proxima_luta(campanha, feitas), "nada jogavel depois da Vila")


func test_dados_do_centrao() -> void:
	var centrao: BairroDef = _centrao()
	assert_eq(centrao.regra_ringue, RegraRingue.TORCIDA)
	assert_eq(centrao.lutas.size(), 7)
	for luta: LutaDef in centrao.lutas:
		assert_between(luta.cache, 60.0, 100.0, luta.id)
		assert_true(luta.rival_com_canto, luta.id)
	assert_eq(_luta("centrao_viniboy").galo_obrigatorio, Dados.RACA_INICIAL)
	assert_eq(_luta("centrao_viniboy").truque, TruqueChefe.LAG)
	assert_eq(_luta("centrao_ruan").galo_obrigatorio, Dados.RACA_INICIAL)


func test_lag_avisa_some_e_reaparece_adiante_sem_sair_do_ringue() -> void:
	Lutador.sem_visual = true
	var truque: TruqueChefe = TruqueChefe.criar(TruqueChefe.LAG)
	assert_eq(truque.torcida_inicial(), -ApoioDaTorcida.PEDACOS)
	var chefe: Lutador = autofree(Lutador.new())
	chefe.configurar(GaloManager.get_galo_por_raca("e-Galo"), Controlador.new())
	chefe.fisica_manual = true
	chefe.centro_do_ringue = Vector2.ZERO
	chefe.rotation = 0.0
	watch_signals(truque)
	var passos: int = 0
	while not truque.atravessa(chefe) and passos < 600:
		truque.ao_passo(chefe, 1.0 / 60.0)
		passos += 1
	assert_signal_emit_count(truque, "avisou", 1, "avisa antes de sumir")
	assert_almost_eq(float(passos) / 60.0, TruqueChefe.Lag.PERIODO, 0.1)
	assert_eq(truque.opacidade(chefe), 0.0)
	while truque.atravessa(chefe):
		truque.ao_passo(chefe, 1.0 / 60.0)
	assert_almost_eq(chefe.position.x, TruqueChefe.Lag.PASSO_ADIANTE, 0.01)
	assert_eq(truque.opacidade(chefe), 1.0)
	# Na borda nao atravessa a corda
	var borda: float = GeometriaRingue.raio_colisao() - Lutador.FOLGA_DA_BORDA
	chefe.position = Vector2(borda, 0.0)
	var lag: TruqueChefe.Lag = truque as TruqueChefe.Lag
	lag.sumido = 0.01
	lag.ao_passo(chefe, 1.0 / 60.0)
	assert_almost_eq(chefe.position.x, borda, 0.01)


func test_simulador_aplica_o_lag_com_a_torcida() -> void:
	var a: Galo = GaloManager.get_galo_por_raca("Índio Combatente")
	var b: Galo = GaloManager.get_galo_por_raca("e-Galo")
	var opcoes: Dictionary = {"conexao_a": 3, "regra": RegraRingue.TORCIDA}
	var diferentes: int = 0
	for semente: int in 20:
		var sem: Dictionary = SimuladorLuta.lutar(a, b, 3, 3, semente, null, null, "", opcoes)
		var com: Dictionary = SimuladorLuta.lutar(a, b, 3, 3, semente, null, null, TruqueChefe.LAG, opcoes)
		diferentes += 1 if sem.hash() != com.hash() else 0
	assert_gt(diferentes, 0)


func test_rival_comum_com_canto_usa_o_canto_e_o_cartao_diz_so_o_nome() -> void:
	var luta: LutaDef = _luta("centrao_mototaxi")
	assert_eq(luta.truque, "", "rival comum")
	Global.set_galo_selecionado(GaloManager.get_galo_por_raca("Índio Combatente"))
	Global.prepara_luta_campanha(luta)
	var ringue: Ringue = (load("res://Ringue.tscn") as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	ringue.jogador.set_physics_process(false)
	ringue.inimigo.set_physics_process(false)
	var rival: Inimigo = ringue.inimigo
	assert_true(rival.garra_ativa, "Canto liberado pela LutaDef")
	rival.garra = Canto.GARRA_MAXIMA
	ringue.jogador.position = rival.position - Vector2(20.0, 0.0)
	var comando: Comando = rival.controlador.comando(rival, ringue.jogador, 1.0 / 60.0)
	assert_true(comando.canto, "a IA usa o Canto")
	rival.passo(comando, 1.0 / 60.0)
	assert_true(rival.canto_usado)
	var nome: String = Canto.nome(rival.canto_do_temperamento()).to_upper() + "!"
	var textos: PackedStringArray = []
	for no: Node in ringue.cartao.find_children("*", "Label", true, false):
		textos.append((no as Label).text)
	assert_true(textos.has(nome), "cartao com o nome do Canto: %s" % str(textos))


func test_simulador_usa_o_canto_do_rival() -> void:
	var a: Galo = GaloManager.get_galo_por_raca("Índio Combatente")
	var b: Galo = GaloManager.get_galo_por_raca("Leghorn")
	var usou: int = 0
	for semente: int in 40:
		var r: Dictionary = SimuladorLuta.lutar(
			a, b, 2, 3, semente, null, null, "", {"conexao_b": 4, "canto_b": true}
		)
		usou += 1 if bool(r["canto_b"]) else 0
	assert_gt(usou, 0)
