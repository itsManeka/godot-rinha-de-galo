extends GutTest

## M2 (Frente B): Vinculo do painel do galo (Conexao em 5 marcos, tres cartas Gosto/Dom/Canto) e o "Dividir o milho" na
## caixa dele. Textos e estados de carta sao puros (`textos_do_vinculo`); os nos sao checados pelo nome.

const PAINEL_GALO := preload("res://menus/PainelGalo.tscn")
const PAINEL_SCRIPT := preload("res://menus/PainelGalo.gd")


func _galo(raca: String, temperamento: String, conexao: int) -> Galo:
	var galo: Galo = Galo.new()
	galo.raca = raca
	galo.temperamento = temperamento
	galo.conexao = conexao
	galo.forca = 10
	galo.velocidade_maxima = 10
	galo.resistencia = 10
	return galo


func _painel(com_milho: bool) -> PAINEL_SCRIPT:
	var painel: PAINEL_SCRIPT = PAINEL_GALO.instantiate() as PAINEL_SCRIPT
	add_child_autofree(painel)
	painel.ativar_vinculo(com_milho)
	return painel


func _carta(textos: Dictionary, chave: String) -> Dictionary:
	return (textos["cartas"] as Dictionary)[chave] as Dictionary


func test_v1_nivel_zero_mostra_o_dom_e_o_canto_travados() -> void:
	var textos: Dictionary = PAINEL_SCRIPT.textos_do_vinculo(_galo("Índio Combatente", "veloz", 0))
	assert_eq(str(textos["nivel"]), "Conexão: Estranhos", "nome do nivel")
	assert_eq(str(textos["faltam"]), "faltam 30", "quanto falta para o proximo")
	assert_almost_eq(float(textos["fracao"]), 0.0, 0.0001, "barra vazia")
	assert_eq(str(_carta(textos, "gosto")["texto"]), "Esquiva limpa", "gosto do veloz, em palavras curtas")
	assert_eq(str(_carta(textos, "gosto")["icone"]), "toque_esquiva", "icone do gosto de esquiva")
	assert_true(bool(_carta(textos, "dom")["travada"]), "Dom travado")
	assert_eq(str(_carta(textos, "dom")["texto"]), "Conexão 2", "Dom trava com o nivel 2")
	assert_true(bool(_carta(textos, "canto")["travada"]), "Canto travado")
	assert_eq(str(_carta(textos, "canto")["texto"]), "Conexão 3", "Canto trava com o nivel 3")


func test_v2_nivel_dois_destrava_o_dom_e_nao_o_canto() -> void:
	var textos: Dictionary = PAINEL_SCRIPT.textos_do_vinculo(_galo("Índio Combatente", "veloz", 30))
	assert_eq(str(textos["nivel"]), "Conexão: Parceiros", "Parceiros no 30")
	assert_false(bool(_carta(textos, "dom")["travada"]), "o Dom ja esta destravado")
	assert_true(str(_carta(textos, "dom")["texto"]).begins_with(Dom.nome("Índio Combatente") + "\n"), "o Dom mostra o nome da tabela")
	assert_true(bool(_carta(textos, "canto")["travada"]), "o Canto segue travado")


func test_v3_nivel_quatro_destrava_o_canto_e_zera_o_faltam() -> void:
	var textos: Dictionary = PAINEL_SCRIPT.textos_do_vinculo(_galo("Índio Combatente", "veloz", 220))
	assert_eq(str(textos["faltam"]), "", "sem faltam no nivel 4")
	assert_false(bool(_carta(textos, "canto")["travada"]), "o Canto ja esta destravado")
	assert_true(str(_carta(textos, "canto")["texto"]).begins_with(Canto.nome(Canto.RASANTE) + "\n"), "o Canto do veloz aparece")
	assert_almost_eq(float(textos["fracao"]), 1.0, 0.0001, "barra cheia no nivel 4")


func test_v4_raca_sem_dom_na_tabela_deixa_o_dom_sem_efeito() -> void:
	var textos: Dictionary = PAINEL_SCRIPT.textos_do_vinculo(_galo("Galo Especial Sem Dom", "pesado", 40))
	assert_eq(str(_carta(textos, "dom")["texto"]), "", "sem Dom na tabela, sem efeito")
	assert_false(bool(_carta(textos, "dom")["travada"]), "sem Dom nao e um Dom travado")
	assert_true(bool(_carta(textos, "canto")["travada"]), "o Canto continua valendo (travado no nivel 2)")


func test_v5_conexao_negativa_fica_no_nivel_um() -> void:
	var textos: Dictionary = PAINEL_SCRIPT.textos_do_vinculo(_galo("Índio Combatente", "veloz", -5))
	assert_eq(str(textos["nivel"]), "Conexão: Estranhos", "negativo nao desce do nivel 1")
	assert_almost_eq(float(textos["fracao"]), 0.0, 0.0001, "barra nao fica negativa")


func test_v6_trilho_e_marco_atual_acompanham_a_conexao() -> void:
	var painel: PAINEL_SCRIPT = _painel(false)
	painel.alternar_vinculo()
	painel.preenche(_galo("Índio Combatente", "veloz", 15))
	var trilho: ColorRect = painel.find_child("VinculoBarra", true, false) as ColorRect
	assert_eq(roundf(trilho.size.x), roundf(0.5 * PAINEL_SCRIPT.MARCO_PASSO), "metade do trilho ate o proximo marco (15 de 30)")
	painel.preenche(_galo("Índio Combatente", "veloz", 30))
	painel.atualiza_vinculo()
	var marco: Label = painel.find_child("VinculoMarco2", true, false) as Label
	assert_eq(marco.text, "Parceiros", "o marco do nivel 2 leva o nome dele")
	var destaque: Panel = painel.find_child("VinculoDestaque2", true, false) as Panel
	assert_true(destaque.visible, "o marco atual fica destacado")
	var outro: Panel = painel.find_child("VinculoDestaque1", true, false) as Panel
	assert_false(outro.visible, "o marco que ja passou nao fica destacado")


func test_v7_caixa_do_vinculo_abre_e_fecha_pelo_botao() -> void:
	var painel: PAINEL_SCRIPT = _painel(false)
	var marco: Label = painel.find_child("VinculoMarco1", true, false) as Label
	assert_false(painel.vinculo_aberto(), "fechada ao ligar")
	assert_false(marco.visible, "os nos da caixa comecam escondidos")
	painel.alternar_vinculo()
	assert_true(painel.vinculo_aberto(), "abre")
	assert_true(marco.visible, "os marcos aparecem")
	painel.alternar_vinculo()
	assert_false(painel.vinculo_aberto(), "fecha de novo")


func test_v8_dividir_o_milho_so_existe_no_aviario_e_emite() -> void:
	var com: PAINEL_SCRIPT = _painel(true)
	var sem: PAINEL_SCRIPT = _painel(false)
	assert_not_null(com.find_child("DividirMilho", true, false), "com milho: botao existe")
	assert_null(sem.find_child("DividirMilho", true, false), "sem milho: botao nao existe")
	assert_eq(com.botao_milho.text, "Dividir o milho  %d" % int(Conexao.CUSTO_MILHO), "o custo aparece no botao")
	assert_not_null(com.botao_milho.icon, "o milho aparece como icone")
	watch_signals(com)
	com.botao_milho.pressed.emit()
	assert_signal_emitted(com, "dividir_milho_pedido", "o aperto avisa quem decide")


func test_v9_aviso_aparece_na_caixa() -> void:
	var painel: PAINEL_SCRIPT = _painel(true)
	painel.mostrar_aviso("Falta milho.")
	var aviso: Label = painel.find_child("VinculoAviso", true, false) as Label
	assert_eq(aviso.text, "Falta milho.", "o motivo escrito fica na caixa")


func test_v10_preenche_limpa_o_aviso_do_galo_anterior() -> void:
	var painel: PAINEL_SCRIPT = _painel(true)
	painel.mostrar_aviso("Hoje ele já comeu com você.")
	painel.preenche(_galo("Índio Combatente", "veloz", 0))
	var aviso: Label = painel.find_child("VinculoAviso", true, false) as Label
	assert_eq(aviso.text, "", "outro galo, sem aviso velho")


func test_v11_carta_travada_fica_apagada_e_o_dom_aberto_nao() -> void:
	var painel: PAINEL_SCRIPT = _painel(false)
	painel.preenche(_galo("Índio Combatente", "veloz", 30))
	var dom: Panel = painel.find_child("VinculoCartaDom", true, false) as Panel
	var canto: Panel = painel.find_child("VinculoCartaCanto", true, false) as Panel
	assert_eq(dom.modulate, Color(1.0, 1.0, 1.0, 1.0), "Dom destravado: cor normal")
	assert_eq(canto.modulate, PAINEL_SCRIPT.COR_CARTA_TRAVADA, "Canto travado: apagado")
	var icone: TextureRect = painel.find_child("VinculoIconeCanto", true, false) as TextureRect
	assert_not_null(icone.texture, "o cadeado ou o icone do Canto aparece")
