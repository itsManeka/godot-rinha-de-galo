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
