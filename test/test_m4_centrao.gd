extends GutTest

# M4: o Centrao jogavel depois da Vila (transicao, virada, encerramento), o lag do Viniboy, o rival comum com Canto
# ponta a ponta e os provisorios de fundo e ringue.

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
	return Campanha.bairro_por_id(CampanhaDef.padrao(), "centrao")


## Ids das lutas de todas as fases ate `ate` (inclusive).
func _feitas_ate(ate: String) -> PackedStringArray:
	var feitas: PackedStringArray = []
	for bairro: BairroDef in CampanhaDef.padrao().bairros:
		for luta: LutaDef in bairro.lutas:
			feitas.append(luta.id)
		if bairro.id == ate:
			break
	return feitas


func _luta(id: String) -> LutaDef:
	for luta: LutaDef in _centrao().lutas:
		if luta.id == id:
			return luta
	return null


func test_a_campanha_jogavel_vai_ate_o_centrao() -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	assert_false(_centrao().em_producao)
	assert_eq(campanha.bairros[campanha.bairros.size() - 1].id, "centrao")
	assert_eq(campanha.bairros_em_producao.size(), 0)
	for bairro: BairroDef in campanha.bairros:
		assert_false(bairro.em_producao, bairro.id)
	assert_eq(Campanha.proxima_luta(campanha, _feitas_ate("vila_pintinho")).id, "centrao_camelo")
	assert_null(Campanha.proxima_luta(campanha, _feitas_ate("centrao")), "nada jogavel depois do Centrao")
	assert_eq(campanha.mapa_ids[3], "centrao", "o ponto do mapa ja tem fase")


func test_da_vila_para_o_centrao_vem_a_classe_gama_e_a_introducao() -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	var vila: BairroDef = Campanha.bairro_por_id(campanha, "vila_pintinho")
	var wendel: LutaDef = Campanha.luta_por_id(campanha, "vila_wendel")
	var feitas: PackedStringArray = _feitas_ate("vila_pintinho")
	assert_eq(Classe.do_progresso(campanha, feitas, feitas, PackedStringArray()), Classe.GAMA)
	var roteiro: Dictionary = Campanha.roteiro_apos_luta(campanha, wendel, true, true, feitas, PackedStringArray(), false)
	assert_eq(roteiro["intro"], "centrao")
	var falas: PackedStringArray = roteiro["falas"]
	assert_true(falas.has(vila.encerramento_vitoria[0]))
	assert_true(falas.has(Campanha.DIRETIVA_FUNDO + "centrao"), "a introducao troca o lugar")
	assert_true(falas.has(_centrao().introducao[0]))
	assert_false(falas.has(campanha.fim_por_enquanto[0]), "a campanha continua")


func test_a_virada_do_viniboy_racha_a_conexao_antes_do_ruan_e_o_fim_vem_depois_dele() -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	var ids: PackedStringArray = []
	for luta: LutaDef in _centrao().lutas:
		ids.append(luta.id)
	assert_eq(ids.find("centrao_ruan"), ids.find("centrao_viniboy") + 1, "o Ruan e a luta logo depois da virada")
	var antes: PackedStringArray = _feitas_ate("vila_pintinho")
	antes.append_array(ids.slice(0, ids.find("centrao_viniboy")))
	assert_false(Campanha.conexao_rachada(campanha, antes), "antes de vencer o Viniboy o Canto vale")
	var com_virada: PackedStringArray = antes.duplicate()
	com_virada.append("centrao_viniboy")
	assert_true(Campanha.conexao_rachada(campanha, com_virada))
	var viniboy: Dictionary = Campanha.roteiro_apos_luta(
		campanha, _luta("centrao_viniboy"), true, true, com_virada, PackedStringArray(["centrao"]), true
	)
	assert_true((viniboy["falas"] as PackedStringArray).has("O Galo olha o telão. Depois olha você."))
	assert_false((viniboy["falas"] as PackedStringArray).has(campanha.fim_por_enquanto[0]), "falta o Ruan")
	assert_eq(_luta("centrao_viniboy").premio_ovo, "chefe:e-Galo")
	assert_true(Ovos.valido(_luta("centrao_viniboy").premio_ovo))
	var feitas: PackedStringArray = _feitas_ate("centrao")
	for venceu: bool in [true, false]:
		var roteiro: Dictionary = Campanha.roteiro_apos_luta(
			campanha, _luta("centrao_ruan"), venceu, true, feitas, PackedStringArray(["centrao"]), true
		)
		var falas: PackedStringArray = roteiro["falas"]
		var encerramento: PackedStringArray = (
			_centrao().encerramento_vitoria if venceu else _centrao().encerramento_derrota
		)
		assert_true(falas.has(encerramento[encerramento.size() - 1]), "encerramento (venceu=%s)" % venceu)
		assert_true(falas.has(campanha.fim_por_enquanto[0]), "fim por enquanto")
	assert_string_contains(campanha.fim_por_enquanto[0], "Estrada Velha")


func test_fundo_do_centrao_usa_o_arquivo_se_existir_e_senao_o_provisorio() -> void:
	var proprio: String = "res://assets/campanha/fundo_centrao.png"
	var tem: Callable = func(_caminho: String) -> bool: return true
	assert_eq(Campanha.caminho_do_fundo("centrao", tem), proprio)
	var nao_tem: Callable = func(caminho: String) -> bool: return caminho != proprio and caminho.contains("fundo_")
	assert_eq(Campanha.caminho_do_fundo("centrao", nao_tem), "res://assets/campanha/fundo_rua_noite.png")
	assert_true(ResourceLoader.exists(Campanha.caminho_do_fundo(_centrao().fundo)))


func test_ringue_da_praca_usa_a_arte_se_existir_e_senao_o_padrao() -> void:
	assert_eq(_centrao().ringue, "praca")
	var tem: Callable = func(_caminho: String) -> bool: return true
	var nao_tem: Callable = func(_caminho: String) -> bool: return false
	assert_false(ArteRingue.e_padrao("praca", tem))
	assert_true(ArteRingue.e_padrao("praca", nao_tem))
	assert_false(ArteRingue.e_padrao("praca"), "a arte da praca chegou")
	assert_eq(ArteRingue.circulo("praca").resource_path, "res://assets/ringue/ringue_praca.png")
	assert_eq(ArteRingue.chao("praca").resource_path, "res://assets/luta480/chao_praca.png")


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
