extends GutTest

# Apagar progresso: `Dados.apaga_progresso` volta ao estado inicial e preserva as opcoes de toque; a tela Opcoes pede
# confirmacao em dois toques (o 1o arma, o 2o apaga), Cancelar e Voltar desarmam. O save e o temporario do GUT
# (`Dados.caminho_save`); o estado de Dados, Global e o save sao restaurados no after_each.

const CENA_OPCOES: String = "res://menus/Opcoes.tscn"
const CENA_MENU: String = "res://menus/MenuIniciar.tscn"
const RELOGIO: int = 1800000000
const DINHEIRO_ALTO: float = 999.0
const TEXTO_APAGAR: String = "Apagar progresso"
const TEXTO_CONFIRMAR: String = "Tem certeza? Apaga tudo"

var _destinos: Array[String] = []
var _dinheiro: float = 0.0
var _galos: Array[Galo] = []
var _racao: int = 0
var _fama: int = 0
var _vencidas: PackedStringArray = PackedStringArray()
var _prologo: bool = false
var _granja: Dictionary = {}
var _relogio: Callable = Callable()
var _campeao: int = -1
var _origem: String = ""


func before_each() -> void:
	_destinos.clear()
	_dinheiro = Dados.dinheiro
	_galos = Dados.galos.duplicate()
	_racao = Dados.qtd_racao_especial
	_fama = Dados.fama
	_vencidas = Dados.lutas_vencidas.duplicate()
	_prologo = Dados.prologo_visto
	_granja = Dados.granja.duplicate()
	_relogio = Dados.relogio
	_campeao = Global.campeao
	_origem = Global.origem
	Dados.relogio = func() -> int: return RELOGIO
	_grava_opcoes_padrao()


func after_each() -> void:
	Dados.dinheiro = _dinheiro
	Dados.galos = _galos
	Dados.qtd_racao_especial = _racao
	Dados.fama = _fama
	Dados.lutas_vencidas = _vencidas
	Dados.prologo_visto = _prologo
	Dados.granja = _granja
	Dados.relogio = _relogio
	Global.campeao = _campeao
	Global.origem = _origem
	_grava_opcoes_padrao()


func _grava_opcoes_padrao() -> void:
	SaveUsuario.grava_opcoes(Dados.caminho_save, ControlesToqueConfig.MODO_PADRAO, ControlesToqueConfig.CANHOTO_PADRAO)


# Monta um progresso avancado em todos os campos que o reset deve zerar
func _progresso_avancado() -> void:
	Dados.dinheiro = DINHEIRO_ALTO
	Dados.galos.append(GaloManager.get_galo_por_raca(Dados.RACA_INICIAL))
	Dados.qtd_racao_especial = 5
	Dados.fama = 3
	Dados.lutas_vencidas = PackedStringArray([CampanhaDef.padrao().bairros[0].lutas[0].id])
	Dados.prologo_visto = true
	Dados.granja = {}
	Global.origem = "res://menus/Loja.tscn"
	Global.campeao = 2


func _opcoes() -> Control:
	var no: Control = (load(CENA_OPCOES) as PackedScene).instantiate() as Control
	no.set("trocar_cena", func(destino: String) -> void: _destinos.append(destino))
	add_child_autofree(no)
	await get_tree().process_frame
	return no


func _botao(no: Control, nome: String) -> Button:
	return no.get_node(nome) as Button


# --- Dados.apaga_progresso ---


func test_reset_preserva_as_opcoes_de_toque() -> void:
	SaveUsuario.grava_opcoes(Dados.caminho_save, ControlesToqueConfig.ModoStick.FIXO, true)
	_progresso_avancado()
	Dados.apaga_progresso()
	var opcoes: Dictionary = SaveUsuario.le_opcoes(Dados.caminho_save)
	assert_eq(opcoes["modo"], ControlesToqueConfig.ModoStick.FIXO, "o reset mantem o modo do stick")
	assert_eq(opcoes["canhoto"], true, "o reset mantem o canhoto")


func test_reset_zera_cada_campo_e_grava_o_estado_inicial() -> void:
	_progresso_avancado()
	assert_ne(Dados.galos.size(), 1, "fixture: o plantel nao esta no inicial antes do reset")
	Dados.apaga_progresso()
	assert_eq(Dados.dinheiro, Balanceamento.padrao().dinheiro_inicial, "dinheiro volta ao inicial")
	assert_eq(Dados.galos.size(), 1, "so o galo inicial")
	assert_eq(Dados.galos[0].get_raca(), Dados.RACA_INICIAL, "o galo inicial e a raca inicial")
	assert_eq(Dados.qtd_racao_especial, 0, "racao zerada")
	assert_eq(Dados.fama, 0, "fama zerada")
	assert_true(Dados.lutas_vencidas.is_empty(), "nenhuma luta vencida")
	assert_false(Dados.prologo_visto, "prologo nao visto")
	assert_eq(Dados.granja, GranjaRegras.estado_inicial(EstruturaDef.catalogo(), RELOGIO), "granja no estado inicial")
	var lido: Variant = SaveUsuario.le(Dados.caminho_save)
	assert_true(lido is Dictionary, "o reset grava o save")
	if lido is Dictionary:
		assert_eq((lido as Dictionary)["dinheiro"], Balanceamento.padrao().dinheiro_inicial, "o save gravado tem o dinheiro inicial")
		assert_eq(((lido as Dictionary)["galos"] as Array).size(), 1, "o save gravado tem so o galo inicial")


# --- Tela Opcoes: dois passos ---


func test_um_toque_so_arma_e_nao_apaga() -> void:
	_progresso_avancado()
	var opcoes: Control = await _opcoes()
	_botao(opcoes, "Apagar").button_down.emit()
	assert_eq(_botao(opcoes, "Apagar").text, TEXTO_CONFIRMAR, "o 1o toque troca o rotulo para a confirmacao")
	assert_true((opcoes.get_node("Cancelar") as Control).visible, "o 1o toque mostra o Cancelar")
	assert_eq(Dados.dinheiro, DINHEIRO_ALTO, "um toque so nao apaga o dinheiro")
	assert_eq(Dados.galos.size(), 2, "um toque so nao apaga o plantel")


func test_cancelar_desarma_sem_apagar() -> void:
	_progresso_avancado()
	var opcoes: Control = await _opcoes()
	_botao(opcoes, "Apagar").button_down.emit()
	(opcoes.get_node("Cancelar") as Button).button_down.emit()
	assert_eq(_botao(opcoes, "Apagar").text, TEXTO_APAGAR, "Cancelar volta o rotulo ao normal")
	assert_false((opcoes.get_node("Cancelar") as Control).visible, "Cancelar some depois de desarmar")
	assert_eq(Dados.dinheiro, DINHEIRO_ALTO, "Cancelar nao apaga")
	_botao(opcoes, "Apagar").button_down.emit()
	assert_eq(Dados.dinheiro, DINHEIRO_ALTO, "depois do Cancelar, um toque volta a so armar")


func test_segundo_toque_apaga_mostra_aviso_e_zera_a_sessao() -> void:
	_progresso_avancado()
	var opcoes: Control = await _opcoes()
	_botao(opcoes, "Apagar").button_down.emit()
	_botao(opcoes, "Apagar").button_down.emit()
	assert_eq(Dados.dinheiro, Balanceamento.padrao().dinheiro_inicial, "o 2o toque apaga o progresso")
	assert_eq((opcoes.get_node("Aviso") as Label).text, "Progresso apagado", "confirmacao curta na tela")
	assert_eq(_botao(opcoes, "Apagar").text, TEXTO_APAGAR, "depois de apagar o botao volta ao normal")
	assert_eq(Global.origem, "", "a origem da sessao e zerada")
	assert_eq(Global.campeao, -1, "o campeao da sessao volta a -1 (reseta_campeao)")


func test_voltar_desarma_e_nao_apaga() -> void:
	_progresso_avancado()
	var opcoes: Control = await _opcoes()
	_botao(opcoes, "Apagar").button_down.emit()
	_botao(opcoes, "Voltar").button_down.emit()
	assert_eq(_destinos, [CENA_MENU] as Array[String], "Voltar leva ao menu")
	var de_novo: Control = await _opcoes()
	assert_eq(_botao(de_novo, "Apagar").text, TEXTO_APAGAR, "reabrir a tela ja vem desarmada")
	assert_eq(Dados.dinheiro, DINHEIRO_ALTO, "sair da tela nao apaga")


func test_apagar_mantem_as_opcoes_de_toque_na_tela() -> void:
	SaveUsuario.grava_opcoes(Dados.caminho_save, ControlesToqueConfig.ModoStick.FIXO, true)
	_progresso_avancado()
	var opcoes: Control = await _opcoes()
	_botao(opcoes, "Apagar").button_down.emit()
	_botao(opcoes, "Apagar").button_down.emit()
	var lidas: Dictionary = SaveUsuario.le_opcoes(Dados.caminho_save)
	assert_eq(lidas["modo"], ControlesToqueConfig.ModoStick.FIXO, "o reset pela tela mantem o modo do stick")
	assert_eq(lidas["canhoto"], true, "o reset pela tela mantem o canhoto")


# --- Menu depois de apagar ---


func test_menu_depois_de_apagar_mostra_jogar_e_saldo_inicial() -> void:
	_progresso_avancado()
	var opcoes: Control = await _opcoes()
	_botao(opcoes, "Apagar").button_down.emit()
	_botao(opcoes, "Apagar").button_down.emit()
	var menu: Control = (load(CENA_MENU) as PackedScene).instantiate() as Control
	add_child_autofree(menu)
	await get_tree().process_frame
	assert_eq((menu.get("botao_campanha") as Button).text, "Novo jogo", "o menu depois do reset mostra Novo jogo, nao Continuar")
	assert_eq((menu.get_node("Dinheiro") as Label).text, Formato.dinheiro(Balanceamento.padrao().dinheiro_inicial), "saldo inicial no menu")
