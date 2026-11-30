extends GutTest

# Testes de SaveUsuario (f639 T1): formato, validacao e IO. Usa caminhos temporarios em user://, removidos no
# after_each. Raca e atributos vem do catalogo; dinheiro de teste 123.45 (nao e literal de economia).

const RACA: String = "Rhode Island Red"
const RACA_INEXISTENTE: String = "Raca Que Nao Existe"
const DINHEIRO: float = 123.45
const RACAO: int = 7

var _caminhos: Array[String] = []


func after_each() -> void:
	for c in _caminhos:
		_apaga(c)
		_apaga(c + ".tmp")
	_caminhos.clear()
	_apaga("res://x.json")
	_apaga("res://x.json.tmp")


func _apaga(caminho: String) -> void:
	if FileAccess.file_exists(caminho) or DirAccess.dir_exists_absolute(caminho):
		DirAccess.remove_absolute(caminho)


func _caminho(nome: String) -> String:
	var c: String = "user://t_%s.json" % nome
	_caminhos.append(c)
	return c


func _escreve_cru(caminho: String, texto: String) -> void:
	var f: FileAccess = FileAccess.open(caminho, FileAccess.WRITE)
	f.store_string(texto)
	f.close()


func _dicionario_ou_vazio(valor: Variant) -> Dictionary:
	if typeof(valor) == TYPE_DICTIONARY:
		var d: Dictionary = valor
		return d
	return {}


func _galo(df: int, dv: int, dr: int) -> Galo:
	var g: Galo = GaloManager.get_galo_por_raca(RACA)
	g.forca += df
	g.velocidade_maxima += dv
	g.resistencia += dr
	return g


func _valido() -> Dictionary:
	return SaveUsuario.para_dicionario(DINHEIRO, [_galo(3, 5, 7)], RACAO)


func _entrada(raca: String, forca: Variant) -> Dictionary:
	var base: Galo = GaloManager.get_galo_por_raca(RACA)
	return {
		"raca": raca,
		"forca": forca,
		"velocidade_maxima": base.get_velocidade_maxima(),
		"resistencia": base.get_resistencia(),
	}


func test_round_trip_atributos_cada_um_no_campo_certo() -> void:
	var base: Galo = GaloManager.get_galo_por_raca(RACA)
	var r: Variant = SaveUsuario.de_dicionario(_valido())
	assert_not_null(r, "save valido carrega")
	if r == null:
		return
	var galos: Array = r["galos"]
	assert_eq(galos.size(), 1, "um galo")
	var g: Galo = galos[0]
	assert_eq(g.get_raca(), RACA, "raca")
	assert_eq(g.get_forca(), base.get_forca() + 3, "forca no campo certo")
	assert_eq(g.get_velocidade_maxima(), base.get_velocidade_maxima() + 5, "velocidade_maxima no campo certo")
	assert_eq(g.get_resistencia(), base.get_resistencia() + 7, "resistencia no campo certo")
	assert_not_null(g.get_sprite(), "sprite vem do catalogo")


func test_dinheiro_com_centavos_sobrevive_ao_arquivo() -> void:
	var c: String = _caminho("dinheiro")
	assert_eq(SaveUsuario.grava(c, _valido()), OK, "gravou")
	var r: Variant = SaveUsuario.le(c)
	assert_not_null(r, "leu")
	if r == null:
		return
	assert_eq(r["dinheiro"], DINHEIRO, "dinheiro 123.45 sem arredondar")


func test_racao_sobrevive_ao_arquivo() -> void:
	var c: String = _caminho("racao")
	assert_eq(SaveUsuario.grava(c, _valido()), OK, "gravou")
	var r: Variant = SaveUsuario.le(c)
	assert_not_null(r, "leu")
	if r == null:
		return
	assert_eq(r["racao"], RACAO, "racao 7")


func test_arquivo_ausente_devolve_null() -> void:
	assert_null(SaveUsuario.le(_caminho("ausente")), "arquivo ausente = null")


func test_arquivo_vazio_devolve_null() -> void:
	var c: String = _caminho("vazio")
	_escreve_cru(c, "")
	assert_eq(FileAccess.get_file_as_bytes(c).size(), 0, "arquivo de 0 bytes")
	assert_null(SaveUsuario.le(c), "arquivo vazio = null")


func test_json_truncado_e_lixo_devolvem_null() -> void:
	var c: String = _caminho("truncado")
	var completo: String = JSON.stringify(_valido())
	_escreve_cru(c, completo.substr(0, completo.length() / 2))
	assert_null(SaveUsuario.le(c), "JSON truncado = null")
	_escreve_cru(c, "%%%")
	assert_null(SaveUsuario.le(c), "lixo = null")


func test_raiz_array_e_numero_devolvem_null() -> void:
	var c: String = _caminho("raiz")
	_escreve_cru(c, "[]")
	assert_null(SaveUsuario.le(c), "raiz array = null")
	_escreve_cru(c, "5")
	assert_null(SaveUsuario.le(c), "raiz numero = null")
	assert_null(SaveUsuario.de_dicionario([]), "array direto = null")
	assert_null(SaveUsuario.de_dicionario(5), "numero direto = null")


func test_versao_maior_que_a_atual_devolve_null() -> void:
	assert_not_null(SaveUsuario.de_dicionario(_valido()), "fixture valida")
	var d: Dictionary = _valido()
	d["versao"] = SaveUsuario.VERSAO + 1
	assert_true(SaveUsuario.de_dicionario(d) == null, "versao futura = null")


func test_versao_ausente_e_zero_devolvem_null() -> void:
	var d: Dictionary = _valido()
	d.erase("versao")
	assert_null(SaveUsuario.de_dicionario(d), "versao ausente = null")
	d["versao"] = 0
	assert_true(SaveUsuario.de_dicionario(d) == null, "versao 0 = null")


func test_tipo_errado_em_um_campo_devolve_null() -> void:
	var d: Dictionary = _valido()
	d["dinheiro"] = "100"
	assert_null(SaveUsuario.de_dicionario(d), "dinheiro string = null")
	d = _valido()
	d["racao"] = "7"
	assert_null(SaveUsuario.de_dicionario(d), "racao string = null")
	d = _valido()
	d["galos"] = {}
	assert_null(SaveUsuario.de_dicionario(d), "galos objeto = null")
	d = _valido()
	var galos: Array = d["galos"]
	var entrada: Dictionary = galos[0]
	entrada["forca"] = "80"
	assert_null(SaveUsuario.de_dicionario(d), "atributo string = null")


func test_raca_desconhecida_em_um_de_dois_galos_descarta_so_ele() -> void:
	var d: Dictionary = _valido()
	var galos: Array = d["galos"]
	galos.append(_entrada(RACA_INEXISTENTE, 90))
	assert_eq(galos.size(), 2, "fixture com 2 galos")
	var r: Variant = SaveUsuario.de_dicionario(d)
	assert_not_null(r, "save nao derrubado")
	if r == null:
		return
	var lidos: Array = r["galos"]
	assert_eq(lidos.size(), 1, "so o galo valido")
	var g: Galo = lidos[0]
	assert_eq(g.get_raca(), RACA, "o valido e o que ficou")


func test_todos_os_galos_invalidos_e_lista_vazia_devolvem_null() -> void:
	var d: Dictionary = _valido()
	d["galos"] = [_entrada(RACA_INEXISTENTE, 90), _entrada(RACA_INEXISTENTE, 91)]
	assert_null(SaveUsuario.de_dicionario(d), "todas as racas desconhecidas = null")
	d = _valido()
	d["galos"] = []
	assert_null(SaveUsuario.de_dicionario(d), "lista vazia = null")


func test_caminho_res_e_recusado_na_gravacao_e_na_leitura() -> void:
	assert_false(SaveUsuario.caminho_valido("res://x.json"), "res:// invalido")
	assert_true(SaveUsuario.caminho_valido("user://x.json"), "user:// valido")
	assert_ne(SaveUsuario.grava("res://x.json", _valido()), OK, "gravacao em res:// recusada")
	assert_false(FileAccess.file_exists("res://x.json"), "nenhum arquivo criado em res://")
	assert_false(FileAccess.file_exists("res://x.json.tmp"), "nenhum tmp criado em res://")
	assert_null(SaveUsuario.le("res://x.json"), "leitura em res:// = null")


func test_versao_atual_e_1_e_o_arquivo_grava_versao_1() -> void:
	assert_eq(SaveUsuario.VERSAO, 1, "VERSAO == 1")
	var c: String = _caminho("versao")
	assert_eq(SaveUsuario.grava(c, _valido()), OK, "gravou")
	var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(c))
	assert_typeof(lido, TYPE_DICTIONARY)
	if typeof(lido) != TYPE_DICTIONARY:
		return
	var d: Dictionary = lido
	assert_eq(int(d["versao"]), 1, "arquivo contem versao 1")
	assert_eq(int(d["versao"]), SaveUsuario.VERSAO, "arquivo contem a constante")


func test_racao_invalida_nan_inf_negativa_e_dinheiro_negativo_com_fronteiras() -> void:
	var d: Dictionary = _valido()
	d["racao"] = -1
	assert_true(SaveUsuario.de_dicionario(d) == null, "racao negativa = null")
	d["racao"] = NAN
	assert_null(SaveUsuario.de_dicionario(d), "racao NaN = null")
	d["racao"] = INF
	assert_null(SaveUsuario.de_dicionario(d), "racao inf = null")
	d = _valido()
	d["dinheiro"] = NAN
	assert_null(SaveUsuario.de_dicionario(d), "dinheiro NaN = null")
	d["dinheiro"] = -INF
	assert_null(SaveUsuario.de_dicionario(d), "dinheiro -inf = null")
	d = _valido()
	d["dinheiro"] = -5.5
	var neg: Dictionary = _dicionario_ou_vazio(SaveUsuario.de_dicionario(d))
	assert_false(neg.is_empty(), "dinheiro negativo nao invalida o save")
	assert_eq(neg.get("dinheiro"), 0.0, "dinheiro negativo vira 0")
	assert_eq(neg.get("racao"), RACAO, "racao preservada")
	var galos_neg: Array = neg.get("galos", [])
	assert_eq(galos_neg.size(), 1, "galos preservados")
	d = _valido()
	d["dinheiro"] = 0.0
	d["racao"] = 0
	var zero: Dictionary = _dicionario_ou_vazio(SaveUsuario.de_dicionario(d))
	assert_false(zero.is_empty(), "dinheiro 0 e racao 0 sao validos")
	assert_eq(zero.get("dinheiro"), 0.0, "dinheiro 0")
	assert_eq(zero.get("racao"), 0, "racao 0")


func test_atributo_float_inteiro_vira_int_e_fracionario_e_rejeitado() -> void:
	var d: Dictionary = _valido()
	var galos: Array = d["galos"]
	var entrada: Dictionary = galos[0]
	entrada["forca"] = 80.0
	var r: Dictionary = _dicionario_ou_vazio(SaveUsuario.de_dicionario(d))
	assert_false(r.is_empty(), "80.0 aceito")
	var lidos: Array = r.get("galos", [])
	assert_eq(lidos.size(), 1, "um galo")
	var g: Galo = lidos[0]
	assert_eq(g.get_forca(), 80, "forca 80")
	assert_typeof(g.get_forca(), TYPE_INT)
	entrada["forca"] = 80.5
	assert_true(SaveUsuario.de_dicionario(d) == null, "80.5 rejeitado")


func test_dois_galos_da_mesma_raca_voltam_na_ordem_do_array() -> void:
	var d: Dictionary = SaveUsuario.para_dicionario(DINHEIRO, [_galo(1, 0, 0), _galo(2, 0, 0)], RACAO)
	var c: String = _caminho("dois")
	assert_eq(SaveUsuario.grava(c, d), OK, "gravou")
	var r: Variant = SaveUsuario.le(c)
	assert_not_null(r, "leu")
	if r == null:
		return
	var base: Galo = GaloManager.get_galo_por_raca(RACA)
	var lidos: Array = r["galos"]
	assert_eq(lidos.size(), 2, "2 entradas")
	var g0: Galo = lidos[0]
	var g1: Galo = lidos[1]
	assert_eq(g0.get_forca(), base.get_forca() + 1, "primeiro galo")
	assert_eq(g1.get_forca(), base.get_forca() + 2, "segundo galo")


func test_escrita_atomica_falha_sem_crash_e_preserva_o_save_antigo() -> void:
	# Diretorio inexistente: falha sem crash.
	assert_ne(SaveUsuario.grava("user://pasta_que_nao_existe_t/x.json", _valido()), OK, "diretorio inexistente falha")
	# Save bom no destino e o .tmp bloqueado (diretorio no lugar do tmp): a gravacao falha e o antigo fica igual.
	var c: String = _caminho("atomico")
	assert_eq(SaveUsuario.grava(c, _valido()), OK, "save bom gravado")
	var antes: PackedByteArray = FileAccess.get_file_as_bytes(c)
	assert_gt(antes.size(), 0, "save bom nao vazio")
	var novo: Dictionary = SaveUsuario.para_dicionario(1.5, [_galo(9, 9, 9)], 1)
	DirAccess.make_dir_absolute(c + ".tmp")
	assert_ne(SaveUsuario.grava(c, novo), OK, "tmp bloqueado falha")
	assert_eq(FileAccess.get_file_as_bytes(c), antes, "conteudo antigo identico")
	assert_false(FileAccess.file_exists(c + ".tmp"), "nenhum .tmp de arquivo residual")
	DirAccess.remove_absolute(c + ".tmp")
	# Rename que falha (destino e um diretorio nao vazio): erro, save intacto e .tmp removido.
	var alvo: String = _caminho("rename_falha")
	DirAccess.make_dir_absolute(alvo)
	_escreve_cru(alvo.path_join("dentro.txt"), "x")
	assert_ne(SaveUsuario.grava(alvo, novo), OK, "rename sobre diretorio falha")
	assert_false(FileAccess.file_exists(alvo + ".tmp"), "tmp removido apos rename falho")
	DirAccess.remove_absolute(alvo.path_join("dentro.txt"))
	DirAccess.remove_absolute(alvo)
