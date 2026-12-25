extends GutTest

## M2 (Frente B): campos de Conexao por galo no save, saneamento e migracao de save antigo.

const RACA: String = "Índio Combatente"


func _base() -> Dictionary:
	return {"raca": RACA, "forca": 10, "velocidade_maxima": 10, "resistencia": 10}


func _save(galo_dict: Dictionary) -> Dictionary:
	return {"versao": 1, "dinheiro": 10.0, "racao": 0, "galos": [galo_dict]}


func _le_primeiro(galo_dict: Dictionary) -> Galo:
	var estado: Variant = SaveUsuario.de_dicionario(_save(galo_dict))
	var galos: Array = (estado as Dictionary)["galos"]
	return galos[0] as Galo


func test_c1_galo_novo_tem_conexao_zero_e_sem_dias() -> void:
	var galo: Galo = Galo.new()
	assert_eq(galo.conexao, 0, "conexao padrao e zero")
	assert_false(galo.desperto, "desperto padrao e falso")
	assert_eq(galo.dia_da_ultima_luta, -1, "sem luta ainda")
	assert_eq(galo.dia_do_milho, -1, "sem milho ainda")
	assert_eq(galo.nivel_de_conexao(), 1, "nivel 1 sem pontos")


func test_c2_save_antigo_sem_campos_carrega_com_zeros() -> void:
	var galo: Galo = _le_primeiro(_base())
	assert_eq(galo.conexao, 0, "conexao ausente vira zero")
	assert_false(galo.desperto, "desperto ausente vira falso")
	assert_eq(galo.dia_da_ultima_luta, -1, "dia de luta ausente vira -1")
	assert_eq(galo.dia_do_milho, -1, "dia do milho ausente vira -1")


func test_c3_campos_invalidos_sao_saneados() -> void:
	var d: Dictionary = _base()
	d["conexao"] = -5
	d["desperto"] = "sim"
	d["dia_da_ultima_luta"] = 12.5
	d["dia_do_milho"] = -7
	var galo: Galo = _le_primeiro(d)
	assert_eq(galo.conexao, 0, "negativo vira zero")
	assert_false(galo.desperto, "tipo errado vira falso")
	assert_eq(galo.dia_da_ultima_luta, -1, "12.5 nao e inteiro: vira -1")
	assert_eq(galo.dia_do_milho, -1, "abaixo de -1 vira -1")


func test_c4_conexao_acima_do_teto_e_cortada_sem_invalidar_o_save() -> void:
	var d: Dictionary = _base()
	d["conexao"] = 2000000000.0
	var galo: Galo = _le_primeiro(d)
	assert_eq(galo.conexao, SaveUsuario.MAX_ATRIBUTO, "acima do teto cai no teto")
	assert_eq(galo.forca, 10, "o resto do galo carrega normal")


func test_c5_ida_e_volta_preserva_os_campos() -> void:
	var galo: Galo = Galo.new()
	galo.raca = RACA
	galo.forca = 10
	galo.velocidade_maxima = 10
	galo.resistencia = 10
	galo.conexao = 57
	galo.desperto = true
	galo.dia_da_ultima_luta = 20500
	galo.dia_do_milho = 20499
	var dict: Dictionary = SaveUsuario.para_dicionario(10.0, [galo], 0)
	var lido: Galo = _le_primeiro((dict["galos"] as Array)[0] as Dictionary)
	assert_eq(lido.conexao, 57, "conexao volta")
	assert_true(lido.desperto, "desperto volta")
	assert_eq(lido.dia_da_ultima_luta, 20500, "dia da luta volta")
	assert_eq(lido.dia_do_milho, 20499, "dia do milho volta")
	assert_eq(lido.nivel_de_conexao(), 5, "desperto leva ao nivel 5")


func test_c6_nivel_pelos_pontos_e_pela_historia() -> void:
	var galo: Galo = Galo.new()
	galo.conexao = 30
	assert_eq(galo.nivel_de_conexao(), 2, "30 pontos = Parceiros")
	galo.conexao = 220
	assert_eq(galo.nivel_de_conexao(), 4, "220 pontos = Um so")
	galo.conexao = 0
	galo.desperto = true
	assert_eq(galo.nivel_de_conexao(), 5, "desperto ignora os pontos")
