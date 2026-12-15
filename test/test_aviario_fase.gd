extends GutTest

# f684 T5: Aviario publica a fase `aviario` na ponte, volta a `menu` ao sair e `Melhorar` mantem custo e efeito.

const CENA_AVIARIO: String = "res://menus/Aviario.tscn"
const CENA_MENU: String = "res://menus/MenuIniciar.tscn"
const RACA: String = "Rhode Island Red"

var _caminho_anterior: String = ""
var _fase: String = ""
var _dinheiro: float = 0.0
var _racao: int = 0
var _galos: Array[Galo] = []


func before_each() -> void:
	_caminho_anterior = Dados.caminho_save
	_fase = GameState.fase
	_dinheiro = Dados.dinheiro
	_racao = Dados.qtd_racao_especial
	_galos.clear()
	_galos.append_array(Dados.galos)
	# Save proprio: `Melhorar` grava, e o save real nao pode ser tocado pela suite
	Dados.caminho_save = "user://t_aviario_fase.json"
	Dados.galos.clear()
	Dados.galos.append(GaloManager.get_galo_por_raca(RACA))
	Dados.qtd_racao_especial = 2


func after_each() -> void:
	for caminho: String in [Dados.caminho_save, Dados.caminho_save + ".tmp"]:
		if FileAccess.file_exists(caminho):
			DirAccess.remove_absolute(caminho)
	Dados.caminho_save = _caminho_anterior
	Dados.dinheiro = _dinheiro
	Dados.qtd_racao_especial = _racao
	Dados.galos.clear()
	Dados.galos.append_array(_galos)
	GameState.fase = _fase


func _cena(caminho: String) -> Control:
	var cena: PackedScene = load(caminho) as PackedScene
	var no: Control = cena.instantiate() as Control
	add_child_autofree(no)
	await get_tree().process_frame
	return no


func test_C313_fase_aviario_e_valida_na_ponte() -> void:
	assert_eq(PonteEstado.FASE_AVIARIO, "aviario", "C313: a constante da fase e aviario")
	assert_true(PonteEstado.FASES.has("aviario"), "C313: FASES contem aviario")
	assert_eq(PonteEstado.FASES.size(), 7, "C313: 7 fases na ponte")
	assert_eq(PonteEstado.build("aviario")["fase"], "aviario", "C313: build mantem fase == aviario")
	assert_eq(PonteEstado.build("aviarioo")["fase"], "", "C313: fase parecida vira vazio")
	assert_true(PonteEstado.deve_publicar(true, true), "C313: web debug publica a fase")


func test_C314_entrar_no_aviario_publica_aviario_e_sair_volta_ao_menu() -> void:
	GameState.fase = ""
	var aviario: Control = await _cena(CENA_AVIARIO)
	assert_eq(GameState.fase, "aviario", "C314: ao entrar no Aviario a fase e aviario")
	assert_eq(GameState.ultimo_estado.get("fase"), "aviario", "C314: o estado montado leva fase aviario")
	aviario.queue_free()
	await get_tree().process_frame
	await _cena(CENA_MENU)
	assert_eq(GameState.fase, "menu", "C314: ao voltar ao menu a fase deixa de ser aviario")


func test_C315_melhorar_gasta_uma_racao_e_aumenta_os_atributos() -> void:
	var galo: Galo = Dados.get_galos()[0]
	var forca_antes: int = galo.get_forca()
	var aviario: Control = await _cena(CENA_AVIARIO)
	aviario._on_GridGalos_selecionou(galo)
	aviario._on_Melhorar_button_down()
	assert_eq(Dados.get_qtd_racao(), 1, "C315: Melhorar custa exatamente 1 racao")
	assert_gt(galo.get_forca(), forca_antes, "C315: Melhorar aumenta a forca")
	assert_eq((aviario.get_node("Quantidade") as Label).text, "Quantidade: 1", "C315: label acompanha a racao")


func test_layout_voltar_nao_cobre_a_lista_nem_o_painel() -> void:
	var aviario: Control = await _cena(CENA_AVIARIO)
	var voltar: Rect2 = (aviario.get_node("Voltar") as Control).get_rect()
	for nome_no: String in ["GridGalos", "PainelGalo"]:
		var no_rect: Rect2 = (aviario.get_node(nome_no) as Control).get_rect()
		assert_false(voltar.intersects(no_rect), "%s nao se sobrepoe ao Voltar" % nome_no)
	var melhorar: Rect2 = (aviario.get_node("Melhorar") as Control).get_rect()
	assert_false(melhorar.intersects((aviario.get_node("PainelGalo") as Control).get_rect()), "PainelGalo nao cobre Melhorar")
