class_name MalhaStats
extends RefCounted

## Medidas estruturais de um `.glb` (prova de rota Blender): quantas malhas, quantos componentes conectados e o lado da
## textura. Le o arquivo por GLTFDocument, sem arvore de cena e sem GPU (vale no renderer dummy do --headless).

const ESCALA_SOLDA: float = 10000.0


## Soma vertices e indices lidos de todas as superficies de todas as malhas do estado.
static func estatisticas(caminho: String) -> Dictionary:
	var resultado: Dictionary = {
		"malhas": 0,
		"vertices": 0,
		"indices": 0,
		"triangulos": 0,
		"componentes": 0,
		"maior_componente": 0.0,
		"facetadas": 0.0,
		"menor_componente": 0.0,
		"lado_textura": 0,
		"desvio_topo": 0.0
	}
	var doc: GLTFDocument = GLTFDocument.new()
	var estado: GLTFState = GLTFState.new()
	if doc.append_from_file(caminho, estado) != OK:
		return resultado
	var vertices: PackedVector3Array = PackedVector3Array()
	var normais: PackedVector3Array = PackedVector3Array()
	var indices: PackedInt32Array = PackedInt32Array()
	var uvs: PackedVector2Array = PackedVector2Array()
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
			var ns: Variant = arrays[Mesh.ARRAY_NORMAL]
			if ns is PackedVector3Array:
				normais.append_array(ns)
			var ts: Variant = arrays[Mesh.ARRAY_TEX_UV]
			if ts is PackedVector2Array and ts.size() == vs.size():
				uvs.append_array(ts)
			else:
				uvs.resize(vertices.size())
			for i: int in ids:
				indices.append(base + i)
	resultado["vertices"] = vertices.size()
	resultado["indices"] = indices.size()
	resultado["triangulos"] = indices.size() / 3
	resultado["componentes"] = componentes(vertices, indices)
	resultado["maior_componente"] = fracao_maior_componente(vertices, indices)
	resultado["facetadas"] = fracao_facetadas(normais, indices)
	var imagens: Array[Texture2D] = estado.get_images()
	if imagens.size() > 0:
		var img: Image = imagens[0].get_image()
		resultado["lado_textura"] = mini(img.get_width(), img.get_height())
		resultado["desvio_topo"] = desvio_luminancia_topo(normais, uvs, indices, img)
	resultado["menor_componente"] = fracao_menor_componente(vertices, indices)
	return resultado


## JSON do chunk de cena de um `.glb` (cabecalho de 12 bytes + 8 do chunk JSON); vazio se o arquivo nao for glTF binario.
static func json_do_glb(caminho: String) -> Dictionary:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(caminho)
	if bytes.size() < 20 or bytes.slice(0, 4).get_string_from_ascii() != "glTF":
		return {}
	var tamanho: int = bytes.decode_u32(12)
	var dados: Variant = JSON.parse_string(bytes.slice(20, 20 + tamanho).get_string_from_utf8())
	if dados is Dictionary:
		return dados
	return {}


## Animacoes do `.glb`: nome -> {"duracao": segundos (maior tempo das chaves), "canais": quantidade de canais}.
## Sem animacoes (ou arquivo invalido) o resultado e vazio.
static func animacoes(caminho: String) -> Dictionary:
	var json: Dictionary = json_do_glb(caminho)
	var saida: Dictionary = {}
	var acessores: Array = json.get("accessors", [])
	var lista: Array = json.get("animations", [])
	for item: Variant in lista:
		var animacao: Dictionary = item
		var duracao: float = 0.0
		var amostradores: Array = animacao.get("samplers", [])
		for amostrador: Variant in amostradores:
			var entrada: Dictionary = acessores[int((amostrador as Dictionary)["input"])]
			var maximos: Array = entrada.get("max", [0.0])
			duracao = maxf(duracao, float(maximos[0]))
		var canais: Array = animacao.get("channels", [])
		saida[str(animacao.get("name", ""))] = {"duracao": duracao, "canais": canais.size()}
	return saida


## Quantidade de juntas (ossos) da primeira pele do `.glb`; 0 sem esqueleto.
static func juntas(caminho: String) -> int:
	var peles: Array = json_do_glb(caminho).get("skins", [])
	if peles.is_empty():
		return 0
	var juntas_da_pele: Array = (peles[0] as Dictionary).get("joints", [])
	return juntas_da_pele.size()


## Fracao (0..1) dos triangulos que fica no menor componente conectado (ilha residual do insumo bruto reprova).
## Sem indices o resultado e 0.
static func fracao_menor_componente(vertices: PackedVector3Array, indices: PackedInt32Array) -> float:
	var total: int = indices.size() / 3
	if total == 0:
		return 0.0
	var menor: int = total
	var contagem: Dictionary = _triangulos_por_componente(vertices, indices)
	for raiz: int in contagem:
		menor = mini(menor, contagem[raiz])
	return float(menor) / float(total)


## Desvio-padrao da luminancia (escala 0..255) dos texels amostrados no centro do UV de cada triangulo cuja normal
## aponta para cima (y > 0,5): a camera do jogo e de cima, textura chapada ali da 0. Sem normais, UV ou triangulo
## voltado para cima o resultado e 0.
static func desvio_luminancia_topo(
	normais: PackedVector3Array, uvs: PackedVector2Array, indices: PackedInt32Array, img: Image
) -> float:
	var total: int = indices.size() / 3
	if total == 0 or normais.size() == 0 or uvs.size() == 0 or img.is_empty():
		return 0.0
	if img.is_compressed():
		img.decompress()
	var lado_x: int = img.get_width()
	var lado_y: int = img.get_height()
	var amostras: PackedFloat32Array = PackedFloat32Array()
	for t: int in total:
		var a: int = indices[t * 3]
		var b: int = indices[t * 3 + 1]
		var c: int = indices[t * 3 + 2]
		if (normais[a] + normais[b] + normais[c]).normalized().y <= 0.5:
			continue
		var uv: Vector2 = (uvs[a] + uvs[b] + uvs[c]) / 3.0
		var x: int = clampi(int(uv.x * lado_x), 0, lado_x - 1)
		var y: int = clampi(int(uv.y * lado_y), 0, lado_y - 1)
		amostras.append(img.get_pixel(x, y).get_luminance() * 255.0)
	if amostras.size() == 0:
		return 0.0
	var media: float = 0.0
	for l: float in amostras:
		media += l
	media /= amostras.size()
	var variancia: float = 0.0
	for l: float in amostras:
		variancia += (l - media) * (l - media)
	return sqrt(variancia / amostras.size())


## Componentes conectados da malha depois de soldar vertices na mesma posicao (os cortes de normal/UV duplicam
## vertices; sem soldar, uma malha unica pareceria varias). Sem indices o resultado e 0.
static func componentes(vertices: PackedVector3Array, indices: PackedInt32Array) -> int:
	return _triangulos_por_componente(vertices, indices).size()


## Fracao (0..1) dos triangulos que fica no maior componente conectado (apos soldar por posicao). "Bolas coladas"
## daria varios componentes de tamanho parecido e a fracao cairia; sem indices o resultado e 0.
static func fracao_maior_componente(vertices: PackedVector3Array, indices: PackedInt32Array) -> float:
	var total: int = indices.size() / 3
	if total == 0:
		return 0.0
	var maior: int = 0
	var contagem: Dictionary = _triangulos_por_componente(vertices, indices)
	for raiz: int in contagem:
		maior = maxi(maior, contagem[raiz])
	return float(maior) / float(total)


## Fracao (0..1) dos triangulos cujas 3 normais sao iguais (flat shading). Suavizar a malha faz a fracao cair.
## Sem normais ou sem indices o resultado e 0.
static func fracao_facetadas(normais: PackedVector3Array, indices: PackedInt32Array) -> float:
	var total: int = indices.size() / 3
	if total == 0 or normais.size() == 0:
		return 0.0
	var planos: int = 0
	for t: int in total:
		var n0: Vector3 = normais[indices[t * 3]]
		if n0.is_equal_approx(normais[indices[t * 3 + 1]]) and n0.is_equal_approx(normais[indices[t * 3 + 2]]):
			planos += 1
	return float(planos) / float(total)


## Triangulos por raiz de componente (vertices soldados por posicao, uniao-busca).
static func _triangulos_por_componente(vertices: PackedVector3Array, indices: PackedInt32Array) -> Dictionary:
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
	var total: int = indices.size() / 3
	for t: int in total:
		var a: int = soldado[indices[t * 3]]
		var b: int = soldado[indices[t * 3 + 1]]
		var c: int = soldado[indices[t * 3 + 2]]
		_unir(pai, a, b)
		_unir(pai, b, c)
	var raizes: Dictionary = {}
	for t: int in total:
		var raiz: int = _raiz(pai, soldado[indices[t * 3]])
		raizes[raiz] = int(raizes.get(raiz, 0)) + 1
	return raizes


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
