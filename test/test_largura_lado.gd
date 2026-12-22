extends GutTest
# f855 T1b: dado de largura de lado do galo (dados/plateia/largura_lado.json).
# Enumera as racas pelo diretorio dados/galos (sem lista fixa) e confere o esquema do dado.

const CAMINHO_DADO := "res://dados/plateia/largura_lado.json"
const DIR_GALOS := "res://dados/galos"


func _carregar_racas() -> Dictionary:
	assert_true(FileAccess.file_exists(CAMINHO_DADO), "dado %s deve existir" % CAMINHO_DADO)
	var texto: String = FileAccess.get_file_as_string(CAMINHO_DADO)
	var bruto: Variant = JSON.parse_string(texto)
	assert_true(bruto is Dictionary, "dado deve ser um objeto JSON")
	if not (bruto is Dictionary):
		return {}
	var dados: Dictionary = bruto
	var racas: Variant = dados.get("racas", null)
	assert_true(racas is Dictionary, "dado deve ter o objeto 'racas'")
	if not (racas is Dictionary):
		return {}
	return racas


func _nomes_racas_do_diretorio() -> Array[String]:
	var nomes: Array[String] = []
	var dir := DirAccess.open(DIR_GALOS)
	assert_not_null(dir, "diretorio %s deve abrir" % DIR_GALOS)
	if dir == null:
		return nomes
	dir.list_dir_begin()
	var arquivo: String = dir.get_next()
	while arquivo != "":
		if not dir.current_is_dir() and arquivo.ends_with(".tres"):
			nomes.append(arquivo.get_basename())
		arquivo = dir.get_next()
	dir.list_dir_end()
	nomes.sort()
	return nomes


func test_c497_todo_galo_tem_entrada_no_dado_de_largura() -> void:
	var racas: Dictionary = _carregar_racas()
	var nomes: Array[String] = _nomes_racas_do_diretorio()
	assert_eq(nomes.size(), 12, "devem existir 12 racas em dados/galos")
	for nome: String in nomes:
		assert_true(racas.has(nome), "raca %s sem entrada em largura_lado.json" % nome)
	for chave: Variant in racas.keys():
		assert_true(nomes.has(str(chave)), "entrada %s sem .tres em dados/galos" % str(chave))


func test_c498_nenhuma_fonte_premissa_ou_vazia() -> void:
	var racas: Dictionary = _carregar_racas()
	assert_gt(racas.size(), 0, "dado deve trazer ao menos uma raca")
	for nome: Variant in racas.keys():
		var entrada: Variant = racas[nome]
		if not (entrada is Dictionary):
			assert_true(false, "entrada %s deve ser objeto" % str(nome))
			continue
		var campos: Dictionary = entrada
		var fonte: Variant = campos.get("fonte", null)
		if not (fonte is String):
			assert_true(false, "raca %s sem fonte string" % str(nome))
			continue
		var texto_fonte: String = fonte
		assert_ne(texto_fonte.strip_edges(), "", "fonte de %s nao pode ser vazia" % str(nome))
		assert_false(texto_fonte.to_lower().contains("premissa"), "fonte de %s nao pode ser premissa" % str(nome))
		var largura: Variant = campos.get("largura", null)
		if not (largura is float or largura is int):
			assert_true(false, "largura de %s deve ser numerica" % str(nome))
			continue
		assert_gt(float(largura), 0.0, "largura de %s deve ser > 0" % str(nome))
