extends GutTest

## Variantes de raca da prova de rota Blender (f679 T6): `galo_alto.glb` e `galo_pesado.glb` saem do mesmo script do galo
## comum (parametro de proporcao + recolor local, sem Kaggle) e se distinguem por hash e por silhueta. Le os `.glb`
## versionados por GLTFDocument e rasteriza a malha de lado (sem GPU).

const SCRIPT_PY: String = "res://tools/blender/galo_trellis.py"
const PASTA_PY: String = "res://tools/blender"
const FONTES_DE_REDE: Array[String] = ["kaggle", "urllib", "requests", "socket"]
const MARGEM_AREA: float = 0.03
const MARGEM_PROPORCAO: float = 0.05
const DESVIO_TOPO_MINIMO: float = 8.0

var _silhuetas: Dictionary = {}


func before_all() -> void:
	for nome: String in Silhueta.CAMINHOS:
		_silhuetas[nome] = Silhueta.medir(Silhueta.lateral_do_glb(Silhueta.CAMINHOS[nome] as String))


func _sha(nome: String) -> String:
	return FileAccess.get_sha256(ProjectSettings.globalize_path(Silhueta.CAMINHOS[nome] as String))


func test_C155_glb_do_alto_e_do_pesado_tem_sha256_distintos_entre_si_e_do_comum() -> void:
	var hashes: Dictionary = {}
	for nome: String in Silhueta.CAMINHOS:
		hashes[nome] = _sha(nome)
		assert_ne(hashes[nome], "", "%s: .glb ausente ou ilegivel" % nome)
	assert_ne(hashes["alto"], hashes["comum"], "alto com o mesmo sha256 do comum")
	assert_ne(hashes["pesado"], hashes["comum"], "pesado com o mesmo sha256 do comum")
	assert_ne(hashes["alto"], hashes["pesado"], "alto com o mesmo sha256 do pesado")
	# gerados em batch: o Blender (BLENDER_PATH) regera cada variante e o sha256 e o do .glb versionado
	var blender: String = OS.get_environment("BLENDER_PATH")
	if blender == "":
		pending("BLENDER_PATH ausente: so os .glb versionados foram comparados")
		return
	var script_abs: String = ProjectSettings.globalize_path(SCRIPT_PY)
	for variante: String in ["alto", "pesado"]:
		var arquivo: String = OS.get_user_data_dir().path_join("variante_%s.glb" % variante)
		var saida: Array = []
		var codigo: int = OS.execute(
			blender, ["-b", "--python-exit-code", "1", "-P", script_abs, "--", "--variante", variante, "--out", arquivo], saida
		)
		assert_eq(codigo, 0, "blender saiu com %d na variante %s" % [codigo, variante])
		assert_eq(
			FileAccess.get_sha256(arquivo), hashes[variante], "o .glb versionado do %s nao e a saida atual (regenere)" % variante
		)
		DirAccess.remove_absolute(arquivo)


func test_C156_silhueta_area_e_proporcao_diferem_2_a_2_e_o_alto_e_mais_alto_que_largo_que_o_pesado() -> void:
	var nomes: Array = _silhuetas.keys()
	for i: int in nomes.size():
		for j: int in range(i + 1, nomes.size()):
			var a: Dictionary = _silhuetas[nomes[i]]
			var b: Dictionary = _silhuetas[nomes[j]]
			var area_a: float = float(a["area"])
			var area_b: float = float(b["area"])
			assert_gt(area_a, 0.0, "%s sem area de silhueta" % nomes[i])
			assert_gt(
				absf(area_a - area_b) / maxf(area_a, area_b),
				MARGEM_AREA,
				"area %s=%d x %s=%d difere menos de 3%%" % [nomes[i], a["area"], nomes[j], b["area"]]
			)
			var prop_a: float = a["proporcao"]
			var prop_b: float = b["proporcao"]
			assert_gt(
				absf(prop_a - prop_b),
				MARGEM_PROPORCAO,
				"proporcao %s=%.3f x %s=%.3f difere menos de 0.05" % [nomes[i], prop_a, nomes[j], prop_b]
			)
	for k: int in Silhueta.ORDEM_PROPORCAO.size() - 1:
		var maior: String = Silhueta.ORDEM_PROPORCAO[k]
		var menor: String = Silhueta.ORDEM_PROPORCAO[k + 1]
		var prop_maior: float = _silhuetas[maior]["proporcao"]
		var prop_menor: float = _silhuetas[menor]["proporcao"]
		assert_gt(
			prop_maior, prop_menor, "proporcao do %s (%.3f) nao passa a do %s (%.3f)" % [maior, prop_maior, menor, prop_menor]
		)


func test_C157_silhueta_de_imagem_so_de_fundo_tem_area_zero_e_proporcao_zero_sem_divisao() -> void:
	var vazia: Image = Image.create(8, 8, false, Image.FORMAT_L8)
	var medidas: Dictionary = Silhueta.medir(vazia)
	assert_eq(medidas["area"], 0, "area de imagem so de fundo")
	assert_eq(medidas["largura"], 0, "largura de imagem so de fundo")
	assert_eq(medidas["altura"], 0, "altura de imagem so de fundo")
	var proporcao: float = medidas["proporcao"]
	assert_eq(proporcao, 0.0, "proporcao de imagem so de fundo (%s) deveria ser 0 sem dividir por zero" % proporcao)
	var sem_triangulos: Image = Silhueta.rasterizar(PackedVector2Array(), PackedInt32Array(), Vector2i(5, 5))
	assert_eq(Silhueta.medir(sem_triangulos)["area"], 0, "nenhum triangulo = area 0")


func test_helper_rasteriza_retangulo_de_dois_triangulos_e_mede_area_caixa_e_proporcao() -> void:
	var pontos: PackedVector2Array = PackedVector2Array([Vector2(2, 2), Vector2(12, 2), Vector2(12, 22), Vector2(2, 22)])
	var ids: PackedInt32Array = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var medidas: Dictionary = Silhueta.medir(Silhueta.rasterizar(pontos, ids, Vector2i(16, 26)))
	assert_eq(medidas["area"], 200, "retangulo 10x20 = 200 px")
	assert_eq(medidas["largura"], 10, "largura da caixa")
	assert_eq(medidas["altura"], 20, "altura da caixa")
	assert_eq(medidas["proporcao"], 2.0, "altura/largura do retangulo 10x20")


func test_C182_segundo_galo_sem_rede_e_com_textura_recolorida_diferente_da_do_comum() -> void:
	var arquivos: PackedStringArray = DirAccess.get_files_at(PASTA_PY)
	var scripts: int = 0
	for arq: String in arquivos:
		if not arq.ends_with(".py"):
			continue
		scripts += 1
		var texto: String = FileAccess.get_file_as_string(PASTA_PY.path_join(arq)).to_lower()
		for proibido: String in FONTES_DE_REDE:
			assert_false(texto.contains(proibido), "%s contem '%s' (variante tem de nascer local, sem rede)" % [arq, proibido])
	assert_gt(scripts, 0, "scripts .py achados em tools/blender")
	var script: String = FileAccess.get_file_as_string(SCRIPT_PY)
	assert_true(script.contains("--variante"), "galo_trellis.py recebe a variante por parametro")
	var textura_comum: String = Silhueta.hash_textura(Silhueta.CAMINHOS["comum"] as String)
	assert_ne(textura_comum, "", "textura do galo comum ausente")
	for variante: String in ["alto", "pesado"]:
		var textura: String = Silhueta.hash_textura(Silhueta.CAMINHOS[variante] as String)
		assert_ne(textura, "", "textura do %s ausente" % variante)
		assert_ne(textura, textura_comum, "textura do %s igual a do comum (recolor nao aplicado)" % variante)


func test_variantes_mantem_esqueleto_clips_e_textura_pintada() -> void:
	var comum: String = Silhueta.CAMINHOS["comum"]
	for variante: String in ["alto", "pesado"]:
		var caminho: String = Silhueta.CAMINHOS[variante]
		assert_eq(MalhaStats.juntas(caminho), MalhaStats.juntas(comum), "%s: mesmo esqueleto do comum" % variante)
		assert_eq(
			MalhaStats.animacoes(caminho).keys(), MalhaStats.animacoes(comum).keys(), "%s: mesmos clips do comum" % variante
		)
		var stats: Dictionary = MalhaStats.estatisticas(caminho)
		assert_eq(stats["malhas"], 1, "%s: 1 objeto de malha" % variante)
		var desvio: float = stats["desvio_topo"]
		assert_gt(desvio, DESVIO_TOPO_MINIMO, "%s: textura chapada no topo (desvio %.2f)" % [variante, desvio])
