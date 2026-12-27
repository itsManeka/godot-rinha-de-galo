extends GutTest

# f975 T7: o saldo do menu (ficha, moeda e valor) so aparece depois do prologo. Antes dele (botao "Novo jogo") os tres
# ficam invisiveis, tambem depois de "Apagar progresso"; o saldo em Dados e o texto do valor nao mudam.
# O save e o temporario do pre-run do GUT (`Dados.caminho_save`); o estado de Dados e Global e restaurado no after_each.

const CENA_MENU: String = "res://menus/MenuIniciar.tscn"
const RELOGIO: int = 1800000000
const SALDO_TESTE: float = 245.5

var _dinheiro: float = 0.0
var _prologo: bool = false
var _galos: Array[Galo] = []
var _racao: int = 0
var _fama: int = 0
var _vencidas: PackedStringArray = PackedStringArray()
var _granja: Dictionary = {}
var _relogio: Callable = Callable()
var _campeao: int = -1
var _origem: String = ""


func before_each() -> void:
	_dinheiro = Dados.dinheiro
	_prologo = Dados.prologo_visto
	_galos = Dados.galos.duplicate()
	_racao = Dados.qtd_racao_especial
	_fama = Dados.fama
	_vencidas = Dados.lutas_vencidas.duplicate()
	_granja = Dados.granja.duplicate()
	_relogio = Dados.relogio
	_campeao = Global.campeao
	_origem = Global.origem
	Dados.relogio = func() -> int: return RELOGIO
	SaveUsuario.grava_opcoes(Dados.caminho_save, ControlesToqueConfig.MODO_PADRAO, ControlesToqueConfig.CANHOTO_PADRAO)


func after_each() -> void:
	Dados.dinheiro = _dinheiro
	Dados.prologo_visto = _prologo
	Dados.galos = _galos
	Dados.qtd_racao_especial = _racao
	Dados.fama = _fama
	Dados.lutas_vencidas = _vencidas
	Dados.granja = _granja
	Dados.relogio = _relogio
	Global.campeao = _campeao
	Global.origem = _origem
	SaveUsuario.grava_opcoes(Dados.caminho_save, ControlesToqueConfig.MODO_PADRAO, ControlesToqueConfig.CANHOTO_PADRAO)


func _menu() -> Control:
	var menu: Control = (load(CENA_MENU) as PackedScene).instantiate() as Control
	add_child_autofree(menu)
	await get_tree().process_frame
	return menu


func _saldo_visivel(menu: Control) -> Array[bool]:
	return [
		(menu.get_node("FichaSaldo") as CanvasItem).visible,
		(menu.get_node("Moeda") as CanvasItem).visible,
		(menu.get_node("Dinheiro") as CanvasItem).visible,
	]


func test_C2451_sem_prologo_ficha_moeda_e_valor_ficam_invisiveis_e_o_saldo_nao_muda() -> void:
	Dados.prologo_visto = false
	Dados.dinheiro = SALDO_TESTE
	var ponte_antes: Variant = GameState.montar()["dinheiro"]
	var menu: Control = await _menu()
	assert_eq(_saldo_visivel(menu), [false, false, false], "C2451: ficha, moeda e valor invisiveis antes do prologo")
	assert_eq(Dados.get_dinheiro(), SALDO_TESTE, "C2451: o saldo em Dados segue o mesmo")
	assert_eq(GameState.montar()["dinheiro"], ponte_antes, "C2451: o dinheiro publicado na ponte segue o mesmo com o menu aberto")
	assert_eq(GameState.montar()["dinheiro"], SALDO_TESTE, "C2451: a ponte publica o saldo de Dados")
	assert_eq((menu.get_node("Dinheiro") as Label).text, Formato.dinheiro(SALDO_TESTE), "C2451: o texto do valor segue o formatador (invisivel)")


func test_C2452_apagar_progresso_volta_a_esconder_o_saldo_no_menu_novo() -> void:
	Dados.prologo_visto = true
	Dados.dinheiro = SALDO_TESTE
	var antes: Control = await _menu()
	assert_eq(_saldo_visivel(antes), [true, true, true], "C2452: com o prologo visto o saldo aparece antes do reset")
	Dados.apaga_progresso()
	var depois: Control = await _menu()
	assert_eq(_saldo_visivel(depois), [false, false, false], "C2452: depois de apagar o progresso os tres ficam invisiveis")
	assert_false(Dados.prologo_visto, "C2452: o reset deixa o prologo nao visto")


func test_C2453_com_prologo_visto_ficha_moeda_e_valor_aparecem_com_o_saldo_formatado() -> void:
	Dados.prologo_visto = true
	Dados.dinheiro = SALDO_TESTE
	var menu: Control = await _menu()
	assert_eq(_saldo_visivel(menu), [true, true, true], "C2453: ficha, moeda e valor visiveis com o prologo visto")
	assert_eq((menu.get_node("Dinheiro") as Label).text, Formato.dinheiro(Dados.get_dinheiro()), "C2453: o texto e Formato.dinheiro do saldo")
