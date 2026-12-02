extends GutTest

## Piso estrutural do galo da prova de rota Blender: le o `.glb` versionado por GLTFDocument (sem GPU). Se o galo e
## "uma forma so" (nao bolas coladas) quem julga a imagem e o dono; aqui so a contagem de malhas e de componentes.

const GLB: String = "res://prova/modelos/galo.glb"
const GALO_PY: String = "res://tools/blender/galo.py"
const GDIGNORE: String = "res://tools/blender/.gdignore"

var _stats: Dictionary = {}


func before_all() -> void:
	_stats = MalhaStats.estatisticas(GLB)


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


func test_C140_textura_embutida_tem_lado_entre_32_e_64_px() -> void:
	var lado: int = _stats["lado_textura"]
	assert_between(lado, 32, 64, "lado da textura do .glb (%d px) fora de 32..64" % lado)


func test_C141_glb_carrega_com_vertices_e_indices_nas_superficies() -> void:
	assert_gt(_stats["vertices"], 0, "vertices lidos por GLTFState.get_meshes()")
	assert_gt(_stats["indices"], 0, "indices lidos por GLTFState.get_meshes()")


func test_C142_pasta_blender_tem_gdignore_e_galo_py_comeca_com_spdx() -> void:
	assert_true(FileAccess.file_exists(GDIGNORE), "tools/blender/.gdignore existe")
	var texto: String = FileAccess.get_file_as_string(GALO_PY)
	assert_true(texto.begins_with("# SPDX-License-Identifier: "), "galo.py comeca com o cabecalho SPDX")
	var render: String = FileAccess.get_file_as_string("res://tools/blender/render.py")
	assert_true(render.begins_with("# SPDX-License-Identifier: "), "render.py comeca com o cabecalho SPDX")
