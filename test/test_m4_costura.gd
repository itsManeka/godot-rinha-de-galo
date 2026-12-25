extends GutTest

# M4 de ponta a ponta: treinar no terreiro da cena e lutar com o atributo maior; o continue no ringue de verdade; vencer
# o Wendel da Classe Gama e o ovo; o cracha no mapa.

const CAMINHO: String = "user://t_m4_costura.json"
const AGORA: int = 100000

var _t: int = AGORA
var _antes: Dictionary = {}
var _visual_antes: bool = false


func before_each() -> void:
	_antes = {
		"caminho": Dados.caminho_save, "relogio": Dados.relogio, "galos": Dados.galos.duplicate(),
		"granja": Dados.granja.duplicate(true), "vencidas": Dados.lutas_vencidas.duplicate(),
		"passadas": Dados.lutas_passadas.duplicate(), "vistas": Dados.introducoes_vistas.duplicate(),
		"ovos": Dados.ovos.duplicate(), "fama": Dados.fama,
	}
	_visual_antes = Lutador.sem_visual
	_t = AGORA
	Dados.relogio = func() -> int: return _t
	Dados.caminho_save = CAMINHO
	Dados.apaga_progresso()
	Dados.galos.clear()
	Dados.galos.append(GaloManager.get_galo_por_raca("Índio Combatente"))
	for bairro: BairroDef in CampanhaDef.padrao().bairros:
		if bairro.id == "vila_pintinho":
			break
		Dados.introducoes_vistas.append(bairro.id)
		for luta: LutaDef in bairro.lutas:
			Dados.lutas_vencidas.append(luta.id)
	Dados.introducoes_vistas.append("vila_pintinho")
	Dados.granja["milho"] = 40.0
	Dados.marca_tutorial_granja_visto()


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
	Dados.ovos = _antes["ovos"]
	Dados.fama = _antes["fama"]
	Global.galo_selecionado = null
	Global.galo_inimigo = null
	Global.luta_campanha = null
	Global.tipo_luta_iniciado = null
	if FileAccess.file_exists(CAMINHO):
		DirAccess.remove_absolute(CAMINHO)


func _abre(cena: String) -> Node:
	var tela: Node = (load(cena) as PackedScene).instantiate()
	add_child_autofree(tela)
	await get_tree().process_frame
	await get_tree().process_frame
	return tela


func test_treinar_no_terreiro_e_lutar_com_mais_forca() -> void:
	var granja: Control = await _abre("res://granja/Granja.tscn")
	var alvo: Button = granja.find_child("Alvo_terreiro", true, false) as Button
	assert_not_null(alvo, "o terreiro esta na granja")
	alvo.pressed.emit()
	await get_tree().process_frame
	var painel: PainelTerreiro = granja.get("painel_terreiro")
	assert_not_null(painel)
	assert_eq(painel.botao_treinar.text, PainelTerreiro.ROTULO_TREINAR)
	assert_string_contains(painel.rotulo_linha.text, "10 de milho, 10min")
	var alvos: Array = [painel.botao_treinar, painel.botao_fechar, painel.retratos[0], painel.cartoes["forca"]["botao"]]
	for botao: Button in alvos:
		assert_gte(minf(botao.size.x, botao.size.y), 39.0, "%s: 40 px css" % botao.name)
	painel.botao_treinar.pressed.emit()
	await get_tree().process_frame
	assert_eq(Dados.galos[0].treinando, Treino.FORCA)
	assert_true(painel.botao_treinar.disabled)
	_t += 601
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.set_galo_selecionado(Dados.galos[0])
	Global.set_galo_inimigo(GaloManager.get_galo_por_raca("Brahma"))
	var ringue: Ringue = await _abre("res://Ringue.tscn")
	assert_eq(Dados.galos[0].treino_forca, 1, "o treino terminado vale na entrada da luta")
	assert_eq(ringue.jogador.forca, roundi(Dados.galos[0].forca * 1.03))


func test_wendel_segura_a_primeira_saida_no_ringue_e_vencer_da_gama_e_o_ovo() -> void:
	var wendel: LutaDef = Campanha.luta_por_id(CampanhaDef.padrao(), "vila_wendel")
	Global.prepara_luta_campanha(wendel)
	Global.set_galo_selecionado(Dados.galos[0])
	var ringue: Ringue = await _abre("res://Ringue.tscn")
	assert_true(ringue.inimigo.controlador is ControladorPadrao, "padrao fixo")
	var area: Area2D = ringue.inimigo.area_limite
	ringue._on_saiu_do_ringue(area)
	assert_false(ringue.terminou, "a primeira saida nao encerra")
	assert_gte(ringue.inimigo.tontura, TruqueChefe.Continue.TONTURA_EXTRA)
	assert_true(ringue.em_pausa_de_impacto(), "congela para a faixa")
	assert_not_null(ringue.leitura.find_child("Continue", true, false), "faixa com contagem e moeda")
	ringue._on_saiu_do_ringue(area)
	assert_true(ringue.terminou)
	assert_eq(ringue.resultado_luta, Global.resultado.GANHOU)
	assert_eq(Dados.classe(), Classe.DELTA)
	Dados.registra_vitoria_campanha(wendel)
	assert_eq(Dados.classe(), Classe.GAMA)
	assert_true(Dados.ovos.has("chefe:Galo 16 Bits"))


func test_mapa_mostra_o_cracha_da_classe() -> void:
	var tela: Control = await _abre("res://campanha/CampanhaTela.tscn")
	var cracha: Label = tela.get("rotulo_cracha")
	assert_not_null(cracha)
	assert_eq(cracha.text, "Δ Delta · Nº 13")
