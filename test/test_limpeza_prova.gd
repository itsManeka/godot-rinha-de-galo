extends GutTest

## Guarda da limpeza da prova 3D (f685 T10): nada do repo cita a pasta da prova, a do Blender, a fase ou o preset da prova
## (os ADRs 0008/0009 sao `.md` historicos e ficam fora da varredura); so existe um `FpsMedidor`; o overlay de FPS vive na
## raiz e a luta so o monta em build debug.

# Montados por concatenacao para este arquivo nao acusar a si mesmo
const PADROES: Array[String] = ["res://" + "prova/", "tools/" + "blender", "FASE_" + "PROVA", "Web " + "prova"]
const EXTENSOES: Array[String] = [".gd", ".tscn", ".cfg", ".godot", ".yml"]
const PASTAS_FORA: Array[String] = ["res://addons", "res://export"]
const CI: String = "res://.github/workflows/ci.yml"


func _arquivos(pasta: String, saida: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(pasta)
	if dir == null:
		return
	dir.list_dir_begin()
	var nome: String = dir.get_next()
	while nome != "":
		var caminho: String = pasta.path_join(nome)
		if dir.current_is_dir():
			if not nome.begins_with(".") and not (caminho in PASTAS_FORA):
				_arquivos(caminho, saida)
		else:
			for extensao: String in EXTENSOES:
				if nome.ends_with(extensao):
					saida.append(caminho)
					break
		nome = dir.get_next()
	dir.list_dir_end()


func _citacoes(caminho: String, texto: String) -> Array[String]:
	var achados: Array[String] = []
	for padrao: String in PADROES:
		if texto.contains(padrao):
			achados.append("%s (%s)" % [caminho, padrao])
	return achados


func _todos_os_achados() -> Array[String]:
	var arquivos: Array[String] = []
	_arquivos("res://", arquivos)
	arquivos.append(CI)
	var achados: Array[String] = []
	for arquivo: String in arquivos:
		achados.append_array(_citacoes(arquivo, FileAccess.get_file_as_string(arquivo)))
	return achados


func test_C295_nenhuma_referencia_restante_a_prova_e_ao_blender() -> void:
	var achados: Array[String] = _todos_os_achados()
	assert_eq(achados.size(), 0, "C295: referencia restante: %s" % "; ".join(PackedStringArray(achados)))
	assert_false(DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://" + "prova")), "C295: a pasta da prova saiu")
	assert_false(DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://tools/" + "blender")), "C295: tools do blender saiu")


func test_C295_a_varredura_pega_cada_padrao_e_ignora_texto_limpo() -> void:
	for padrao: String in PADROES:
		assert_eq(_citacoes("x.gd", "linha com %s no meio" % padrao).size(), 1, "C295: varredura acusa '%s'" % padrao)
	assert_eq(_citacoes("x.gd", "").size(), 0, "C295: texto vazio passa")
	assert_eq(_citacoes("x.gd", "const FASE_LOJA := \"loja\"").size(), 0, "C295: texto limpo passa")


func test_C296_so_existe_um_fps_medidor_e_o_overlay_vive_na_raiz() -> void:
	var arquivos: Array[String] = []
	_arquivos("res://", arquivos)
	var medidores: Array[String] = []
	for arquivo: String in arquivos:
		if arquivo.ends_with(".gd") and FileAccess.get_file_as_string(arquivo).contains("class_name " + "FpsMedidor"):
			medidores.append(arquivo)
	assert_eq(medidores, ["res://FpsMedidor.gd"], "C296: um unico FpsMedidor, na raiz: %s" % str(medidores))
	assert_true(FileAccess.file_exists("res://FpsOverlay.gd"), "C296: FpsOverlay.gd na raiz")
	assert_true(FpsOverlay.deve_mostrar(true), "C296: debug mostra o overlay")
	assert_false(FpsOverlay.deve_mostrar(false), "C296: release nao mostra o overlay")
	GameState.medir_fps(true)
	var ligado: bool = GameState.is_processing()
	GameState.medir_fps(false)
	assert_true(ligado, "C296: medir_fps(true) liga a medicao")
	assert_false(GameState.is_processing(), "C296: medir_fps(false) desliga a medicao")


func test_C297_a_luta_monta_o_overlay_so_em_build_debug() -> void:
	var texto: String = FileAccess.get_file_as_string("res://Ringue.gd")
	assert_true(
		texto.contains("FpsOverlay.montar_em(self, FpsOverlay.ligado_por_flag(OS.is_debug_build(), DebugArgs.param(\"fps\")))"),
		"C297: o Ringue monta o overlay com a trava de build debug e a flag fps"
	)
	var pai: Node = Node.new()
	add_child_autofree(pai)
	assert_null(FpsOverlay.montar_em(pai, false), "C297: release nao monta o overlay")
	assert_eq(pai.get_child_count(), 0, "C297: release nao toca a arvore")
	var overlay: FpsOverlay = FpsOverlay.montar_em(pai, true)
	assert_eq(overlay.rotulo().mouse_filter, Control.MOUSE_FILTER_IGNORE, "C297: o overlay nao captura toque")
