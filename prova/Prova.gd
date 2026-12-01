class_name Prova
extends Node2D

# Cena da prova 3D pixelado (f678): o galo 3D e desenhado num SubViewport pequeno e exibido em escala inteira com filtro
# Nearest, ao lado do sprite 2D atual no mesmo quadro logico. A resolucao interna tem uma constante so (RESOLUCAO); o
# LEIAME e o teste leem esta mesma constante.

const RESOLUCAO: Vector2i = Vector2i(320, 180)
const QUADRO: Vector2i = Vector2i(320, 180)
const TAMANHO_ORTOGRAFICO: float = 2.2
const GALO_X: float = -0.98
const GALO_GIRO_GRAUS: float = 30.0

@export var parametros: ParametrosGalo = preload("res://prova/racas/galo_comum.tres")

@onready var _mundo: SubViewport = $Mundo3D
@onready var _quadro: TextureRect = $Quadro3D


# Maior escala inteira (>= 1) com que o viewport cabe no quadro; a prova usa x1 (320x180 em 320x180).
static func escala_inteira(resolucao: Vector2i, quadro: Vector2i) -> int:
	return maxi(1, mini(quadro.x / resolucao.x, quadro.y / resolucao.y))


static func texto_resolucao() -> String:
	return "%dx%d" % [RESOLUCAO.x, RESOLUCAO.y]


func _ready() -> void:
	_mundo.size = RESOLUCAO
	var escala: int = escala_inteira(RESOLUCAO, QUADRO)
	_quadro.size = Vector2(RESOLUCAO * escala)
	_quadro.texture = _mundo.get_texture()
	_montar_mundo()


func _montar_mundo() -> void:
	var galo: Node3D = MontadorGalo.montar(parametros)
	galo.position = Vector3(GALO_X, 0.0, 0.0)
	galo.rotation_degrees = Vector3(0.0, GALO_GIRO_GRAUS, 0.0)
	_mundo.add_child(galo)

	var camera: Camera3D = Camera3D.new()
	camera.name = "Camera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = TAMANHO_ORTOGRAFICO
	camera.position = Vector3(0.0, 0.8, 5.0)
	_mundo.add_child(camera)

	var luz: DirectionalLight3D = DirectionalLight3D.new()
	luz.name = "Luz"
	luz.rotation_degrees = Vector3(-45.0, -30.0, 0.0)
	_mundo.add_child(luz)
