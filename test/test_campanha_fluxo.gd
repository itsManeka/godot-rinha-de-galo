extends GutTest

# Campanha e granja ligadas ao estado do jogador (`Dados`, `Global`), ao save e as telas novas.
# Usa um save proprio em user:// e devolve `Dados`/`Global` ao estado de antes no after_each.

const CAMINHO: String = "user://t_campanha_fluxo.json"
const AGORA: int = 2_000_000

var _caminho_anterior: String = ""
var _agora: int = AGORA
var campanha: CampanhaDef
var destinos: Array[String] = []


func before_each() -> void:
	_caminho_anterior = Dados.caminho_save
	if FileAccess.file_exists(CAMINHO):
		DirAccess.remove_absolute(CAMINHO)
	Dados.caminho_save = CAMINHO
	_agora = AGORA
	Dados.relogio = func() -> int: return _agora
	Dados._estado_inicial()
	campanha = CampanhaDef.padrao()
	destinos.clear()


func after_each() -> void:
	Dados.relogio = Callable()
	Dados._estado_inicial()
	Dados.caminho_save = _caminho_anterior
	Global.prepara_luta_de_rua()
	Global.falas_pendentes = PackedStringArray()
	Global.feitos_luta = {}
	if FileAccess.file_exists(CAMINHO):
		DirAccess.remove_absolute(CAMINHO)


func _luta(indice: int) -> LutaDef:
	return campanha.bairros[0].lutas[indice]


func _chefe() -> LutaDef:
	var lutas: Array[LutaDef] = campanha.bairros[0].lutas
	return lutas[lutas.size() - 1]


func _anota(destino: String) -> void:
	destinos.append(destino)


func _abre(caminho: String) -> Control:
	var tela: Control = (load(caminho) as PackedScene).instantiate()
	tela.set("trocar_cena", _anota)
	add_child_autofree(tela)
	return tela


func _botao(tela: Node, nome: String) -> Button:
	return tela.find_child(nome, true, false) as Button


# --- Dados ---

func test_vitoria_da_fama_uma_vez_so() -> void:
	assert_true(Dados.registra_vitoria_campanha(_luta(0)))
	assert_eq(Dados.fama, _luta(0).fama)
	assert_false(Dados.registra_vitoria_campanha(_luta(0)), "revanche nao conta de novo")
	assert_eq(Dados.fama, _luta(0).fama)
	assert_eq(Dados.lutas_vencidas, PackedStringArray([_luta(0).id]))


func test_chefe_entrega_o_galo_dele_mesmo_com_o_poleiro_cheio() -> void:
	var chefe: LutaDef = _chefe()
	assert_ne(chefe.premio_raca, "", "o chefe do primeiro bairro tem premio")
	while not Dados.plantel_cheio():
		Dados.galos.append(GaloManager.get_galo_por_raca(Dados.RACA_INICIAL))
	var antes: int = Dados.galos.size()
	Dados.registra_vitoria_campanha(chefe)
	assert_eq(Dados.galos.size(), antes + 1)
	assert_true(Dados.racas_do_plantel().has(chefe.premio_raca))


func test_premio_nao_repete_raca_que_o_jogador_ja_tem() -> void:
	var chefe: LutaDef = _chefe()
	Dados.galos.append(GaloManager.get_galo_por_raca(chefe.premio_raca))
	var antes: int = Dados.galos.size()
	Dados.registra_vitoria_campanha(chefe)
	assert_eq(Dados.galos.size(), antes)


func test_base_e_o_menu_ate_a_primeira_vitoria() -> void:
	assert_eq(Global.cena_base(), Global.CENA_MENU)
	Dados.registra_vitoria_campanha(_luta(0))
	assert_eq(Global.cena_base(), Global.CENA_GRANJA)


func test_progresso_e_granja_sobrevivem_ao_save() -> void:
	Dados.marca_prologo_visto()
	Dados.registra_vitoria_campanha(_luta(0))
	Dados.soma_dinheiro(500.0)
	assert_eq(Dados.melhora_estrutura(_estrutura(EstruturaDef.MILHARAL)), "")
	Dados.galos.append(GaloManager.get_galo_por_raca(Dados.RACA_INICIAL))
	Dados.define_trabalhando(1)
	var dinheiro: float = Dados.dinheiro
	Dados._estado_inicial()
	assert_eq(Dados.fama, 0, "zerado antes de reler")
	Dados._ready()
	assert_eq(Dados.lutas_vencidas, PackedStringArray([_luta(0).id]))
	assert_eq(Dados.fama, _luta(0).fama)
	assert_true(Dados.prologo_visto)
	assert_eq(Dados.dinheiro, dinheiro)
	assert_eq(GranjaRegras.nivel(Dados.granja, EstruturaDef.MILHARAL), 1)
	assert_eq(int(Dados.granja["trabalhando"]), 1)


func test_save_antigo_sem_os_blocos_abre_com_campanha_zerada() -> void:
	var antigo: Dictionary = SaveUsuario.para_dicionario(321.0, Dados.galos, 2)
	assert_eq(SaveUsuario.grava(CAMINHO, antigo), OK)
	Dados._ready()
	assert_eq(Dados.dinheiro, 321.0)
	assert_eq(Dados.fama, 0)
	assert_eq(Dados.lutas_vencidas, PackedStringArray())
	assert_eq(GranjaRegras.nivel(Dados.granja, EstruturaDef.POLEIRO), 1)


func test_milho_produzido_com_o_jogo_fechado() -> void:
	Dados.soma_dinheiro(500.0)
	Dados.melhora_estrutura(_estrutura(EstruturaDef.MILHARAL))
	Dados.galos.append(GaloManager.get_galo_por_raca(Dados.RACA_INICIAL))
	Dados.define_trabalhando(1)
	_agora = AGORA + 2 * 3600
	assert_almost_eq(Dados.coleta_milho(), 12.0, 0.001)
	assert_almost_eq(float(Dados.granja["milho"]), 12.0, 0.001)
	assert_eq(Dados.coleta_milho(), 0.0, "coletar de novo no mesmo instante nao rende")


func test_melhorar_estrutura_cobra_e_recusa_com_motivo() -> void:
	var poleiro: EstruturaDef = _estrutura(EstruturaDef.POLEIRO)
	Dados.dinheiro = 0.0
	assert_ne(Dados.melhora_estrutura(poleiro), "", "sem dinheiro devolve o motivo")
	assert_eq(Dados.capacidade_plantel(), 3)
	var custo: Dictionary = poleiro.custo_do_nivel(2)
	Dados.dinheiro = float(custo["dinheiro"]) + 10.0
	Dados.fama = int(custo["fama"])
	assert_eq(Dados.melhora_estrutura(poleiro), "")
	assert_eq(Dados.dinheiro, 10.0)
	assert_eq(Dados.capacidade_plantel(), 4)


func _estrutura(id: String) -> EstruturaDef:
	for def: EstruturaDef in EstruturaDef.catalogo():
		if def.id == id:
			return def
	return null


# --- Global ---

func test_prepara_luta_da_campanha() -> void:
	var luta: LutaDef = _luta(2)
	Global.prepara_luta_campanha(luta)
	assert_eq(Global.get_tipo_luta_iniciado(), Global.tipo_luta.CAMPANHA)
	assert_eq(Global.get_galo_inimigo().get_raca(), luta.raca)
	assert_eq(Global.nivel_ia, luta.nivel_ia)
	Global.prepara_luta_de_rua()
	assert_eq(Global.get_tipo_luta_iniciado(), Global.tipo_luta.RINHA)
	assert_null(Global.luta_campanha)
	assert_eq(Global.nivel_ia, NivelIA.PADRAO)


func test_cena_com_falas() -> void:
	assert_eq(Global.cena_com_falas(PackedStringArray(), Global.CENA_RINGUE), Global.CENA_RINGUE, "sem fala: direto")
	assert_eq(Global.cena_com_falas(PackedStringArray(["A: oi"]), Global.CENA_RINGUE), Global.CENA_DIALOGO)
	assert_eq(Global.cena_apos_falas, Global.CENA_RINGUE)
	assert_eq(Global.falas_pendentes, PackedStringArray(["A: oi"]))


func test_nivel_da_ia_dos_campeoes_sobe_de_3_a_5() -> void:
	var rei: GDScript = load("res://menus/ReiDosGalos.gd")
	var niveis: Array[int] = []
	for i: int in 5:
		niveis.append(int(rei.call("nivel_do_campeao", i)))
	assert_eq(niveis, [3, 3, 4, 4, 5] as Array[int])


# --- Dialogo ---

func test_dialogo_mostra_as_falas_e_segue_para_o_destino() -> void:
	Global.cena_com_falas(PackedStringArray(["NEIDE: Primeira.", "Narração aqui."]), Global.CENA_CAMPANHA)
	var tela: Control = _abre(Global.CENA_DIALOGO)
	var quem: Label = tela.get("rotulo_quem")
	var texto: Label = tela.get("rotulo_texto")
	assert_eq(quem.text, "NEIDE")
	assert_eq(texto.text, "Primeira.")
	assert_eq(GameState.fase, PonteEstado.FASE_DIALOGO)
	tela.call("avancar")
	assert_false(quem.visible, "narracao nao mostra nome")
	assert_eq(texto.text, "Narração aqui.")
	assert_eq(destinos.size(), 0)
	tela.call("avancar")
	assert_eq(destinos, [Global.CENA_CAMPANHA] as Array[String])
	assert_eq(Global.falas_pendentes.size(), 0, "as falas nao voltam numa segunda visita")


func test_dialogo_pular_vai_direto_ao_destino() -> void:
	Global.cena_com_falas(campanha.prologo, Global.CENA_CAMPANHA)
	var tela: Control = _abre(Global.CENA_DIALOGO)
	_botao(tela, "Pular").pressed.emit()
	assert_eq(destinos, [Global.CENA_CAMPANHA] as Array[String])


func test_dialogo_sem_falas_segue_sozinho() -> void:
	Global.falas_pendentes = PackedStringArray()
	Global.cena_apos_falas = Global.CENA_GRANJA
	_abre(Global.CENA_DIALOGO)
	await wait_process_frames(2)
	assert_eq(destinos, [Global.CENA_GRANJA] as Array[String])


# --- Tela da campanha ---

func test_tela_da_campanha_mostra_a_proxima_luta_e_leva_a_selecao() -> void:
	var tela: Control = _abre(Global.CENA_CAMPANHA)
	var adversario: Label = tela.get("rotulo_adversario")
	assert_eq(adversario.text, _luta(0).adversario)
	assert_eq((tela.get("rotulo_etapa") as Label).text, "Luta 1 de %d" % campanha.bairros[0].lutas.size())
	assert_eq(GameState.fase, PonteEstado.FASE_CAMPANHA)
	_botao(tela, "Lutar").pressed.emit()
	assert_eq(destinos, [Global.CENA_SELECAO] as Array[String])
	assert_eq(Global.luta_campanha, _luta(0))
	assert_eq(Global.get_tipo_luta_iniciado(), Global.tipo_luta.CAMPANHA)


func test_tela_da_campanha_marca_o_chefe() -> void:
	var lutas: Array[LutaDef] = campanha.bairros[0].lutas
	for i: int in lutas.size() - 1:
		Dados.lutas_vencidas.append(lutas[i].id)
	var tela: Control = _abre(Global.CENA_CAMPANHA)
	assert_eq((tela.get("rotulo_etapa") as Label).text, "CHEFE DO BAIRRO")
	assert_string_contains((load("res://campanha/CampanhaTela.gd") as GDScript).call("texto_premio", _chefe()), _chefe().premio_raca)


func test_tela_da_campanha_concluida_desliga_o_lutar() -> void:
	for bairro: BairroDef in campanha.bairros:
		for luta: LutaDef in bairro.lutas:
			Dados.lutas_vencidas.append(luta.id)
	var tela: Control = _abre(Global.CENA_CAMPANHA)
	assert_true(_botao(tela, "Lutar").disabled)
	_botao(tela, "Voltar").pressed.emit()
	assert_eq(destinos, [Global.CENA_GRANJA] as Array[String])


# --- Granja ---

func test_granja_mostra_recursos_e_publica_a_fase() -> void:
	Dados.fama = 7
	var tela: Control = _abre(Global.CENA_GRANJA)
	assert_eq((tela.get("rotulo_fama") as Label).text, "Fama 7")
	assert_eq((tela.get("rotulo_milho") as Label).text, "Milho 0/40")
	assert_eq((tela.get("rotulo_plantel") as Label).text, "Galos 1/3")
	assert_eq(GameState.fase, PonteEstado.FASE_GRANJA)


func test_granja_constroi_o_milharal_pelo_botao() -> void:
	Dados.dinheiro = 100.0
	var tela: Control = _abre(Global.CENA_GRANJA)
	var linha: Node = tela.find_child("Linha_" + EstruturaDef.MILHARAL, true, false)
	var botao: Button = linha.find_child("Melhorar", true, false) as Button
	assert_false(botao.disabled)
	assert_false((linha.find_child("Mais", true, false) as Button).visible, "sem milharal nao ha vaga para mexer")
	botao.pressed.emit()
	assert_eq(GranjaRegras.nivel(Dados.granja, EstruturaDef.MILHARAL), 1)
	assert_eq(Dados.dinheiro, 20.0)
	assert_true((linha.find_child("Mais", true, false) as Button).visible)
	assert_true(botao.disabled, "sem dinheiro para o proximo nivel")
	assert_ne(botao.tooltip_text, "")


func test_granja_poe_galo_para_trabalhar_so_se_sobrar_um_para_lutar() -> void:
	Dados.dinheiro = 100.0
	Dados.melhora_estrutura(_estrutura(EstruturaDef.MILHARAL))
	var tela: Control = _abre(Global.CENA_GRANJA)
	var mais: Button = tela.find_child("Mais", true, false) as Button
	mais.pressed.emit()
	assert_eq(int(Dados.granja["trabalhando"]), 0, "galo unico nao trabalha")
	assert_string_contains((tela.get("rotulo_mensagem") as Label).text, "livre para lutar")
	Dados.galos.append(GaloManager.get_galo_por_raca(Dados.RACA_INICIAL))
	mais.pressed.emit()
	assert_eq(int(Dados.granja["trabalhando"]), 1)
	mais.pressed.emit()
	assert_eq(int(Dados.granja["trabalhando"]), 1)
	assert_string_contains((tela.get("rotulo_mensagem") as Label).text, "Sem vaga")
	(tela.find_child("Menos", true, false) as Button).pressed.emit()
	assert_eq(int(Dados.granja["trabalhando"]), 0)


func test_granja_avisa_do_milho_colhido_ao_abrir() -> void:
	Dados.dinheiro = 100.0
	Dados.melhora_estrutura(_estrutura(EstruturaDef.MILHARAL))
	Dados.galos.append(GaloManager.get_galo_por_raca(Dados.RACA_INICIAL))
	Dados.define_trabalhando(1)
	_agora = AGORA + 3600
	var tela: Control = _abre(Global.CENA_GRANJA)
	assert_string_contains((tela.get("rotulo_mensagem") as Label).text, "6 de milho")
	assert_eq((tela.get("rotulo_milho") as Label).text, "Milho 6/40")


func test_granja_leva_aos_destinos() -> void:
	var tela: Control = _abre(Global.CENA_GRANJA)
	for nome: String in ["Campanha", "Poleiro", "Banca", "Menu", "LutaDeRua"]:
		_botao(tela, nome).pressed.emit()
	assert_eq(destinos, [
		Global.CENA_CAMPANHA, "res://menus/Aviario.tscn", "res://menus/Loja.tscn", Global.CENA_MENU, Global.CENA_SELECAO,
	] as Array[String])
	assert_eq(Global.get_tipo_luta_iniciado(), Global.tipo_luta.RINHA)


# --- Menu, selecao, resultado e loja ---

func test_menu_campanha_abre_o_prologo_so_na_primeira_vez() -> void:
	var menu: Control = (load(Global.CENA_MENU) as PackedScene).instantiate()
	add_child_autofree(menu)
	var botao: Button = menu.get("botao_campanha")
	assert_eq(botao.text, "Campanha")
	assert_eq(menu.call("destino_da_campanha"), Global.CENA_DIALOGO)
	assert_eq(Global.cena_apos_falas, Global.CENA_CAMPANHA)
	assert_true(Dados.prologo_visto)
	assert_eq(menu.call("destino_da_campanha"), Global.CENA_CAMPANHA, "prologo ja visto: direto")
	Dados.registra_vitoria_campanha(_luta(0))
	assert_eq(menu.call("destino_da_campanha"), Global.CENA_GRANJA, "granja aberta: a base")


func test_selecao_da_campanha_nao_cobra_entrada_e_passa_pelas_falas() -> void:
	Global.prepara_luta_campanha(_luta(0))
	var selecao: Control = (load(Global.CENA_SELECAO) as PackedScene).instantiate()
	add_child_autofree(selecao)
	var antes: float = Dados.dinheiro
	var destino: String = selecao.call("prepara_batalha")
	assert_eq(Dados.dinheiro, antes, "a luta da campanha nao cobra entrada")
	assert_eq(destino, Global.CENA_DIALOGO)
	assert_eq(Global.cena_apos_falas, Global.CENA_RINGUE)
	assert_eq(selecao.get_script().call("destino_de_volta"), Global.CENA_CAMPANHA)


func _resultado(resultado: Variant, pote: float, feitos: Dictionary) -> Control:
	Global.set_dados_luta(resultado, pote)
	Global.feitos_luta = feitos
	var tela: Control = (load("res://menus/LutaConcluida.tscn") as PackedScene).instantiate()
	add_child_autofree(tela)
	return tela


func test_vitoria_na_campanha_paga_registra_e_abre_a_granja() -> void:
	var luta: LutaDef = _luta(0)
	Global.prepara_luta_campanha(luta)
	var antes: float = Dados.dinheiro
	var bal: Balanceamento = Balanceamento.padrao()
	var tela: Control = _resultado(Global.resultado.GANHOU, 100.0, {"duracao": 60.0})
	assert_almost_eq(Dados.dinheiro, antes + luta.cache + 100.0 * bal.gorjeta_base, 0.001)
	assert_eq(Dados.lutas_vencidas, PackedStringArray([luta.id]))
	assert_string_contains((tela.get("detalhe") as Label).text, "Fama +%d" % luta.fama)
	assert_eq(tela.get("destino"), Global.CENA_DIALOGO)
	assert_eq(Global.cena_apos_falas, Global.CENA_GRANJA)
	var esperadas: PackedStringArray = luta.falas_depois.duplicate()
	esperadas.append_array(campanha.apos_primeira_vitoria)
	assert_eq(Global.falas_pendentes, esperadas, "a primeira vitoria apresenta a granja")


func test_revanche_vencida_paga_mas_nao_da_fama_de_novo() -> void:
	var luta: LutaDef = _luta(0)
	Dados.registra_vitoria_campanha(luta)
	var fama: int = Dados.fama
	Global.prepara_luta_campanha(luta)
	var antes: float = Dados.dinheiro
	var tela: Control = _resultado(Global.resultado.GANHOU, 0.0, {})
	assert_eq(Dados.fama, fama)
	assert_almost_eq(Dados.dinheiro, antes + luta.cache, 0.001)
	assert_false((tela.get("detalhe") as Label).text.contains("Fama"))


func test_derrota_na_campanha_nao_paga_e_volta_para_a_campanha() -> void:
	Global.prepara_luta_campanha(_luta(0))
	var antes: float = Dados.dinheiro
	for resultado: Variant in [Global.resultado.PERDEU, Global.resultado.EMPATE]:
		var tela: Control = _resultado(resultado, 100.0, {})
		assert_eq(Dados.dinheiro, antes)
		assert_eq(Dados.lutas_vencidas.size(), 0)
		assert_eq(tela.get("destino"), Global.CENA_CAMPANHA)


func test_ultima_luta_mostra_o_fim_por_enquanto() -> void:
	var ultimo: BairroDef = campanha.bairros[campanha.bairros.size() - 1]
	var final: LutaDef = ultimo.lutas[ultimo.lutas.size() - 1]
	for bairro: BairroDef in campanha.bairros:
		for luta: LutaDef in bairro.lutas:
			if luta != final:
				Dados.lutas_vencidas.append(luta.id)
	Global.prepara_luta_campanha(final)
	_resultado(Global.resultado.GANHOU, 0.0, {})
	var fim: PackedStringArray = campanha.fim_por_enquanto
	assert_gt(fim.size(), 0)
	assert_eq(Global.falas_pendentes[Global.falas_pendentes.size() - 1], fim[fim.size() - 1])


func test_resultado_da_luta_de_rua_volta_para_a_base() -> void:
	Global.prepara_luta_de_rua()
	var tela: Control = _resultado(Global.resultado.PERDEU, 0.0, {})
	assert_eq(tela.get("destino"), Global.CENA_MENU)
	Dados.registra_vitoria_campanha(_luta(0))
	tela = _resultado(Global.resultado.PERDEU, 0.0, {})
	assert_eq(tela.get("destino"), Global.CENA_GRANJA)


func test_ringue_da_campanha_manda_o_resultado_com_os_feitos() -> void:
	Global.prepara_luta_campanha(_luta(0))
	Global.set_galo_selecionado(Dados.galos[0])
	var ringue: Node = (load(Global.CENA_RINGUE) as PackedScene).instantiate()
	add_child_autofree(ringue)
	ringue.set("resultado_luta", Global.resultado.PERDEU)
	assert_eq(ringue.call("prepara_destino"), "res://menus/LutaConcluida.tscn")
	assert_eq(Global.get_resultado_luta(), Global.resultado.PERDEU)
	assert_true(Global.feitos_luta.has("duracao"))
	assert_eq(ringue.get_script().call("cena_de_saida"), Global.CENA_CAMPANHA)


func test_loja_nao_vende_galo_com_o_poleiro_cheio_e_aplica_o_desconto_da_banca() -> void:
	while not Dados.plantel_cheio():
		Dados.galos.append(GaloManager.get_galo_por_raca(Dados.RACA_INICIAL))
	Dados.dinheiro = 99999.0
	(Dados.granja["niveis"] as Dictionary)[EstruturaDef.BANCA] = 2
	var loja: Control = (load("res://menus/Loja.tscn") as PackedScene).instantiate()
	add_child_autofree(loja)
	var bal: Balanceamento = Balanceamento.padrao()
	assert_eq(loja.get("valor_racao"), Dados.preco_na_banca(bal.preco_racao))
	assert_lt(float(loja.get("valor_galo_normal")), bal.preco_galo)
	var antes: int = Dados.galos.size()
	loja.call("_on_Galo_button_down")
	assert_eq(Dados.galos.size(), antes, "poleiro cheio nao compra")
	assert_eq(Dados.dinheiro, 99999.0)
