class_name PlacaLutador
extends Control

## Placa de um galo no topo da luta: retrato, nome, barra de tontura com o número e barra de fôlego. A posição de cada
## parte vem do `layout` da peça no manifesto da esteira. A placa da direita (`espelhada`) enche as barras da direita
## para a esquerda e vira o retrato para o adversário.

const ALTURA: float = 34.0
const LARGURA: float = 150.0
const COR_NOME: Color = Color("fffdf5")
const COR_CONTORNO: Color = Color("26100c")
const COR_SEM_FOLEGO: Color = Color(1.0, 0.45, 0.4, 1.0)
const TAMANHO_FONTE: int = 10
## Duração (s), tremida (px) e trocas por segundo do aviso de falta de fôlego.
const AVISO_DURACAO: float = 0.45
const AVISO_TREMIDA: float = 1.0
const AVISO_RITMO: float = 20.0
const TEXTO_OCULTA: String = "??"

var espelhada: bool = false
var layout: Dictionary = {}
var retrato: TextureRect = null
var nome: Label = null
var numero: Label = null
var barra_tontura: NinePatchRect = null
var barra_folego: NinePatchRect = null
var trilho_folego: NinePatchRect = null
var aviso_resta: float = 0.0
var _sem_folego: bool = false
var _moldura: Control = null


func _init(lado_direito: bool = false) -> void:
	espelhada = lado_direito
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(LARGURA, ALTURA)
	var arquivo: String = "placa_lutador_d.png" if espelhada else "placa_lutador_e.png"
	layout = ManifestoArte.peca(ManifestoArte.HUD, arquivo)["layout"]
	_imagem(self, ManifestoArte.textura(ManifestoArte.HUD, arquivo), Vector2.ZERO)
	_moldura = Control.new()
	_moldura.clip_contents = true
	_moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var area_retrato: Rect2 = _area("retrato")
	_moldura.position = area_retrato.position
	_moldura.size = area_retrato.size
	add_child(_moldura)
	retrato = _imagem(_moldura, null, Vector2.ZERO)
	nome = _rotulo("nome", HORIZONTAL_ALIGNMENT_RIGHT if espelhada else HORIZONTAL_ALIGNMENT_LEFT)
	nome.clip_text = true
	numero = _rotulo("numero_tontura", HORIZONTAL_ALIGNMENT_RIGHT if espelhada else HORIZONTAL_ALIGNMENT_LEFT)
	for icone: String in ["ic_tontura_12", "ic_folego_12"]:
		_imagem(self, ManifestoArte.textura(ManifestoArte.HUD, icone + ".png"), ManifestoArte.ponto(layout[icone] as Array))
	_barra("tontura_trilho.png", "tontura")
	barra_tontura = _barra("tontura_cheio.png", "tontura")
	trilho_folego = _barra("folego_trilho.png", "folego")
	barra_folego = _barra("folego_cheio.png", "folego")
	mostrar_tontura(0.0, 0.0, HudLuta.COR_CALMA)


## Nome e retrato do galo desta placa.
func apresentar(quem: String, galo: Galo) -> void:
	nome.text = quem
	var textura: Texture2D = retrato_de(galo)
	retrato.texture = textura
	retrato.flip_h = espelhada
	if textura != null:
		# Tamanho nativo (pixel art sem escala), centrado na moldura, que recorta a sobra
		retrato.size = textura.get_size()
		retrato.position = ((_moldura.size - retrato.size) / 2.0).floor()


## Ícone da composição da raça; sem ele, o quadro de frente da folha do galo. Os dois recortados no que têm de tinta.
static func retrato_de(galo: Galo) -> Texture2D:
	if galo == null:
		return null
	var textura: Texture2D = RecorteFolha.icone_composicao(galo.raca)
	if textura == null:
		# Raca sem icone proprio: o retrato da ficha, antes de cair no sprite antigo
		textura = RecorteFolha.retrato_composicao(galo.raca)
	if textura == null and galo.sprite != null:
		textura = RecorteFolha.quadro_frente(galo.sprite)
	return _sem_margem(textura)


func mostrar_tontura(tontura: float, fracao: float, cor: Color) -> void:
	numero.text = HudLuta.texto_tontura(tontura)
	numero.add_theme_color_override("font_color", cor)
	barra_tontura.self_modulate = cor
	_encher(barra_tontura, "tontura", fracao)


## Ninguem le esta tontura (escuro ou truque do chefe): "??" e a barra vazia.
func mostrar_tontura_oculta() -> void:
	numero.text = TEXTO_OCULTA
	numero.add_theme_color_override("font_color", COR_NOME)
	barra_tontura.visible = false


func mostrar_folego(fracao: float, sem_folego: bool) -> void:
	_sem_folego = sem_folego
	_encher(barra_folego, "folego", fracao)
	_pintar_folego()


## O jogador tentou agir sem fôlego: a barra treme e pisca.
func avisar() -> void:
	aviso_resta = AVISO_DURACAO


func passar(delta: float) -> void:
	if aviso_resta <= 0.0:
		return
	aviso_resta = maxf(aviso_resta - delta, 0.0)
	_pintar_folego()


func _pintar_folego() -> void:
	var aceso: bool = aviso_resta > 0.0 and int(aviso_resta * AVISO_RITMO) % 2 == 0
	var tremida: float = 0.0
	if aviso_resta > 0.0:
		tremida = AVISO_TREMIDA if aceso else -AVISO_TREMIDA
	var area: Rect2 = _area("folego")
	trilho_folego.position.x = area.position.x + tremida
	barra_folego.position.x = (area.end.x - barra_folego.size.x if espelhada else area.position.x) + tremida
	trilho_folego.modulate = COR_SEM_FOLEGO if aceso else Color.WHITE
	barra_folego.modulate = COR_SEM_FOLEGO if _sem_folego or aceso else Color.WHITE


func _encher(barra: NinePatchRect, parte: String, fracao: float) -> void:
	var area: Rect2 = _area(parte)
	var largura: float = roundf(area.size.x * clampf(fracao, 0.0, 1.0))
	barra.visible = largura > 0.0
	# O NinePatchRect não encolhe abaixo das margens
	largura = maxf(largura, float(barra.patch_margin_left + barra.patch_margin_right))
	barra.size.x = largura
	barra.position.x = area.end.x - largura if espelhada else area.position.x


func _area(parte: String) -> Rect2:
	return ManifestoArte.retangulo(layout[parte] as Array)


static func _sem_margem(textura: Texture2D) -> Texture2D:
	if textura == null:
		return null
	var imagem: Image = textura.get_image()
	if imagem == null:
		return textura
	if imagem.is_compressed():
		imagem.decompress()
	var usado: Rect2i = imagem.get_used_rect()
	if usado.size == Vector2i.ZERO:
		return textura
	return ImageTexture.create_from_image(imagem.get_region(usado))


func _imagem(pai: Control, textura: Texture2D, posicao: Vector2) -> TextureRect:
	var imagem: TextureRect = TextureRect.new()
	imagem.texture = textura
	imagem.position = posicao
	imagem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	imagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(imagem)
	return imagem


func _barra(arquivo: String, parte: String) -> NinePatchRect:
	var margens: Dictionary = ManifestoArte.peca(ManifestoArte.HUD, arquivo)["margens_9slice"]
	var barra: NinePatchRect = NinePatchRect.new()
	barra.texture = ManifestoArte.textura(ManifestoArte.HUD, arquivo)
	barra.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.patch_margin_left = int(margens["esq"])
	barra.patch_margin_right = int(margens["dir"])
	barra.patch_margin_top = int(margens["cima"])
	barra.patch_margin_bottom = int(margens["baixo"])
	var area: Rect2 = _area(parte)
	barra.position = area.position
	barra.size = area.size
	add_child(barra)
	return barra


func _rotulo(parte: String, alinhamento: HorizontalAlignment) -> Label:
	var rotulo: Label = Label.new()
	rotulo.horizontal_alignment = alinhamento
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.add_theme_font_size_override("font_size", TAMANHO_FONTE)
	rotulo.add_theme_color_override("font_color", COR_NOME)
	rotulo.add_theme_color_override("font_outline_color", COR_CONTORNO)
	rotulo.add_theme_constant_override("outline_size", 2)
	add_child(rotulo)
	var area: Rect2 = _area(parte)
	# A linha da fonte é mais alta que a área do layout: o rótulo cresce e continua centrado nela
	var altura: float = maxf(area.size.y, rotulo.get_combined_minimum_size().y)
	rotulo.position = Vector2(area.position.x, floorf(area.get_center().y - altura / 2.0))
	rotulo.size = Vector2(area.size.x, altura)
	return rotulo
