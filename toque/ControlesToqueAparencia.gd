class_name ControlesToqueAparencia
extends RefCounted

## Aparencia 3D dos controles de toque (ADR 0008): texturas renderizadas do modelo por `tools/blender/toque_arte.py`
## (low-poly pintado a mao com o atlas do galo). O tamanho da textura nao decide o alvo: o `StyleBoxTexture` sem
## margens estica a imagem ao retangulo do no, entao o alvo segue `ControlesToqueConfig.ALVO` (24 px logicos, ADR 0008:58).

const BASE_NORMAL: Texture2D = preload("res://toque/arte/base_normal.png")
const BASE_PRESSIONADA: Texture2D = preload("res://toque/arte/base_pressed.png")
const PONTA_NORMAL: Texture2D = preload("res://toque/arte/ponta_normal.png")
const PONTA_PRESSIONADA: Texture2D = preload("res://toque/arte/ponta_pressed.png")
const ATAQUE_NORMAL: Texture2D = preload("res://toque/arte/ataque_normal.png")
const ATAQUE_PRESSIONADO: Texture2D = preload("res://toque/arte/ataque_pressed.png")
const SLOT: Texture2D = preload("res://toque/arte/slot_normal.png")

## A UI nao e pixel art (ADR 0008): o filtro padrao do projeto (Nearest) serrilharia o render; a textura de 96 px reduzida
## para 24 px logicos pede filtro linear com mipmaps (o `.import` de cada PNG liga `mipmaps/generate`).
const FILTRO: CanvasItem.TextureFilter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Caixa que desenha `textura` esticada no retangulo do no (sem margens de 9-patch).
static func caixa(textura: Texture2D) -> StyleBoxTexture:
	var estilo: StyleBoxTexture = StyleBoxTexture.new()
	estilo.texture = textura
	return estilo
