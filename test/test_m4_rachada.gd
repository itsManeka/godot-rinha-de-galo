extends GutTest

# M4: a Conexao rachada (virada do Centrao) trava o Canto do Galo do protagonista; a luta com Galo obrigatorio tranca
# os outros na selecao.

const CAMINHO: String = "user://t_m4_rachada.json"
const INDIO: String = "Índio Combatente"

var _antes: Dictionary = {}


func before_each() -> void:
	_antes = {
		"caminho": Dados.caminho_save, "galos": Dados.galos.duplicate(), "vencidas": Dados.lutas_vencidas.duplicate(),
		"vistas": Dados.introducoes_vistas.duplicate(), "tipo": Global.get_tipo_luta_iniciado(),
		"luta": Global.luta_campanha, "sel": Global.get_galo_selecionado(), "inimigo": Global.get_galo_inimigo(),
		"nivel": Global.nivel_ia,
	}
	Dados.caminho_save = CAMINHO
	Dados.apaga_progresso()
	Dados.galos.clear()
	for raca: String in [INDIO, "Brahma", "Leghorn"]:
		Dados.galos.append(GaloManager.get_galo_por_raca(raca))
	Dados.galos[0].conexao = Conexao.LIMIARES[Conexao.NIVEL_GARRA - 1]
	Dados.galos[1].conexao = Conexao.LIMIARES[Conexao.NIVEL_GARRA - 1]


func after_each() -> void:
	Dados.caminho_save = _antes["caminho"]
	Dados.galos.clear()
	Dados.galos.append_array(_antes["galos"] as Array)
	Dados.lutas_vencidas = _antes["vencidas"]
	Dados.introducoes_vistas = _antes["vistas"]
	Global.set_tipo_luta_iniciado(_antes["tipo"])
	Global.luta_campanha = _antes["luta"]
	Global.set_galo_selecionado(_antes["sel"])
	Global.set_galo_inimigo(_antes["inimigo"])
	Global.nivel_ia = _antes["nivel"]
	for c: String in [CAMINHO, CAMINHO + ".tmp"]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(c)


func _luta(id: String) -> LutaDef:
	for luta: LutaDef in Campanha.bairro_por_id(CampanhaDef.padrao(), "centrao").lutas:
		if luta.id == id:
			return luta
	return null


func _ringue(galo: Galo) -> Ringue:
	Global.set_galo_selecionado(galo)
	Global.prepara_luta_campanha(_luta("centrao_mototaxi"))
	var ringue: Ringue = (load("res://Ringue.tscn") as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	ringue.jogador.set_physics_process(false)
	ringue.inimigo.set_physics_process(false)
	return ringue


func test_racha_na_virada_do_viniboy_e_repara_na_estrada_velha() -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	assert_false(Campanha.conexao_rachada(campanha, PackedStringArray()))
	assert_true(Campanha.conexao_rachada(campanha, PackedStringArray(["centrao_viniboy"])))


func test_so_o_protagonista_perde_o_canto_sem_perder_ponto() -> void:
	Dados.lutas_vencidas.append("centrao_viniboy")
	var pontos: int = Dados.galos[0].conexao
	assert_true(Dados.conexao_rachada(Dados.galos[0]))
	assert_false(Dados.conexao_rachada(Dados.galos[1]))
	var ringue: Ringue = _ringue(Dados.galos[0])
	assert_false(ringue.jogador.garra_ativa, "sem Canto")
	assert_true(ringue.jogador.canto_rachado)
	assert_true(ringue.jogador.com_dom, "o Dom fica")
	assert_not_null(ringue.hud_luta.garra_rachada, "a HUD mostra a Garra rachada")
	assert_eq(Dados.galos[0].conexao, pontos)


func test_outro_galo_segue_cantando() -> void:
	Dados.lutas_vencidas.append("centrao_viniboy")
	var ringue: Ringue = _ringue(Dados.galos[1])
	assert_true(ringue.jogador.garra_ativa)
	assert_null(ringue.hud_luta.garra_rachada)


func test_ficha_do_vinculo_mostra_a_rachadura() -> void:
	var painel_script: GDScript = load("res://menus/PainelGalo.gd")
	var textos: Dictionary = painel_script.textos_do_vinculo(Dados.galos[0], true)
	assert_eq(textos["cartas"]["canto"]["texto"], "Rachado")
	assert_true(textos["cartas"]["canto"]["travada"])
	Dados.lutas_vencidas.append("centrao_viniboy")
	var aviario: Node = (load("res://menus/Aviario.tscn") as PackedScene).instantiate()
	add_child_autofree(aviario)
	aviario.painel_galo.preenche(Dados.galos[0])
	aviario.painel_galo.alternar_vinculo()
	var rachadura: Control = aviario.painel_galo.find_child("VinculoRachadura", true, false) as Control
	assert_not_null(rachadura)
	assert_true(rachadura.visible)
	aviario.painel_galo.preenche(Dados.galos[1])
	assert_false(rachadura.visible, "outro galo sem rachadura")


func test_selecao_tranca_quem_nao_e_o_obrigatorio() -> void:
	Global.prepara_luta_campanha(_luta("centrao_viniboy"))
	var selecao: Control = (load("res://menus/SelecionarGalo.tscn") as PackedScene).instantiate() as Control
	add_child_autofree(selecao)
	var paineis: Array[Node] = selecao.grid_galos.container.get_children()
	assert_false(paineis[0].trancado)
	assert_true(paineis[1].trancado)
	assert_true(paineis[2].trancado)
	assert_not_null(paineis[1].get_node_or_null("Cadeado"))
	paineis[1].seleciona()
	assert_eq(selecao.galo_selecionado, Dados.galos[0])
	assert_string_contains(selecao.rotulo_entrada.text, "só o")
	selecao.galo_selecionado = Dados.galos[1]
	assert_null(selecao.prepara_batalha())
	selecao.galo_selecionado = Dados.galos[0]
	assert_ne(selecao.prepara_batalha(), null)
