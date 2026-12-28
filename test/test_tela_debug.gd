extends GutTest

## Entrada direta por parametro de debug (`--tela=`/`?tela=`): decisor puro (TelaDebug.decide), leitor generico
## (DebugArgs.param_de) e a abertura de cada alvo. O save fica sempre no temporario (nunca o real).

var _destino: String = ""
var _caminho_save: String = ""
var _dinheiro: float = 0.0
var _racao: int = 0
var _galos: Array[Galo] = []
var _campeao: int = -1
var _tipo_luta: Variant = null
var _galo_selecionado: Galo = null
var _galo_inimigo: Galo = null
var _fase: String = ""


func before_each() -> void:
	_destino = ""
	_caminho_save = Dados.caminho_save
	_dinheiro = Dados.dinheiro
	_racao = Dados.qtd_racao_especial
	_galos.clear()
	_galos.append_array(Dados.galos)
	_campeao = Global.campeao
	_tipo_luta = Global.tipo_luta_iniciado
	_galo_selecionado = Global.galo_selecionado
	_galo_inimigo = Global.galo_inimigo
	_fase = GameState.fase
	TelaDebug.forcar_ko = false


func after_each() -> void:
	TelaDebug.forcar_ko = false
	if FileAccess.file_exists(TelaDebug.CAMINHO_SAVE_TEMPORARIO):
		DirAccess.remove_absolute(TelaDebug.CAMINHO_SAVE_TEMPORARIO)
	Dados.caminho_save = _caminho_save
	Dados.dinheiro = _dinheiro
	Dados.qtd_racao_especial = _racao
	Dados.galos.clear()
	Dados.galos.append_array(_galos)
	Global.campeao = _campeao
	Global.tipo_luta_iniciado = _tipo_luta
	Global.galo_selecionado = _galo_selecionado
	Global.galo_inimigo = _galo_inimigo
	GameState.fase = _fase


func _trocar(cena: String) -> void:
	_destino = cena


func _abre(valor: String) -> void:
	TelaDebug.aplicar(TelaDebug.decide(valor, true), _trocar)


func test_valor_invalido_vazio_ou_maiuscula_errada_devolve_sem_alvo() -> void:
	for invalido: Variant in [
		"", "xyz", "HUD_KO", "Hud_ko", "hud_ko ", "rei_", "rei_joao", "rei_LAERTE", "Rei_laerte", "selecao", "selecao_",
		"selecao_0", "selecao_13", "selecao_-1", "selecao_+5", "selecao_x", "selecao_5x", "selecao_005", "aviario_0",
		"aviario_N", "AVIARIO_5", "aviario_100", null, 5
	]:
		assert_true(TelaDebug.decide(invalido, true).is_empty(), "valor %s nao tem alvo" % str(invalido))
	assert_true(TelaDebug.decide("hud_ko", false).is_empty(), "release ignora o alvo valido")


func test_valores_validos_devolvem_o_alvo_certo() -> void:
	assert_eq(TelaDebug.decide("hud_ko", true), {"tipo": "hud_ko", "campeao": -1, "galos": 0}, "hud_ko")
	var esperados: Dictionary = {"viniboy": 1, "wilk": 2, "maneka": 3, "laerte": 4}
	for nome: String in esperados:
		var alvo: Dictionary = TelaDebug.decide("rei_" + nome, true)
		assert_eq(alvo.get("tipo"), "rei", "rei_%s e do tipo rei" % nome)
		assert_eq(alvo.get("campeao"), esperados[nome], "rei_%s aponta o campeao %d" % [nome, esperados[nome]])
	assert_eq(TelaDebug.decide("selecao_5", true), {"tipo": "selecao", "campeao": -1, "galos": 5}, "selecao com 5 galos")
	assert_eq(TelaDebug.decide("aviario_12", true), {"tipo": "aviario", "campeao": -1, "galos": 12}, "aviario com 12 galos")
	assert_eq(TelaDebug.decide("selecao_1", true).get("galos"), 1, "N = 1 e valido")


func test_release_e_web_nao_debug_ignoram_tela_e_fps() -> void:
	var args: PackedStringArray = PackedStringArray(["--tela=hud_ko", "--fps=1"])
	for nome: String in ["tela", "fps"]:
		assert_null(DebugArgs.param_de(false, false, args, null, nome), "release nativo ignora %s" % nome)
		assert_null(DebugArgs.param_de(true, false, args, "hud_ko", nome), "web nao-debug ignora %s" % nome)
	assert_eq(DebugArgs.param_de(false, true, args, null, "tela"), "hud_ko", "nativo debug le --tela=")
	assert_eq(DebugArgs.param_de(false, true, args, null, "fps"), "1", "nativo debug le --fps=")
	assert_eq(DebugArgs.param_de(true, true, PackedStringArray(), "hud_ko", "tela"), "hud_ko", "web debug le a query")
	assert_null(DebugArgs.param_de(true, true, args, null, "tela"), "web debug sem a query: vazio (args nativos nao valem)")
	assert_null(DebugArgs.param_de(false, true, args, null, "tela;x"), "nome que nao e identificador e recusado")


func test_rei_laerte_abre_rei_dos_galos_com_campeao_laerte_e_fase_rei() -> void:
	_abre("rei_laerte")
	assert_eq(_destino, "res://menus/ReiDosGalos.tscn", "rei_laerte abre ReiDosGalos")
	assert_eq(Global.get_campeao(), 4, "campeao = laerte")
	var cena: Node = add_child_autofree(load(_destino).instantiate())
	assert_not_null(cena, "a cena do Rei instancia")
	assert_eq(GameState.ultimo_estado["fase"], "rei", "fase rei publicada na ponte")
	assert_eq(GameState.ultimo_estado["campeao"], 4, "ponte publica o campeao 4")
	assert_eq(GameState.ultimo_estado["campeao_nome"], "Laerte", "ponte publica o nome do campeao")


func test_rei_maneka_viniboy_wilk_abrem_com_o_campeao_correspondente() -> void:
	var esperados: Dictionary = {"maneka": [3, "Maneka"], "viniboy": [1, "Viniboy"], "wilk": [2, "Wilk"]}
	for nome: String in esperados:
		_destino = ""
		_abre("rei_" + nome)
		assert_eq(_destino, "res://menus/ReiDosGalos.tscn", "rei_%s abre ReiDosGalos" % nome)
		assert_eq(Global.get_campeao(), esperados[nome][0], "rei_%s = campeao %d" % [nome, esperados[nome][0]])
		var cena: Node = add_child_autofree(load(_destino).instantiate())
		assert_not_null(cena, "a cena do Rei instancia (%s)" % nome)
		assert_eq(GameState.ultimo_estado["fase"], "rei", "fase rei publicada (%s)" % nome)
		assert_eq(GameState.ultimo_estado["campeao_nome"], esperados[nome][1], "campeao publicado (%s)" % nome)


func test_hud_ko_abre_a_luta_ja_terminada_por_ko_e_publica_luta() -> void:
	_abre("hud_ko")
	assert_eq(_destino, "res://Ringue.tscn", "hud_ko abre o Ringue")
	var ringue: Ringue = add_child_autofree(load(_destino).instantiate()) as Ringue
	await wait_process_frames(3)
	assert_true(ringue.terminou, "a luta abre terminada")
	assert_eq(ringue.resultado_luta, Global.resultado.PERDEU, "K.O.: o jogador saiu do ringue")
	assert_true(ringue.faixa_fim.visible, "o letreiro de fim aparece")
	assert_true(ringue.timer_terminou.is_stopped(), "o timer de fim para: a tela nao troca sozinha")
	assert_eq(GameState.ultimo_estado["fase"], "luta", "fase luta publicada na ponte")
	assert_false(TelaDebug.forcar_ko, "o gancho consome a flag")


func test_racas_de_filtra_nome_desconhecido_release_e_valor_invalido() -> void:
	assert_eq(TelaDebug.racas_de("e_galo, asil ,xyz,../x", true), ["e_galo", "asil"] as Array[String], "so nomes da lista, com trim")
	assert_eq(TelaDebug.racas_de("", true), [] as Array[String], "vazio")
	assert_eq(TelaDebug.racas_de(null, true), [] as Array[String], "null")
	assert_eq(TelaDebug.racas_de("e_galo", false), [] as Array[String], "release ignora")
	assert_eq(TelaDebug.racas_de("asil,".repeat(20), true).size(), TelaDebug.MAX_GALOS, "limite MAX_GALOS")
	for nome: String in TelaDebug.NOMES_RACAS:
		assert_not_null(load(TelaDebug.PASTA_RACAS + nome + ".tres"), "%s existe em dados/galos" % nome)


func test_selecao_com_racas_semeia_exatamente_essas_racas_na_ordem() -> void:
	var racas: Array[String] = ["e_galo", "hell_galo", "galo_sem_cabeca"]
	TelaDebug.aplicar(TelaDebug.decide("selecao_3", true), _trocar, racas)
	assert_eq(_destino, "res://menus/SelecionarGalo.tscn", "abre a selecao")
	assert_eq(Dados.get_galos().size(), 3, "3 galos semeados")
	assert_eq(Dados.get_galos()[0].get_raca(), "e-Galo", "1a raca")
	assert_eq(Dados.get_galos()[1].get_raca(), "HellGalo", "2a raca")
	assert_eq(Dados.get_galos()[2].get_raca(), "Galo-sem-cabeça", "3a raca")
	assert_eq(Dados.caminho_save, TelaDebug.CAMINHO_SAVE_TEMPORARIO, "save temporario")
	var vazio: Array[String] = []
	TelaDebug.aplicar(TelaDebug.decide("selecao_2", true), _trocar, vazio)
	assert_eq(Dados.get_galos().size(), 2, "sem racas o comportamento antigo (N galos da raca inicial)")


func test_resultado_vitoria_derrota_e_empate_abrem_a_tela_de_resultado_com_o_desfecho_semeado() -> void:
	var feitos_antes: Dictionary = Global.feitos_luta
	var casos: Dictionary = {
		"resultado_vitoria": Global.resultado.GANHOU,
		"resultado_derrota": Global.resultado.PERDEU,
		"resultado_empate": Global.resultado.EMPATE,
	}
	for alvo: String in casos:
		_destino = ""
		_abre(alvo)
		assert_eq(_destino, "res://menus/LutaConcluida.tscn", "%s abre o resultado" % alvo)
		assert_eq(Global.get_resultado_luta(), casos[alvo], "%s: desfecho" % alvo)
		assert_eq(Global.get_tipo_luta_iniciado(), Global.tipo_luta.RINHA, "%s: luta de rua" % alvo)
		assert_eq(Global.feitos_luta, TelaDebug.RESULTADO_FEITOS, "%s: feitos semeados" % alvo)
		assert_true(TelaDebug.decide(alvo, false).is_empty(), "release ignora %s" % alvo)
	Global.feitos_luta = feitos_antes


func _texto_do_save_real() -> String:
	return FileAccess.get_file_as_string("user://save.json") if FileAccess.file_exists("user://save.json") else ""


func test_C2459_resultado_ovo_mostra_o_ovo_de_nome_mais_longo_sem_escrever_o_save_real() -> void:
	var luta_antes: LutaDef = Global.luta_campanha
	var feitos_antes: Dictionary = Global.feitos_luta
	var real_antes: String = _texto_do_save_real()
	assert_true(TelaDebug.decide("resultado_ovo", false).is_empty(), "release ignora")
	_abre("resultado_ovo")
	assert_eq(_destino, "res://menus/LutaConcluida.tscn", "abre o resultado")
	var tela: Control = add_child_autofree(load(_destino).instantiate()) as Control
	await wait_process_frames(3)
	var rotulo: Label = tela.find_child("Ovo", true, false) as Label
	assert_not_null(rotulo, "no Ovo")
	assert_not_null(tela.find_child("OvoIcone", true, false), "no OvoIcone")
	var mais_longo: String = ""
	for bairro: BairroDef in CampanhaDef.padrao().bairros:
		for luta: LutaDef in bairro.lutas:
			if luta.premio_ovo != "" and Ovos.nome(luta.premio_ovo).length() > mais_longo.length():
				mais_longo = Ovos.nome(luta.premio_ovo)
	var mostrado: String = rotulo.text.trim_prefix("Ganhou: ")
	assert_ne(mais_longo, "", "a campanha premia ovos")
	assert_eq(mostrado.length(), mais_longo.length(), "%s tem o tamanho do maior nome (%s)" % [mostrado, mais_longo])
	assert_eq(Dados.caminho_save, TelaDebug.CAMINHO_SAVE_TEMPORARIO, "save temporario")
	assert_eq(_texto_do_save_real(), real_antes, "o save real nao muda")
	Global.luta_campanha = luta_antes
	Global.feitos_luta = feitos_antes
	Global.conexao_da_luta = {}
	Dados._estado_inicial()


func test_C2460_granja_tutorial_mais_fica_no_passo_do_mais_com_o_painel_fechado_e_aberto() -> void:
	_abre("granja_tutorial_mais")
	assert_eq(_destino, Global.CENA_GRANJA, "abre a granja")
	assert_eq(Dados.get_galos().size(), 3, "3 galos")
	var tela: Control = add_child_autofree(load(_destino).instantiate()) as Control
	await wait_process_frames(30)
	var tutorial: TutorialGranja = tela.get("tutorial")
	assert_not_null(tutorial, "tutorial ligado")
	assert_eq(tutorial.passo, TutorialGranja.Passo.MAIS, "passo MAIS depois de 30 quadros")
	assert_null(tela.get("painel"), "painel fechado")
	(tela.get("construcoes")[EstruturaDef.MILHARAL]["alvo"] as Button).pressed.emit()
	await wait_process_frames(3)
	var painel: PainelEstrutura = tela.get("painel")
	assert_not_null(painel, "o milharal abriu")
	assert_eq(tutorial.passo, TutorialGranja.Passo.MAIS, "abrir o milharal mantem o passo")
	var mais: Button = painel.find_child("Mais", true, false) as Button
	assert_false(mais.disabled, "da para mandar um galo ciscar")
	var alvo: Rect2 = tela.call("_area_do_alvo", tutorial.alvo())
	assert_true(alvo.intersects(mais.get_global_rect()), "o guia aponta o + (%s x %s)" % [alvo, mais.get_global_rect()])
	var falas: Array[String] = []
	for no: Node in (tela.get("guia") as Node).find_children("*", "Label", true, false):
		falas.append((no as Label).text)
	assert_has(falas, TutorialGranja.TEXTOS[TutorialGranja.Passo.MAIS], "a fala e a do passo do +")
	Dados._estado_inicial()


# Contato pela fisica: 2 px na direcao do rival ja batem nele
func _encostados(ringue: Ringue) -> bool:
	var para_o_rival: Vector2 = (ringue.inimigo.global_position - ringue.jogador.global_position).normalized()
	return ringue.jogador.test_move(ringue.jogador.global_transform, para_o_rival * 2.0)


func test_C2461_luta_marca_texto_cola_os_galos_no_porte_maximo_e_alterna_texto_e_marca() -> void:
	var sem_visual: bool = Lutador.sem_visual
	Lutador.sem_visual = false
	_abre("luta_marca_texto")
	assert_eq(_destino, "res://Ringue.tscn", "abre o ringue")
	var ringue: Ringue = add_child_autofree(load(_destino).instantiate()) as Ringue
	await wait_physics_frames(3)
	assert_eq(ringue.jogador.tamanho, TelaDebug.PORTE_MAXIMO, "porte maximo do jogador")
	assert_eq(ringue.inimigo.tamanho, TelaDebug.PORTE_MAXIMO, "porte maximo do rival")
	assert_eq(ringue.jogador.visual.tamanho, TelaDebug.PORTE_MAXIMO, "o desenho do jogador no porte maximo")
	assert_eq(ringue.inimigo.visual.tamanho, TelaDebug.PORTE_MAXIMO, "o desenho do rival no porte maximo")
	assert_true(_encostados(ringue), "distancia de contato")
	var com_texto: int = 0
	var so_marca: int = 0
	var textos_vistos: int = 0
	var marca_cedeu: int = 0
	var tinha_texto: bool = false
	# Dois ciclos de 3 s, amostrados a cada 10 quadros de 1/600 s
	for _amostra: int in 420:
		await wait_process_frames(10)
		var tem_texto: bool = false
		for no: Node in ringue.leitura.get_children():
			if no is Label and (no as Label).text == Ringue.TEXTO_DA_PROVA and (no as Label).visible:
				tem_texto = true
		if tem_texto:
			com_texto += 1
			# Escondida com tempo sobrando (cedeu a vez, nao expirou) a um texto sobre o meio dela, nao so de raspao
			var meio: float = (ringue.marca.get_global_transform() * MarcaJogador.AREA_DA_MARCA).get_center().x
			if not ringue.marca.visible and ringue.marca.resta > 0.0:
				for no: Node in ringue.leitura.get_children():
					var texto: Label = no as Label
					if texto != null and texto.text == Ringue.TEXTO_DA_PROVA:
						var area: Rect2 = texto.get_global_rect()
						marca_cedeu += int(area.position.x <= meio and meio <= area.end.x)
			if not tinha_texto:
				textos_vistos += 1
		elif ringue.marca.visible:
			so_marca += 1
		tinha_texto = tem_texto
	assert_gt(com_texto, 0, "ha instante com o texto na tela")
	assert_gt(so_marca, 0, "ha instante sem texto com a marca visivel")
	assert_gt(textos_vistos, 1, "o texto e reemitido")
	assert_gt(marca_cedeu, 0, "ha instante com o texto na tela e a marca cedendo a vez")
	assert_true(_encostados(ringue), "seguem colados")
	Lutador.sem_visual = sem_visual
	Dados._estado_inicial()


func test_selecao_n_e_aviario_n_com_5_semeiam_5_galos_e_abrem_a_cena_certa() -> void:
	_abre("selecao_5")
	assert_eq(_destino, "res://menus/SelecionarGalo.tscn", "selecao_5 abre SelecionarGalo")
	assert_eq(Dados.get_galos().size(), 5, "selecao_5 semeia 5 galos")
	assert_eq(Dados.caminho_save, TelaDebug.CAMINHO_SAVE_TEMPORARIO, "o save semeado e o temporario")
	assert_not_null(add_child_autofree(load(_destino).instantiate()), "a selecao instancia")
	assert_eq(GameState.ultimo_estado["fase"], "selecao", "fase selecao publicada na ponte")
	_destino = ""
	_abre("aviario_5")
	assert_eq(_destino, "res://menus/Aviario.tscn", "aviario_5 abre Aviario")
	assert_eq(Dados.get_galos().size(), 5, "aviario_5 recomeca e semeia 5 galos (nao soma 10)")
	assert_not_null(add_child_autofree(load(_destino).instantiate()), "o aviario instancia")
	assert_eq(GameState.ultimo_estado["fase"], "aviario", "fase aviario publicada na ponte")
	_abre("selecao_1")
	assert_eq(Dados.get_galos().size(), 1, "N = 1 deixa so o galo inicial")
