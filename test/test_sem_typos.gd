extends GutTest

# Guarda de typos (f640 T4). Varre os .gd e .tscn do jogo (raiz res://, fora de addons/ e test/) e reprova a lista
# fechada de grafias erradas. "Racao" tambem e nome de no e de metodo (`[node name="Racao"`, `_on_Racao_button_down`):
# so o texto visivel conta (`text = "Racao...` e o rotulo "Racao Especial"), nunca o identificador.

const PADROES: Array = [
	"epecial",
	"gerêncie",
	"Racao Especial",
	"text = \"Racao",
	"Usar racao",
	"Forca:",
	"Resistença",
	"\"Inicio\"",
]

const PASTAS_EXCLUIDAS: Array = ["res://addons", "res://test"]


func _excluido(caminho: String) -> bool:
	for pasta: String in PASTAS_EXCLUIDAS:
		if caminho == pasta or caminho.begins_with(pasta + "/"):
			return true
	return false


func _achados(caminho: String, texto: String) -> Array[String]:
	var achados: Array[String] = []
	if _excluido(caminho):
		return achados
	var linhas: PackedStringArray = texto.split("\n")
	for i in linhas.size():
		var linha: String = linhas[i]
		for j in PADROES.size():
			var p: String = PADROES[j]
			if linha.find(p) >= 0:
				achados.append("%s:%d (%s)" % [caminho, i + 1, p])
	return achados


func _arquivos(pasta: String, saida: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(pasta)
	if dir == null:
		return
	dir.list_dir_begin()
	var nome: String = dir.get_next()
	while nome != "":
		var caminho: String = pasta.path_join(nome)
		if dir.current_is_dir():
			if not nome.begins_with(".") and not _excluido(caminho):
				_arquivos(caminho, saida)
		elif nome.ends_with(".gd") or nome.ends_with(".tscn"):
			saida.append(caminho)
		nome = dir.get_next()
	dir.list_dir_end()


func _arquivos_do_jogo() -> Array[String]:
	var arquivos: Array[String] = []
	_arquivos("res://", arquivos)
	return arquivos


func test_C107_varredura_do_jogo_sem_typo_da_lista_fechada() -> void:
	var arquivos: Array[String] = _arquivos_do_jogo()
	assert_gt(arquivos.size(), 0, "achou os .gd e .tscn do jogo")
	var achados: Array[String] = []
	for arq in arquivos:
		achados.append_array(_achados(arq, FileAccess.get_file_as_string(arq)))
	assert_eq(achados.size(), 0, "typo no jogo: %s" % "; ".join(PackedStringArray(achados)))


func test_C108_cada_grafia_errada_da_lista_e_acusada() -> void:
	var amostras: Array[String] = [
		"var m = \"Comprou ração epecial.\"",
		"var d = \"Visualize e gerêncie seus galos.\"",
		"text = \"Racao Especial\"",
		"text = \"Racao\"",
		"text = \"Usar racao\"",
		"text = \"Forca:\"",
		"text = \"Resistença:\"",
		"text = \"Inicio\"",
	]
	for amostra in amostras:
		assert_eq(_achados("menus/x.tscn", amostra).size() > 0, true, "grafia errada acusada: %s" % amostra)


func test_C108_grafia_certa_e_identificador_nao_sao_acusados() -> void:
	var limpas: Array[String] = [
		"text = \"Resistência:\"",
		"text = \"Força:\"",
		"text = \"Início\"",
		"text = \"Ração Especial\"",
		"[node name=\"Racao\" type=\"Button\" parent=\".\"]",
		"func _on_Racao_button_down() -> void:",
		"",
	]
	for texto in limpas:
		assert_eq(_achados("menus/x.tscn", texto).size(), 0, "nao acusa: %s" % texto)


func test_C108_caminho_de_addons_nao_e_varrido() -> void:
	var lorem: String = "text = \"Lorem ipsum dolor epecial Forca: \"Inicio\"\""
	assert_eq(_achados("res://addons/gut/UserFileViewer.tscn", lorem).size(), 0, "addons/ excluido da varredura")
	assert_true(_excluido("res://addons/gut/UserFileViewer.tscn"), "addons/gut excluido")
	assert_true(_excluido("res://test/test_sem_typos.gd"), "test/ excluido")
	assert_false(_excluido("res://menus/Loja.tscn"), "menus/ varrido")
	for arq in _arquivos_do_jogo():
		assert_false(arq.begins_with("res://addons"), "listou arquivo de addons: %s" % arq)


func test_C109_textos_corretos_presentes_nas_tscn() -> void:
	var esperados: Dictionary = {
		"res://menus/FichaBanca.gd": ["NOME_RACAO: String = \"Ração Especial\""],
		"res://menus/Aviario.tscn": ["text = \"Usar ração\""],
		"res://menus/PainelGalo.tscn": ["text = \"Força:\"", "text = \"Resistência:\""],
	}
	for caminho: String in esperados:
		var texto: String = FileAccess.get_file_as_string(caminho)
		assert_gt(texto.length(), 0, "leu %s" % caminho)
		for trecho: String in esperados[caminho]:
			assert_true(texto.find(trecho) >= 0, "%s contem %s" % [caminho, trecho])
