class_name RecorteFolha
extends RefCounted

# Recorte de quadro de folha Aseprite (f770 T7 corr1): uma so forma para `PainelGalo`, `GaloPanel` e `ReiDosGalos`.
# As folhas da composicao (`<raca>_retrato_galo.png` 768x1344, `<raca>_icone_galo.png` 384x672) sao esparsas (grade 8x14 com
# 84 quadros), entao o quadro vem por retangulo (`AtlasTexture`), nunca por `hframes`/`vframes` com indice fixo. O quadro
# mostrado e o `idle_e_0` (clipe idle, 1a direcao, quadro 0) dos `.json` ao lado; a constante e conferida contra o `.json`
# em teste (o `.json` nao e lido em runtime: nao ha garantia de que entra no export web).

const PASTA_RETRATOS: String = "res://assets/composicao/retratos/"
const PASTA_ICONES: String = "res://assets/composicao/icones/"
const NOME_QUADRO: String = "idle_e_0"
const QUADRO_RETRATO: Rect2 = Rect2(0, 0, 96, 96)
const QUADRO_ICONE: Rect2 = Rect2(0, 0, 48, 48)

# Folha antiga do jogo (`assets/galos/*.png`): 3x3 de 32x32; o quadro 6 (coluna 0, linha 2) e o de frente.
const FRAMES_SHEET: int = 3
const COLUNA_FRENTE: int = 0
const LINHA_FRENTE: int = 2
const INDICE_FRENTE: int = LINHA_FRENTE * FRAMES_SHEET + COLUNA_FRENTE
# Escala inteira do quadro 32x32 quando a raca nao tem retrato da composicao (64 px, cabe no espaco do galo da ref)
const ESCALA_FALLBACK: int = 2
const MARGEM_FALLBACK_X: int = 8
## Racas cujo nome na tela e mais longo que o nome do arquivo da esteira.
const SLUGS: Dictionary = {"Gigante Negro de Jersey": "gigante_negro", "Caneludo do Catolé": "caneludo_catole", "O Ganso": "ganso"}


# Recorte de `regiao` de `folha`.
static func recorte(folha: Texture2D, regiao: Rect2) -> AtlasTexture:
	var quadro: AtlasTexture = AtlasTexture.new()
	quadro.atlas = folha
	quadro.region = regiao
	return quadro


# Nome da raca no nome de arquivo da composicao: minusculas, espaco vira `_` e a emenda minuscula->Maiuscula tambem
# ("Rhode Island Red" -> "rhode_island_red", "HellGalo" -> "hell_galo").
static func slug_raca(raca: String) -> String:
	if SLUGS.has(raca):
		return str(SLUGS[raca])
	var slug: String = ""
	for i: int in range(raca.length()):
		var letra: String = raca[i]
		var anterior: String = raca[i - 1] if i > 0 else ""
		if anterior != "" and anterior == anterior.to_lower() and anterior != anterior.to_upper() and letra != letra.to_lower():
			slug += "_"
		slug += letra
	return slug.to_lower().replace(" ", "_")


# Quadro `idle_e_0` do retrato 96x96 da composicao; null se a raca nao tem retrato.
static func retrato_composicao(raca: String) -> Texture2D:
	var caminho: String = "%s%s_retrato_galo.png" % [PASTA_RETRATOS, slug_raca(raca)]
	if not ResourceLoader.exists(caminho):
		return null
	return recorte(load(caminho) as Texture2D, QUADRO_RETRATO)


# Quadro `idle_e_0` do icone 48x48 da composicao; null se a raca nao tem icone.
static func icone_composicao(raca: String) -> Texture2D:
	var caminho: String = "%s%s_icone_galo.png" % [PASTA_ICONES, slug_raca(raca)]
	if not ResourceLoader.exists(caminho):
		return null
	return recorte(load(caminho) as Texture2D, QUADRO_ICONE)


# Quadro de frente (32x32) da folha antiga 3x3.
static func quadro_frente(folha: Texture2D) -> AtlasTexture:
	var lado: Vector2 = folha.get_size() / float(FRAMES_SHEET)
	return recorte(folha, Rect2(Vector2(COLUNA_FRENTE, LINHA_FRENTE) * lado, lado))


# Quadro ampliado em escala inteira (vizinho mais proximo, o `TextureRect` nao estica o pixel art) e posto numa tela
# transparente `QUADRO_RETRATO`: o fallback ocupa o mesmo quadro 96x96 do retrato da composicao, encostado na esquerda
# (MARGEM_FALLBACK_X) para nao chegar nos rotulos de atributo da placa.
static func ampliado_no_quadro(quadro: Texture2D, escala: int) -> Texture2D:
	var imagem: Image = quadro.get_image()
	if imagem == null:
		return quadro
	if imagem.is_compressed():
		imagem.decompress()
	imagem.convert(Image.FORMAT_RGBA8)
	imagem.resize(imagem.get_width() * escala, imagem.get_height() * escala, Image.INTERPOLATE_NEAREST)
	var lado: Vector2i = Vector2i(QUADRO_RETRATO.size)
	var tela: Image = Image.create(lado.x, lado.y, false, Image.FORMAT_RGBA8)
	var origem: Vector2i = Vector2i(MARGEM_FALLBACK_X, (lado.y - imagem.get_height()) / 2)
	tela.blit_rect(imagem, Rect2i(Vector2i.ZERO, imagem.get_size()), origem)
	return ImageTexture.create_from_image(tela)
