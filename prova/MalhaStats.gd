class_name MalhaStats
extends RefCounted

## Medidas estruturais de um `.glb` (prova de rota Blender): quantas malhas, quantos componentes conectados e o lado da
## textura. Le o arquivo por GLTFDocument, sem arvore de cena e sem GPU (vale no renderer dummy do --headless).

const ESCALA_SOLDA: float = 10000.0


## Soma vertices e indices lidos de todas as superficies de todas as malhas do estado.
static func estatisticas(caminho: String) -> Dictionary:
	var resultado: Dictionary = {"malhas": 0, "vertices": 0, "indices": 0, "componentes": 0, "lado_textura": 0}
	var doc: GLTFDocument = GLTFDocument.new()
	var estado: GLTFState = GLTFState.new()
	if doc.append_from_file(caminho, estado) != OK:
		return resultado
	var vertices: PackedVector3Array = PackedVector3Array()
	var indices: PackedInt32Array = PackedInt32Array()
	for no: GLTFNode in estado.get_nodes():
		if no.mesh >= 0:
			resultado["malhas"] += 1
	for malha: GLTFMesh in estado.get_meshes():
		var importada: ImporterMesh = malha.mesh
		for s: int in importada.get_surface_count():
			var arrays: Array = importada.get_surface_arrays(s)
			var base: int = vertices.size()
			var vs: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			vertices.append_array(vs)
			for i: int in ids:
				indices.append(base + i)
	resultado["vertices"] = vertices.size()
	resultado["indices"] = indices.size()
	resultado["componentes"] = componentes(vertices, indices)
	var imagens: Array[Texture2D] = estado.get_images()
	if imagens.size() > 0:
		var img: Image = imagens[0].get_image()
		resultado["lado_textura"] = mini(img.get_width(), img.get_height())
	return resultado


## Componentes conectados da malha depois de soldar vertices na mesma posicao (os cortes de normal/UV duplicam
## vertices; sem soldar, uma malha unica pareceria varias). Sem indices o resultado e 0.
static func componentes(vertices: PackedVector3Array, indices: PackedInt32Array) -> int:
	var id_por_posicao: Dictionary = {}
	var soldado: PackedInt32Array = PackedInt32Array()
	for v: Vector3 in vertices:
		var chave: Vector3i = Vector3i(
			roundi(v.x * ESCALA_SOLDA), roundi(v.y * ESCALA_SOLDA), roundi(v.z * ESCALA_SOLDA)
		)
		if not id_por_posicao.has(chave):
			id_por_posicao[chave] = id_por_posicao.size()
		soldado.append(id_por_posicao[chave])
	var pai: PackedInt32Array = PackedInt32Array()
	for i: int in id_por_posicao.size():
		pai.append(i)
	var usado: Dictionary = {}
	for t: int in indices.size() / 3:
		var a: int = soldado[indices[t * 3]]
		var b: int = soldado[indices[t * 3 + 1]]
		var c: int = soldado[indices[t * 3 + 2]]
		usado[a] = true
		usado[b] = true
		usado[c] = true
		_unir(pai, a, b)
		_unir(pai, b, c)
	var raizes: Dictionary = {}
	for k: int in usado:
		raizes[_raiz(pai, k)] = true
	return raizes.size()


static func _raiz(pai: PackedInt32Array, x: int) -> int:
	var atual: int = x
	while pai[atual] != atual:
		pai[atual] = pai[pai[atual]]
		atual = pai[atual]
	return atual


static func _unir(pai: PackedInt32Array, a: int, b: int) -> void:
	var ra: int = _raiz(pai, a)
	var rb: int = _raiz(pai, b)
	if ra != rb:
		pai[ra] = rb
