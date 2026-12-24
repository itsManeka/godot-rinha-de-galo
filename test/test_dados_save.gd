extends GutTest

# Autosave do autoload Dados (f639 T2): cada mudanca grava o arquivo, o _ready restaura, falha de escrita nao derruba.
# Usa um caminho proprio em user:// e restaura o estado de Dados/Global no after_each (o pre-run ja isola o save real).

const CAMINHO: String = "user://t_dados_save.json"
const CENA_AVIARIO: String = "res://menus/Aviario.tscn"
const RACA: String = "Rhode Island Red"
const RACA_OUTRA: String = "Galo 16 Bits"
const DINHEIRO_BASE: float = 100.0
const DINHEIRO_SAVE: float = 123.45

var _caminho_anterior: String = ""
var _dinheiro: float = 0.0
var _racao: int = 0
var _galos: Array[Galo] = []
var _valor_aposta: float = 0.0
var _campeao: int = -1


func before_each() -> void:
	_caminho_anterior = Dados.caminho_save
	_dinheiro = Dados.dinheiro
	_racao = Dados.qtd_racao_especial
	_galos.clear()
	_galos.append_array(Dados.galos)
	_valor_aposta = Global.valor_aposta
	_campeao = Global.campeao
	_apaga_arquivos()
	Dados.caminho_save = CAMINHO
	_estado_conhecido()


func after_each() -> void:
	Dados.caminho_save = _caminho_anterior
	Dados.dinheiro = _dinheiro
	Dados.qtd_racao_especial = _racao
	Dados.galos.clear()
	Dados.galos.append_array(_galos)
	Global.valor_aposta = _valor_aposta
	Global.campeao = _campeao
	_apaga_arquivos()
	DirAccess.remove_absolute("user://t_dados_dir_inexistente")


func _apaga_arquivos() -> void:
	for c: String in [CAMINHO, CAMINHO + ".tmp"]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(c)


func _estado_conhecido() -> void:
	Dados.dinheiro = DINHEIRO_BASE
	Dados.qtd_racao_especial = 0
	Dados.galos.clear()
	Dados.galos.append(_galo(RACA, 0))


func _galo(raca: String, delta: int) -> Galo:
	var g: Galo = GaloManager.get_galo_por_raca(raca)
	assert_not_null(g, "raca %s existe no catalogo" % raca)
	g.forca += delta
	g.velocidade_maxima += delta
	g.resistencia += delta
	return g


func _escreve_cru(texto: String) -> void:
	var f: FileAccess = FileAccess.open(CAMINHO, FileAccess.WRITE)
	f.store_string(texto)
	f.close()


# Conteudo do arquivo como dicionario; vazio se ausente ou ilegivel (assert legivel, nao erro de chave).
func _arquivo() -> Dictionary:
	if not FileAccess.file_exists(CAMINHO):
		return {}
	var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
	if typeof(lido) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = lido
	return d


func _galos_do_arquivo() -> Array:
	var d: Dictionary = _arquivo()
	var galos: Array = d.get("galos", [])
	return galos


func _grava_save_valido() -> void:
	var d: Dictionary = SaveUsuario.para_dicionario(DINHEIRO_SAVE, [_galo(RACA, 3), _galo(RACA_OUTRA, 5)], 4)
	assert_eq(SaveUsuario.grava(CAMINHO, d), OK, "save de fixture gravado")


func _suja_estado() -> void:
	Dados.dinheiro = 7.0
	Dados.qtd_racao_especial = 9
	Dados.galos.clear()
	Dados.galos.append(_galo(RACA_OUTRA, 11))
	Dados.galos.append(_galo(RACA_OUTRA, 12))


func _confere_estado_inicial(contexto: String) -> void:
	assert_eq(Dados.dinheiro, Balanceamento.padrao().dinheiro_inicial, "%s: dinheiro inicial" % contexto)
	assert_eq(Dados.qtd_racao_especial, 0, "%s: racao 0" % contexto)
	assert_eq(Dados.galos.size(), 1, "%s: 1 galo" % contexto)
	if Dados.galos.size() == 1:
		# Estado inicial de Dados: o Galo do protagonista (Dados.RACA_INICIAL, M1), nao a RACA deste arquivo de teste
		assert_eq(Dados.galos[0].get_raca(), Dados.RACA_INICIAL, "%s: galo inicial" % contexto)


func test_adiciona_galo_grava_o_galo_novo_no_arquivo() -> void:
	Dados.adiciona_galo(_galo(RACA_OUTRA, 0))
	var galos: Array = _galos_do_arquivo()
	assert_eq(galos.size(), 2, "arquivo com 2 galos")
	if galos.size() == 2:
		var segundo: Dictionary = galos[1]
		assert_eq(segundo["raca"], RACA_OUTRA, "o galo novo esta no arquivo")


func test_deduz_dinheiro_grava_o_dinheiro_menor() -> void:
	Dados.deduz_dinheiro(10.5)
	var d: Dictionary = _arquivo()
	assert_eq(d.get("dinheiro"), DINHEIRO_BASE - 10.5, "arquivo com o dinheiro menor")


func test_soma_dinheiro_grava_o_dinheiro_maior() -> void:
	Dados.soma_dinheiro(10.5)
	var d: Dictionary = _arquivo()
	assert_eq(d.get("dinheiro"), DINHEIRO_BASE + 10.5, "arquivo com o dinheiro maior")


func test_add_racao_grava_racao_mais_um() -> void:
	Dados.add_racao()
	var d: Dictionary = _arquivo()
	assert_eq(d.get("racao"), 1.0, "arquivo com racao 1")


func test_deduz_racao_grava_racao_menos_um() -> void:
	Dados.qtd_racao_especial = 2
	Dados.deduz_racao()
	var d: Dictionary = _arquivo()
	assert_eq(d.get("racao"), 1.0, "arquivo com racao 1 (partindo de 2)")


func test_aviario_melhorar_grava_atributos_melhorados_e_racao_menor() -> void:
	Dados.qtd_racao_especial = 1
	var base: Galo = GaloManager.get_galo_por_raca(RACA)
	var cena: PackedScene = load(CENA_AVIARIO) as PackedScene
	var aviario: Control = cena.instantiate() as Control
	add_child_autofree(aviario)
	aviario._on_GridGalos_selecionou(Dados.get_galos()[0])
	aviario._on_Melhorar_button_down()
	var galos: Array = _galos_do_arquivo()
	assert_eq(galos.size(), 1, "arquivo com o galo")
	if galos.size() != 1:
		fail_test("arquivo sem o galo melhorado: nada a conferir")
		return
	var g: Dictionary = galos[0]
	assert_gt(int(g["forca"]), base.get_forca(), "forca melhorada esta no arquivo")
	assert_gt(int(g["velocidade_maxima"]), base.get_velocidade_maxima(), "velocidade melhorada esta no arquivo")
	var d: Dictionary = _arquivo()
	assert_eq(d.get("racao"), 0.0, "racao decrementada no arquivo")


func test_melhora_galo_nulo_devolve_false_sem_gastar_racao_nem_gravar() -> void:
	Dados.qtd_racao_especial = 3
	assert_false(Dados.melhora_galo(null), "galo nulo nao melhora")
	assert_eq(Dados.qtd_racao_especial, 3, "racao intacta com galo nulo")
	assert_false(FileAccess.file_exists(CAMINHO), "nenhum save gravado com galo nulo")


func test_aviario_melhorar_sem_galo_selecionado_nao_gasta_racao() -> void:
	Dados.qtd_racao_especial = 3
	var cena: PackedScene = load(CENA_AVIARIO) as PackedScene
	var aviario: Control = cena.instantiate() as Control
	add_child_autofree(aviario)
	aviario.galo_selecionado = null
	aviario._on_Melhorar_button_down()
	var erros: Array = gut.error_tracker.get_errors_for_test()
	assert_eq(erros.size(), 0, "sem erro de engine ao melhorar sem galo")
	assert_eq(Dados.qtd_racao_especial, 3, "racao intacta sem galo selecionado")
	var label: Label = aviario.get_node("Quantidade") as Label
	assert_eq(label.text, "3", "label segue com a racao 3")
	assert_false(FileAccess.file_exists(CAMINHO), "nada gravado sem galo selecionado")


func test_melhora_galo_valido_gasta_uma_racao_melhora_atributos_e_grava_uma_vez() -> void:
	var dobro: Node = partial_double(load("res://Dados.gd")).new()
	autofree(dobro)
	dobro.caminho_save = CAMINHO
	dobro.qtd_racao_especial = 3
	var galo: Galo = _galo(RACA, 0)
	var forca_antes: int = galo.get_forca()
	var velocidade_antes: int = galo.get_velocidade_maxima()
	var resistencia_antes: int = galo.get_resistencia()
	assert_true(dobro.melhora_galo(galo), "galo valido com racao melhora")
	assert_eq(dobro.qtd_racao_especial, 2, "uma racao gasta")
	var melhorou: bool = (
		galo.get_forca() > forca_antes
		or galo.get_velocidade_maxima() > velocidade_antes
		or galo.get_resistencia() > resistencia_antes
	)
	assert_true(melhorou, "algum atributo maior que antes")
	assert_eq(get_call_count(dobro, "salva"), 1, "o save e escrito uma vez")


func test_melhora_galo_sem_racao_devolve_false_sem_mudar_atributos_nem_gravar() -> void:
	Dados.qtd_racao_especial = 0
	var galo: Galo = _galo(RACA, 0)
	var forca_antes: int = galo.get_forca()
	var velocidade_antes: int = galo.get_velocidade_maxima()
	var resistencia_antes: int = galo.get_resistencia()
	assert_false(Dados.melhora_galo(galo), "sem racao nao melhora")
	assert_eq(galo.get_forca(), forca_antes, "forca identica")
	assert_eq(galo.get_velocidade_maxima(), velocidade_antes, "velocidade identica")
	assert_eq(galo.get_resistencia(), resistencia_antes, "resistencia identica")
	assert_eq(Dados.qtd_racao_especial, 0, "racao segue 0")
	assert_false(FileAccess.file_exists(CAMINHO), "nenhum save gravado sem racao")


func test_ready_com_save_valido_restaura_dinheiro_racao_e_galos_com_sprite() -> void:
	_grava_save_valido()
	_suja_estado()
	Dados._ready()
	assert_eq(Dados.dinheiro, DINHEIRO_SAVE, "dinheiro restaurado")
	assert_eq(Dados.qtd_racao_especial, 4, "racao restaurada")
	assert_eq(Dados.galos.size(), 2, "2 galos restaurados")
	if Dados.galos.size() == 2:
		var base: Galo = GaloManager.get_galo_por_raca(RACA)
		assert_eq(Dados.galos[0].get_forca(), base.get_forca() + 3, "galo melhorado restaurado")
		assert_not_null(Dados.galos[0].get_sprite(), "sprite do catalogo no galo 0")
		assert_not_null(Dados.galos[1].get_sprite(), "sprite do catalogo no galo 1")


func test_ready_com_arquivo_ausente_cai_no_estado_inicial_exato() -> void:
	_suja_estado()
	Dados._ready()
	_confere_estado_inicial("arquivo ausente")


func test_ready_com_arquivo_corrompido_e_versao_desconhecida_cai_no_estado_inicial() -> void:
	_suja_estado()
	_escreve_cru("%%% lixo")
	Dados._ready()
	_confere_estado_inicial("corrompido")
	var d: Dictionary = SaveUsuario.para_dicionario(DINHEIRO_SAVE, [_galo(RACA, 3)], 4)
	d["versao"] = SaveUsuario.VERSAO + 1
	assert_eq(SaveUsuario.grava(CAMINHO, d), OK, "save de versao futura gravado")
	_suja_estado()
	Dados._ready()
	_confere_estado_inicial("versao desconhecida")


func test_mudanca_depois_de_arquivo_corrompido_sobrescreve_por_save_valido() -> void:
	_escreve_cru("%%% lixo")
	Dados._ready()
	Dados.soma_dinheiro(10.5)
	var lido: Variant = SaveUsuario.le(CAMINHO)
	assert_not_null(lido, "o arquivo agora e um save valido")
	if typeof(lido) == TYPE_DICTIONARY:
		var estado: Dictionary = lido
		assert_eq(estado["dinheiro"], Balanceamento.padrao().dinheiro_inicial + 10.5, "dinheiro da mudanca")
	assert_false(FileAccess.file_exists(CAMINHO + ".bak"), "sem .bak")


func test_ready_so_le_nao_reescreve_o_arquivo() -> void:
	_grava_save_valido()
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(CAMINHO)
	var mtime: int = FileAccess.get_modified_time(CAMINHO)
	Dados._ready()
	assert_true(FileAccess.get_file_as_bytes(CAMINHO) == bytes, "conteudo igual depois do _ready")
	assert_eq(FileAccess.get_modified_time(CAMINHO), mtime, "mtime igual depois do _ready")
	_apaga_arquivos()
	Dados._ready()
	assert_false(FileAccess.file_exists(CAMINHO), "arquivo ausente continua ausente")


func test_arquivo_salvo_tem_so_as_chaves_do_usuario_mesmo_com_global_preenchido() -> void:
	Global.valor_aposta = 33.0
	Global.campeao = 2
	Dados.soma_dinheiro(1.0)
	var chaves: Array = _arquivo().keys()
	chaves.sort()
	assert_eq(chaves, ["campanha", "dinheiro", "galos", "granja", "posjogo", "racao", "torneio", "versao"], "so as chaves do save do usuario")


func test_falha_de_escrita_mantem_o_valor_em_memoria_sem_crash() -> void:
	Dados.caminho_save = "user://t_dados_dir_inexistente/save.json"
	Dados.soma_dinheiro(10.5)
	assert_eq(Dados.dinheiro, DINHEIRO_BASE + 10.5, "valor mantido em memoria")
	assert_false(FileAccess.file_exists(Dados.caminho_save), "nada gravado no diretorio inexistente")


func test_dinheiro_negativo_em_memoria_grava_arquivo_que_carrega_com_clamp_a_zero() -> void:
	Dados.galos.append(_galo(RACA_OUTRA, 4))
	Dados.qtd_racao_especial = 6
	Dados.dinheiro = -1.0
	Dados.salva()
	_suja_estado()
	Dados._ready()
	assert_eq(Dados.dinheiro, 0.0, "dinheiro negativo carrega como 0")
	assert_eq(Dados.qtd_racao_especial, 6, "racao preservada")
	assert_eq(Dados.galos.size(), 2, "galos preservados, nao virou estado inicial")
