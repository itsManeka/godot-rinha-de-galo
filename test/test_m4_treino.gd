extends GutTest

# M4: o treino do terreiro (custo, tempo, teto por Classe, 3% por grau, offline, save e migracao, galo ocupado).
# Relogio injetado.

const CAMINHO: String = "user://t_m4_treino.json"
const AGORA: int = 100000

var _t: int = AGORA
var _antes: Dictionary = {}
var _visual_antes: bool = false


func before_each() -> void:
	_antes = {
		"caminho": Dados.caminho_save, "relogio": Dados.relogio, "galos": Dados.galos.duplicate(),
		"granja": Dados.granja.duplicate(true), "vencidas": Dados.lutas_vencidas.duplicate(),
		"passadas": Dados.lutas_passadas.duplicate(), "vistas": Dados.introducoes_vistas.duplicate(),
		"dinheiro": Dados.dinheiro, "fama": Dados.fama,
	}
	_visual_antes = Lutador.sem_visual
	_t = AGORA
	Dados.relogio = func() -> int: return _t
	Dados.caminho_save = CAMINHO
	_apaga()
	Dados.apaga_progresso()
	Dados.galos.clear()
	for raca: String in ["Índio Combatente", "Peloco", "Asil"]:
		Dados.galos.append(GaloManager.get_galo_por_raca(raca))
	_ate_a_vila()
	Dados.granja["niveis"][EstruturaDef.PAIOL] = 4
	Dados.granja["niveis"][EstruturaDef.POLEIRO] = 3
	Dados.granja["milho"] = 300.0


func after_each() -> void:
	Lutador.sem_visual = _visual_antes
	Dados.caminho_save = _antes["caminho"]
	Dados.relogio = _antes["relogio"]
	Dados.galos.clear()
	Dados.galos.append_array(_antes["galos"] as Array)
	Dados.granja = _antes["granja"]
	Dados.lutas_vencidas = _antes["vencidas"]
	Dados.lutas_passadas = _antes["passadas"]
	Dados.introducoes_vistas = _antes["vistas"]
	Dados.dinheiro = _antes["dinheiro"]
	Dados.fama = _antes["fama"]
	_apaga()


func _apaga() -> void:
	for c: String in [CAMINHO, CAMINHO + ".tmp"]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(c)


# Granja aberta e registro no Sindicato (Delta)
func _ate_a_vila() -> void:
	for bairro: BairroDef in CampanhaDef.padrao().bairros:
		if bairro.id == "vila_pintinho":
			break
		Dados.introducoes_vistas.append(bairro.id)
		for luta: LutaDef in bairro.lutas:
			Dados.lutas_vencidas.append(luta.id)
	Dados.introducoes_vistas.append("vila_pintinho")


func test_terreiro_abre_so_com_o_registro_no_sindicato() -> void:
	assert_true(Dados.terreiro_aberto())
	Dados.introducoes_vistas.remove_at(Dados.introducoes_vistas.find("vila_pintinho"))
	assert_false(Dados.terreiro_aberto(), "Classe Zero: sem terreiro")
	assert_ne(Dados.treina(Dados.galos[0], Treino.FORCA), "")


func test_custo_e_tempo_sobem_por_grau_de_10_minutos_a_8_horas() -> void:
	assert_eq(Treino.segundos(0), 600)
	assert_eq(Treino.segundos(7), 8 * 3600)
	for grau: int in 7:
		assert_lt(Treino.segundos(grau), Treino.segundos(grau + 1))
		assert_lt(Treino.custo(grau), Treino.custo(grau + 1))
	assert_eq(Array(Classe.GRAU_DE_TREINO), [0, 2, 4, 6, 8])


func test_treinar_cobra_milho_termina_offline_e_para_no_teto_da_classe() -> void:
	var galo: Galo = Dados.galos[0]
	assert_eq(Dados.treina(galo, Treino.FORCA), "")
	assert_almost_eq(float(Dados.granja["milho"]), 290.0, 0.01)
	assert_eq(galo.treino_fim, AGORA + 600)
	assert_eq(Dados.treina(galo, Treino.VELOCIDADE), Treino.MOTIVO_JA_TREINA)
	_t = AGORA + 599
	assert_eq(Dados.conclui_treinos().size(), 0)
	assert_eq(galo.treino_forca, 0)
	_t = AGORA + 90000
	assert_eq(Dados.conclui_treinos().size(), 1, "terminou com o jogo fechado")
	assert_eq(galo.treino_forca, 1)
	assert_eq(Dados.conclui_treinos().size(), 0, "nao da o grau duas vezes")
	assert_eq(Dados.treina(galo, Treino.FORCA), "")
	_t += 1200
	Dados.conclui_treinos()
	assert_eq(galo.treino_forca, 2)
	assert_eq(Dados.treina(galo, Treino.FORCA), Treino.MOTIVO_TETO % 2, "Delta para no 2")
	Dados.lutas_vencidas.append("vila_wendel")
	assert_eq(Dados.treina(galo, Treino.FORCA), "", "Gama treina ate o 4")


func test_sem_milho_nao_treina() -> void:
	Dados.granja["milho"] = 5.0
	assert_eq(Dados.treina(Dados.galos[0], Treino.FORCA), Treino.MOTIVO_MILHO)
	assert_eq(Dados.galos[0].treinando, "")


func test_cada_grau_soma_tres_por_cento_na_luta_sem_mexer_no_catalogo() -> void:
	Lutador.sem_visual = true
	var galo: Galo = Dados.galos[0]
	galo.treino_forca = 4
	galo.treino_velocidade = 2
	galo.treino_resistencia = 8
	var lutador: Lutador = autofree(Lutador.new())
	lutador.configurar(galo, Controlador.new())
	assert_eq(lutador.forca, roundi(galo.forca * 1.12))
	assert_eq(int(lutador.velocidade_maxima), roundi(galo.velocidade_maxima * 1.06))
	assert_eq(lutador.resistencia, roundi(galo.resistencia * 1.24))
	lutador.aplicar_conexao(1, true, true)
	assert_eq(lutador.forca, roundi(galo.forca * 1.12), "a Conexao nao apaga o treino")
	assert_eq(GaloManager.get_galo_por_raca("Índio Combatente").treino_forca, 0)


func test_galo_treinando_sai_do_milharal_e_dos_lotes_mas_segue_no_plantel() -> void:
	Dados.granja["niveis"][EstruturaDef.MILHARAL] = 3
	Dados.define_trabalhando(2)
	assert_eq(int(Dados.granja["trabalhando"]), 2)
	Dados.treina(Dados.galos[0], Treino.FORCA)
	Dados.treina(Dados.galos[1], Treino.FORCA)
	assert_eq(int(Dados.granja["trabalhando"]), 1, "so um fica livre para o milharal")
	assert_eq(Dados.roca_lote("lote_01", "Índio Combatente"), Treino.MOTIVO_JA_TREINA)
	assert_eq(Dados.cisca_lote("lote_01", "Índio Combatente"), Treino.MOTIVO_JA_TREINA)
	assert_eq(Dados.get_galos().size(), 3, "continua no plantel para lutar")


func test_mestre_treinando_ao_lado_acelera() -> void:
	assert_eq(Dados.segundos_de_treino(Dados.galos[0], Treino.FORCA), 600)
	assert_eq(Dados.treina(Dados.galos[2], Treino.FORCA), "", "o Asil e Mestre do Oriente")
	assert_eq(Dados.segundos_de_treino(Dados.galos[0], Treino.FORCA), 450)


func test_save_guarda_o_treino_e_save_antigo_abre_sem_treino() -> void:
	Dados.galos[0].treino_forca = 2
	Dados.treina(Dados.galos[0], Treino.VELOCIDADE)
	var lido: Dictionary = SaveUsuario.le(CAMINHO)
	var galo: Galo = (lido["galos"] as Array)[0]
	assert_eq(galo.treino_forca, 2)
	assert_eq(galo.treinando, Treino.VELOCIDADE)
	assert_eq(galo.treino_fim, AGORA + 600)
	var antigo: Dictionary = {
		"versao": 1, "dinheiro": 1.0, "racao": 0,
		"galos": [{"raca": "Asil", "forca": 94, "velocidade_maxima": 80, "resistencia": 25}],
	}
	var velho: Galo = ((SaveUsuario.de_dicionario(antigo) as Dictionary)["galos"] as Array)[0]
	assert_eq([velho.treino_forca, velho.treino_velocidade, velho.treinando, velho.treino_fim], [0, 0, "", 0])
	antigo["galos"][0]["treino_forca"] = 99
	antigo["galos"][0]["treinando"] = "asas"
	var ruim: Galo = ((SaveUsuario.de_dicionario(antigo) as Dictionary)["galos"] as Array)[0]
	assert_eq(ruim.treino_forca, Treino.GRAU_MAXIMO)
	assert_eq(ruim.treinando, "")


func test_relogio_adulterado_nao_prende_o_galo() -> void:
	var galo: Galo = Dados.galos[0]
	galo.treinando = Treino.FORCA
	galo.treino_fim = AGORA + 999999
	Treino.concluir(galo, AGORA)
	assert_eq(galo.treino_fim, AGORA + 600)


func test_estrutura_nivel_maximo_segue_a_classe() -> void:
	var paiol: EstruturaDef = null
	for def: EstruturaDef in EstruturaDef.catalogo():
		if def.id == EstruturaDef.PAIOL:
			paiol = def
	Dados.granja["niveis"][EstruturaDef.PAIOL] = 2
	Dados.dinheiro = 9999.0
	Dados.fama = 99
	assert_eq(Dados.melhora_estrutura(paiol), GranjaRegras.MOTIVO_CLASSE % 3, "fase 3 vai ate o nivel 2")
