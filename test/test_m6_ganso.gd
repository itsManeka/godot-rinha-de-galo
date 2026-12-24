extends GutTest

# M6: o Ganso, adversario raro da luta de rua: no catalogo, fora do plantel, e a chance dele no sorteio da rua.

const CENA_RINGUE: String = "res://Ringue.tscn"
const GANSO: String = "O Ganso"
const SORTEIOS: int = 400

var _visual_antes: bool = false
var _posjogo_antes: Dictionary = {}
var _galo_sel_antes: Galo = null
var _galo_inimigo_antes: Galo = null
var _tipo_antes: Variant = null
var _luta_antes: LutaDef = null
var _nivel_antes: int = 0


func before_each() -> void:
	_visual_antes = Lutador.sem_visual
	Lutador.sem_visual = true
	_posjogo_antes = Dados.posjogo.duplicate()
	Dados.posjogo = {}
	_galo_sel_antes = Global.get_galo_selecionado()
	_galo_inimigo_antes = Global.get_galo_inimigo()
	_tipo_antes = Global.get_tipo_luta_iniciado()
	_luta_antes = Global.luta_campanha
	_nivel_antes = Global.nivel_ia


func after_each() -> void:
	Lutador.sem_visual = _visual_antes
	Dados.posjogo = _posjogo_antes
	Global.set_galo_selecionado(_galo_sel_antes)
	Global.set_galo_inimigo(_galo_inimigo_antes)
	Global.set_tipo_luta_iniciado(_tipo_antes)
	Global.luta_campanha = _luta_antes
	Global.nivel_ia = _nivel_antes
	randomize()


func test_esta_no_catalogo_com_arte_e_fora_do_plantel() -> void:
	var galo: Galo = GaloManager.get_galo_por_raca(GANSO)
	assert_not_null(galo, "o Ganso esta no catalogo")
	assert_true(galo.fora_do_plantel)
	assert_true(galo.especial)
	assert_eq(galo.familia, "", "sem familia: sem ovo nem banca")
	assert_false(Dom.tem(GANSO), "sem Dom")
	assert_almost_eq(galo.tamanho, 1.2, 0.001)
	assert_true(ResourceLoader.exists(galo.modelo), "modelo")
	assert_not_null(RecorteFolha.retrato_composicao(GANSO), "retrato")
	assert_not_null(RecorteFolha.icone_composicao(GANSO), "icone")
	assert_eq(HudLuta.nome_do_adversario(Global.tipo_luta.RINHA, null, null, galo), GANSO, "nome na placa")


func test_nao_entra_no_plantel_album_banca_nem_ninhal() -> void:
	Dados.posjogo = {PosJogo.HISTORIA: true}
	assert_false(GaloManager.racas_comuns().has(GANSO), "fora das racas do jogador")
	assert_eq(AlbumRacas.contagem_total(PackedStringArray()).y, 43, "o album segue com 43 figurinhas")
	assert_false(AlbumRacas.racas_da_familia("").has(GANSO), "fora do album")
	var apresentada: PackedStringArray = [GANSO]
	assert_eq(
		BancaRegras.raca_da_familia("", PackedStringArray(), apresentada, GaloManager.catalogo), "", "nunca na banca"
	)
	var ninhal: GDScript = load("res://menus/Ninhal.gd")
	assert_false((ninhal.racas_oferecidas(true, PackedStringArray()) as PackedStringArray).has(GANSO), "fora do ninhal")
	for i: int in SORTEIOS:
		assert_ne(GaloManager.get_galo_aleatorio().get_raca(), GANSO, "fora do sorteio geral")
		assert_ne(GaloManager.get_galo_aleatorio_especial().get_raca(), GANSO, "fora do sorteio de especiais")


func test_chance_forcada_devolve_o_ganso_e_chance_zero_nunca() -> void:
	assert_eq(GaloManager.sortear_rival_da_rua(1.1).get_raca(), GANSO)
	for i: int in SORTEIOS:
		assert_ne(GaloManager.sortear_rival_da_rua(0.0).get_raca(), GANSO)


func test_a_rua_sorteia_o_ganso_raramente_e_a_seed_reproduz() -> void:
	assert_almost_eq(GaloManager.CHANCE_GANSO_NA_RUA, 0.04, 0.0001)
	var primeira: PackedStringArray = _rivais_da_rua(1234)
	var segunda: PackedStringArray = _rivais_da_rua(1234)
	assert_eq(primeira, segunda, "mesma seed, mesmos rivais")
	var gansos: int = primeira.count(GANSO)
	assert_between(gansos, 1, SORTEIOS / 10, "aparece, e pouco")


func test_luta_com_o_ganso_de_inimigo_instancia() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.luta_campanha = null
	Global.set_galo_selecionado(GaloManager.get_galo_por_raca("Asil"))
	Global.set_galo_inimigo(GaloManager.get_galo_por_raca(GANSO))
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	ringue.jogador.set_physics_process(false)
	ringue.inimigo.set_physics_process(false)
	assert_eq(ringue.inimigo.dados_galo.get_raca(), GANSO)


func _rivais_da_rua(semente: int) -> PackedStringArray:
	seed(semente)
	var rivais: PackedStringArray = []
	for i: int in SORTEIOS:
		Global.prepara_luta_de_rua()
		rivais.append(Global.get_galo_inimigo().get_raca())
	return rivais
