extends GutTest

# f855 T5a: copia da arte aprovada da esteira em assets/luta480/ (nomes novos, pasta plana).
# Prova (a), sempre: a pasta tem so os 12 arquivos de dado do manifesto origem.json + o proprio manifesto, e o sha256
# de cada copia bate com o manifesto. Prova (b), so com a esteira ao lado (raiz do workspace): o sha256 de cada arquivo
# do export tambem bate com o manifesto. Sem a esteira (CI do repo), (b) so anota e passa.

const PASTA := "res://assets/luta480/"
const MANIFESTO := "origem.json"
const EXPORT_RELATIVO := "../../../esteira-sprites/jogos/rinha-de-galo/export/"
## 26 arquivos de dado: chao_giz e chao_terreiro (M1), chao_praca, chao_encruzilhada (M4), chao_palco, chao_arena e
## chao_torre (M5) entraram no manifesto junto com os de antes.
const QUANTIDADE_ESPERADA: int = 26


func _arquivos_do_manifesto() -> Dictionary:
	var raiz: Variant = JSON.parse_string(FileAccess.get_file_as_string(PASTA + MANIFESTO))
	if not (raiz is Dictionary):
		assert_true(false, "origem.json lido como objeto")
		return {}
	var arquivos: Variant = (raiz as Dictionary).get("arquivos")
	if not (arquivos is Dictionary):
		assert_true(false, "origem.json tem bloco arquivos")
		return {}
	return arquivos as Dictionary


# O git grava os .json em LF e o checkout do Windows os abre em CRLF: o manifesto guarda o sha256 do conteudo em LF.
# Os PNG seguem comparados byte a byte.
func _sha256_do_dado(caminho: String) -> String:
	if caminho.ends_with(".json"):
		return FileAccess.get_file_as_string(caminho).replace("\r\n", "\n").sha256_text()
	return FileAccess.get_sha256(caminho)


func test_C499_copias_luta480_iguais_ao_export_da_esteira() -> void:
	var arquivos: Dictionary = _arquivos_do_manifesto()
	assert_eq(arquivos.size(), QUANTIDADE_ESPERADA, "manifesto lista os %d arquivos de dado" % QUANTIDADE_ESPERADA)

	var encontrados: Array[String] = []
	for nome: String in DirAccess.get_files_at(PASTA):
		if nome.ends_with(".import") or nome.ends_with(".uid") or nome == MANIFESTO:
			continue
		encontrados.append(nome)
	encontrados.sort()
	var esperados: Array[String] = []
	for chave: Variant in arquivos.keys():
		esperados.append(str(chave))
	esperados.sort()
	assert_eq(encontrados, esperados, "pasta luta480 tem so os arquivos do manifesto")

	for nome: String in esperados:
		var caminho: String = PASTA + nome
		assert_eq(_sha256_do_dado(caminho), str(arquivos[nome]), "copia %s tem o sha256 do manifesto" % nome)
		if nome.ends_with(".png"):
			var recurso: Variant = load(caminho) if ResourceLoader.exists(caminho) else null
			assert_true(recurso is Texture2D, "%s carrega como Texture2D" % nome)

	var export_dir: String = ProjectSettings.globalize_path("res://").path_join(EXPORT_RELATIVO)
	if not DirAccess.dir_exists_absolute(export_dir):
		pass_test("esteira ausente em %s: so a copia contra o manifesto foi conferida" % export_dir)
		return
	for nome: String in esperados:
		var base: String = nome.get_basename()
		var origem: String = export_dir.path_join(base).path_join(nome)
		assert_true(FileAccess.file_exists(origem), "export tem %s" % nome)
		assert_eq(_sha256_do_dado(origem), str(arquivos[nome]), "export de %s bate com o manifesto" % nome)
