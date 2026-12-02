extends Node

## Diorama da prova de rota Blender (f679 T7): balcao da loja com um vendedor de formas simples atras e o galo a venda
## em cima do balcao, inteiro e com os pes a mostra (o `.glb` da prova, sem
## alteracao) num SubViewport 3D de 640x360 (MSAA e fog proprios), mais um painel de UI 2D num `CanvasLayer` FORA desse
## SubViewport (por isso sem Environment, fog nem MSAA do mundo 3D) e um icone cuja textura e a `ViewportTexture` de
## outro SubViewport que renderiza o mesmo `.glb` (nenhuma arte 2D de `assets/`). Cena isolada, so em `prova/`.

const PROVA_SCRIPT: GDScript = preload("res://prova/Prova.gd")
const NOME_DIORAMA: String = "balcao da loja com vendedor"
const MUNDO_TAMANHO: Vector2i = Vector2i(640, 360)
const CAMERA_POSICAO: Vector3 = Vector3(0.0, 2.5, 4.4)
const CAMERA_ALVO: Vector3 = Vector3(0.0, 1.2, 0.0)
const LUZ_ROTACAO_GRAUS: Vector3 = Vector3(-50.0, -30.0, 0.0)
const ICONE_CAMERA_POSICAO: Vector3 = Vector3(1.2, 1.1, 2.6)
const ICONE_CAMERA_ALVO: Vector3 = Vector3(0.0, 0.8, 0.0)
const ICONE_LUZ_ROTACAO_GRAUS: Vector3 = Vector3(-35.0, 30.0, 0.0)
const ALTURA_GALO_BALCAO: float = 1.0
const ALTURA_ICONE: float = 1.5
const GIRO_VENDEDOR_GRAUS: float = 90.0
const ICONE_LADO: int = 32
const PAINEL_MARGEM: int = 8
const PAINEL_MARGEM_INTERNA: int = 4
## Fundo opaco: nada do mundo 3D (cartaz, caixas) aparece sob o texto.
const PAINEL_COR: Color = Color(0.12, 0.14, 0.18, 1.0)
const PAINEL_RAIO: int = 3
const FONTE_TAMANHO: int = 8
const TEXTO_PAINEL: String = "Loja do Galo\nGalo de briga: 120 moedas"

var vendedor: Node3D = null
var galo_balcao: Node3D = null
var modelo_icone: Node3D = null

## Materiais do galo mantidos vivos ate o fim do Diorama: soltos antes das malhas, o renderer dummy (headless) acusa
## `Parameter "material" is null` ao liberar a malha.
var _materiais: Array[Material] = []
var _camada: CanvasLayer = null
var _icone_rect: TextureRect = null

@onready var _mundo: SubViewport = $Mundo
@onready var _camera: Camera3D = $Mundo/Camera
@onready var _luz: DirectionalLight3D = $Mundo/Luz
@onready var _ponto_galo: Node3D = $Mundo/PontoGalo
@onready var _icone: SubViewport = $Icone
@onready var _icone_camera: Camera3D = $Icone/Camera
@onready var _icone_luz: DirectionalLight3D = $Icone/Luz
@onready var _ponto_icone: Node3D = $Icone/PontoIcone
@onready var _tela: TextureRect = $Tela


func _ready() -> void:
	_mundo.size = MUNDO_TAMANHO
	_camera.look_at_from_position(CAMERA_POSICAO, CAMERA_ALVO)
	_luz.rotation_degrees = LUZ_ROTACAO_GRAUS
	_icone_camera.look_at_from_position(ICONE_CAMERA_POSICAO, ICONE_CAMERA_ALVO)
	_icone_luz.rotation_degrees = ICONE_LUZ_ROTACAO_GRAUS
	vendedor = $Mundo/Vendedor as Node3D
	galo_balcao = _instanciar_galo(_ponto_galo, ALTURA_GALO_BALCAO)
	modelo_icone = _instanciar_galo(_ponto_icone, ALTURA_ICONE)
	_montar_tela()
	_montar_interface()


## `CanvasLayer` do painel 2D (filho do Diorama, nunca do SubViewport do mundo).
func camada_interface() -> CanvasLayer:
	return _camada


## SubViewport que renderiza o modelo do icone.
func viewport_do_icone() -> SubViewport:
	return _icone


## Textura que o icone do painel mostra.
func textura_do_icone() -> Texture2D:
	return _icone_rect.texture


## SubViewport 3D do mundo do diorama.
func mundo() -> SubViewport:
	return _mundo


func _montar_tela() -> void:
	_tela.texture = _mundo.get_texture()
	_tela.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tela.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tela.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED


## Painel 2D (icone + texto) numa camada propria da janela: nao passa pelo Environment, fog ou MSAA do mundo.
func _montar_interface() -> void:
	var camada: CanvasLayer = CanvasLayer.new()
	camada.name = "Interface"
	add_child(camada)
	var painel: PanelContainer = PanelContainer.new()
	painel.position = Vector2(PAINEL_MARGEM, PAINEL_MARGEM)
	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	estilo.bg_color = PAINEL_COR
	estilo.set_corner_radius_all(PAINEL_RAIO)
	painel.add_theme_stylebox_override("panel", estilo)
	camada.add_child(painel)
	var margem: MarginContainer = MarginContainer.new()
	for lado: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margem.add_theme_constant_override(lado, PAINEL_MARGEM_INTERNA)
	painel.add_child(margem)
	var linha: HBoxContainer = HBoxContainer.new()
	margem.add_child(linha)
	_icone_rect = TextureRect.new()
	_icone_rect.custom_minimum_size = Vector2(ICONE_LADO, ICONE_LADO)
	_icone_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icone_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icone_rect.texture = _icone.get_texture()
	linha.add_child(_icone_rect)
	var texto: Label = Label.new()
	texto.text = TEXTO_PAINEL
	texto.add_theme_font_size_override("font_size", FONTE_TAMANHO)
	linha.add_child(texto)
	_camada = camada


## Instancia o `.glb` da prova sob `pai`, com o material da prova, na `altura` dada e apoiado na origem de `pai`.
func _instanciar_galo(pai: Node3D, altura: float) -> Node3D:
	var cena: PackedScene = load(PROVA_SCRIPT.CAMINHO_GALO) as PackedScene
	if cena == null:
		push_error("galo.glb nao carregou: %s" % PROVA_SCRIPT.CAMINHO_GALO)
		return null
	var galo: Node3D = cena.instantiate() as Node3D
	galo.rotation_degrees = Vector3(0.0, GIRO_VENDEDOR_GRAUS, 0.0)
	pai.add_child(galo)
	for malha: MeshInstance3D in _malhas(galo):
		if malha.mesh == null:
			continue
		for s: int in malha.mesh.get_surface_count():
			var material: StandardMaterial3D = PROVA_SCRIPT.criar_material(malha.get_active_material(s))
			_materiais.append(material)
			malha.set_surface_override_material(s, material)
	var caixa: AABB = _caixa(galo)
	if caixa.size.y > 0.0:
		galo.scale = Vector3.ONE * (altura / caixa.size.y)
	caixa = _caixa(galo)
	var centro: Vector3 = caixa.position + caixa.size / 2.0
	var alvo: Vector3 = pai.global_position
	galo.position += Vector3(alvo.x - centro.x, alvo.y - caixa.position.y, alvo.z - centro.z)
	return galo


static func _malhas(galo: Node3D) -> Array[MeshInstance3D]:
	var achadas: Array[MeshInstance3D] = []
	if galo is MeshInstance3D:
		achadas.append(galo as MeshInstance3D)
	for filho: Node in galo.find_children("*", "MeshInstance3D", true, false):
		achadas.append(filho as MeshInstance3D)
	return achadas


static func _caixa(galo: Node3D) -> AABB:
	var caixa: AABB = AABB()
	var primeira: bool = true
	for malha: MeshInstance3D in _malhas(galo):
		var parte: AABB = malha.global_transform * malha.get_aabb()
		caixa = parte if primeira else caixa.merge(parte)
		primeira = false
	return caixa
