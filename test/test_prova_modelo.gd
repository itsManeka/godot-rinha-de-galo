extends GutTest

## Piso estrutural do galo da prova de rota Blender: le o `.glb` versionado por GLTFDocument (sem GPU). Se o galo e
## "uma forma so" (nao bolas coladas) quem julga a imagem e o dono; aqui so a contagem de malhas e de componentes.

const GLB: String = "res://prova/modelos/galo.glb"
const GALO_PY: String = "res://tools/blender/galo.py"
const GDIGNORE: String = "res://tools/blender/.gdignore"

const GALO_TRELLIS_PY: String = "res://tools/blender/galo_trellis.py"
const INSUMO_GLB: String = "res://tools/blender/insumos/galo_trellis.glb"
const INSUMO_CONCEPT: String = "res://tools/blender/insumos/concept_galo.png"

const MONTAGEM: GDScript = preload("res://prova/Montagem.gd")
const FONTES_DE_VARIACAO: Array[String] = [
	"import random",
	"from random",
	"import time",
	"from time",
	"import datetime",
	"from datetime",
	"import uuid",
	"import secrets",
	"urandom"
]

var _stats: Dictionary = {}
var _bruto: Dictionary = {}


func before_all() -> void:
	_stats = MalhaStats.estatisticas(GLB)
	_bruto = MalhaStats.estatisticas(INSUMO_GLB)


func test_C138_glb_tem_exatamente_um_objeto_de_malha_de_corpo() -> void:
	assert_eq(_stats["malhas"], 1, "objetos de malha no .glb (esferas/cilindros separados dariam mais de 1)")


func test_C139_corpo_tem_um_componente_conectado_apos_soldar_vertices() -> void:
	assert_eq(_stats["componentes"], 1, "componentes conectados do corpo (primitivas sobrepostas dariam mais de 1)")


func test_C167_corpo_tem_ate_tres_componentes_e_o_maior_concentra_80_por_cento_dos_triangulos() -> void:
	var componentes: int = _stats["componentes"]
	assert_between(componentes, 1, 3, "componentes conectados do corpo (%d) fora de 1..3" % componentes)
	var maior: float = _stats["maior_componente"]
	assert_gte(maior, 0.8, "maior componente com %.2f dos triangulos (bolas coladas dariam menos de 0.80)" % maior)


func test_C168_glb_tem_entre_mil_e_tres_mil_triangulos() -> void:
	var triangulos: int = _stats["triangulos"]
	assert_between(triangulos, 1000, 3000, "triangulos do .glb (%d) fora de 1000..3000" % triangulos)


func test_C169_pelo_menos_95_por_cento_dos_triangulos_tem_as_tres_normais_iguais() -> void:
	var facetadas: float = _stats["facetadas"]
	assert_gte(facetadas, 0.95, "triangulos facetados %.2f (malha suavizada daria menos de 0.95)" % facetadas)


func test_C167_helpers_fracao_maior_componente_e_fracao_facetadas_em_casos_pequenos() -> void:
	var vs: PackedVector3Array = PackedVector3Array(
		[
			Vector3(0, 0, 0),
			Vector3(1, 0, 0),
			Vector3(0, 1, 0),
			Vector3(1, 1, 0),
			Vector3(5, 0, 0),
			Vector3(6, 0, 0),
			Vector3(5, 1, 0)
		]
	)
	# 2 triangulos soldados por posicao (0,1,2 e 1,2,3 dividem vertices) + 1 isolado = maior com 2 de 3
	var ids: PackedInt32Array = PackedInt32Array([0, 1, 2, 1, 3, 2, 4, 5, 6])
	assert_almost_eq(MalhaStats.fracao_maior_componente(vs, ids), 2.0 / 3.0, 0.001, "2 de 3 triangulos no maior")
	assert_eq(MalhaStats.fracao_maior_componente(vs, PackedInt32Array()), 0.0, "sem indices = 0")
	var cima: Vector3 = Vector3.UP
	var plano: PackedVector3Array = PackedVector3Array([cima, cima, cima, cima, cima, cima])
	assert_eq(MalhaStats.fracao_facetadas(plano, PackedInt32Array([0, 1, 2, 3, 4, 5])), 1.0, "todas planas = 1")
	var liso: PackedVector3Array = PackedVector3Array([cima, cima, cima, cima, Vector3.RIGHT, cima])
	assert_eq(MalhaStats.fracao_facetadas(liso, PackedInt32Array([0, 1, 2, 3, 4, 5])), 0.5, "uma normal divergente = 0.5")
	assert_eq(MalhaStats.fracao_facetadas(PackedVector3Array(), PackedInt32Array([0, 1, 2])), 0.0, "sem normais = 0")


func test_C139_componentes_conta_dois_triangulos_separados_e_um_quando_compartilham_posicao() -> void:
	var separados: PackedVector3Array = PackedVector3Array(
		[
			Vector3(0, 0, 0),
			Vector3(1, 0, 0),
			Vector3(0, 1, 0),
			Vector3(5, 0, 0),
			Vector3(6, 0, 0),
			Vector3(5, 1, 0)
		]
	)
	assert_eq(MalhaStats.componentes(separados, PackedInt32Array([0, 1, 2, 3, 4, 5])), 2, "duas bolas separadas = 2")
	# vertice 3 duplicado na mesma posicao do 1 (corte de UV): soldar une os dois triangulos
	var coladas: PackedVector3Array = PackedVector3Array(
		[Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(2, 0, 0), Vector3(1, 1, 0)]
	)
	assert_eq(MalhaStats.componentes(coladas, PackedInt32Array([0, 1, 2, 3, 4, 5])), 1, "posicao compartilhada = 1")
	assert_eq(MalhaStats.componentes(PackedVector3Array(), PackedInt32Array()), 0, "sem indices = 0 componentes")


func test_C152_galo_trellis_nao_usa_aleatoriedade_e_duas_execucoes_dao_o_mesmo_sha256() -> void:
	var script: String = FileAccess.get_file_as_string(GALO_TRELLIS_PY)
	for proibido: String in FONTES_DE_VARIACAO:
		assert_false(script.contains(proibido), "galo_trellis.py contem '%s' (saida nao deterministica)" % proibido)
	# a rodada de verdade precisa do Blender: BLENDER_PATH (ou o `tools.blender` do workspace) aponta o executavel
	var blender: String = OS.get_environment("BLENDER_PATH")
	if blender == "":
		pending("BLENDER_PATH ausente: so a varredura estatica de fontes de variacao rodou")
		return
	var script_abs: String = ProjectSettings.globalize_path(GALO_TRELLIS_PY)
	var hashes: Array[String] = []
	for i: int in 2:
		var arquivo: String = OS.get_user_data_dir().path_join("determinismo_%d.glb" % i)
		var saida: Array = []
		var codigo: int = OS.execute(
			blender, ["-b", "--python-exit-code", "1", "-P", script_abs, "--", "--out", arquivo], saida
		)
		assert_eq(codigo, 0, "blender saiu com %d na execucao %d" % [codigo, i + 1])
		hashes.append(FileAccess.get_sha256(arquivo))
		DirAccess.remove_absolute(arquivo)
	assert_eq(hashes[0], hashes[1], "sha256 da 1a execucao difere da 2a (saida nao deterministica)")
	assert_eq(
		hashes[0],
		FileAccess.get_sha256(ProjectSettings.globalize_path(GLB)),
		"o .glb versionado nao e a saida atual de galo_trellis.py (regenere)"
	)


func test_C153_glb_tem_andar_e_golpe_com_duracao_e_canais_e_um_so_clip_serve_aos_dois_lados() -> void:
	var animacoes: Dictionary = MalhaStats.animacoes(GLB)
	assert_eq(animacoes.size(), 2, "clips no .glb (%s): so andar e golpe, sem copia por lado" % [animacoes.keys()])
	for clip: String in MONTAGEM.CLIPS:
		var item: Dictionary = animacoes.get(clip, {"duracao": 0.0, "canais": 0})
		var duracao: float = item["duracao"]
		var canais: int = item["canais"]
		assert_gt(duracao, 0.0, "duracao do clip %s (%.3f s) nao passa de 0" % [clip, duracao])
		assert_gt(canais, 0, "canais do clip %s (%d) vazios" % [clip, canais])
		assert_eq(
			MONTAGEM.clip_do_lado(clip, "direito"),
			MONTAGEM.clip_do_lado(clip, "esquerdo"),
			"os dois lados tocam o mesmo clip %s" % clip
		)
	assert_eq(
		MONTAGEM.escala_do_lado("esquerdo").x,
		-MONTAGEM.escala_do_lado("direito").x,
		"o lado esquerdo e o direito espelhado em X"
	)


## Passada minima do `andar` (declarada na T5.corr2): a coxa varre >= 100 graus pico a pico (o `.glb` traz 124).
const PASSADA_MINIMA_GRAUS: float = 100.0


func test_T5_andar_coxa_varre_a_passada_minima_pico_a_pico() -> void:
	var cena: PackedScene = load(GLB) as PackedScene
	var galo: Node = add_child_autofree(cena.instantiate())
	var achados: Array[Node] = galo.find_children("*", "AnimationPlayer", true, false)
	assert_eq(achados.size(), 1, "AnimationPlayer no .glb")
	var andar: Animation = (achados[0] as AnimationPlayer).get_animation("andar")
	for osso: String in ["coxa_e", "coxa_d"]:
		var amplitude: float = MONTAGEM.amplitude_rotacao(andar, osso)
		assert_gte(amplitude, PASSADA_MINIMA_GRAUS, "amplitude da %s no andar (%.1f graus) abaixo de %.0f" % [osso, amplitude, PASSADA_MINIMA_GRAUS])


func test_C154_corpo_segue_com_ate_tres_componentes_e_maior_com_80_por_cento_depois_da_armature() -> void:
	var juntas: int = MalhaStats.juntas(GLB)
	assert_gte(juntas, 12, "juntas da armature (%d): sem esqueleto o teste nao prova nada" % juntas)
	var componentes: int = _stats["componentes"]
	assert_between(componentes, 1, 3, "componentes com armature (%d) fora de 1..3" % componentes)
	var maior: float = _stats["maior_componente"]
	assert_gte(maior, 0.8, "maior componente com armature em %.2f dos triangulos (< 0.80)" % maior)


func test_C140_textura_embutida_tem_lado_entre_32_e_512_px() -> void:
	# C140 (T2) foi substituido pelo C172 na T15: o galo do gate traz textura de 256-512 px, entao 64 deixou de ser o teto.
	# O piso de 32 px do contrato original segue valendo.
	var lado: int = _stats["lado_textura"]
	assert_between(lado, 32, 512, "lado da textura do .glb (%d px) fora de 32..512" % lado)


func test_C172_textura_embutida_tem_lado_entre_256_e_512_px() -> void:
	var lado: int = _stats["lado_textura"]
	assert_between(lado, 256, 512, "lado da textura do .glb (%d px) fora de 256..512" % lado)


func test_C173_topo_do_galo_amostra_texels_com_desvio_de_luminancia_acima_de_8() -> void:
	var desvio: float = _stats["desvio_topo"]
	assert_gt(desvio, 8.0, "desvio da luminancia no topo (%.2f/255) <= 8 (textura chapada)" % desvio)


func test_C173_helper_desvio_e_zero_em_textura_chapada_e_positivo_em_textura_com_variacao() -> void:
	var cima: Vector3 = Vector3.UP
	var normais: PackedVector3Array = PackedVector3Array([cima, cima, cima, cima, cima, cima])
	var uvs: PackedVector2Array = PackedVector2Array(
		[
			Vector2(0.1, 0.1),
			Vector2(0.1, 0.1),
			Vector2(0.1, 0.1),
			Vector2(0.9, 0.9),
			Vector2(0.9, 0.9),
			Vector2(0.9, 0.9)
		]
	)
	var ids: PackedInt32Array = PackedInt32Array([0, 1, 2, 3, 4, 5])
	var chapada: Image = Image.create(2, 2, false, Image.FORMAT_RGB8)
	chapada.fill(Color(0.5, 0.5, 0.5))
	assert_eq(MalhaStats.desvio_luminancia_topo(normais, uvs, ids, chapada), 0.0, "textura chapada = desvio 0")
	var variada: Image = Image.create(2, 2, false, Image.FORMAT_RGB8)
	variada.fill(Color(0.0, 0.0, 0.0))
	variada.set_pixel(1, 1, Color(1.0, 1.0, 1.0))
	assert_almost_eq(
		MalhaStats.desvio_luminancia_topo(normais, uvs, ids, variada), 127.5, 0.01, "preto e branco = desvio 127,5"
	)
	var lado: PackedVector3Array = PackedVector3Array([Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT])
	assert_eq(
		MalhaStats.desvio_luminancia_topo(lado, uvs, PackedInt32Array([0, 1, 2]), variada), 0.0, "sem topo = 0"
	)


func test_C174_scripts_sem_random_time_datetime_e_galo_trellis_le_o_insumo_versionado() -> void:
	var arquivos: PackedStringArray = DirAccess.get_files_at("res://tools/blender")
	var scripts: int = 0
	for arq: String in arquivos:
		if not arq.ends_with(".py"):
			continue
		scripts += 1
		var texto: String = FileAccess.get_file_as_string("res://tools/blender/" + arq)
		for proibido: String in ["import random", "import time", "import datetime", "from random", "from datetime"]:
			assert_false(texto.contains(proibido), "%s contem '%s' (saida nao deterministica)" % [arq, proibido])
	assert_gt(scripts, 0, "scripts .py achados em tools/blender")
	var script: String = FileAccess.get_file_as_string(GALO_TRELLIS_PY)
	assert_true(script.contains("insumos/galo_trellis.glb"), "galo_trellis.py referencia o insumo versionado")
	assert_true(FileAccess.file_exists(INSUMO_GLB), "insumo galo_trellis.glb versionado")
	var cabecalho: PackedByteArray = FileAccess.get_file_as_bytes(INSUMO_GLB).slice(0, 4)
	assert_eq(cabecalho.get_string_from_ascii(), "glTF", "insumo e glTF binario (magic glTF)")
	assert_eq(_bruto["triangulos"], 15675, "triangulos do insumo bruto")
	assert_true(FileAccess.file_exists(INSUMO_CONCEPT), "concept_galo.png versionado como insumo de IA")
	var concept: Image = Image.load_from_file(ProjectSettings.globalize_path(INSUMO_CONCEPT))
	assert_not_null(concept, "concept_galo.png e PNG valido")
	assert_gte(mini(concept.get_width(), concept.get_height()), 512, "lado do concept >= 512")
	for arq: String in DirAccess.get_files_at("res://tools/blender/insumos"):
		assert_false(arq.ends_with(".ply"), "gaussian.ply nao e versionado (%s)" % arq)


func test_C183_glb_bruto_reprova_nos_helpers_de_triangulos_componentes_e_facetadas_e_o_final_passa() -> void:
	var tris_bruto: int = _bruto["triangulos"]
	var tris_final: int = _stats["triangulos"]
	assert_gt(tris_bruto, 3000, "bruto com %d triangulos deveria passar de 3000" % tris_bruto)
	assert_between(tris_final, 1000, 3000, "final com %d triangulos fora de 1000..3000" % tris_final)
	assert_gt(_bruto["componentes"], 1, "bruto com %d componentes deveria ter mais de 1" % _bruto["componentes"])
	assert_eq(_stats["componentes"], 1, "final com %d componentes" % _stats["componentes"])
	var facetadas_bruto: float = _bruto["facetadas"]
	assert_lt(facetadas_bruto, 0.95, "bruto com %.2f facetadas deveria ficar abaixo de 0.95" % facetadas_bruto)
	var facetadas_final: float = _stats["facetadas"]
	assert_gte(facetadas_final, 0.95, "final com %.2f facetadas" % facetadas_final)


func test_C184_final_tem_um_componente_e_nenhum_com_menos_de_1_por_cento_dos_triangulos() -> void:
	assert_eq(_stats["componentes"], 1, "componentes do final (ilha residual do insumo daria mais de 1)")
	var menor: float = _stats["menor_componente"]
	assert_gte(menor, 0.01, "menor componente com %.4f dos triangulos (< 1%%)" % menor)
	var bruto: float = _bruto["menor_componente"]
	assert_lt(bruto, 0.01, "o insumo bruto tem ilha < 1%% (%.4f); sem a remocao reprovaria" % bruto)


func test_C184_helper_fracao_menor_componente_em_casos_pequenos() -> void:
	var vs: PackedVector3Array = PackedVector3Array(
		[
			Vector3(0, 0, 0),
			Vector3(1, 0, 0),
			Vector3(0, 1, 0),
			Vector3(1, 1, 0),
			Vector3(5, 0, 0),
			Vector3(6, 0, 0),
			Vector3(5, 1, 0)
		]
	)
	var ids: PackedInt32Array = PackedInt32Array([0, 1, 2, 1, 3, 2, 4, 5, 6])
	assert_almost_eq(MalhaStats.fracao_menor_componente(vs, ids), 1.0 / 3.0, 0.001, "1 de 3 triangulos no menor")
	assert_eq(MalhaStats.fracao_menor_componente(vs, PackedInt32Array()), 0.0, "sem indices = 0")


func test_C141_glb_carrega_com_vertices_e_indices_nas_superficies() -> void:
	assert_gt(_stats["vertices"], 0, "vertices lidos por GLTFState.get_meshes()")
	assert_gt(_stats["indices"], 0, "indices lidos por GLTFState.get_meshes()")


func test_C142_pasta_blender_tem_gdignore_e_galo_py_comeca_com_spdx() -> void:
	assert_true(FileAccess.file_exists(GDIGNORE), "tools/blender/.gdignore existe")
	var texto: String = FileAccess.get_file_as_string(GALO_PY)
	assert_true(texto.begins_with("# SPDX-License-Identifier: "), "galo.py comeca com o cabecalho SPDX")
	var render: String = FileAccess.get_file_as_string("res://tools/blender/render.py")
	assert_true(render.begins_with("# SPDX-License-Identifier: "), "render.py comeca com o cabecalho SPDX")
