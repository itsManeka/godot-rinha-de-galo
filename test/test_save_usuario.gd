extends GutTest

# Testes de SaveUsuario (f639 T1): formato, validacao e IO. Usa caminhos temporarios em user://, removidos no
# after_each. Raca e atributos vem do catalogo; dinheiro de teste 123.45 (nao e literal de economia).

const RACA: String = "Rhode Island Red"
const RACA_INEXISTENTE: String = "Raca Que Nao Existe"
const DINHEIRO: float = 123.45
const RACAO: int = 7

# Arquivos e pastas inofensivos que os testes da guarda de caminho podem criar se a guarda falhar (limpos no after_each).
const ESCAPE: String = "user://t_escape.json"
const ABS_NOME: String = "user://t_abs.json"
const PASTA_SUB: String = "user://t_sub"
const PASTA_BS: String = "user://t_bs"
const EXTRAS_GUARDA: Array[String] = [
	"user://t_escape.json",
	"user://t_abs.json",
	"user://t_bs/x.json",
	"user://t_bs\\x.json",
]
const PASTAS_GUARDA: Array[String] = ["user://t_sub", "user://t_bs"]

var _caminhos: Array[String] = []


func after_each() -> void:
	for c in _caminhos:
		_apaga(c)
		_apaga(c + ".tmp")
	_caminhos.clear()
	_apaga("res://x.json")
	_apaga("res://x.json.tmp")
	for extra: String in EXTRAS_GUARDA:
		_apaga(extra)
		_apaga(extra + ".tmp")
	for pasta: String in PASTAS_GUARDA:
		_apaga(pasta)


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


# Save valido com 1 galo cujos 3 atributos valem `valor` (ou so o campo `so_campo`, se informado).
func _com_atributos(valor: Variant, so_campo: String = "") -> Dictionary:
	var d: Dictionary = _valido()
	var galos: Array = d["galos"]
	var entrada: Dictionary = galos[0]
	for campo: String in ["forca", "velocidade_maxima", "resistencia"]:
		if so_campo == "" or so_campo == campo:
			entrada[campo] = valor
	return d


func _primeiro_galo(r: Variant) -> Galo:
	var estado: Dictionary = _dicionario_ou_vazio(r)
	var lista: Array = estado.get("galos", [])
	if lista.is_empty():
		return null
	var g: Galo = lista[0]
	return g


func test_atributo_negativo_forca_invalida_o_save() -> void:
	assert_true(SaveUsuario.de_dicionario(_com_atributos(-5, "forca")) == null, "forca -5 = null")


func test_atributo_negativo_velocidade_invalida_o_save() -> void:
	assert_true(SaveUsuario.de_dicionario(_com_atributos(-5, "velocidade_maxima")) == null, "velocidade_maxima -5 = null")


func test_atributo_negativo_resistencia_invalida_o_save() -> void:
	assert_true(SaveUsuario.de_dicionario(_com_atributos(-5, "resistencia")) == null, "resistencia -5 = null")


func test_atributo_acima_do_teto_e_cortado_no_teto() -> void:
	var g: Galo = _primeiro_galo(SaveUsuario.de_dicionario(_com_atributos(9007199254740992)))
	assert_not_null(g, "save nao invalidado pelo atributo enorme")
	if g == null:
		return
	assert_eq(g.get_forca(), SaveUsuario.MAX_ATRIBUTO, "forca cortada no teto")
	assert_eq(g.get_velocidade_maxima(), SaveUsuario.MAX_ATRIBUTO, "velocidade_maxima cortada no teto")
	assert_eq(g.get_resistencia(), SaveUsuario.MAX_ATRIBUTO, "resistencia cortada no teto")


func test_atributo_no_teto_e_zero_sao_aceitos_sem_mudanca() -> void:
	var g: Galo = _primeiro_galo(SaveUsuario.de_dicionario(_com_atributos(SaveUsuario.MAX_ATRIBUTO)))
	assert_not_null(g, "teto exato aceito")
	if g != null:
		assert_eq(g.get_forca(), SaveUsuario.MAX_ATRIBUTO, "teto exato inalterado")
	var z: Galo = _primeiro_galo(SaveUsuario.de_dicionario(_com_atributos(0)))
	assert_not_null(z, "atributo 0 aceito")
	if z != null:
		assert_eq(z.get_forca(), 0, "forca 0 inalterada")
		assert_eq(z.get_resistencia(), 0, "resistencia 0 inalterada")


func test_dinheiro_enorme_e_cortado_no_teto() -> void:
	var d: Dictionary = _valido()
	d["dinheiro"] = 1e308
	var r: Dictionary = _dicionario_ou_vazio(SaveUsuario.de_dicionario(d))
	assert_false(r.is_empty(), "dinheiro enorme nao invalida o save")
	assert_true(r.get("dinheiro") == SaveUsuario.MAX_DINHEIRO, "dinheiro 1e308 cortado em MAX_DINHEIRO")


func test_racao_enorme_e_cortada_no_teto() -> void:
	var d: Dictionary = _valido()
	d["racao"] = 9007199254740992
	var r: Dictionary = _dicionario_ou_vazio(SaveUsuario.de_dicionario(d))
	assert_false(r.is_empty(), "racao enorme nao invalida o save")
	assert_eq(r.get("racao"), SaveUsuario.MAX_RACAO, "racao cortada em MAX_RACAO")


func test_lista_com_mais_galos_que_o_teto_e_cortada_antes_do_loop() -> void:
	var d: Dictionary = _valido()
	var lista: Array = []
	for i in SaveUsuario.MAX_GALOS + 1:
		lista.append(_entrada(RACA, 90))
	d["galos"] = lista
	var r: Dictionary = _dicionario_ou_vazio(SaveUsuario.de_dicionario(d))
	assert_false(r.is_empty(), "lista grande nao invalida o save")
	var lidos: Array = r.get("galos", [])
	assert_eq(lidos.size(), SaveUsuario.MAX_GALOS, "so MAX_GALOS galos processados")


func test_round_trip_no_teto_pelo_arquivo_volta_igual() -> void:
	var g: Galo = _galo(0, 0, 0)
	g.forca = SaveUsuario.MAX_ATRIBUTO
	g.velocidade_maxima = SaveUsuario.MAX_ATRIBUTO
	g.resistencia = SaveUsuario.MAX_ATRIBUTO
	var c: String = _caminho("teto")
	var d: Dictionary = SaveUsuario.para_dicionario(SaveUsuario.MAX_DINHEIRO, [g], SaveUsuario.MAX_RACAO)
	assert_eq(SaveUsuario.grava(c, d), OK, "gravou o estado no teto")
	var r: Variant = SaveUsuario.le(c)
	assert_not_null(r, "leu o estado no teto")
	var estado: Dictionary = _dicionario_ou_vazio(r)
	assert_eq(estado.get("dinheiro"), SaveUsuario.MAX_DINHEIRO, "dinheiro no teto volta igual")
	assert_eq(estado.get("racao"), SaveUsuario.MAX_RACAO, "racao no teto volta igual")
	var lido: Galo = _primeiro_galo(r)
	assert_not_null(lido, "galo voltou")
	if lido != null:
		assert_eq(lido.get_forca(), SaveUsuario.MAX_ATRIBUTO, "forca no teto volta igual")
		assert_eq(lido.get_velocidade_maxima(), SaveUsuario.MAX_ATRIBUTO, "velocidade no teto volta igual")
		assert_eq(lido.get_resistencia(), SaveUsuario.MAX_ATRIBUTO, "resistencia no teto volta igual")


func test_caminho_valido_aceita_so_user_sem_ponto_ponto_nem_barra_invertida() -> void:
	assert_true(SaveUsuario.caminho_valido("user://x.json"), "user:// valido")
	assert_false(SaveUsuario.caminho_valido("USER://x.json"), "USER:// recusado (esquema exato)")
	assert_false(SaveUsuario.caminho_valido("User://x.json"), "User:// recusado (esquema exato)")
	assert_false(SaveUsuario.caminho_valido(""), "vazio recusado")
	assert_false(SaveUsuario.caminho_valido("res://x.json"), "res:// recusado")
	assert_false(SaveUsuario.caminho_valido("RES://x.json"), "RES:// recusado")
	assert_false(SaveUsuario.caminho_valido("C:/Windows/x.ini"), "absoluto Windows recusado")
	assert_false(SaveUsuario.caminho_valido("/etc/passwd"), "absoluto Unix recusado")
	assert_false(SaveUsuario.caminho_valido("x.json"), "relativo recusado")
	assert_false(SaveUsuario.caminho_valido("../../outro.json"), "relativo com .. recusado")
	assert_false(SaveUsuario.caminho_valido("user://../x"), "segmento .. recusado")
	assert_false(SaveUsuario.caminho_valido("user://a/../x"), "segmento .. no meio recusado")
	assert_false(SaveUsuario.caminho_valido("user://a\\x.json"), "barra invertida recusada")


func test_grava_e_le_recusam_caminho_absoluto_fora_de_user() -> void:
	var absoluto: String = ProjectSettings.globalize_path(ABS_NOME)
	assert_ne(SaveUsuario.grava(absoluto, _valido()), OK, "gravacao em caminho absoluto recusada")
	assert_false(FileAccess.file_exists(ABS_NOME), "nenhum arquivo criado pelo caminho absoluto")
	_escreve_cru(ABS_NOME, JSON.stringify(_valido()))
	assert_not_null(SaveUsuario.le(ABS_NOME), "fixture legivel pelo caminho user://")
	assert_null(SaveUsuario.le(absoluto), "leitura por caminho absoluto = null")


func test_grava_e_le_recusam_segmento_ponto_ponto() -> void:
	DirAccess.make_dir_absolute(PASTA_SUB)
	var escape: String = PASTA_SUB + "/../t_escape.json"
	assert_ne(SaveUsuario.grava(escape, _valido()), OK, "gravacao com .. recusada")
	assert_false(FileAccess.file_exists(ESCAPE), "nenhum arquivo criado fora da pasta")
	_escreve_cru(ESCAPE, JSON.stringify(_valido()))
	assert_not_null(SaveUsuario.le(ESCAPE), "fixture legivel pelo caminho limpo")
	assert_null(SaveUsuario.le(escape), "leitura com .. = null")


func test_grava_e_le_recusam_barra_invertida() -> void:
	DirAccess.make_dir_absolute(PASTA_BS)
	var com_barra: String = PASTA_BS + "\\x.json"
	assert_ne(SaveUsuario.grava(com_barra, _valido()), OK, "gravacao com barra invertida recusada")
	assert_false(FileAccess.file_exists(PASTA_BS + "/x.json"), "nenhum arquivo criado na pasta")
	assert_false(FileAccess.file_exists(com_barra), "nenhum arquivo com barra criado")
	_escreve_cru(PASTA_BS + "/x.json", JSON.stringify(_valido()))
	assert_not_null(SaveUsuario.le(PASTA_BS + "/x.json"), "fixture legivel pelo caminho limpo")
	assert_null(SaveUsuario.le(com_barra), "leitura com barra invertida = null")


func test_C319_salvar_modo_e_canhoto_e_recarregar_devolve_os_mesmos_valores() -> void:
	for modo: ControlesToqueConfig.ModoStick in ControlesToqueConfig.ModoStick.values():
		for canhoto: bool in [false, true]:
			var c: String = _caminho("opcoes_%d_%s" % [modo, canhoto])
			assert_eq(SaveUsuario.grava_opcoes(c, modo, canhoto), OK, "C319 gravou modo %d canhoto %s" % [modo, canhoto])
			var lidas: Dictionary = SaveUsuario.le_opcoes(c)
			assert_eq(lidas["modo"], modo, "C319 modo %d volta igual" % modo)
			assert_eq(lidas["canhoto"], canhoto, "C319 canhoto %s volta igual" % canhoto)


func test_C319_opcoes_preservam_o_save_e_o_autosave_preserva_as_opcoes() -> void:
	var c: String = _caminho("opcoes_convivem")
	assert_eq(SaveUsuario.grava(c, _valido()), OK, "save de estado gravado")
	assert_eq(SaveUsuario.grava_opcoes(c, ControlesToqueConfig.ModoStick.FIXO, true), OK, "opcoes gravadas")
	assert_not_null(SaveUsuario.le(c), "o estado continua valido depois de gravar as opcoes")
	assert_eq(SaveUsuario.VERSAO, 1, "gravar opcoes nao sobe a versao")
	assert_eq(SaveUsuario.grava(c, _valido()), OK, "autosave do estado")
	var lidas: Dictionary = SaveUsuario.le_opcoes(c)
	assert_eq(lidas["modo"], ControlesToqueConfig.ModoStick.FIXO, "o autosave nao apaga o modo")
	assert_eq(lidas["canhoto"], true, "o autosave nao apaga o canhoto")


func test_C320_save_antigo_sem_os_campos_le_os_padroes_e_a_versao_nao_sobe() -> void:
	var antigo: Dictionary = _valido()
	assert_false(antigo.has("modo_stick") or antigo.has("canhoto"), "C320 fixture de save antigo sem os campos")
	var opcoes: Dictionary = SaveUsuario.opcoes_de_dicionario(antigo)
	assert_eq(opcoes["modo"], ControlesToqueConfig.MODO_PADRAO, "C320 sem modo = MODO_PADRAO")
	assert_eq(opcoes["canhoto"], ControlesToqueConfig.CANHOTO_PADRAO, "C320 sem canhoto = CANHOTO_PADRAO")
	assert_eq(SaveUsuario.VERSAO, 1, "C320 VERSAO nao subiu")
	assert_not_null(SaveUsuario.de_dicionario(antigo), "C320 o save antigo continua valido")
	var c: String = _caminho("opcoes_ausente")
	assert_eq(SaveUsuario.le_opcoes(c)["modo"], ControlesToqueConfig.MODO_PADRAO, "C320 arquivo ausente = padrao")


func test_C320_modo_fora_do_enum_e_canhoto_nao_bool_caem_no_padrao() -> void:
	var d: Dictionary = _valido()
	d["modo_stick"] = "TRIPLO"
	d["canhoto"] = "sim"
	var opcoes: Dictionary = SaveUsuario.opcoes_de_dicionario(d)
	assert_eq(opcoes["modo"], ControlesToqueConfig.MODO_PADRAO, "C320 modo fora do enum = MODO_PADRAO")
	assert_eq(opcoes["canhoto"], ControlesToqueConfig.CANHOTO_PADRAO, "C320 canhoto string = CANHOTO_PADRAO")
	d["modo_stick"] = 7
	d["canhoto"] = 1
	opcoes = SaveUsuario.opcoes_de_dicionario(d)
	assert_eq(opcoes["modo"], ControlesToqueConfig.MODO_PADRAO, "C320 modo numerico = MODO_PADRAO")
	assert_eq(opcoes["canhoto"], ControlesToqueConfig.CANHOTO_PADRAO, "C320 canhoto numerico = CANHOTO_PADRAO")
	assert_not_null(SaveUsuario.de_dicionario(d), "C320 opcao invalida nao invalida o save")
	assert_eq(SaveUsuario.opcoes_de_dicionario(5)["modo"], ControlesToqueConfig.MODO_PADRAO, "C320 raiz que nao e dicionario = padrao")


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
