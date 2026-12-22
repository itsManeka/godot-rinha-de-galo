extends GutTest

# Autoload GameState: instancia a cena de cada fase com `Global`/`Dados` conhecidos e confere o dicionario que ele monta
# (`GameState.ultimo_estado`), sem web. O montador puro (PonteEstado) e testado em test_game_state.gd.

const CENA_MENU := "res://menus/MenuIniciar.tscn"
const CENA_OPCOES := "res://menus/Opcoes.tscn"
const CENA_SELECAO :="res://menus/SelecionarGalo.tscn"
const CENA_REI := "res://menus/ReiDosGalos.tscn"
const CENA_LUTA := "res://Ringue.tscn"
const CENA_RESULTADO := "res://menus/LutaConcluida.tscn"
const CENA_LOJA := "res://menus/Loja.tscn"

const RACA_JOGADOR := "Rhode Island Red"
const RACA_INIMIGO := "Galo 16 Bits"

var _dinheiro: float = 0.0
var _galo_selecionado: Galo = null
var _galo_inimigo: Galo = null
var _tipo_luta: Variant = null
var _resultado_luta: Variant = null
var _valor_aposta: float = 0.0
var _campeao: int = -1
var _racao: int = 0


func before_each() -> void:
	_dinheiro = Dados.dinheiro
	_galo_selecionado = Global.galo_selecionado
	_galo_inimigo = Global.galo_inimigo
	_tipo_luta = Global.tipo_luta_iniciado
	_resultado_luta = Global.resultado_luta
	_valor_aposta = Global.valor_aposta
	_campeao = Global.campeao
	_racao = Dados.qtd_racao_especial
	Dados.dinheiro = 160.0
	Global.reseta_campeao()
	GameState.fase = ""
	GameState.raca_selecionada = ""
	GameState.sub_menu = ""
	GameState.ultimo_estado = {}
	GameState.ringue = null


func after_each() -> void:
	Input.action_release("ataque")
	GameState.ringue = null
	Dados.dinheiro = _dinheiro
	Global.galo_selecionado = _galo_selecionado
	Global.galo_inimigo = _galo_inimigo
	Global.tipo_luta_iniciado = _tipo_luta
	Global.resultado_luta = _resultado_luta
	Global.valor_aposta = _valor_aposta
	Global.campeao = _campeao
	Dados.qtd_racao_especial = _racao


func _cena(caminho: String) -> Node:
	var cena: PackedScene = load(caminho) as PackedScene
	assert_not_null(cena, "%s carrega" % caminho)
	var no: Node = cena.instantiate()
	add_child_autofree(no)
	return no


func _galo(raca: String) -> Galo:
	var galo: Galo = GaloManager.get_galo_por_raca(raca)
	assert_not_null(galo, "raca %s existe no catalogo" % raca)
	return galo


func _ringue() -> Ringue:
	Global.set_galo_selecionado(_galo(RACA_JOGADOR))
	Global.set_galo_inimigo(_galo(RACA_INIMIGO))
	return _cena(CENA_LUTA) as Ringue


# Estado publicado; hook que nao publicou deixa o valor "<ausente>" (falha de assert legivel, nao erro de chave)
func _estado() -> Dictionary:
	var ausente: Dictionary = {
		"fase": "<ausente>",
		"dinheiro": -1.0,
		"campeao": -99,
		"campeao_nome": "<ausente>",
		"galo": "<ausente>",
		"resultado": "<ausente>",
		"tipo_luta": "<ausente>",
	}
	ausente.merge(GameState.ultimo_estado, true)
	return ausente


# Texto do project.godot, secao [autoload], na ordem do arquivo
func _autoloads_na_ordem() -> Array[String]:
	var nomes: Array[String] = []
	var secao: String = ""
	for linha: String in FileAccess.get_file_as_string("res://project.godot").split("\n"):
		var limpa: String = linha.strip_edges()
		if limpa.begins_with("["):
			secao = limpa
		elif secao == "[autoload]" and limpa.contains("="):
			nomes.append(limpa.split("=")[0])
	return nomes


func test_C15_fase_menu_ao_instanciar_menu_iniciar() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.campeao = 3
	_cena(CENA_MENU)
	var estado: Dictionary = _estado()
	assert_eq(estado["fase"], "menu", "C15: MenuIniciar publica a fase menu")
	assert_eq(estado["tipo_luta"], "", "C15: menu nao herda o tipo da luta anterior")
	assert_eq(estado["campeao"], -1, "C15: menu nao herda o campeao anterior")
	assert_eq(estado["galo"], "", "C15: menu sem galo")


func test_C41_fase_selecao_ao_instanciar_selecionar_galo() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	_cena(CENA_SELECAO)
	assert_eq(_estado()["fase"], "selecao", "C41: SelecionarGalo publica a fase selecao")


func test_C42_fase_rei_ao_instanciar_rei_dos_galos() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.proximo_campeao()
	_cena(CENA_REI)
	assert_eq(_estado()["fase"], "rei", "C42: ReiDosGalos publica a fase rei")


func test_C43_fase_luta_ao_instanciar_ringue() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	_ringue()
	assert_eq(_estado()["fase"], "luta", "C43: Ringue publica a fase luta")


func test_C44_fase_resultado_ao_instanciar_luta_concluida() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.set_dados_luta(Global.resultado.GANHOU, 100.0)
	_cena(CENA_RESULTADO)
	assert_eq(_estado()["fase"], "resultado", "C44: LutaConcluida publica a fase resultado")


func test_C134_fase_loja_ao_instanciar_loja() -> void:
	_cena(CENA_LOJA)
	assert_eq(_estado()["fase"], "loja", "C134: Loja publica a fase loja no _ready")
	assert_eq(_estado()["dinheiro"], 160.0, "C134: Loja publica o saldo corrente ao abrir")


func test_C135_compra_republica_dinheiro_menor_e_recusa_nao_altera() -> void:
	var preco: float = Balanceamento.padrao().preco_racao
	var loja: Control = _cena(CENA_LOJA) as Control
	var antes: float = _estado()["dinheiro"]
	assert_eq(antes, 160.0, "C135: saldo publicado antes da compra")
	loja._on_Racao_button_down()
	assert_eq(_estado()["dinheiro"], antes - preco, "C135: compra republica o saldo menos o preco da racao")
	assert_lt(_estado()["dinheiro"], antes, "C135: saldo publicado ficou menor")
	# compra recusada: o saldo (60) nao cobre outra racao (100)
	var apos_compra: float = _estado()["dinheiro"]
	loja._on_Racao_button_down()
	assert_eq(_estado()["dinheiro"], apos_compra, "C135: compra recusada nao altera o dinheiro publicado")
	assert_eq(Dados.get_dinheiro(), apos_compra, "C135: compra recusada nao debita Dados")


func test_C16_dinheiro_e_o_saldo_corrente_de_dados() -> void:
	# (a) selecao da Rinha com Dados inicial = 160
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	_cena(CENA_SELECAO)
	assert_eq(_estado()["dinheiro"], 160.0, "C16: selecao com Dados inicial publica 160")
	# (b) saldo diferente do inicial e publicado como esta
	Dados.dinheiro = 333.0
	_cena(CENA_SELECAO)
	assert_eq(_estado()["dinheiro"], 333.0, "C16: selecao publica o saldo corrente de Dados")
	# (c) resultado: o saldo ja inclui o ganho (cache 30 + 10% do pote de 100 = 40, nem 0 nem os 20 do Batalhar)
	Dados.dinheiro = 160.0
	var feitos_antes: Dictionary = Global.feitos_luta
	Global.feitos_luta = {}
	Global.set_dados_luta(Global.resultado.GANHOU, 100.0)
	_cena(CENA_RESULTADO)
	Global.feitos_luta = feitos_antes
	assert_eq(_estado()["dinheiro"], 200.0, "C16: resultado publica o saldo com o ganho somado (160 + 40)")


func test_C17_campeao_e_nome_por_fase() -> void:
	# Menu e Selecao do Rei: sem campeao, mesmo com campeao residual
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.campeao = 3
	_cena(CENA_MENU)
	assert_eq(_estado()["campeao"], -1, "C17: menu -> campeao -1")
	assert_eq(_estado()["campeao_nome"], "", "C17: menu -> campeao_nome vazio")
	Global.reseta_campeao()
	_cena(CENA_SELECAO)
	assert_eq(_estado()["campeao"], -1, "C17: selecao do Rei -> campeao -1")
	assert_eq(_estado()["campeao_nome"], "", "C17: selecao do Rei -> campeao_nome vazio")
	# 1a tela do Rei: Wendel (o avanco acontece antes de abrir a cena, no Batalhar)
	Global.proximo_campeao()
	_cena(CENA_REI)
	assert_eq(_estado()["campeao"], 0, "C17: 1a tela do Rei -> campeao 0")
	assert_eq(_estado()["campeao_nome"], "Wendel", "C17: 1a tela do Rei -> Wendel")
	# Rinha: -1 mesmo com campeao residual de uma partida do Rei
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.campeao = 2
	_ringue()
	assert_eq(_estado()["campeao"], -1, "C17: luta da Rinha -> campeao -1")
	assert_eq(_estado()["campeao_nome"], "", "C17: luta da Rinha -> campeao_nome vazio")


func test_C18_tipo_luta_reflete_o_global_na_selecao_e_na_luta() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	_cena(CENA_SELECAO)
	assert_eq(_estado()["tipo_luta"], "rinha", "C18: selecao vinda da Rinha")
	_ringue()
	assert_eq(_estado()["tipo_luta"], "rinha", "C18: luta vinda da Rinha")
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	_cena(CENA_SELECAO)
	assert_eq(_estado()["tipo_luta"], "rei", "C18: selecao vinda do Mestre")
	_ringue()
	assert_eq(_estado()["tipo_luta"], "rei", "C18: luta do Rei dos Galos")


func test_C19_galo_e_a_raca_do_galo_selecionado_na_selecao() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	_cena(CENA_SELECAO)
	var esperado: String = Dados.get_galos()[0].get_raca()
	assert_ne(esperado, "", "C19: o galo inicial tem raca")
	assert_eq(_estado()["galo"], esperado, "C19: galo publicado e a raca do galo pre-selecionado")
	assert_eq(_estado()["galo"], RACA_JOGADOR, "C19: o 1o galo e o Rhode Island Red")


func test_C20_ataques_so_incrementa_quando_ataque_dispara() -> void:
	# Sem await antes do press: `is_action_just_pressed` compara o frame do press com o frame corrente
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	var ringue: Ringue = _ringue()
	var jogador: Jogador = ringue.get_jogador()
	jogador._physics_process(0.016)
	assert_eq((GameState.montar()["jogador"] as Dictionary)["ataques"], 0, "C20: tick sem input nao conta ataque")
	Input.action_press("ataque")
	jogador._physics_process(0.016)
	assert_eq((GameState.montar()["jogador"] as Dictionary)["ataques"], 1, "C20: ataque injetado conta 1")
	Input.action_release("ataque")
	await wait_process_frames(2)
	jogador.estado = Lutador.Estado.LIVRE
	jogador._physics_process(0.016)
	assert_eq((GameState.montar()["jogador"] as Dictionary)["ataques"], 1, "C20: tick sem input depois do ataque nao conta")


func test_C21_resultado_ganhou_na_rinha() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.set_dados_luta(Global.resultado.GANHOU, 100.0)
	_cena(CENA_RESULTADO)
	assert_eq(_estado()["resultado"], "ganhou", "C21: GANHOU na Rinha vira ganhou")


func test_C45_resultado_perdeu_e_empate_na_rinha() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.set_dados_luta(Global.resultado.PERDEU, 100.0)
	_cena(CENA_RESULTADO)
	assert_eq(_estado()["resultado"], "perdeu", "C45: PERDEU na Rinha vira perdeu")
	Global.set_dados_luta(Global.resultado.EMPATE, 100.0)
	_cena(CENA_RESULTADO)
	assert_eq(_estado()["resultado"], "empate", "C45: EMPATE na Rinha vira empate")


func test_C46_resultado_rei_na_vitoria_e_perdeu_na_derrota_do_rei() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.set_dados_luta(Global.resultado.REI_DOS_GALOS, 0.0)
	_cena(CENA_RESULTADO)
	assert_eq(_estado()["resultado"], "rei", "C46: vitoria do Rei dos Galos vira rei")
	Global.set_dados_luta(Global.resultado.PERDEU, 0.0)
	_cena(CENA_RESULTADO)
	assert_eq(_estado()["resultado"], "perdeu", "C46: derrota no Rei vira perdeu")


func test_C22_fora_da_web_debug_nao_publica_posicao_por_frame_e_so_publica_quando_o_par_muda() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	var antes: int = PonteEstado.avaliacoes_js
	var ringue: Ringue = _ringue()
	assert_false(ringue.is_physics_processing(), "C22: headless/release: Ringue nao processa por frame")
	assert_eq(PonteEstado.avaliacoes_js, antes, "C22: nenhuma chamada a JavaScriptBridge")
	# A decisao de publicar so olha o par (x, y) arredondado (e o contador de ataques)
	var jogador: Jogador = ringue.get_jogador()
	assert_false(GameState.atualizar_posicoes(), "C22: sem mudanca desde a entrada na luta, nao publica")
	jogador.global_position = Vector2(10.0, 10.0)
	assert_true(GameState.atualizar_posicoes(), "C22: par mudou, publica")
	jogador.global_position = Vector2(10.2, 9.8)
	assert_false(GameState.atualizar_posicoes(), "C22: mesmo par arredondado, nao publica")
	jogador.global_position = Vector2(11.0, 10.0)
	assert_true(GameState.atualizar_posicoes(), "C22: par arredondado mudou, publica")
	assert_eq(PonteEstado.avaliacoes_js, antes, "C22: publicar em headless continua sem chamar JavaScriptBridge")


func test_C203_cenas_de_menu_e_luta_publicam_tela_e_safe() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	_cena(CENA_MENU)
	var menu: Dictionary = GameState.ultimo_estado
	assert_true(menu.has("tela") and menu.has("safe"), "C203: menu publica tela e safe")
	_ringue()
	var luta: Dictionary = GameState.ultimo_estado
	assert_true(luta.has("tela") and luta.has("safe"), "C203: luta publica tela e safe")
	assert_eq(str((luta["tela"] as Dictionary).keys()), str((menu["tela"] as Dictionary).keys()), "C203: mesmas chaves")
	var tela: Dictionary = luta["tela"] as Dictionary
	var janela: Vector2 = Vector2(float(tela["largura"]), float(tela["altura"]))
	var logico: Vector2 = Vector2(float(tela["logica_largura"]), float(tela["logica_altura"]))
	assert_eq(tela["escala"], int(SafeAreaFonte.fator_escala(janela, logico)), "C203: escala coerente com a janela publicada")
	assert_eq(tela["fator"], SafeAreaFonte.fator_efetivo(MundoSubViewport.variante_atual(), janela, logico), "C512: tela.fator = fator efetivo da janela publicada")
	assert_eq(tela["logica_largura"], 480, "C203: quadro logico 480 publicado na luta")
	assert_eq(tela["logica_altura"], 270, "C203: quadro logico 270 publicado na luta")


func test_C206_mudar_a_safe_area_republica_com_os_insets_novos() -> void:
	var fonte_antiga: Callable = GameState.fonte_safe_insets
	var insets_antigos: Dictionary = GameState.safe_insets
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	_cena(CENA_MENU)
	assert_eq((GameState.ultimo_estado["safe"] as Dictionary)["esq"], 0, "C206: sem override, esq 0")
	GameState.fonte_safe_insets = func() -> Dictionary: return {"esq": 24, "topo": 5, "dir": 7, "base": 9}
	GameState.recalcular_safe_area()
	var safe: Dictionary = GameState.ultimo_estado["safe"] as Dictionary
	assert_eq(safe["esq"], 24, "C206: safe.esq republicado")
	assert_eq(safe["topo"], 5, "C206: safe.topo republicado")
	assert_eq(safe["dir"], 7, "C206: safe.dir republicado")
	assert_eq(safe["base"], 9, "C206: safe.base republicado")
	GameState.fonte_safe_insets = fonte_antiga
	GameState.recalcular_safe_area()
	GameState.safe_insets = insets_antigos


func test_C23_menu_iniciar_do_smoke_existente_segue_verde_com_o_autoload() -> void:
	var cena: PackedScene = load(CENA_MENU) as PackedScene
	var menu: Control = cena.instantiate() as Control
	add_child_autofree(menu)
	assert_true(menu.is_inside_tree(), "C23: MenuIniciar instancia com o GameState registrado")
	assert_not_null(get_tree().root.get_node_or_null("GameState"), "C23: GameState e autoload")


func test_C24_game_state_registrado_depois_de_dados_global_e_galo_manager() -> void:
	var nomes: Array[String] = _autoloads_na_ordem()
	var posicao: int = nomes.find("GameState")
	assert_gt(posicao, -1, "C24: GameState esta em [autoload]")
	for anterior: String in ["Dados", "Global", "GaloManager"]:
		assert_gt(posicao, nomes.find(anterior), "C24: GameState depois de %s" % anterior)
		assert_gt(nomes.find(anterior), -1, "C24: %s esta em [autoload]" % anterior)


func _sub_publicado() -> String:
	return str((_estado().get("menu", {}) as Dictionary).get("sub", "<ausente>"))


# C2236 [mutacao]: Sobre aberto publica "sobre"; Opcoes (cena `Opcoes.tscn`) publica "opcoes", valor distinto; fechar volta ""
func test_C2236_sobre_publica_sobre_opcoes_publica_opcoes_e_fechar_volta_vazio() -> void:
	var menu: Control = _cena(CENA_MENU) as Control
	assert_eq(_sub_publicado(), "", "C2236: menu recem aberto sem subtela")
	(menu.get_node("Sobre") as Button).button_down.emit()
	await get_tree().process_frame
	assert_eq(_estado()["fase"], "menu", "C2236: Sobre aberto segue na fase menu")
	var sub_sobre: String = _sub_publicado()
	assert_eq(sub_sobre, "sobre", "C2236: Sobre aberto publica sobre")
	(menu.get_node("Infos/Fechar") as Button).button_down.emit()
	assert_eq(_sub_publicado(), "", "C2236: fechar o Sobre volta vazio")
	_cena(CENA_OPCOES)
	assert_eq(_estado()["fase"], "menu", "C2236: Opcoes segue na fase menu")
	var sub_opcoes: String = _sub_publicado()
	assert_eq(sub_opcoes, "opcoes", "C2236: Opcoes aberto publica opcoes")
	assert_ne(sub_sobre, sub_opcoes, "C2236: sobre e opcoes sao valores distintos")
	_cena(CENA_MENU)
	assert_eq(_sub_publicado(), "", "C2236: voltar ao menu zera a subtela")


func test_C2234_luta_com_subtela_pendente_nao_publica_menu_sub() -> void:
	GameState.publicar("menu", "sobre")
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	_ringue()
	assert_eq(_estado()["fase"], "luta", "C2234: Ringue publica a fase luta")
	assert_eq(_sub_publicado(), "", "C2234: menu.sub vazio na luta mesmo com sub_menu pendente no autoload")
	GameState.sub_menu = ""
