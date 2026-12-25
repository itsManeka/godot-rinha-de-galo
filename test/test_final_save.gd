extends GutTest

## Fechamento: save antigo carrega sem perder nada, e um save zerado chega ao fim de tudo (campanha e pos-jogo) pelas
## regras, marcando cada luta como vencida na ordem (sem simular a luta).

const CAMINHO: String = "user://test_final_save.json"

var _save_antes: String = ""


func before_each() -> void:
	_save_antes = Dados.caminho_save
	Dados.caminho_save = CAMINHO
	DirAccess.remove_absolute(CAMINHO)
	Dados._estado_inicial()


func after_each() -> void:
	DirAccess.remove_absolute(CAMINHO)
	Dados.caminho_save = _save_antes
	Dados._estado_inicial()


func _escreve(conteudo: Dictionary) -> void:
	var arquivo: FileAccess = FileAccess.open(CAMINHO, FileAccess.WRITE)
	arquivo.store_string(JSON.stringify(conteudo))
	arquivo.close()


## Galo como os primeiros saves gravavam: so raca e os tres atributos.
func _galo_antigo(raca: String, forca: int) -> Dictionary:
	return {"raca": raca, "forca": forca, "velocidade_maxima": 81, "resistencia": 33}


## Save sem cansaco, treino, banho, torneio, pos-jogo (coroas, eventos) nem Conexao.
func _save_antigo(campanha_bloco: Dictionary) -> Dictionary:
	return {
		"versao": 1, "dinheiro": 777.5, "racao": 3,
		"galos": [_galo_antigo("Índio Combatente", 123), _galo_antigo("Brahma", 111)],
		"campanha": campanha_bloco,
		"granja": {"niveis": {"poleiro": 2, "milharal": 1, "paiol": 1, "banca": 1}, "milho": 9.0},
	}


func _confere_o_que_o_antigo_tinha() -> void:
	assert_eq(Dados.dinheiro, 777.5)
	assert_eq(Dados.qtd_racao_especial, 3)
	assert_eq(Array(Dados.racas_do_plantel()), ["Índio Combatente", "Brahma"])
	assert_eq(Dados.galos[0].forca, 123)
	assert_eq(Dados.galos[1].forca, 111)
	assert_eq(int(Dados.granja["niveis"]["poleiro"]), 2)
	assert_eq(float(Dados.granja["milho"]), 9.0)
	for galo: Galo in Dados.galos:
		assert_eq(galo.cansaco, 0)
		assert_eq(galo.treino_forca, 0)
		assert_false(galo.no_banho())
	assert_eq(Dados.torneio, {})
	assert_false(Dados.pos_jogo_aberto())
	assert_eq(Array(Dados.coroas()), [])


func test_save_antigo_com_bloco_de_campanha_v2_nao_zera_nada() -> void:
	_escreve(_save_antigo({
		"versao": 2, "vencidas": ["sarjeta_latinha"], "passadas": [], "vistas": ["beco", "sarjeta"],
		"ovos": ["misterioso"], "fama": 4, "prologo_visto": true,
	}))
	Dados._ready()
	_confere_o_que_o_antigo_tinha()
	assert_true(Dados.lutas_vencidas.has("sarjeta_latinha"))
	assert_eq(Dados.fama, 4)
	assert_eq(Array(Dados.ovos), ["misterioso"])


func test_save_antigo_sem_versao_de_campanha_migra_e_sobrevive_a_regravacao() -> void:
	_escreve(_save_antigo({"vencidas": [], "fama": 2, "prologo_visto": true}))
	Dados._ready()
	_confere_o_que_o_antigo_tinha()
	assert_eq(Dados.fama, 2)
	assert_false(Dados.lutas_passadas.is_empty(), "as fases novas entram como passadas")
	var passadas: PackedStringArray = Dados.lutas_passadas.duplicate()
	Dados.salva()
	Dados._ready()
	_confere_o_que_o_antigo_tinha()
	assert_eq(Dados.lutas_passadas, passadas)


func test_save_so_com_o_estado_basico_carrega() -> void:
	_escreve({"versao": 1, "dinheiro": 50.0, "racao": 1, "galos": [_galo_antigo("Asil", 90)]})
	Dados._ready()
	assert_eq(Dados.dinheiro, 50.0)
	assert_eq(Array(Dados.racas_do_plantel()), ["Asil"])
	assert_eq(Dados.fama, 0)


func _recarrega_e_confere() -> void:
	var vencidas: PackedStringArray = Dados.lutas_vencidas.duplicate()
	var fama: int = Dados.fama
	var plantel: PackedStringArray = Dados.racas_do_plantel()
	var marcos: Dictionary = Dados.posjogo.duplicate(true)
	Dados._ready()
	assert_eq(Dados.lutas_vencidas, vencidas)
	assert_eq(Dados.fama, fama)
	assert_eq(Dados.racas_do_plantel(), plantel)
	assert_eq_deep(Dados.posjogo, marcos)


func test_do_save_zerado_ao_fim_da_campanha_e_do_pos_jogo() -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	for i: int in campanha.bairros.size():
		var bairro: BairroDef = campanha.bairros[i]
		var seguinte: BairroDef = Campanha.bairro_seguinte(campanha, bairro)
		assert_true(Campanha.bairro_aberto(campanha, bairro, Dados.lutas_feitas()), "%s abre" % bairro.id)
		for luta: LutaDef in bairro.lutas:
			var proxima: LutaDef = Campanha.proxima_luta(campanha, Dados.lutas_feitas())
			assert_not_null(proxima, "%s: nada preso" % luta.id)
			assert_eq(proxima.id, luta.id, "a proxima e a da vez")
			if seguinte != null:
				assert_false(Campanha.bairro_aberto(campanha, seguinte, Dados.lutas_feitas()), "%s cedo" % seguinte.id)
			Dados.marca_introducao_vista(bairro.id)
			assert_true(Dados.registra_vitoria_campanha(luta), "%s: primeira vitoria" % luta.id)
		assert_true(Campanha.bairro_concluido(bairro, Dados.lutas_feitas()), "%s concluido" % bairro.id)
		_recarrega_e_confere()
	assert_null(Campanha.proxima_luta(campanha, Dados.lutas_feitas()))
	assert_true(Dados.granja_aberta() and Dados.mapa_aberto() and Dados.chocadeira_aberta())
	assert_true(Dados.pos_jogo_aberto())
	for marco: String in PosJogo.DO_FINAL:
		assert_true(bool(Dados.posjogo.get(marco, false)), marco)
	assert_true(Dados.galo_protagonista().desperto)

	for id: String in PosJogo.COROAS:
		assert_eq(DefesaCinturao.da_vez(Dados.coroas()), id)
		var defesa: LutaPosJogo = DefesaCinturao.luta(id)
		assert_not_null(defesa, id)
		Dados.registra_vitoria_pos_jogo(defesa)
	assert_eq(DefesaCinturao.da_vez(Dados.coroas()), "")

	Dados.granja["reliquias"] = Array(LotesRegras.RELIQUIAS)
	assert_true(Dados.luta_secreta_aberta())
	Dados.registra_vitoria_pos_jogo(LutaSecreta.luta())
	assert_true(Dados.racas_do_plantel().has(LutaSecreta.RACA))
	assert_false(Dados.luta_secreta_aberta())

	for evento: EventoDef in EventoCatalogo.TODOS:
		for indice: int in evento.lutas.size():
			Dados.registra_vitoria_pos_jogo(evento.luta(indice))
		assert_eq(PosJogo.lutas_do_evento(Dados.posjogo, evento.id), evento.lutas.size(), evento.id)
	Dados.salva()
	_recarrega_e_confere()
	assert_eq(Dados.coroas().size(), PosJogo.COROAS.size())
	assert_true(bool(Dados.posjogo.get(PosJogo.CHAVE_PRATA, false)))
