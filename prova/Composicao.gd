extends RefCounted

## Montagem da imagem composta do gate (f679 T17): 3 paineis lado a lado, na ordem close 3/4 | galo na camera do jogo |
## sprite 2D atual. Os dois paineis 3D sao ampliados com filtro linear; o sprite 2D (so lido de `assets/`, nunca
## gravado) usa o MESMO fator inteiro do painel do jogo, mas ampliado sem suavizar (pixel art). Logica pura: sem arvore.

const CAMINHO_SPRITE: String = "res://assets/galos/galo_american_game.png"
const SPRITE_COLUNAS: int = 3
const SPRITE_LINHAS: int = 3
const SPRITE_QUADRO: int = 4
const FATOR_JOGO: int = 2
## O jogo 2D roda em viewport 320x180 esticado para 1280x720 (4x); o mundo 3D e 640x360 ampliado 2x = 1280x720.
const FATOR_SPRITE: int = 4
const PAINEL_TAMANHO: Vector2i = Vector2i(1280, 720)
const MARGEM: int = 16
const FUNDO: Color = Color8(26, 26, 31)
const FUNDO_SPRITE: Color = Color8(70, 74, 82)


## Copia da imagem ampliada `fator` vezes; `suave` = filtro linear, senao cada pixel vira um bloco fator x fator (sem
## borrar; feito a mao porque o filtro do modo duro e proibido em `prova/` pelo teste de estetica).
static func ampliar(imagem: Image, fator: int, suave: bool) -> Image:
	var largura: int = imagem.get_width() * fator
	var altura: int = imagem.get_height() * fator
	if suave:
		var copia: Image = imagem.duplicate() as Image
		copia.resize(largura, altura, Image.INTERPOLATE_BILINEAR)
		return copia
	var blocos: Image = Image.create(largura, altura, false, Image.FORMAT_RGBA8)
	for y: int in imagem.get_height():
		for x: int in imagem.get_width():
			blocos.fill_rect(Rect2i(x * fator, y * fator, fator, fator), imagem.get_pixel(x, y))
	return blocos


## Quadro `quadro` (linha a linha) de uma folha de `colunas` x `linhas` celulas iguais.
@warning_ignore("integer_division")
static func recortar_quadro(folha: Image, colunas: int, linhas: int, quadro: int) -> Image:
	var largura: int = folha.get_width() / colunas
	var altura: int = folha.get_height() / linhas
	var origem: Vector2i = Vector2i((quadro % colunas) * largura, (quadro / colunas) * altura)
	return folha.get_region(Rect2i(origem, Vector2i(largura, altura)))


## Painel do sprite 2D: o quadro parado da folha, ampliado FATOR_SPRITE vezes sem suavizar, centrado sobre fundo
## neutro num painel do tamanho dos paineis 3D.
@warning_ignore("integer_division")
static func painel_sprite(folha: Image, tamanho_painel: Vector2i = PAINEL_TAMANHO) -> Image:
	var quadro: Image = recortar_quadro(folha, SPRITE_COLUNAS, SPRITE_LINHAS, SPRITE_QUADRO)
	var grande: Image = ampliar(quadro, FATOR_SPRITE, false)
	var painel: Image = Image.create(tamanho_painel.x, tamanho_painel.y, false, Image.FORMAT_RGBA8)
	painel.fill(FUNDO_SPRITE)
	var origem: Vector2i = (tamanho_painel - grande.get_size()) / 2
	painel.blend_rect(grande, Rect2i(Vector2i.ZERO, grande.get_size()), origem)
	return painel


## Painel 3D (close ou camera do jogo): o quadro do mundo ampliado FATOR_JOGO vezes com filtro linear.
static func painel_3d(quadro: Image) -> Image:
	return ampliar(quadro, FATOR_JOGO, true)


## Tamanho da composta: largura = soma dos paineis + margens (uma antes, entre e depois); altura = a do maior + margens.
static func tamanho(paineis: Array[Vector2i]) -> Vector2i:
	var largura: int = MARGEM
	var altura: int = 0
	for painel: Vector2i in paineis:
		largura += painel.x + MARGEM
		altura = maxi(altura, painel.y)
	return Vector2i(largura, altura + 2 * MARGEM)


## Monta a composta na ordem fixa close | jogo | sprite (paineis ja ampliados), centrados na vertical.
static func compor(close: Image, jogo: Image, sprite: Image) -> Image:
	var paineis: Array[Image] = [close, jogo, sprite]
	return juntar(paineis)


## Comparacao lado a lado (f679 T8): quadro 3D da camera do jogo x sprite 2D atual, os dois no PAINEL_TAMANHO (mesma
## altura de saida; cada lado na sua escala: 2x do mundo 3D, 4x do sprite). Largura = soma dos paineis + margens.
static func comparar(quadro_mundo: Image, folha: Image) -> Image:
	var paineis: Array[Image] = [painel_3d(quadro_mundo), painel_sprite(folha)]
	return juntar(paineis)


## Paineis lado a lado na ordem dada, sobre o fundo, centrados na vertical.
@warning_ignore("integer_division")
static func juntar(paineis: Array[Image]) -> Image:
	var tamanhos: Array[Vector2i] = []
	for painel: Image in paineis:
		tamanhos.append(painel.get_size())
	var total: Vector2i = tamanho(tamanhos)
	var saida: Image = Image.create(total.x, total.y, false, Image.FORMAT_RGBA8)
	saida.fill(FUNDO)
	var x: int = MARGEM
	var altura_maior: int = total.y - 2 * MARGEM
	for painel: Image in paineis:
		var copia: Image = painel.duplicate() as Image
		copia.convert(Image.FORMAT_RGBA8)
		var y: int = MARGEM + (altura_maior - copia.get_height()) / 2
		saida.blend_rect(copia, Rect2i(Vector2i.ZERO, copia.get_size()), Vector2i(x, y))
		x += copia.get_width() + MARGEM
	return saida


## Composta do gate a partir dos quadros crus do mundo (640x360) e da folha do sprite 2D.
static func compor_gate(close_mundo: Image, jogo_mundo: Image, folha: Image) -> Image:
	return compor(painel_3d(close_mundo), painel_3d(jogo_mundo), painel_sprite(folha))
