extends GutTest

# M5, fase 8: a Torre da Fortuna como dado, o mapa, o final (oferta de um botao, creditos) e o que ele destrava.

const CREDITOS: PackedScene = preload("res://campanha/Creditos.tscn")
const NOTIFICACAO: PackedScene = preload("res://campanha/Notificacao.tscn")
const BANHO: GDScript = preload("res://granja/BanhoCena.gd")

var _estado: Dictionary = {}


func before_each() -> void:
	_estado = {
		"caminho": Dados.caminho_save, "galos": Dados.galos.duplicate(), "vencidas": Dados.lutas_vencidas.duplicate(),
		"granja": Dados.granja.duplicate(true), "posjogo": Dados.posjogo.duplicate(), "fama": Dados.fama,
		"botao": Global.oferta_unico_botao, "oferta": Global.oferta_pendente,
		"falas": Global.falas_apos_creditos, "cena": Global.cena_apos_creditos,
	}
	Dados.caminho_save = "user://test_m5_torre.json"
	Dados.galos.clear()
	Dados.galos.append(GaloManager.get_galo_por_raca(Dados.RACA_INICIAL).duplicate() as Galo)
	Dados.posjogo = {}
	Dados.lutas_vencidas = PackedStringArray()


func after_each() -> void:
	Dados.galos.clear()
	Dados.galos.append_array(_estado["galos"])
	Dados.lutas_vencidas = _estado["vencidas"]
	Dados.granja = _estado["granja"]
	Dados.posjogo = _estado["posjogo"]
	Dados.fama = _estado["fama"]
	Dados.caminho_save = _estado["caminho"]
	Global.oferta_unico_botao = _estado["botao"]
	Global.oferta_pendente = _estado["oferta"]
	Global.falas_apos_creditos = _estado["falas"]
	Global.cena_apos_creditos = _estado["cena"]
	Global.falas_pendentes = PackedStringArray()


func _torre() -> BairroDef:
	return Campanha.bairro_por_id(CampanhaDef.padrao(), "torre_tigrinho")


func test_cinco_andares_e_o_chefe_com_uma_trapaca_cada() -> void:
	var torre: BairroDef = _torre()
	assert_eq(torre.regra_ringue, RegraRingue.TORRE)
	var truques: Array[String] = []
	for luta: LutaDef in torre.lutas:
		truques.append(luta.truque)
		assert_not_null(GaloManager.get_galo_por_raca(luta.raca), luta.id)
		assert_not_null(Retratos.folha_do_adversario(luta.adversario), luta.adversario)
		assert_not_null(TruqueChefe.criar(luta.truque), luta.truque)
	assert_eq(truques, ["relogio", "cupom", "bonus", "clausula", "previsao", "tigrinho"] as Array[String])
	var chefe: LutaDef = torre.lutas.back()
	assert_true(chefe.chefe)
	assert_eq(chefe.galo_obrigatorio, Dados.RACA_INICIAL)
	assert_gt(chefe.falas_prorrogacao.size(), 5)


func test_a_torre_so_abre_depois_da_arena() -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	assert_false(Campanha.bairro_aberto(campanha, _torre(), PackedStringArray()))
	var vencidas: PackedStringArray = []
	for bairro: BairroDef in campanha.bairros:
		if bairro.id == "torre_tigrinho":
			break
		for luta: LutaDef in bairro.lutas:
			vencidas.append(luta.id)
	assert_true(Campanha.bairro_aberto(campanha, _torre(), vencidas))
	assert_eq(campanha.fim_por_enquanto.size(), 0, "nada mais chega numa atualizacao")
	assert_eq(campanha.mapa_ids.size(), campanha.mapa_pontos.size())
	assert_eq(campanha.mapa_ids[campanha.mapa_ids.size() - 1], "torre_tigrinho")


func test_cada_falante_das_fases_4_a_8_tem_busto() -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	var sem_busto: Array[String] = []
	for bairro: BairroDef in campanha.bairros:
		if int(Campanha.NUMERO_DA_FASE.get(bairro.id, 1)) < 4:
			continue
		var falas: PackedStringArray = bairro.introducao + bairro.encerramento_vitoria + bairro.falas_apos_oferta
		for luta: LutaDef in bairro.lutas:
			falas.append_array(luta.falas_antes + luta.falas_depois + luta.falas_prorrogacao)
		for bruta: String in falas:
			var quem: String = str(Campanha.fala(bruta).get("quem", ""))
			if quem != "" and quem != "NARRADOR" and Retratos.folha(quem) == null and not sem_busto.has(quem):
				sem_busto.append(quem)
	assert_eq(sem_busto, [] as Array[String])


func test_vencer_o_tigrinho_marca_o_pos_jogo_e_desperta_o_galo() -> void:
	var chefe: LutaDef = _torre().lutas.back()
	Dados.granja["reliquias"] = []
	assert_true(Dados.registra_vitoria_campanha(chefe))
	assert_true(Dados.galos[0].desperto)
	for marco: String in PosJogo.DO_FINAL:
		assert_true(bool(Dados.posjogo.get(marco, false)), marco)
	assert_false(Dados.posjogo.has(PosJogo.LUTA_SECRETA), "faltam reliquias")
	var bloco: Dictionary = SaveUsuario.bloco(Dados.caminho_save, Dados.BLOCO_POSJOGO)
	assert_eq(PosJogo.de_dicionario(bloco), Dados.posjogo)


func test_as_doze_reliquias_abrem_a_luta_secreta() -> void:
	var estado: Dictionary = PosJogo.concluir({}, Array(LotesRegras.RELIQUIAS))
	assert_true(bool(estado[PosJogo.LUTA_SECRETA]))
	assert_eq(PosJogo.de_dicionario({"historia_concluida": "sim", "outra": true}), {})


func test_a_notificacao_do_fim_tem_um_botao_so() -> void:
	Global.oferta_pendente = _torre().oferta_tigrinho
	Global.oferta_unico_botao = _torre().unico_botao
	var tela: Control = autofree(NOTIFICACAO.instantiate())
	add_child(tela)
	assert_false(tela.botao_aceitar.visible)
	assert_eq(tela.botao_recusar.text, "Desinstalar")


func test_os_creditos_seguem_para_as_falas_e_o_mapa() -> void:
	Global.falas_apos_creditos = _torre().falas_apos_creditos
	Global.cena_apos_creditos = Global.CENA_CAMPANHA
	var tela: Control = autofree(CREDITOS.instantiate())
	var destinos: Array[String] = []
	tela.trocar_cena = func(destino: String) -> void: destinos.append(destino)
	add_child(tela)
	assert_eq(tela.rotulo_titulo.text, "Super Galo Fighter Alpha Zero")
	assert_eq(tela.rotulo_autor.text, "um jogo de itsManeka")
	tela.continuar()
	assert_eq(destinos, [Global.CENA_DIALOGO] as Array[String])
	assert_eq(Global.cena_apos_falas, Global.CENA_CAMPANHA)


func test_o_banho_usa_a_arte_da_esteira() -> void:
	var cena: BanhoCena = autofree(BanhoCena.new())
	var chao: Node2D = autofree(Node2D.new())
	var frente: Control = autofree(Control.new())
	cena.montar(chao, frente)
	var galos: Array[Galo] = [Dados.galos[0]]
	cena.atualizar(galos)
	assert_eq(cena.desenho.texture, BanhoCena.VAZIO)
	galos[0].banho_dia = Dados.dia_de_hoje()
	cena.atualizar(galos)
	assert_eq(cena.desenho.texture, BanhoCena.DESCANSANDO)
	assert_eq(chao.get_child_count(), 1, "o galo ja vem no desenho")
