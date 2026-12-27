class_name TerrenoMato
extends RefCounted

## Continuacao do terreno da granja para a direita, montada em runtime so com o que ja esta desenhado: a faixa do fundo
## (arvores e cerca) e a do proprio `granja_terreno.png` retomada num ponto em que as colunas coincidem (o passo e
## multiplo do vao da cerca, entao mourao nao quebra); o chao e a cor lisa da grama com as manchas, tufos, pedras e
## moitas recortados do mesmo arquivo, espalhados em posicoes fixas (sem o caminho de terra nem o ninho).

## Coluna do PNG original onde a continuacao comeca e de quanto a faixa do fundo volta (multiplo de 32, o vao da cerca).
const EMENDA_X: int = 614
const PASSO_DO_FUNDO: int = 608
const ALTURA_DO_FUNDO: int = 58
## O mourao alto da cerca vertical (colunas do original) nao se repete: a partir da cerca vem de dois vaos adiante e a
## ponta que passa acima dela vira grama.
const COLUNAS_DO_MOURAO: Vector2i = Vector2i(128, 144)
const TOPO_DO_MOURAO: int = 22
const TOPO_DA_CERCA: int = 29
const DESVIO_DO_MOURAO: int = 64
const CONTORNO: Color = Color("26100c")
## Largura total (PNG + continuacao), em colunas do PNG original.
const LARGURA_TOTAL: int = 1408

const GRAMA: Color = Color("656d33")
const GRAMA_CLARA: Color = Color("6d7537")
const GRAMA_ESCURA: Color = Color("5c642f")

const TUFO: Rect2i = Rect2i(29, 85, 12, 8)
const PEDRAS: Array[Rect2i] = [Rect2i(159, 171, 8, 5), Rect2i(294, 129, 8, 6), Rect2i(256, 217, 8, 6)]
const MOITA: Rect2i = Rect2i(14, 129, 53, 31)

## Manchas lisas do chao: [centro x, centro y, raio x, raio y, clara]. Coordenadas do PNG estendido.
const MANCHAS: Array[Array] = [
	[718, 204, 52, 24, true], [760, 76, 30, 10, false], [846, 140, 36, 17, true], [910, 250, 62, 13, false],
	[972, 70, 50, 11, true], [1040, 178, 27, 22, false], [1096, 236, 45, 15, true], [1168, 118, 56, 19, false],
	[1232, 66, 34, 9, false], [1262, 200, 40, 25, true], [1350, 130, 44, 20, false], [1366, 244, 36, 11, true],
	# Arredonda a mancha que o arquivo original corta na borda direita
	[718, 253, 32, 17, false],
]
const TUFOS: Array[Vector2i] = [
	Vector2i(736, 98), Vector2i(771, 231), Vector2i(826, 68), Vector2i(874, 189), Vector2i(933, 127),
	Vector2i(958, 244), Vector2i(1013, 101), Vector2i(1067, 224), Vector2i(1114, 61), Vector2i(1153, 171),
	Vector2i(1208, 252), Vector2i(1256, 109), Vector2i(1311, 212), Vector2i(1338, 84), Vector2i(1381, 167),
]
const PEDRINHAS: Array[Vector2i] = [
	Vector2i(752, 150), Vector2i(886, 92), Vector2i(1002, 219), Vector2i(1131, 205), Vector2i(1247, 160),
	Vector2i(1342, 61), Vector2i(829, 252),
]
## So na margem de baixo (atras dos botoes fixos) e na ponta direita: nunca no meio dos lotes.
const MOITAS: Array[Vector2i] = [Vector2i(794, 243), Vector2i(1186, 240), Vector2i(1350, 96), Vector2i(1362, 172)]

static var _cache: ImageTexture = null


## Textura da continuacao: desenhar com o canto em x = `EMENDA_X` do PNG original. Null se o arquivo nao le.
static func textura() -> ImageTexture:
	if _cache == null:
		var imagem: Image = montar()
		if imagem != null:
			_cache = ImageTexture.create_from_image(imagem)
	return _cache


static func montar() -> Image:
	var base: Image = (load(ArteGranja.TERRENO) as Texture2D).get_image()
	if base == null:
		return null
	if base.is_compressed():
		base.decompress()
	base.convert(Image.FORMAT_RGBA8)
	var tela: Image = Image.create(LARGURA_TOTAL - EMENDA_X, base.get_height(), false, Image.FORMAT_RGBA8)
	tela.fill(GRAMA)
	# A parte que ainda coincide com o arquivo original fica identica a ele
	tela.blit_rect(base, Rect2i(EMENDA_X, 0, base.get_width() - EMENDA_X, base.get_height()), Vector2i.ZERO)
	for x: int in range(EMENDA_X, LARGURA_TOTAL):
		var origem: int = x
		while origem >= base.get_width() or (origem >= EMENDA_X):
			origem -= PASSO_DO_FUNDO
		tela.blit_rect(base, Rect2i(origem, 0, 1, ALTURA_DO_FUNDO), Vector2i(x - EMENDA_X, 0))
		if origem >= COLUNAS_DO_MOURAO.x and origem < COLUNAS_DO_MOURAO.y:
			_sem_mourao(tela, base, origem, x - EMENDA_X)
	for mancha: Array in MANCHAS:
		_elipse(tela, int(mancha[0]) - EMENDA_X, int(mancha[1]), int(mancha[2]), int(mancha[3]), GRAMA_CLARA if bool(mancha[4]) else GRAMA_ESCURA)
	for tufo: Vector2i in TUFOS:
		_carimbo(tela, base, TUFO, tufo - Vector2i(EMENDA_X, 0))
	for i: int in PEDRINHAS.size():
		_carimbo(tela, base, PEDRAS[i % PEDRAS.size()], PEDRINHAS[i] - Vector2i(EMENDA_X, 0))
	for moita: Vector2i in MOITAS:
		_carimbo(tela, base, MOITA, moita - Vector2i(EMENDA_X, 0))
	return tela


# Coluna do mourao alto: tira a ponta (madeira e contorno viram grama) e poe a cerca comum no lugar do resto.
static func _sem_mourao(tela: Image, base: Image, origem: int, destino: int) -> void:
	for y: int in range(TOPO_DO_MOURAO, TOPO_DA_CERCA):
		var cor: Color = tela.get_pixel(destino, y)
		if cor.r > cor.g or cor.is_equal_approx(CONTORNO):
			tela.set_pixel(destino, y, GRAMA)
	var cerca: Rect2i = Rect2i(origem + DESVIO_DO_MOURAO, TOPO_DA_CERCA, 1, ALTURA_DO_FUNDO - TOPO_DA_CERCA)
	tela.blit_rect(base, cerca, Vector2i(destino, TOPO_DA_CERCA))


# Mancha so sobre a grama lisa (nao apaga o que o arquivo original ja desenhou ali).
static func _elipse(tela: Image, cx: int, cy: int, rx: int, ry: int, cor: Color) -> void:
	for y: int in range(maxi(cy - ry, ALTURA_DO_FUNDO), mini(cy + ry + 1, tela.get_height())):
		var dy: float = float(y - cy) / float(ry)
		var meia: int = int(float(rx) * sqrt(maxf(1.0 - dy * dy, 0.0)))
		for x: int in range(maxi(cx - meia, 0), mini(cx + meia + 1, tela.get_width())):
			if tela.get_pixel(x, y).is_equal_approx(GRAMA):
				tela.set_pixel(x, y, cor)


# Recorte de um enfeite sem o fundo de grama.
static func _carimbo(tela: Image, base: Image, area: Rect2i, destino: Vector2i) -> void:
	for y: int in area.size.y:
		for x: int in area.size.x:
			var cor: Color = base.get_pixel(area.position.x + x, area.position.y + y)
			if cor.is_equal_approx(GRAMA) or cor.is_equal_approx(GRAMA_CLARA) or cor.is_equal_approx(GRAMA_ESCURA):
				continue
			var ponto: Vector2i = destino + Vector2i(x, y)
			if ponto.x >= 0 and ponto.y >= 0 and ponto.x < tela.get_width() and ponto.y < tela.get_height():
				tela.set_pixelv(ponto, cor)
