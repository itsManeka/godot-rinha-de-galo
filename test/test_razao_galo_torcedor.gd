extends GutTest
# f855 T6: razao largura-do-galo-no-jogo / largura mediana do torcedor refeito nas 12 racas.
# Larguras medidas na esteira (dados/plateia/*.json); `tamanho` vem do .tres de cada raca.

const CAMINHO_GALOS := "res://dados/plateia/largura_lado.json"
const CAMINHO_TORCEDORES := "res://dados/plateia/torcedores_refeitos.json"
const DIR_GALOS := "res://dados/galos"
const LIMITE_RAZAO := 3.0


func _ler_json(caminho: String) -> Dictionary:
	assert_true(FileAccess.file_exists(caminho), "dado %s deve existir" % caminho)
	var bruto: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	assert_true(bruto is Dictionary, "%s deve ser um objeto JSON" % caminho)
	if not (bruto is Dictionary):
		return {}
	var dados: Dictionary = bruto
	return dados


func _bloco(dados: Dictionary, chave: String) -> Dictionary:
	var valor: Variant = dados.get(chave, null)
	assert_true(valor is Dictionary, "dado deve ter o objeto '%s'" % chave)
	if not (valor is Dictionary):
		return {}
	var bloco: Dictionary = valor
	return bloco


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


func _tamanho_da_raca(nome_raca: String) -> float:
	var galo: Galo = load("%s/%s.tres" % [DIR_GALOS, nome_raca]) as Galo
	assert_not_null(galo, "%s.tres deve carregar como Galo" % nome_raca)
	if galo == null:
		return 1.0
	return galo.tamanho


func _largura_da_entrada(entrada: Variant) -> float:
	if entrada is Dictionary:
		var campos: Dictionary = entrada
		var largura: Variant = campos.get("largura", null)
		if largura is float or largura is int:
			return float(largura)
	return -1.0


## Mediana das larguras (numericas) das entradas do bloco de torcedores.
func _mediana_torcedores(torcedores: Dictionary) -> float:
	var larguras: Array[float] = []
	for nome_torcedor: Variant in torcedores.keys():
		var largura: float = _largura_da_entrada(torcedores[nome_torcedor])
		if largura > 0.0:
			larguras.append(largura)
	larguras.sort()
	var n: int = larguras.size()
	if n == 0:
		return 0.0
	if n % 2 == 1:
		return larguras[n / 2]
	return (larguras[n / 2 - 1] + larguras[n / 2]) / 2.0


## Mensagens de erro: raca do diretorio sem medida valida no dicionario (cada uma cita o nome da raca).
func _erros_medidas_ausentes(nomes: Array[String], medidas: Dictionary) -> Array[String]:
	var erros: Array[String] = []
	for nome_raca: String in nomes:
		if not medidas.has(nome_raca) or _largura_da_entrada(medidas[nome_raca]) <= 0.0:
			erros.append("raca %s sem medida de largura em largura_lado.json" % nome_raca)
	return erros


## Razao por raca: largura medida x tamanho / largura do torcedor.
func _razoes(nomes: Array[String], medidas: Dictionary, tamanhos: Dictionary, largura_torcedor: float) -> Dictionary:
	var razoes: Dictionary = {}
	for nome_raca: String in nomes:
		var largura: float = _largura_da_entrada(medidas.get(nome_raca, null))
		var tamanho: float = float(tamanhos.get(nome_raca, 1.0))
		razoes[nome_raca] = largura * tamanho / largura_torcedor
	return razoes


func _tamanhos(nomes: Array[String]) -> Dictionary:
	var tamanhos: Dictionary = {}
	for nome_raca: String in nomes:
		tamanhos[nome_raca] = _tamanho_da_raca(nome_raca)
	return tamanhos


func _mediana_real() -> float:
	return _mediana_torcedores(_bloco(_ler_json(CAMINHO_TORCEDORES), "torcedores"))


func test_c501_razao_galo_torcedor_nas_12_racas_dentro_do_limite() -> void:
	var nomes: Array[String] = _nomes_racas_do_diretorio()
	assert_eq(nomes.size(), 20, "devem existir 20 racas em dados/galos")
	var medidas: Dictionary = _bloco(_ler_json(CAMINHO_GALOS), "racas")
	var largura_torcedor: float = _mediana_real()
	assert_gt(largura_torcedor, 0.0, "largura do torcedor deve ser > 0")
	var razoes: Dictionary = _razoes(nomes, medidas, _tamanhos(nomes), largura_torcedor)
	for nome_raca: String in nomes:
		var razao: float = razoes[nome_raca]
		assert_lte(razao, LIMITE_RAZAO, "razao de %s = %.3f passa de %.1f" % [nome_raca, razao, LIMITE_RAZAO])


func test_c502_raca_sem_medida_falha_citando_o_nome() -> void:
	var nomes: Array[String] = _nomes_racas_do_diretorio()
	var medidas: Dictionary = _bloco(_ler_json(CAMINHO_GALOS), "racas")
	var erros_reais: Array[String] = _erros_medidas_ausentes(nomes, medidas)
	assert_eq(erros_reais.size(), 0, "toda raca deve ter medida: %s" % str(erros_reais))
	# dado sintetico: raca nova sem medida e raca com largura invalida
	var nomes_sinteticos: Array[String] = ["asil", "raca_nova_xyz", "raca_zerada"]
	var medidas_sinteticas: Dictionary = {"asil": {"largura": 41.0}, "raca_zerada": {"largura": 0.0}}
	var erros: Array[String] = _erros_medidas_ausentes(nomes_sinteticos, medidas_sinteticas)
	assert_eq(erros.size(), 2, "raca sem medida e raca zerada devem gerar erro: %s" % str(erros))
	assert_true(str(erros).contains("raca_nova_xyz"), "erro deve citar raca_nova_xyz: %s" % str(erros))
	assert_true(str(erros).contains("raca_zerada"), "erro deve citar raca_zerada: %s" % str(erros))
	assert_false(str(erros).contains("asil"), "asil tem medida e nao deve gerar erro")


func test_c503_asil_e_indio_gigante_usam_a_largura_medida_do_json() -> void:
	var medidas: Dictionary = _bloco(_ler_json(CAMINHO_GALOS), "racas")
	var largura_torcedor: float = _mediana_real()
	assert_almost_eq(_largura_da_entrada(medidas.get("asil", null)), 41.0, 0.001, "largura medida do asil")
	assert_almost_eq(_largura_da_entrada(medidas.get("indio_gigante", null)), 47.5, 0.001, "largura medida do indio_gigante")
	var nomes: Array[String] = ["asil", "indio_gigante"]
	var tamanhos: Dictionary = _tamanhos(nomes)
	assert_almost_eq(float(tamanhos["asil"]), 1.0, 0.001, "asil sem tamanho no .tres usa o padrao 1,0")
	assert_almost_eq(float(tamanhos["indio_gigante"]), 1.3, 0.001, "indio_gigante tem tamanho 1,3")
	var razoes: Dictionary = _razoes(nomes, medidas, tamanhos, largura_torcedor)
	assert_almost_eq(float(razoes["asil"]), 41.0 / 47.0, 0.001, "razao do asil usa largura 41,0 (nao a estimada 2,31)")
	assert_almost_eq(float(razoes["indio_gigante"]), 47.5 * 1.3 / 47.0, 0.001, "razao do indio_gigante usa largura 47,5 (nao a estimada 3,01)")


func test_c504_largura_do_torcedor_e_a_mediana_dos_4_refeitos() -> void:
	var torcedores: Dictionary = _bloco(_ler_json(CAMINHO_TORCEDORES), "torcedores")
	assert_eq(torcedores.size(), 4, "devem existir 4 torcedores refeitos")
	assert_almost_eq(_mediana_real(), 47.0, 0.001, "mediana dos refeitos (36/44/50/54) deve ser 47,0")
	# a funcao e mediana (nao minimo nem primeiro): dado sintetico desordenado, par e impar
	var par: Dictionary = {"a": {"largura": 54.0}, "b": {"largura": 36.0}, "c": {"largura": 50.0}, "d": {"largura": 44.0}}
	assert_almost_eq(_mediana_torcedores(par), 47.0, 0.001, "mediana de 4 larguras desordenadas")
	var impar: Dictionary = {"a": {"largura": 10.0}, "b": {"largura": 30.0}, "c": {"largura": 20.0}}
	assert_almost_eq(_mediana_torcedores(impar), 20.0, 0.001, "mediana de 3 larguras desordenadas")
	assert_almost_eq(_mediana_torcedores({}), 0.0, 0.001, "sem torcedores a mediana e 0")
