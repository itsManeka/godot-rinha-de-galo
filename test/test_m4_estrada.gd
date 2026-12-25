extends GutTest

# M4: a Estrada Velha jogavel depois do Centrao (racas, Doms, ringue no escuro, truque do Wilk, reparo, ninhal).

const RACAS: PackedStringArray = ["Gigante Negro de Jersey", "Barbuda", "Sumatra", "Onagadori", "Ayam Cemani"]

var _visual_antes: bool = false
var _estado: Dictionary = {}


func before_each() -> void:
	_visual_antes = Lutador.sem_visual
	Lutador.sem_visual = true
	_estado = {
		"caminho": Dados.caminho_save, "dinheiro": Dados.dinheiro, "ovos": Dados.ovos.duplicate(),
		"vencidas": Dados.lutas_vencidas.duplicate(),
	}
	Dados.caminho_save = "user://test_m4_estrada.json"


func after_each() -> void:
	Lutador.sem_visual = _visual_antes
	Dados.dinheiro = _estado["dinheiro"]
	Dados.ovos = _estado["ovos"]
	Dados.lutas_vencidas = _estado["vencidas"]
	Dados.caminho_save = _estado["caminho"]


func _estrada() -> BairroDef:
	return Campanha.bairro_por_id(CampanhaDef.padrao(), "estrada_velha")


func _feitas_ate(ate: String) -> PackedStringArray:
	var feitas: PackedStringArray = []
	for bairro: BairroDef in CampanhaDef.padrao().bairros:
		for luta: LutaDef in bairro.lutas:
			feitas.append(luta.id)
		if bairro.id == ate:
			break
	return feitas


func _lutador(raca: String, nivel: int = Conexao.NIVEL_GARRA) -> Lutador:
	var galo: Lutador = autofree(Lutador.new())
	galo.configurar(GaloManager.get_galo_por_raca(raca), Controlador.new(), Balanceamento.padrao())
	galo.aplicar_conexao(nivel, true, false)
	galo.fisica_manual = true
	return galo


func _par(a: String, b: String) -> Array[Lutador]:
	var um: Lutador = _lutador(a)
	var outro: Lutador = _lutador(b)
	um.oponente = outro
	outro.oponente = um
	um.position = Vector2(100, 100)
	outro.position = Vector2(120, 100)
	return [um, outro]


func test_as_cinco_racas_tem_dom_arte_e_porte() -> void:
	for raca: String in RACAS:
		var galo: Galo = GaloManager.get_galo_por_raca(raca)
		assert_not_null(galo, raca)
		assert_true(Familias.valida(galo.familia), raca)
		assert_false(Dom.nome(raca).is_empty(), raca)
		assert_not_null(RecorteFolha.retrato_composicao(raca), "retrato de " + raca)
		assert_not_null(RecorteFolha.icone_composicao(raca), "icone de " + raca)
		assert_true(ResourceLoader.exists(galo.modelo), "modelo de " + raca)


func test_o_desenho_das_caudas_longas_recua_na_direcao_em_que_o_galo_olha() -> void:
	var visual: GaloVisual = autofree(GaloVisual.new())
	visual.deslocamento = 10.0
	visual.tamanho = 1.0
	assert_almost_eq(visual.recuo().length(), 10.0, 0.5, "de lado o recuo e inteiro")
	visual.deslocamento = 0.0
	assert_eq(visual.recuo(), Vector2.ZERO)
	assert_gt(GaloManager.get_galo_por_raca("Sumatra").deslocamento_sprite, 0.0)
	assert_eq(GaloManager.get_galo_por_raca("Barbuda").deslocamento_sprite, 0.0)


func test_colo_quem_encosta_no_gigante_anda_mais_devagar() -> void:
	var par: Array[Lutador] = _par("Leghorn", "Gigante Negro de Jersey")
	assert_lt(par[0]._fator_do_colo(), 1.0)
	par[1].position = Vector2(300, 100)
	assert_eq(par[0]._fator_do_colo(), 1.0, "longe, nada muda")


func test_elevador_a_esquiva_do_sumatra_dura_mais() -> void:
	var sumatra: Lutador = _lutador("Sumatra")
	assert_gt(sumatra.valor_do_dom(Dom.ESQUIVA_LONGA), 1.0)


func test_tapete_quem_leva_o_golpe_do_onagadori_freia_menos() -> void:
	var par: Array[Lutador] = _par("Onagadori", "Leghorn")
	assert_gt(par[0].valor_do_dom(Dom.ALCANCE), 1.0)
	par[1].receber_golpe(par[0], 1.0, 10.0)
	assert_lt(par[1]._freio_do_golpe, 1.0)


func test_breu_depois_de_esquivar_o_cemani_some_e_o_rival_perde_a_mira() -> void:
	var par: Array[Lutador] = _par("Ayam Cemani", "Leghorn")
	var cmd: Comando = Comando.new()
	cmd.esquivar = true
	cmd.direcao = Vector2.LEFT
	par[0].passo(cmd, 1.0 / 60.0)
	assert_lt(par[0].opacidade(), 1.0)
	assert_true(par[1].sem_mira())


func test_escuro_so_quem_esta_fora_da_luz_fica_na_sombra() -> void:
	var raio: float = GeometriaRingue.RAIO_COLISAO
	assert_false(RegraRingue.na_sombra(RegraRingue.ESCURO, raio * 0.4, raio))
	assert_true(RegraRingue.na_sombra(RegraRingue.ESCURO, raio * 0.9, raio))
	assert_false(RegraRingue.na_sombra(RegraRingue.MATO, raio * 0.9, raio))
	assert_eq(RegraRingue.opacidade(RegraRingue.ESCURO, raio * 0.9, raio), 1.0, "o galo preto continua desenhado")


func test_escuro_fora_da_luz_a_placa_nao_mostra_a_tontura() -> void:
	var galo: Lutador = _lutador("Leghorn")
	galo.tontura = galo.bal.tontura_perigo + 10.0
	assert_eq(galo.clipe_do_estado(), Lutador.CLIPE_TONTO)
	galo.na_sombra = true
	assert_true(galo.tontura_oculta())
	assert_eq(galo.clipe_do_estado(), Lutador.CLIPE_PARADO, "a cara de tonto tambem some")
	var placa: PlacaLutador = autofree(PlacaLutador.new(true))
	placa.mostrar_tontura_oculta()
	assert_eq(placa.numero.text, PlacaLutador.TEXTO_OCULTA)


func test_sem_cabeca_esconde_a_tontura_sempre_e_troca_de_jeito() -> void:
	var truque: TruqueChefe = TruqueChefe.criar(TruqueChefe.SEM_CABECA)
	var galo: Lutador = _lutador("Galo-sem-cabeça")
	galo.truque = truque
	truque.preparar(galo)
	assert_true(galo.tontura_oculta())
	var avisos: Array[String] = []
	truque.avisou.connect(func(texto: String) -> void: avisos.append(texto))
	for i: int in 200:
		truque.ao_passo(galo, 1.0 / 60.0)
	assert_eq(avisos.size(), 1, "um aviso so")
	var controlador: ControladorIA = truque.criar_controlador(Temperamento.por_id(""), NivelIA.por_numero(2))
	assert_true(controlador is ControladorSemCabeca)


func test_simulador_e_deterministico_com_o_truque_e_o_escuro() -> void:
	var opcoes: Dictionary = {"regra": RegraRingue.ESCURO}
	var resultados: Array[String] = []
	for i: int in 2:
		var resumo: Dictionary = SimuladorLuta.serie(
			GaloManager.get_galo_por_raca("Índio Combatente"), GaloManager.get_galo_por_raca("Galo-sem-cabeça"), 3, 3, 4, 7,
			null, TruqueChefe.SEM_CABECA, opcoes
		)
		resultados.append(str(resumo))
	assert_eq(resultados[0], resultados[1])


func test_a_estrada_vem_depois_do_centrao_com_classe_beta_no_fim() -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	assert_eq(Campanha.bairro_seguinte(campanha, Campanha.bairro_por_id(campanha, "centrao")).id, "estrada_velha")
	assert_eq(Campanha.proxima_luta(campanha, _feitas_ate("centrao")).id, "estrada_caminhoneiro")
	assert_eq(Campanha.proxima_luta(campanha, _feitas_ate("estrada_velha")).id, "baixada_fa")
	assert_eq(_estrada().regra_ringue, RegraRingue.ESCURO)
	assert_eq(_estrada().ringue, "encruzilhada")
	assert_false(ArteRingue.e_padrao("encruzilhada"))
	var feitas: PackedStringArray = _feitas_ate("estrada_velha")
	assert_eq(Classe.do_progresso(campanha, feitas, feitas, PackedStringArray()), Classe.BETA)
	assert_eq(campanha.fim_por_enquanto.size(), 0, "a historia esta completa")


func test_dados_das_lutas_da_estrada() -> void:
	var lutas: Array[LutaDef] = _estrada().lutas
	assert_eq(lutas.size(), 6)
	for i: int in 5:
		assert_eq(lutas[i].raca, RACAS[i])
		assert_between(lutas[i].cache, 120.0, 200.0)
		assert_true(lutas[i].rival_com_canto and lutas[i].rival_com_dom, lutas[i].id)
	var wilk: LutaDef = lutas[5]
	assert_true(wilk.chefe)
	assert_eq(wilk.truque, TruqueChefe.SEM_CABECA)
	assert_eq(wilk.galo_obrigatorio, "Índio Combatente")
	assert_eq(wilk.premio_ovo, "chefe:Galo-sem-cabeça")


func test_o_reparo_refaz_a_conexao_e_o_encerramento_mostra_a_ficha() -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	var antes: PackedStringArray = _feitas_ate("centrao")
	assert_true(Campanha.conexao_rachada(campanha, antes))
	assert_false(Campanha.conexao_reparada(campanha, antes))
	var depois: PackedStringArray = _feitas_ate("estrada_velha")
	assert_false(Campanha.conexao_rachada(campanha, depois))
	assert_true(Campanha.conexao_reparada(campanha, depois))
	var enc: PackedStringArray = _estrada().encerramento_vitoria
	assert_true(enc.has(Campanha.DIRETIVA_FICHA + "vinculo"))
	assert_true(enc.has(Campanha.DIRETIVA_FICHA + "beta"))


func test_o_cartao_do_vinculo_monta_o_remendo() -> void:
	var cartao: FichaVinculo = FichaVinculo.new()
	add_child_autofree(cartao)
	assert_not_null(cartao.remendo)
	assert_eq(cartao.remendo.default_color, FichaVinculo.COR_OURO)


func test_o_ninhal_vende_o_ovo_uma_vez_e_cobra() -> void:
	Dados.dinheiro = 1000.0
	Dados.ovos = PackedStringArray()
	var raca: String = "Sumatra"
	if Dados.racas_garantidas().has(raca):
		pending("plantel do teste ja tem a raca")
		return
	assert_eq(Dados.compra_ovo_ninhal(raca, 300.0), "")
	assert_eq(Dados.dinheiro, 700.0)
	assert_eq(Ovos.raca_que_nasce(Dados.ovos[0], PackedStringArray()), raca)
	assert_eq(Dados.compra_ovo_ninhal(raca, 300.0), BancaRegras.MOTIVO_SEM_OVO, "nao repete")
	Dados.dinheiro = 10.0
	assert_eq(Dados.compra_ovo_ninhal("Barbuda", 300.0), BancaRegras.MOTIVO_DINHEIRO)


func test_a_banca_passa_a_oferecer_as_racas_na_fase_5() -> void:
	var antes: PackedStringArray = BancaRegras.racas_da_historia(4, PackedStringArray())
	var depois: PackedStringArray = BancaRegras.racas_da_historia(5, PackedStringArray())
	for raca: String in RACAS:
		assert_false(antes.has(raca), raca)
		assert_true(depois.has(raca), raca)
