class_name Silhueta
extends RefCounted

## Silhueta das variantes de raca da prova (f679 T6): rasteriza triangulos num mapa de pixels e mede area e proporcao
## altura/largura. Logica pura, sem arvore e sem GPU: o teste le os `.glb` por GLTFDocument e projeta a malha de lado.

const CAMINHOS: Dictionary = {
	"comum": "res://prova/modelos/galo.glb",
	"alto": "res://prova/modelos/galo_alto.glb",
	"pesado": "res://prova/modelos/galo_pesado.glb"
}
## Relacao declarada (a mesma de `VARIANTES` em `tools/blender/galo_trellis.py`): proporcao altura/largura do
## alto > comum > pesado. O teste confere esta ordem, nunca um numero tirado da saida.
const ORDEM_PROPORCAO: Array[String] = ["alto", "comum", "pesado"]
const PIXELS_POR_UNIDADE: float = 200.0
const MARGEM: int = 4
const DENTRO: int = 255


## Imagem (L8, `DENTRO` onde ha triangulo, 0 no fundo) dos triangulos `indices` sobre `pontos` (em pixels).
static func rasterizar(pontos: PackedVector2Array, indices: PackedInt32Array, tamanho: Vector2i) -> Image:
	var imagem: Image = Image.create(maxi(tamanho.x, 1), maxi(tamanho.y, 1), false, Image.FORMAT_L8)
	for t: int in indices.size() / 3:
		_preencher(imagem, pontos[indices[t * 3]], pontos[indices[t * 3 + 1]], pontos[indices[t * 3 + 2]])
	return imagem


## Area (pixels), largura e altura da caixa e proporcao altura/largura da silhueta. Imagem so de fundo = tudo 0.
static func medir(imagem: Image) -> Dictionary:
	var area: int = 0
	var minimo: Vector2i = Vector2i(imagem.get_width(), imagem.get_height())
	var maximo: Vector2i = Vector2i(-1, -1)
	for y: int in imagem.get_height():
		for x: int in imagem.get_width():
			if imagem.get_pixel(x, y).r > 0.0:
				area += 1
				minimo = Vector2i(mini(minimo.x, x), mini(minimo.y, y))
				maximo = Vector2i(maxi(maximo.x, x), maxi(maximo.y, y))
	var largura: int = maxi(maximo.x - minimo.x + 1, 0)
	var altura: int = maxi(maximo.y - minimo.y + 1, 0)
	var proporcao: float = 0.0
	if largura > 0:
		proporcao = float(altura) / float(largura)
	return {"area": area, "largura": largura, "altura": altura, "proporcao": proporcao}


## Silhueta lateral (frente do galo para a direita, cima para cima) do `.glb`, em `PIXELS_POR_UNIDADE` px por unidade
## do modelo (escala igual para todas as variantes, entao areas e proporcoes comparam). Arquivo ilegivel = imagem 1x1.
static func lateral_do_glb(caminho: String) -> Image:
	var doc: GLTFDocument = GLTFDocument.new()
	var estado: GLTFState = GLTFState.new()
	if doc.append_from_file(caminho, estado) != OK:
		return rasterizar(PackedVector2Array(), PackedInt32Array(), Vector2i.ONE)
	var pontos: PackedVector2Array = PackedVector2Array()
	var indices: PackedInt32Array = PackedInt32Array()
	for malha: GLTFMesh in estado.get_meshes():
		var importada: ImporterMesh = malha.mesh
		for s: int in importada.get_surface_count():
			var arrays: Array = importada.get_surface_arrays(s)
			var base: int = pontos.size()
			var vs: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for v: Vector3 in vs:
				pontos.append(Vector2(v.z, -v.y))
			var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for i: int in ids:
				indices.append(base + i)
	return _rasterizar_ajustado(pontos, indices)


## Hash sha256 dos bytes da primeira textura embutida no `.glb` (vazio se nao houver).
static func hash_textura(caminho: String) -> String:
	var doc: GLTFDocument = GLTFDocument.new()
	var estado: GLTFState = GLTFState.new()
	if doc.append_from_file(caminho, estado) != OK:
		return ""
	var imagens: Array[Texture2D] = estado.get_images()
	if imagens.is_empty():
		return ""
	return imagens[0].get_image().get_data().hex_encode().sha256_text()


static func _rasterizar_ajustado(pontos: PackedVector2Array, indices: PackedInt32Array) -> Image:
	if pontos.is_empty():
		return rasterizar(pontos, indices, Vector2i.ONE)
	var minimo: Vector2 = pontos[0]
	var maximo: Vector2 = pontos[0]
	for p: Vector2 in pontos:
		minimo = minimo.min(p)
		maximo = maximo.max(p)
	var ajustados: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pontos:
		ajustados.append((p - minimo) * PIXELS_POR_UNIDADE + Vector2(MARGEM, MARGEM))
	var tamanho: Vector2 = (maximo - minimo) * PIXELS_POR_UNIDADE
	return rasterizar(ajustados, indices, Vector2i(ceili(tamanho.x) + 2 * MARGEM, ceili(tamanho.y) + 2 * MARGEM))


static func _preencher(imagem: Image, a: Vector2, b: Vector2, c: Vector2) -> void:
	var x0: int = maxi(0, floori(minf(a.x, minf(b.x, c.x))))
	var x1: int = mini(imagem.get_width() - 1, ceili(maxf(a.x, maxf(b.x, c.x))))
	var y0: int = maxi(0, floori(minf(a.y, minf(b.y, c.y))))
	var y1: int = mini(imagem.get_height() - 1, ceili(maxf(a.y, maxf(b.y, c.y))))
	var d: float = (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
	if absf(d) < 0.000001:
		return
	for y: int in range(y0, y1 + 1):
		for x: int in range(x0, x1 + 1):
			var px: float = float(x) + 0.5
			var py: float = float(y) + 0.5
			var l1: float = ((b.y - c.y) * (px - c.x) + (c.x - b.x) * (py - c.y)) / d
			var l2: float = ((c.y - a.y) * (px - c.x) + (a.x - c.x) * (py - c.y)) / d
			if l1 >= 0.0 and l2 >= 0.0 and 1.0 - l1 - l2 >= 0.0:
				imagem.set_pixel(x, y, Color8(DENTRO, DENTRO, DENTRO))
