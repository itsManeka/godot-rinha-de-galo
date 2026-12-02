extends RefCounted

## Rotacao 360 da prova (f679 T4): angulos do giro do galo e montagem dos quadros em grade. Logica pura: sem arvore.
## A captura (`Captura.gd`) gira o galo um angulo por quadro, na camera do jogo e com o mesmo material da prova.

const COMPOSICAO: GDScript = preload("res://prova/Composicao.gd")
const QUADROS: int = 8
const COLUNAS: int = 4
const VOLTA_GRAUS: float = 360.0
## "Tamanho real" = o quadro do mundo (640x360) sem ampliar; "4x" = cada quadro 4 vezes maior.
const FATOR_REAL: int = 1
const FATOR_AMPLIADO: int = 4
const ARQUIVO_REAL: String = "rotacao_real.png"
const ARQUIVO_AMPLIADO: String = "rotacao_4x.png"


## Andar e golpe (f679 T5): quadros amostrados de um clip, o mesmo para os dois lados (o no do galo e espelhado).
const QUADROS_ANIMACAO: int = 8
const LADOS: Array[String] = ["direito", "esquerdo"]
const CLIPS: Array[String] = ["andar", "golpe"]
const SUFIXO_REAL: String = "_real.png"
const SUFIXO_AMPLIADO: String = "_4x.png"


## `n` instantes de 0 a `duracao` exclusivo, passo igual: o ciclo de andar fecha em laco (o fim repete o 0), entao a
## duracao nao entra como quadro.
static func tempos(duracao: float, n: int) -> Array[float]:
	var lista: Array[float] = []
	for i: int in n:
		lista.append(duracao * float(i) / float(n))
	return lista


## Escala do no do galo para o lado: o direito e o clip como esta, o esquerdo e o mesmo clip espelhado em X.
static func escala_do_lado(lado: String) -> Vector3:
	if lado == "esquerdo":
		return Vector3(-1.0, 1.0, 1.0)
	return Vector3.ONE


## Clip tocado em cada lado: o mesmo nome (nunca uma segunda copia do clip para o lado esquerdo).
static func clip_do_lado(clip: String, _lado: String) -> String:
	return clip


## `n` angulos em graus, de 0 a 360 exclusivo, passo igual (o quadro 0 e 0 grau; 360 nao repete o 0).
static func angulos(n: int) -> Array[float]:
	var lista: Array[float] = []
	for i: int in n:
		lista.append(VOLTA_GRAUS * float(i) / float(n))
	return lista


## Ponto onde o raio (`origem` + t * `direcao`) cruza o plano horizontal y = `y_plano`. Raio paralelo ao plano (ou
## sem direcao em y) nao cruza: devolve a propria `origem`, sem dividir por zero.
static func ponto_no_plano(origem: Vector3, direcao: Vector3, y_plano: float) -> Vector3:
	if is_zero_approx(direcao.y):
		return origem
	var t: float = (y_plano - origem.y) / direcao.y
	return origem + direcao * t


## Posicao (coluna, linha) do quadro `indice` numa grade de `colunas`, preenchida linha a linha.
@warning_ignore("integer_division")
static func posicao(indice: int, colunas: int) -> Vector2i:
	return Vector2i(indice % colunas, indice / colunas)


## Tamanho da montagem: colunas x linhas (linhas = quadros / colunas, arredondado para cima) x tamanho do quadro.
@warning_ignore("integer_division")
static func tamanho(n: int, colunas: int, quadro: Vector2i) -> Vector2i:
	var linhas: int = (n + colunas - 1) / colunas
	return Vector2i(colunas * quadro.x, linhas * quadro.y)


## Monta os quadros (todos do mesmo tamanho, na ordem dos angulos) numa grade de `colunas`.
static func montar(quadros: Array[Image], colunas: int) -> Image:
	if quadros.is_empty():
		return Image.create(1, 1, false, Image.FORMAT_RGBA8)
	var celula: Vector2i = quadros[0].get_size()
	var total: Vector2i = tamanho(quadros.size(), colunas, celula)
	var saida: Image = Image.create(total.x, total.y, false, Image.FORMAT_RGBA8)
	for i: int in quadros.size():
		var copia: Image = quadros[i].duplicate() as Image
		copia.convert(Image.FORMAT_RGBA8)
		var celula_pos: Vector2i = posicao(i, colunas)
		saida.blit_rect(copia, Rect2i(Vector2i.ZERO, celula), celula_pos * celula)
	return saida


## Maior angulo (graus) entre duas chaves de rotacao do osso `osso` no clip `animacao`: a amplitude pico a pico da
## passada (0 se o osso nao tem trilha de rotacao).
static func amplitude_rotacao(animacao: Animation, osso: String) -> float:
	var maior: float = 0.0
	for trilha: int in animacao.get_track_count():
		if animacao.track_get_type(trilha) != Animation.TYPE_ROTATION_3D:
			continue
		if not String(animacao.track_get_path(trilha)).ends_with(":" + osso):
			continue
		var chaves: int = animacao.track_get_key_count(trilha)
		for i: int in chaves:
			var a: Quaternion = animacao.track_get_key_value(trilha, i)
			for j: int in range(i + 1, chaves):
				var b: Quaternion = animacao.track_get_key_value(trilha, j)
				maior = maxf(maior, rad_to_deg(a.angle_to(b)))
	return maior


## Montagem com cada quadro ampliado `fator` vezes (filtro linear, como o painel 3D da composta).
static func montar_ampliada(quadros: Array[Image], colunas: int, fator: int) -> Image:
	var grandes: Array[Image] = []
	for quadro: Image in quadros:
		grandes.append(COMPOSICAO.ampliar(quadro, fator, true) as Image)
	return montar(grandes, colunas)
