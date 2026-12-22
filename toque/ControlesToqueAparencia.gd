class_name ControlesToqueAparencia
extends RefCounted

## Aparencia dos controles de toque (ADR 0008, correcao do dono: nada de 3D). Formas planas desenhadas por codigo em
## texturas geradas em runtime (sem PNG versionado): circulo/anel e contorno fino, cor clara neutra, sem sombreado.
## A transparencia NAO vem da textura: e o `modulate` dos nos (`ControlesToque.opacidade`), que aceita 0.0 = invisivel
## com o toque funcionando. O tamanho da textura nao decide o alvo: o `StyleBoxTexture` sem margens estica a imagem ao
## retangulo do no, entao o alvo segue `ControlesToqueConfig.ALVO` (24 px logicos).

enum Peca {
	BASE_NORMAL,
	BASE_PRESSIONADA,
	PONTA_NORMAL,
	PONTA_PRESSIONADA,
	ATAQUE_NORMAL,
	ATAQUE_PRESSIONADO,
	ESQUIVA_NORMAL,
	ESQUIVA_PRESSIONADA,
}

## Opacidade padrao dos controles: semitransparente, para o jogador ver onde ficam sem atrapalhar a tela.
const OPACIDADE_PADRAO: float = 0.45

## Lado da textura gerada (px). f857 T3 (f856i): comparacao `LINEAR_WITH_MIPMAPS` x `NEAREST` a ~60 px; escolhido `NEAREST` (arte
## pixel do projeto, mesmo filtro do resto da UI; prints da comparacao a cargo do orchestrator, medida no aparelho = f858).
const TAMANHO: int = 64
const FILTRO: CanvasItem.TextureFilter = CanvasItem.TEXTURE_FILTER_NEAREST

const CLARO: Color = Color(0.94, 0.94, 0.94, 1.0)
const CONTORNO: Color = Color(0.25, 0.25, 0.25, 1.0)
const LARGURA_CONTORNO: float = 1.5
const RAIO: float = 29.0
const ESPESSURA_ANEL: float = 4.0
const ESPESSURA_SIMBOLO: float = 4.0
## Preenchimento translucido do estado pressionado (o normal fica so no contorno).
const ALFA_PREENCHIDO: float = 0.5

static var _cache: Dictionary = {}


## Textura (gerada uma vez e guardada) da peca.
static func textura(peca: Peca) -> ImageTexture:
	if not _cache.has(peca):
		_cache[peca] = _gerar(peca)
	return _cache[peca]


## Gera e guarda TODAS as pecas do enum (idempotente): nenhuma textura e gerada no meio da luta (o 1o aperto do ataque
## custava ~25 ms). Chamada no `_ready` dos controles.
static func pre_aquecer() -> void:
	for peca: Peca in Peca.values():
		textura(peca)


## A peca ja esta no cache (consulta; nao gera).
static func pronta(peca: Peca) -> bool:
	return _cache.has(peca)


## Esvazia o cache (teste).
static func esquecer_cache() -> void:
	_cache.clear()


## Caixa que desenha `tex` esticada no retangulo do no (sem margens de 9-patch).
static func caixa(tex: Texture2D) -> StyleBoxTexture:
	var estilo: StyleBoxTexture = StyleBoxTexture.new()
	estilo.texture = tex
	return estilo


static func _gerar(peca: Peca) -> ImageTexture:
	var imagem: Image = Image.create(TAMANHO, TAMANHO, true, Image.FORMAT_RGBA8)
	var centro: Vector2 = Vector2(TAMANHO - 1, TAMANHO - 1) / 2.0
	for y: int in TAMANHO:
		for x: int in TAMANHO:
			imagem.set_pixel(x, y, _pixel(peca, Vector2(x, y) - centro))
	imagem.generate_mipmaps()
	return ImageTexture.create_from_image(imagem)


static func _pixel(peca: Peca, p: Vector2) -> Color:
	var cor: Color = Color(0.0, 0.0, 0.0, 0.0)
	match peca:
		Peca.BASE_NORMAL:
			cor = _forma(cor, _anel(p, RAIO, ESPESSURA_ANEL), 1.0)
		Peca.BASE_PRESSIONADA:
			cor = _preenche(cor, _disco(p, RAIO), ALFA_PREENCHIDO)
			cor = _forma(cor, _anel(p, RAIO, ESPESSURA_ANEL), 1.0)
		Peca.PONTA_NORMAL:
			cor = _preenche(cor, _disco(p, RAIO), ALFA_PREENCHIDO)
			cor = _forma(cor, _anel(p, RAIO, ESPESSURA_ANEL), 1.0)
		Peca.PONTA_PRESSIONADA:
			cor = _forma(cor, _disco(p, RAIO), 1.0)
		Peca.ATAQUE_NORMAL:
			cor = _forma(cor, _anel(p, RAIO, ESPESSURA_ANEL), 1.0)
			cor = _forma(cor, _xis(p), 1.0)
		Peca.ATAQUE_PRESSIONADO:
			cor = _preenche(cor, _disco(p, RAIO), ALFA_PREENCHIDO)
			cor = _forma(cor, _anel(p, RAIO, ESPESSURA_ANEL), 1.0)
			cor = _forma(cor, _xis(p), 1.0)
		Peca.ESQUIVA_NORMAL:
			cor = _forma(cor, _anel(p, RAIO, ESPESSURA_ANEL), 1.0)
			cor = _forma(cor, _setas(p), 1.0)
		Peca.ESQUIVA_PRESSIONADA:
			cor = _preenche(cor, _disco(p, RAIO), ALFA_PREENCHIDO)
			cor = _forma(cor, _anel(p, RAIO, ESPESSURA_ANEL), 1.0)
			cor = _forma(cor, _setas(p), 1.0)
	return cor


## Distancia assinada (px) ao disco de raio `raio`.
static func _disco(p: Vector2, raio: float) -> float:
	return p.length() - raio


static func _anel(p: Vector2, raio: float, espessura: float) -> float:
	return absf(p.length() - raio) - espessura / 2.0


## Simbolo da esquiva: duas pontas de seta (>>), o passo rapido para o lado.
static func _setas(p: Vector2) -> float:
	var alcance: float = RAIO * 0.4
	var menor: float = INF
	for x: float in [-alcance * 0.6, alcance * 0.6]:
		var ponta: Vector2 = Vector2(x + alcance * 0.4, 0.0)
		menor = minf(menor, _segmento(p, Vector2(x - alcance * 0.4, -alcance), ponta))
		menor = minf(menor, _segmento(p, ponta, Vector2(x - alcance * 0.4, alcance)))
	return menor - ESPESSURA_SIMBOLO / 2.0


## Simbolo do ataque: um X (duas diagonais) dentro do disco.
static func _xis(p: Vector2) -> float:
	var alcance: float = RAIO * 0.5
	var d1: float = _segmento(p, Vector2(-alcance, -alcance), Vector2(alcance, alcance))
	var d2: float = _segmento(p, Vector2(-alcance, alcance), Vector2(alcance, -alcance))
	return minf(d1, d2) - ESPESSURA_SIMBOLO / 2.0


static func _segmento(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _cobertura(distancia: float) -> float:
	return clampf(0.5 - distancia, 0.0, 1.0)


## `cor` sobre `fundo` com cobertura `cob` (composicao "over", sem pre-multiplicar).
static func _sobre(fundo: Color, cor: Color, cob: float) -> Color:
	var a: float = cor.a * cob
	var alfa: float = a + fundo.a * (1.0 - a)
	if alfa <= 0.0:
		return Color(0.0, 0.0, 0.0, 0.0)
	var rgb: Vector3 = (
		Vector3(cor.r, cor.g, cor.b) * a + Vector3(fundo.r, fundo.g, fundo.b) * fundo.a * (1.0 - a)
	) / alfa
	return Color(rgb.x, rgb.y, rgb.z, alfa)


## Forma clara com contorno escuro fino por fora.
static func _forma(fundo: Color, distancia: float, opacidade: float) -> Color:
	var cor: Color = _sobre(fundo, CONTORNO, _cobertura(distancia - LARGURA_CONTORNO) * opacidade)
	return _sobre(cor, CLARO, _cobertura(distancia) * opacidade)


## Preenchimento claro sem contorno, com alfa proprio.
static func _preenche(fundo: Color, distancia: float, alfa: float) -> Color:
	return _sobre(fundo, Color(CLARO.r, CLARO.g, CLARO.b, alfa), _cobertura(distancia))
