extends GutTest

# Fluxo do Rei dos Galos (#7): entrada na Selecao, avanco do campeao na vitoria do Ringue e leitura pura da cena do Rei.
# Testa as decisoes extraidas (`SelecionarGalo.prepara_batalha`, `Ringue.prepara_destino`) sem trocar a cena do runner.

const CENA_SELECAO := "res://menus/SelecionarGalo.tscn"
const CENA_REI := "res://menus/ReiDosGalos.tscn"
const CENA_LUTA := "res://Ringue.tscn"
const DESTINO_REI := "res://menus/ReiDosGalos.tscn"
const DESTINO_RESULTADO := "res://menus/LutaConcluida.tscn"

const RACA_JOGADOR := "Rhode Island Red"
const RACA_INIMIGO := "Galo 16 Bits"

var _dinheiro: float = 0.0
var _galo_selecionado: Galo = null
var _galo_inimigo: Galo = null
var _tipo_luta: Variant = null
var _resultado_luta: Variant = null
var _valor_aposta: float = 0.0
var _campeao: int = -1


func before_each() -> void:
	_dinheiro = Dados.dinheiro
	_galo_selecionado = Global.galo_selecionado
	_galo_inimigo = Global.galo_inimigo
	_tipo_luta = Global.tipo_luta_iniciado
	_resultado_luta = Global.resultado_luta
	_valor_aposta = Global.valor_aposta
	_campeao = Global.campeao
	Dados.dinheiro = 160.0
	Global.reseta_campeao()
	Global.galo_selecionado = null
	GameState.ringue = null


func after_each() -> void:
	GameState.ringue = null
	Dados.dinheiro = _dinheiro
	Global.galo_selecionado = _galo_selecionado
	Global.galo_inimigo = _galo_inimigo
	Global.tipo_luta_iniciado = _tipo_luta
	Global.resultado_luta = _resultado_luta
	Global.valor_aposta = _valor_aposta
	Global.campeao = _campeao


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


func _selecao(com_galo: bool) -> Node:
	var selecao: Node = _cena(CENA_SELECAO)
	# A grade pre-seleciona o 1o galo no _ready; o teste fixa o estado que quer
	selecao.galo_selecionado = _galo(RACA_JOGADOR) if com_galo else null
	return selecao


# Ringue do Rei com o campeao pedido e o resultado da luta ja decidido (sem simular a luta)
func _ringue(tipo: Variant, campeao: int, resultado: Variant) -> Ringue:
	Global.set_tipo_luta_iniciado(tipo)
	Global.campeao = campeao
	Global.set_galo_selecionado(_galo(RACA_JOGADOR))
	Global.set_galo_inimigo(_galo(RACA_INIMIGO))
	var ringue: Ringue = _cena(CENA_LUTA) as Ringue
	ringue.resultado_luta = resultado
	return ringue


func test_C110_reabrir_rei_dos_galos_nao_avanca_o_campeao() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.reseta_campeao()
	Global.proximo_campeao()
	_cena(CENA_REI)
	assert_eq(Global.get_campeao(), 0, "C110: 1a abertura do Rei deixa o campeao em 0")
	_cena(CENA_REI)
	assert_eq(Global.get_campeao(), 0, "C110: 2a abertura do Rei deixa o campeao em 0")


func test_C111_batalhar_no_rei_avanca_o_campeao_e_seta_o_galo() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	var selecao: Node = _selecao(true)
	assert_eq(Global.get_campeao(), -1, "C111: antes do Batalhar o campeao e -1")
	var destino: Variant = selecao.prepara_batalha()
	assert_eq(Global.get_campeao(), 0, "C111: Batalhar no Rei avanca o campeao de -1 para 0")
	assert_eq(destino, DESTINO_REI, "C111: destino e a cena do Rei")
	assert_eq(Global.galo_selecionado, selecao.galo_selecionado, "C111: galo selecionado setado no Global")


func test_C112_vitoria_com_campeao_0_vai_ao_rei_e_avanca_para_1() -> void:
	var ringue: Ringue = _ringue(Global.tipo_luta.REI_DOS_GALOS, 0, Global.resultado.GANHOU)
	assert_eq(ringue.prepara_destino(), DESTINO_REI, "C112: vitoria com campeao 0 abre o Rei")
	assert_eq(Global.get_campeao(), 1, "C112: campeao 0 passa a 1")


func test_C113_vitoria_com_campeao_3_vai_ao_rei_e_avanca_para_4() -> void:
	var ringue: Ringue = _ringue(Global.tipo_luta.REI_DOS_GALOS, 3, Global.resultado.GANHOU)
	assert_eq(ringue.prepara_destino(), DESTINO_REI, "C113: vitoria com campeao 3 abre o Rei")
	assert_eq(Global.get_campeao(), 4, "C113: campeao 3 passa a 4")


func test_C114_vitoria_com_campeao_4_conclui_como_rei_dos_galos_sem_avancar() -> void:
	var ringue: Ringue = _ringue(Global.tipo_luta.REI_DOS_GALOS, 4, Global.resultado.GANHOU)
	assert_eq(ringue.prepara_destino(), DESTINO_RESULTADO, "C114: vitoria com campeao 4 vai a LutaConcluida")
	assert_eq(Global.get_resultado_luta(), Global.resultado.REI_DOS_GALOS, "C114: resultado e REI_DOS_GALOS")
	assert_eq(Global.get_campeao(), 4, "C114: campeao segue 4, nunca 5")


func test_C115_derrota_no_rei_conclui_como_perdeu_sem_avancar() -> void:
	var ringue: Ringue = _ringue(Global.tipo_luta.REI_DOS_GALOS, 2, Global.resultado.PERDEU)
	assert_eq(ringue.prepara_destino(), DESTINO_RESULTADO, "C115: derrota no Rei vai a LutaConcluida")
	assert_eq(Global.get_campeao(), 2, "C115: campeao segue 2 na derrota")
	assert_eq(Global.get_resultado_luta(), Global.resultado.PERDEU, "C115: resultado e PERDEU")


func test_C116_vitoria_na_rinha_com_campeao_residual_nao_avanca() -> void:
	var ringue: Ringue = _ringue(Global.tipo_luta.RINHA, 2, Global.resultado.GANHOU)
	assert_eq(ringue.prepara_destino(), DESTINO_RESULTADO, "C116: vitoria na Rinha vai a LutaConcluida")
	assert_eq(Global.get_campeao(), 2, "C116: campeao residual segue 2 na Rinha")


func test_C117_batalhar_sem_galo_nao_altera_nada() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	var selecao: Node = _selecao(false)
	var sentinela: Galo = _galo(RACA_INIMIGO)
	Global.galo_selecionado = sentinela
	Global.campeao = 2
	Dados.dinheiro = 160.0
	var destino: Variant = selecao.prepara_batalha()
	assert_null(destino, "C117: sem galo nao ha destino")
	assert_eq(Global.galo_selecionado, sentinela, "C117: galo_selecionado do Global intacto")
	assert_eq(Global.get_campeao(), 2, "C117: campeao intacto")
	assert_eq(Dados.dinheiro, 160.0, "C117: dinheiro intacto (entrada da Rinha nao cobrada)")


func test_C118_sequencia_completa_de_entrada_nomes_por_fase() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	var nomes: Array[String] = ["Wendel", "Viniboy", "Wilk", "Maneka", "Laerte"]
	var selecao: Node = _selecao(true)
	selecao.prepara_batalha()
	for fase: int in range(5):
		if fase > 0:
			Global.proximo_campeao()
		assert_eq(Global.get_campeao(), fase, "C118: campeao na fase %d" % fase)
		assert_eq(Global.get_nome_campeao(), nomes[fase], "C118: nome da fase %d" % fase)
		assert_not_null(Global.get_galo_campeao(), "C118: galo do campeao existe na fase %d" % fase)
