extends GutTest

# Economia da luta de rua: detalhe do resultado, sorteio de galo sem repetir na loja, teto de racao e o campo `racoes`
# do save.

var _racao: int = 0


func before_each() -> void:
	_racao = Dados.qtd_racao_especial


func after_each() -> void:
	Dados.qtd_racao_especial = _racao
	Dados.salva()


func test_texto_detalhe_mostra_cache_torcida_e_feitos() -> void:
	var texto: String = load("res://menus/LutaConcluida.gd").texto_detalhe(
		{"cache": 30.0, "gorjeta": 20.0, "total": 50.0}, {"vitoria": true, "duracao": 10.0, "virada": true}, Balanceamento.padrao()
	)
	assert_eq(texto, "Cachê 30,00  +  Torcida 20,00\nvitória relâmpago, virada")


func test_texto_detalhe_so_cache_e_vazio_sem_pagamento() -> void:
	var script: GDScript = load("res://menus/LutaConcluida.gd")
	var bal: Balanceamento = Balanceamento.padrao()
	assert_eq(script.texto_detalhe({"cache": 10.0, "gorjeta": 0.0, "total": 10.0}, {}, bal), "Cachê 10,00", "empate")
	assert_eq(script.texto_detalhe({"cache": 0.0, "gorjeta": 0.0, "total": 0.0}, {}, bal), "", "derrota")
	assert_eq(
		script.texto_detalhe({"cache": 30.0, "gorjeta": 8.0, "total": 38.0}, {"duracao": 50.0}, bal),
		"Cachê 30,00  +  Torcida 8,00",
		"gorjeta base sem feito de estilo"
	)


func test_sortear_fora_de_nao_repete_e_acaba_em_null() -> void:
	for especial: bool in [false, true]:
		var fora: PackedStringArray = []
		var galo: Galo = GaloManager.sortear_fora_de(especial, fora)
		while galo != null and fora.size() < 40:
			assert_false(fora.has(galo.get_raca()), "%s nao repete" % galo.get_raca())
			assert_eq(galo.is_especial(), especial, "%s: do tipo pedido" % galo.get_raca())
			fora.append(galo.get_raca())
			galo = GaloManager.sortear_fora_de(especial, fora)
		assert_null(galo, "sem sobra devolve null (especial %s)" % especial)
		assert_gt(fora.size(), 0, "havia galos (especial %s)" % especial)


func test_melhora_galo_para_no_teto_e_nao_gasta_racao() -> void:
	var galo: Galo = GaloManager.get_galo_por_raca("Rhode Island Red")
	var teto: int = Balanceamento.padrao().racao_teto
	Dados.qtd_racao_especial = teto + 2
	assert_false(load("res://menus/Aviario.gd").no_teto_de_racao(galo), "galo novo fora do teto")
	for i: int in range(teto):
		assert_true(Dados.melhora_galo(galo), "racao %d entra" % (i + 1))
	assert_eq(galo.racoes, teto)
	assert_true(load("res://menus/Aviario.gd").no_teto_de_racao(galo), "no teto")
	var forca: int = galo.get_forca()
	assert_false(Dados.melhora_galo(galo), "alem do teto recusa")
	assert_eq(galo.get_forca(), forca, "atributo nao sobe")
	assert_eq(Dados.qtd_racao_especial, 2, "a racao recusada nao e gasta")
	assert_false(load("res://menus/Aviario.gd").no_teto_de_racao(null), "sem galo")


## Save com um galo de `racoes` dado, passado pelo JSON como no arquivo.
func _salvo(racoes: int) -> Dictionary:
	var galo: Galo = GaloManager.get_galo_por_raca("Rhode Island Red")
	galo.racoes = racoes
	return JSON.parse_string(JSON.stringify(SaveUsuario.para_dicionario(10.0, [galo], 0)))


func _racoes_lidas(dados: Dictionary) -> int:
	var estado: Dictionary = SaveUsuario.de_dicionario(dados)
	return (estado["galos"][0] as Galo).racoes


func test_racoes_vao_e_voltam_pelo_save() -> void:
	assert_eq(_racoes_lidas(_salvo(4)), 4)


func test_racoes_ausente_ou_invalida_no_save_vale_zero() -> void:
	var dados: Dictionary = _salvo(4)
	var galo: Dictionary = dados["galos"][0]
	galo.erase("racoes")
	assert_eq(_racoes_lidas(dados), 0, "save antigo nao tem o campo")
	galo["racoes"] = "muitas"
	assert_eq(_racoes_lidas(dados), 0, "texto")
	galo["racoes"] = 2.5
	assert_eq(_racoes_lidas(dados), 0, "fracionario")
	galo["racoes"] = -3
	assert_eq(_racoes_lidas(dados), 0, "negativo")
