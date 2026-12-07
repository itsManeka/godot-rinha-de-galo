extends GutTest

# Isolamento do save do usuario (f639 T3): a suite nunca grava o save real nem cria arquivo em res://, e o
# argumento de debug `--save=<caminho>` so vale em build debug nativo (modelo: test_seed_source.gd).

const SAVE_REAL: String = "user://save.json"
const SAVE_GUT: String = "user://gut_save_tmp.json"
const RACA: String = "Rhode Island Red"
const PASTAS_IGNORADAS: Array[String] = [".godot", "addons"]

var _dinheiro: float = 0.0
var _racao: int = 0
var _galos: Array[Galo] = []


func before_each() -> void:
	_dinheiro = Dados.dinheiro
	_racao = Dados.qtd_racao_especial
	_galos.clear()
	_galos.append_array(Dados.galos)


func after_each() -> void:
	Dados.dinheiro = _dinheiro
	Dados.qtd_racao_especial = _racao
	Dados.galos.clear()
	Dados.galos.append_array(_galos)


# Estado do save real: existe, mtime e bytes (so leitura).
func _snapshot_real() -> Dictionary:
	var existe: bool = FileAccess.file_exists(SAVE_REAL)
	var mtime: int = FileAccess.get_modified_time(SAVE_REAL) if existe else 0
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(SAVE_REAL) if existe else PackedByteArray()
	return {"existe": existe, "mtime": mtime, "hash": bytes.hex_encode()}


func _lista_res(pasta: String, acumulado: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(pasta)
	if dir == null:
		return
	dir.list_dir_begin()
	var nome: String = dir.get_next()
	while nome != "":
		var caminho: String = pasta.path_join(nome)
		if dir.current_is_dir():
			if not PASTAS_IGNORADAS.has(nome):
				_lista_res(caminho, acumulado)
		else:
			acumulado.append(caminho)
		nome = dir.get_next()
	dir.list_dir_end()


func _arquivos_res() -> Array[String]:
	var lista: Array[String] = []
	_lista_res("res://", lista)
	lista.sort()
	return lista


func _aciona_mutacoes() -> void:
	Dados.soma_dinheiro(10.5)
	Dados.adiciona_galo(GaloManager.get_galo_por_raca(RACA))
	Dados.add_racao()


func test_gut_aponta_o_save_para_o_temporario_e_nao_para_o_real() -> void:
	assert_eq(Dados.caminho_save, SAVE_GUT, "caminho_save do GUT e o temporario, nao o user://save.json")


func test_mutacoes_do_dados_no_gut_nao_tocam_o_save_real() -> void:
	var antes: Dictionary = _snapshot_real()
	_aciona_mutacoes()
	var depois: Dictionary = _snapshot_real()
	assert_eq(depois["existe"], antes["existe"], "o save real continua existindo/ausente como antes")
	assert_eq(depois["mtime"], antes["mtime"], "mtime do save real inalterado")
	assert_eq(depois["hash"], antes["hash"], "conteudo do save real inalterado")
	assert_true(FileAccess.file_exists(SAVE_GUT), "a gravacao foi para o temporario do GUT")


func test_mutacoes_do_dados_nao_criam_arquivo_em_res() -> void:
	var antes: Array[String] = _arquivos_res()
	_aciona_mutacoes()
	var depois: Array[String] = _arquivos_res()
	var novos: Array[String] = []
	for arq: String in depois:
		if not antes.has(arq):
			novos.append(arq)
	assert_eq(novos.size(), 0, "arquivos novos em res://: %s" % str(novos))
	assert_eq(depois.size(), antes.size(), "mesma quantidade de arquivos em res://")


func test_arg_save_em_debug_nativo_substitui_o_caminho() -> void:
	var args: PackedStringArray = PackedStringArray(["--save=user://x.json"])
	assert_eq(Dados.caminho_do_arg(false, true, args), "user://x.json", "--save=user://x.json vale em debug nativo")
	assert_null(Dados.caminho_do_arg(false, true, PackedStringArray(["--seed=7"])), "sem --save nao substitui")
	assert_eq(DebugArgs.fonte(false, true, args, "save"), "user://x.json", "leitura bruta do arg --save")
	assert_eq(Dados.CAMINHO_SAVE_PADRAO, "user://save.json", "o default sem arg continua user://save.json")


func test_arg_save_nulo_vazio_ou_res_nao_substitui() -> void:
	assert_null(Dados.caminho_do_arg(false, true, PackedStringArray()), "sem argumentos: null")
	assert_null(Dados.caminho_do_arg(false, true, PackedStringArray(["--save="])), "--save= vazio: null")
	assert_null(Dados.caminho_do_arg(false, true, PackedStringArray(["--save"])), "--save sem valor: null")
	assert_null(Dados.caminho_do_arg(false, true, PackedStringArray(["--save=res://x.json"])), "res:// recusado")


func _arg(valor: String) -> Variant:
	return Dados.caminho_do_arg(false, true, PackedStringArray(["--save=" + valor]))


func test_arg_save_absoluto_windows_e_recusado() -> void:
	assert_null(_arg("C:/Windows/x.ini"), "caminho absoluto Windows recusado")


func test_arg_save_relativo_com_ponto_ponto_e_recusado() -> void:
	assert_null(_arg("../../outro.json"), "relativo com .. recusado")


func test_arg_save_res_em_maiuscula_e_recusado() -> void:
	assert_null(_arg("RES://x"), "RES:// recusado")


func test_arg_save_user_com_ponto_ponto_e_recusado() -> void:
	assert_null(_arg("user://../x"), "user://.. recusado")


func test_arg_save_absoluto_unix_e_recusado() -> void:
	assert_null(_arg("/etc/passwd"), "caminho absoluto Unix recusado")


func test_arg_save_user_em_maiuscula_e_recusado() -> void:
	assert_null(_arg("USER://x.json"), "USER:// recusado (esquema exato)")


func _snapshot(caminho: String) -> Dictionary:
	var existe: bool = FileAccess.file_exists(caminho)
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(caminho) if existe else PackedByteArray()
	return {"existe": existe, "hash": bytes.hex_encode()}


func test_seed_de_galos_da_tela_debug_grava_so_no_temporario_antes_de_mutar() -> void:
	var real_antes: Dictionary = _snapshot_real()
	var gut_antes: Dictionary = _snapshot(SAVE_GUT)
	var destino: Array[String] = []
	TelaDebug.aplicar(TelaDebug.decide("selecao_5", true), func(cena: String) -> void: destino.append(cena))
	assert_eq(destino.size(), 1, "a cena do alvo foi pedida uma vez")
	assert_eq(Dados.caminho_save, TelaDebug.CAMINHO_SAVE_TEMPORARIO, "o save aponta para o temporario do debug")
	assert_true(TelaDebug.CAMINHO_SAVE_TEMPORARIO.begins_with("user://"), "o temporario vive em user://")
	assert_ne(TelaDebug.CAMINHO_SAVE_TEMPORARIO, SAVE_REAL, "o temporario nao e o save real")
	assert_eq(Dados.get_galos().size(), 5, "5 galos semeados")
	assert_true(FileAccess.file_exists(TelaDebug.CAMINHO_SAVE_TEMPORARIO), "a semeadura gravou o temporario")
	assert_eq(_snapshot_real(), real_antes, "save real byte a byte igual (existe, mtime e conteudo)")
	var gut_depois: Dictionary = _snapshot(SAVE_GUT)
	assert_true(gut_depois["hash"] == gut_antes["hash"], "o save do GUT foi gravado: a troca do caminho nao veio antes")
	DirAccess.remove_absolute(TelaDebug.CAMINHO_SAVE_TEMPORARIO)
	Dados.caminho_save = SAVE_GUT


func test_arg_save_em_web_ou_release_e_ignorado() -> void:
	var args: PackedStringArray = PackedStringArray(["--save=user://x.json"])
	assert_null(Dados.caminho_do_arg(true, true, args), "web ignora --save")
	assert_null(Dados.caminho_do_arg(false, false, args), "release ignora --save")
	assert_null(Dados.caminho_do_arg(true, false, args), "web release ignora --save")
