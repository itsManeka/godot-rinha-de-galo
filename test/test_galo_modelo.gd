extends GutTest

# Modelo 3D por raca (f685 T3): todo .tres de dados/galos/ aponta para um .glb com .materiais.json ao lado.
# Varre o diretorio (sem lista fixa de racas).

const PASTA_GALOS := "res://dados/galos/"
const PASTA_MODELOS := "res://assets/modelos/"


func _tres_do_disco() -> Array[String]:
	var tres: Array[String] = []
	for arquivo: String in DirAccess.get_files_at(PASTA_GALOS):
		if arquivo.ends_with(".tres"):
			tres.append(PASTA_GALOS + arquivo)
	return tres


func test_C262_todo_tres_tem_modelo_com_glb_e_materiais_lado_a_lado() -> void:
	var tres: Array[String] = _tres_do_disco()
	assert_gt(tres.size(), 0, "achou .tres em dados/galos/")
	var com_modelo: int = 0
	for caminho: String in tres:
		var galo: Galo = load(caminho) as Galo
		assert_not_null(galo, "%s carrega como Galo" % caminho)
		if galo == null:
			continue
		var modelo: String = galo.modelo
		assert_ne(modelo, "", "%s: tem caminho de modelo" % caminho)
		if modelo == "":
			continue
		assert_true(modelo.begins_with(PASTA_MODELOS) and modelo.ends_with(".glb"), "%s: modelo em assets/modelos/*.glb (%s)" % [caminho, modelo])
		assert_true(FileAccess.file_exists(modelo), "%s: .glb existe (%s)" % [caminho, modelo])
		var materiais: String = modelo.get_basename() + ".materiais.json"
		assert_true(FileAccess.file_exists(materiais), "%s: .materiais.json ao lado do .glb (%s)" % [caminho, materiais])
		com_modelo += 1
	assert_eq(com_modelo, tres.size(), "todo .tres tem modelo valido")


func test_C263_vinte_tres_com_modelo_e_modelos_distintos() -> void:
	var tres: Array[String] = _tres_do_disco()
	assert_eq(tres.size(), 29, "29 .tres em dados/galos/")
	var modelos: Dictionary = {}
	for caminho: String in tres:
		var galo: Galo = load(caminho) as Galo
		if galo != null and galo.modelo != "":
			modelos[galo.modelo] = true
	assert_eq(modelos.size(), 29, "29 .tres com modelo, cada um com o seu .glb")
