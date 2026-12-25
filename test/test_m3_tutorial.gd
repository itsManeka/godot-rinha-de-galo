extends GutTest

# Tutorial da granja no mato: rocar o primeiro lote, ciscar e recolher o primeiro tesouro, com tempos de segundos.

var _granja: Dictionary = {}
var _galos: Array[Galo] = []
var _fama: int = 0


func before_each() -> void:
	_granja = Dados.granja.duplicate(true)
	_galos = Dados.galos.duplicate()
	_fama = Dados.fama
	Dados.granja = GranjaRegras.estado_inicial(EstruturaDef.catalogo(), Dados.agora())
	Dados.galos.clear()
	for nome: String in ["indio_combatente", "brahma"]:
		Dados.galos.append((load("res://dados/galos/%s.tres" % nome) as Galo).duplicate() as Galo)


func after_each() -> void:
	Dados.granja = _granja
	Dados.galos.clear()
	Dados.galos.append_array(_galos)
	Dados.fama = _fama


# Abre a granja no passo de rocar, como o alvo de debug faz.
func _no_mato() -> Node:
	var granja: Node = (load(Global.CENA_GRANJA) as PackedScene).instantiate()
	add_child_autofree(granja)
	granja.call("_aplicar_ajuste_de_debug", {"tutorial": true})
	return granja


func _passo(granja: Node) -> TutorialGranja.Passo:
	return (granja.get("tutorial") as TutorialGranja).passo


func _termina_tarefa() -> void:
	var entrada: Dictionary = Dados.granja["lotes"]["lote_01"]
	entrada["fim"] = Dados.agora() - 1


func test_os_tres_passos_do_mato_avancam_pela_acao() -> void:
	var granja: Node = _no_mato()
	assert_eq(_passo(granja), TutorialGranja.Passo.ROCAR)
	granja.call("abrir_lote", "lote_01")
	assert_not_null(granja.get("painel_lote"))
	assert_string_contains((granja.get("painel_lote") as PainelLote).botao_acao.text, "(4s)")
	granja.call("_ao_rocar", Dados.galos[0].get_raca())
	assert_eq(_passo(granja), TutorialGranja.Passo.CISCAR, "rocou")
	var entrada: Dictionary = Dados.granja["lotes"]["lote_01"]
	assert_eq(int(entrada["fim"]) - Dados.agora(), TutorialGranja.SEGUNDOS_DE_TUTORIAL, "rocada de segundos")
	_termina_tarefa()
	granja.call("atualizar")
	granja.call("abrir_lote", "lote_01")
	granja.call("_ao_ciscar", Dados.galos[0].get_raca())
	assert_eq(_passo(granja), TutorialGranja.Passo.TESOURO, "ciscando")
	_termina_tarefa()
	granja.call("atualizar")
	assert_not_null(granja.call("recolher_lote", "lote_01"), "o primeiro tesouro sai no tutorial")
	assert_null(granja.get("tutorial"), "acabou")
	assert_true(bool(Dados.granja[TutorialGranja.CHAVE_VISTO]), "nao repete")


func test_outro_lote_espera_durante_o_passo_do_mato() -> void:
	var granja: Node = _no_mato()
	granja.call("_ao_tocar_lote", "lote_02")
	assert_null(granja.get("painel_lote"))


func test_pular_continua_valendo_no_mato() -> void:
	var granja: Node = _no_mato()
	(granja.find_child("Pular", true, false) as Button).pressed.emit()
	assert_null(granja.get("tutorial"))
	assert_true(bool(Dados.granja[TutorialGranja.CHAVE_VISTO]))


func test_save_que_ja_viu_o_tutorial_nao_repete() -> void:
	Dados.marca_tutorial_granja_visto()
	assert_false(TutorialGranja.deve_ensinar(Dados.granja, true))


func test_passo_do_mato_ja_cumprido_e_saltado() -> void:
	var tutorial: TutorialGranja = TutorialGranja.new()
	tutorial.passo = TutorialGranja.Passo.ROCAR
	assert_false(tutorial.ja_cumprido({"estado": LotesRegras.ESTADO_MATO}))
	assert_true(tutorial.ja_cumprido({"estado": LotesRegras.ESTADO_ACHADO}))
	tutorial.passo = TutorialGranja.Passo.TESOURO
	assert_false(tutorial.ja_cumprido({"estado": LotesRegras.ESTADO_ACHADO, "achados": 0}))
	assert_true(tutorial.ja_cumprido({"estado": LotesRegras.ESTADO_ACHADO, "achados": 1}))


func test_tempo_fora_do_tutorial_nao_muda() -> void:
	Dados.marca_tutorial_granja_visto()
	assert_eq(Dados.roca_lote("lote_01", Dados.galos[0].get_raca()), "")
	var entrada: Dictionary = Dados.granja["lotes"]["lote_01"]
	assert_gt(int(entrada["fim"]) - Dados.agora(), TutorialGranja.SEGUNDOS_DE_TUTORIAL * 10)
