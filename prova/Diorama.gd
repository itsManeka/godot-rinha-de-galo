class_name Diorama
extends Node2D

# Diorama da prova 3D pixelado (f678 T5): balcao da loja com vendedor e um galo cliente, tudo por primitivas, desenhado
# num SubViewport pequeno (mesma resolucao da prova) e exibido em escala inteira com Nearest. O painel de UI 2D (Control)
# fica por cima, no quadro logico 320x180: o tamanho dele e em px do quadro e nao depende da escala do mundo 3D (ADR 0006
# clausula 7). O icone do galo vem de um SubViewport proprio de ICONE_LADO px, renderizado do mesmo modelo. Sem RNG.

const PAINEL_PX: Vector2i = Vector2i(120, 40)
const PAINEL_POS: Vector2 = Vector2(8.0, 8.0)
const ICONE_LADO: int = 32
const TAMANHO_ORTOGRAFICO_ICONE: float = 1.9
const GALO_X: float = -0.9
const GALO_GIRO_GRAUS: float = 30.0
const RACA_CLIENTE: String = "res://prova/racas/galo_comum.tres"

@export var resolucao_mundo: Vector2i = Prova.RESOLUCAO

@onready var _mundo: SubViewport = $Mundo3D
@onready var _quadro: TextureRect = $Quadro3D
@onready var _icone_mundo: SubViewport = $IconeMundo
@onready var _painel: Control = $Painel
@onready var _icone: TextureRect = $Painel/Icone


# Copia ICONE_LADO x ICONE_LADO (ou `lado`) com a parte nao transparente da imagem enquadrada e centrada; imagem sem
# pixel visivel devolve a imagem transparente do mesmo tamanho. Conteudo maior que `lado` e cortado no centro.
static func enquadrar_icone(img: Image, lado: int = ICONE_LADO) -> Image:
	var fonte: Image = img.duplicate() as Image
	fonte.convert(Image.FORMAT_RGBA8)
	var saida: Image = Image.create_empty(lado, lado, false, Image.FORMAT_RGBA8)
	var caixa: Rect2i = _caixa_visivel(fonte)
	if caixa.size.x <= 0 or caixa.size.y <= 0:
		return saida
	var recorte: Vector2i = Vector2i(mini(caixa.size.x, lado), mini(caixa.size.y, lado))
	var origem: Rect2i = Rect2i(caixa.position + (caixa.size - recorte) / 2, recorte)
	var destino: Vector2i = Vector2i(lado - recorte.x, lado - recorte.y) / 2
	saida.blit_rect(fonte, origem, destino)
	return saida


# Menor retangulo que contem todo pixel com alfa > 0 (tamanho zero se nao houver).
static func _caixa_visivel(img: Image) -> Rect2i:
	var minimo: Vector2i = Vector2i(img.get_width(), img.get_height())
	var maximo: Vector2i = Vector2i(-1, -1)
	for y: int in img.get_height():
		for x: int in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				minimo = Vector2i(mini(minimo.x, x), mini(minimo.y, y))
				maximo = Vector2i(maxi(maximo.x, x), maxi(maximo.y, y))
	if maximo.x < 0:
		return Rect2i(0, 0, 0, 0)
	return Rect2i(minimo, maximo - minimo + Vector2i.ONE)


func _ready() -> void:
	_mundo.size = resolucao_mundo
	var escala: int = Prova.escala_inteira(resolucao_mundo, Prova.QUADRO)
	_quadro.size = Vector2(resolucao_mundo * escala)
	_quadro.texture = _mundo.get_texture()
	_painel.position = PAINEL_POS
	_painel.size = Vector2(PAINEL_PX)
	_icone_mundo.size = Vector2i(ICONE_LADO, ICONE_LADO)
	_icone.texture = _icone_mundo.get_texture()
	_montar_cenario()
	_montar_icone()


# Imagem do icone renderizado (ICONE_LADO x ICONE_LADO), so com janela/GPU.
func imagem_icone() -> Image:
	return _icone_mundo.get_texture().get_image()


# Resumo estavel da montagem (nome e posicao de cada no 3D, tamanho do painel): igual a cada instanciacao.
func assinatura() -> Array:
	var lista: Array = []
	for filho: Node in _mundo.get_children():
		var no3d: Node3D = filho as Node3D
		lista.append([String(filho.name), no3d.position if no3d != null else Vector3.ZERO])
	lista.append(_painel.size)
	return lista


func _montar_cenario() -> void:
	_caixa(_mundo, "Chao", Vector3(4.2, 0.05, 2.0), Color(0.45, 0.38, 0.3, 1.0), Vector3(0.0, -0.025, 0.0))
	_caixa(_mundo, "Balcao", Vector3(1.5, 0.55, 0.5), Color(0.55, 0.35, 0.2, 1.0), Vector3(0.95, 0.275, 0.2))
	_caixa(_mundo, "TampoBalcao", Vector3(1.6, 0.06, 0.6), Color(0.7, 0.5, 0.3, 1.0), Vector3(0.95, 0.58, 0.2))
	_caixa(_mundo, "VendedorCorpo", Vector3(0.4, 0.55, 0.25), Color(0.2, 0.45, 0.7, 1.0), Vector3(1.0, 0.91, -0.3))
	_caixa(_mundo, "VendedorCabeca", Vector3(0.26, 0.26, 0.26), Color(0.9, 0.7, 0.55, 1.0), Vector3(1.0, 1.31, -0.3))
	_caixa(_mundo, "VendedorChapeu", Vector3(0.34, 0.08, 0.34), Color(0.3, 0.2, 0.1, 1.0), Vector3(1.0, 1.48, -0.3))
	_montar_galo(_mundo, GALO_X)
	_camera_e_luz(_mundo, Prova.TAMANHO_ORTOGRAFICO, Vector3(0.0, 0.8, 5.0))


func _montar_icone() -> void:
	_montar_galo(_icone_mundo, 0.0)
	_camera_e_luz(_icone_mundo, TAMANHO_ORTOGRAFICO_ICONE, Vector3(0.0, 0.75, 5.0))


func _montar_galo(alvo: SubViewport, posicao_x: float) -> void:
	var parametros: ParametrosGalo = load(RACA_CLIENTE) as ParametrosGalo
	var galo: Node3D = MontadorGalo.montar(parametros)
	galo.position = Vector3(posicao_x, 0.0, 0.0)
	galo.rotation_degrees = Vector3(0.0, GALO_GIRO_GRAUS, 0.0)
	alvo.add_child(galo)


func _camera_e_luz(alvo: SubViewport, tamanho: float, posicao: Vector3) -> void:
	var camera: Camera3D = Camera3D.new()
	camera.name = "Camera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = tamanho
	camera.position = posicao
	alvo.add_child(camera)
	var luz: DirectionalLight3D = DirectionalLight3D.new()
	luz.name = "Luz"
	luz.rotation_degrees = Vector3(-45.0, -30.0, 0.0)
	alvo.add_child(luz)


func _caixa(alvo: SubViewport, nome_no: String, tamanho: Vector3, cor: Color, posicao: Vector3) -> void:
	var malha: BoxMesh = BoxMesh.new()
	malha.size = tamanho
	var tinta: StandardMaterial3D = StandardMaterial3D.new()
	tinta.albedo_color = cor
	malha.surface_set_material(0, tinta)
	var no: MeshInstance3D = MeshInstance3D.new()
	no.name = nome_no
	no.mesh = malha
	no.position = posicao
	alvo.add_child(no)
