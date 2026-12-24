extends GutTest

## M6, item 1: os sete chefes voltam com um truque a mais, a ordem das coroas e a costura com o save.

var _save_antes: String = ""


func before_each() -> void:
	_save_antes = Dados.caminho_save
	Dados.caminho_save = "user://test_m6_defesa.json"
	Dados._estado_inicial()


func after_each() -> void:
	DirAccess.remove_absolute(Dados.caminho_save)
	Dados.caminho_save = _save_antes
	Dados._estado_inicial()
	Global.luta_campanha = null


func test_sete_chefes_com_truque_nome_e_aviso() -> void:
	assert_eq(DefesaCinturao.CHEFES.size(), 7)
	for i: int in PosJogo.COROAS.size():
		var id: String = PosJogo.COROAS[i]
		assert_eq(str(DefesaCinturao.CHEFES[i]["id"]), id)
		var luta: LutaPosJogo = DefesaCinturao.luta(id)
		assert_not_null(luta, id)
		assert_not_null(TruqueChefe.criar(luta.truque), "truque de %s" % id)
		assert_ne(luta.aviso, "")
		assert_ne(luta.truque_nome, "")
		assert_ne(luta.adversario, "O Tigrinho")
		assert_eq(luta.fama, 0)
		assert_eq(luta.premio_raca + luta.premio_ovo, "")


func test_um_chefe_por_vez_e_revanche_dos_vencidos() -> void:
	var nenhuma: PackedStringArray = []
	assert_eq(DefesaCinturao.da_vez(nenhuma), "rei")
	assert_true(DefesaCinturao.disponivel("rei", nenhuma))
	assert_false(DefesaCinturao.disponivel("lenora", nenhuma))
	var uma: PackedStringArray = ["rei"]
	assert_true(DefesaCinturao.disponivel("rei", uma), "revanche")
	assert_eq(DefesaCinturao.da_vez(uma), "lenora")
	assert_eq(DefesaCinturao.da_vez(PosJogo.COROAS), "")


func test_vitoria_da_a_coroa_uma_vez_e_grava() -> void:
	var lutas_antes: int = Dados.lutas_vencidas.size()
	var premio: Dictionary = Dados.registra_vitoria_pos_jogo(DefesaCinturao.luta("rei"))
	assert_eq(str(premio["texto"]), "Coroa de Rei!")
	assert_eq(str(Dados.registra_vitoria_pos_jogo(DefesaCinturao.luta("rei"))["texto"]), "")
	assert_eq(Dados.coroas(), PackedStringArray(["rei"]))
	assert_eq(Dados.lutas_vencidas.size(), lutas_antes, "a Defesa nao mexe na campanha")
	var lido: Dictionary = PosJogo.de_dicionario(SaveUsuario.bloco(Dados.caminho_save, Dados.BLOCO_POSJOGO))
	assert_eq(PosJogo.coroas(lido), PackedStringArray(["rei"]))


func test_save_descarta_coroa_desconhecida() -> void:
	var limpo: Dictionary = PosJogo.de_dicionario({"coroas": ["laerte", "tigrinho", 3, "rei"], "prata_vencido": 1})
	assert_eq(PosJogo.coroas(limpo), PackedStringArray(["rei", "laerte"]))
	assert_false(limpo.has(PosJogo.CHAVE_PRATA))


func test_fantasma_de_duas_vidas_volta_uma_vez_so() -> void:
	var galo: Lutador = autofree(Lutador.new()) as Lutador
	var truque: TruqueChefe.FantasmaDuasVidas = TruqueChefe.criar(TruqueChefe.FANTASMA_DUAS_VIDAS) as TruqueChefe.FantasmaDuasVidas
	Lutador.sem_visual = true
	galo.configurar(GaloManager.get_galo_por_raca("Malaio"), Controlador.new(), Balanceamento.padrao())
	assert_true(truque.segura_saida(galo, Vector2.ZERO))
	assert_false(truque.segura_saida(galo, Vector2.ZERO))
	Lutador.sem_visual = false


func test_ficha_cronometrada_e_patch_diario() -> void:
	assert_eq(TruqueChefe.criar(TruqueChefe.FICHA_CRONOMETRADA).tempo_da_luta(90), 45)
	var notas: TruqueChefe.Notas = TruqueChefe.criar(TruqueChefe.NOTAS_DIARIAS) as TruqueChefe.Notas
	assert_eq(notas.periodo, 6.0)
	assert_lt(notas.periodo, TruqueChefe.Notas.PERIODO)
	assert_gt(TruqueChefe.criar(TruqueChefe.CERCO).ritmo_do_encolhimento(), 1.0)


func test_breu_escurece_mais_que_o_escuro() -> void:
	assert_lt(RegraRingue.fracao_da_luz(RegraRingue.BREU), RegraRingue.fracao_da_luz(RegraRingue.ESCURO))
	assert_true(RegraRingue.na_sombra(RegraRingue.BREU, 50.0, 100.0))
	assert_false(RegraRingue.na_sombra(RegraRingue.ESCURO, 50.0, 100.0))
	assert_eq(RegraRingue.fracao_da_luz(RegraRingue.MATO), 0.0)


func test_luta_da_defesa_comeca_com_falas_no_fundo_dela_e_volta_para_a_defesa() -> void:
	var luta: LutaPosJogo = DefesaCinturao.luta("maneka")
	assert_eq(Global.cena_para_lutar(luta), Global.CENA_DIALOGO)
	assert_eq(Global.fundo_falas, "baixada")
	assert_eq(Global.cena_apos_falas, Global.CENA_RINGUE)
	assert_eq(Global.cena_do_pos_jogo(luta), Global.CENA_DEFESA)
	Global.falas_pendentes = PackedStringArray()


func test_tela_da_defesa_so_deixa_lutar_com_o_da_vez() -> void:
	Dados.posjogo = PosJogo.concluir(Dados.posjogo, [])
	var tela: Control = add_child_autofree((load(Global.CENA_DEFESA) as PackedScene).instantiate()) as Control
	assert_eq(tela.get("escolhido"), "rei")
	assert_false((tela.get("botao_lutar") as Button).disabled)
	tela.call("escolher", "laerte")
	assert_true((tela.get("botao_lutar") as Button).disabled)
