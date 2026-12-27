extends GutTest

# M1 (roteiro novo): chocadeira em `GranjaRegras` (tempo, pronto, esvaziar, leitura do save) e as regras de `Ovos`.
# Funcoes puras: sem save, sem cena. O relogio e passado como argumento.

const AGORA: int = 1000


func _vazia() -> Dictionary:
	var catalogo: Array[EstruturaDef] = EstruturaDef.catalogo()
	return GranjaRegras.estado_inicial(catalogo, AGORA)


func test_granja_comeca_com_a_chocadeira_vazia() -> void:
	var estado: Dictionary = _vazia()
	assert_eq(GranjaRegras.chocando(estado), "", "vazia: nada chocando")
	assert_eq(GranjaRegras.segundos_para_chocar(estado, AGORA), 0, "vazia: zero segundos")
	assert_false(GranjaRegras.ovo_pronto(estado, AGORA), "vazia: nao esta pronto")
	assert_false(estado.has("chocadeira"), "vazia: sem a chave no save")


func test_por_para_chocar_marca_o_tempo_e_nao_muda_o_original() -> void:
	var original: Dictionary = _vazia()
	var estado: Dictionary = GranjaRegras.por_para_chocar(original, "misterioso", 3600, AGORA)
	assert_eq(GranjaRegras.chocando(estado), "misterioso", "o ovo esta chocando")
	assert_eq(GranjaRegras.segundos_para_chocar(estado, AGORA), 3600, "faltam 3600 s")
	assert_eq(GranjaRegras.segundos_para_chocar(estado, AGORA + 3000), 600, "depois de 3000 s faltam 600")
	assert_false(GranjaRegras.ovo_pronto(estado, AGORA + 3599), "um segundo antes: nao pronto")
	assert_true(GranjaRegras.ovo_pronto(estado, AGORA + 3600), "no instante: pronto")
	assert_eq(GranjaRegras.segundos_para_chocar(estado, AGORA + 9000), 0, "depois do tempo: zero, nunca negativo")
	assert_eq(GranjaRegras.chocando(original), "", "o estado de entrada nao foi alterado")


func test_por_para_chocar_com_segundos_negativos_fica_pronto_na_hora() -> void:
	var estado: Dictionary = GranjaRegras.por_para_chocar(_vazia(), "misterioso", -5, AGORA)
	assert_eq(GranjaRegras.segundos_para_chocar(estado, AGORA), 0, "tempo negativo vira zero")
	assert_true(GranjaRegras.ovo_pronto(estado, AGORA), "fica pronto na hora")


func test_esvaziar_chocadeira_limpa_sem_mexer_no_original() -> void:
	var cheia: Dictionary = GranjaRegras.por_para_chocar(_vazia(), "chefe:Galo Esquisito", 7200, AGORA)
	var vazia: Dictionary = GranjaRegras.esvaziar_chocadeira(cheia)
	assert_eq(GranjaRegras.chocando(vazia), "", "esvaziada")
	assert_false(vazia.has("chocadeira"), "sem a chave")
	assert_eq(GranjaRegras.chocando(cheia), "chefe:Galo Esquisito", "a original segue cheia")
	assert_eq(GranjaRegras.chocando(GranjaRegras.esvaziar_chocadeira(_vazia())), "", "esvaziar vazia: segue vazia")


func test_de_dicionario_le_a_chocadeira_valida_do_save() -> void:
	var catalogo: Array[EstruturaDef] = EstruturaDef.catalogo()
	var bruto: Dictionary = {"chocadeira": {"ovo": "misterioso", "pronto_em": AGORA + 1800}}
	var lido: Dictionary = GranjaRegras.de_dicionario(bruto, catalogo, AGORA)
	assert_eq(GranjaRegras.chocando(lido), "misterioso", "save valido: chocando")
	assert_eq(GranjaRegras.segundos_para_chocar(lido, AGORA), 1800, "tempo do save")
	var chefe: Dictionary = {"chocadeira": {"ovo": "chefe:Galo Esquisito", "pronto_em": AGORA + 7200}}
	assert_eq(
		GranjaRegras.chocando(GranjaRegras.de_dicionario(chefe, catalogo, AGORA)),
		"chefe:Galo Esquisito",
		"ovo de chefe valido tambem entra"
	)


func test_de_dicionario_descarta_chocadeira_invalida() -> void:
	var catalogo: Array[EstruturaDef] = EstruturaDef.catalogo()
	var casos: Array[Dictionary] = [
		{},
		{"chocadeira": "x"},
		{"chocadeira": {"pronto_em": AGORA}},
		{"chocadeira": {"ovo": "lixo", "pronto_em": AGORA}},
		{"chocadeira": {"ovo": "misterioso", "pronto_em": "abc"}},
	]
	for caso: Dictionary in casos:
		var lido: Dictionary = GranjaRegras.de_dicionario(caso, catalogo, AGORA)
		assert_eq(GranjaRegras.chocando(lido), "", "invalido vira chocadeira vazia: %s" % str(caso))


func test_de_dicionario_prende_o_tempo_ao_ovo_mais_demorado() -> void:
	var catalogo: Array[EstruturaDef] = EstruturaDef.catalogo()
	var adulterado: Dictionary = {"chocadeira": {"ovo": "misterioso", "pronto_em": 1000000000000}}
	var lido: Dictionary = GranjaRegras.de_dicionario(adulterado, catalogo, AGORA)
	assert_eq(GranjaRegras.chocando(lido), "misterioso", "o ovo continua valido")
	assert_eq(
		GranjaRegras.segundos_para_chocar(lido, AGORA),
		Ovos.SEGUNDOS_MISTERIOSO,
		"relogio adulterado nao prende o ovo: no maximo o tempo do ovo"
	)


func test_valido_aceita_o_misterioso_e_o_chefe_com_raca_do_catalogo() -> void:
	assert_true(Ovos.valido("misterioso"), "misterioso")
	assert_true(Ovos.valido("chefe:Galo Esquisito"), "chefe com raca do catalogo")
	assert_true(Ovos.valido("chefe:Galo 16 Bits"), "chefe com raca do catalogo (2)")
	assert_false(Ovos.valido(""), "vazio")
	assert_false(Ovos.valido("Galo Esquisito"), "sem o prefixo de chefe")
	assert_false(Ovos.valido("chefe:"), "chefe sem raca")
	assert_false(Ovos.valido("chefe:Raca Inexistente"), "chefe com raca fora do catalogo")
	assert_false(Ovos.valido("Misterioso"), "maiuscula nao vale")


func test_nome_e_segundos_de_cada_ovo() -> void:
	assert_eq(Ovos.nome("misterioso"), "Ovo misterioso", "nome do misterioso")
	assert_eq(Ovos.nome("chefe:Galo Esquisito"), "Ovo de Galo Esquisito", "nome do ovo de chefe")
	assert_eq(Ovos.segundos("misterioso"), 3600, "misterioso: 1 h")
	assert_eq(Ovos.segundos("chefe:Galo Esquisito"), 7200, "chefe: 2 h")
	assert_eq(Ovos.de_chefe("Polonesa"), "chefe:Polonesa", "monta o id do ovo de chefe")
	assert_eq(Ovos.de_chefe(""), "chefe:", "raca vazia: id sem raca (e invalido)")


func test_chefe_choca_a_propria_raca_mesmo_com_o_plantel_cheio_dela() -> void:
	assert_eq(Ovos.raca_que_nasce("chefe:Galo Esquisito", PackedStringArray()), "Galo Esquisito", "plantel vazio")
	assert_eq(
		Ovos.raca_que_nasce("chefe:Galo Esquisito", PackedStringArray(["Galo Esquisito"])),
		"Galo Esquisito",
		"plantel ja tem a raca: o chefe repete mesmo assim"
	)


func test_misterioso_da_primeiro_a_raca_dele_que_falta() -> void:
	assert_eq(Ovos.raca_que_nasce("misterioso", PackedStringArray()), "Polonesa", "plantel vazio: a primeira da lista")
	assert_eq(
		Ovos.raca_que_nasce("misterioso", PackedStringArray(["Rhode Island Red"])),
		"Polonesa",
		"a raca que o plantel tem nao e a do ovo"
	)


func test_misterioso_com_a_raca_dele_esgotada_sorteia_comum_que_falte() -> void:
	var plantel: PackedStringArray = PackedStringArray(["Polonesa"])
	var nasce: String = Ovos.raca_que_nasce("misterioso", plantel)
	assert_ne(nasce, "Polonesa", "ja tem a do ovo: nao repete")
	assert_true(GaloManager.racas_comuns().has(nasce), "e uma raca comum")
	assert_false(plantel.has(nasce), "que falta no plantel")
	assert_false(GaloManager.get_galo_por_raca(nasce).fora_do_plantel, "nunca raca fora_do_plantel")


func test_misterioso_so_repete_quando_o_jogador_tem_todas_as_comuns() -> void:
	var plantel: PackedStringArray = GaloManager.racas_comuns()
	plantel.append("Polonesa")
	assert_eq(Ovos.raca_que_nasce("misterioso", plantel), "Polonesa", "tem todas: repete a da lista do ovo")


func test_raca_que_nasce_nunca_devolve_raca_fora_do_plantel() -> void:
	var nasce: String = Ovos.raca_que_nasce("misterioso", PackedStringArray())
	assert_ne(nasce, "", "o misterioso sempre tem raca no catalogo atual")
	assert_false(GaloManager.get_galo_por_raca(nasce).fora_do_plantel, "a raca escolhida pode entrar no plantel")
