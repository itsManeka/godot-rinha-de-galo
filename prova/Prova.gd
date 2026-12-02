extends Node

## Cena da prova de rota Blender: o galo 3D (`prova/modelos/galo.glb`) sobre uma arena simples, vista de cima
## inclinada, renderizada num SubViewport de 640x360 e mostrada ampliada na janela. Cena isolada: nao usa nenhuma cena
## do jogo. O material do galo (sombreamento por pixel, textura com filtro linear e mipmap) e aplicado aqui, por
## script, sobre o `.glb` importado. Duas cameras: `Camera` (a do jogo, de cima) e `CameraClose` (3/4 de perto, para a
## imagem do gate). O galo e escalado para ~150 px de altura na camera do jogo.

const CAMINHO_GALO: String = "res://prova/modelos/galo.glb"
const MUNDO_TAMANHO: Vector2i = Vector2i(640, 360)
const CAMERA_POSICAO: Vector3 = Vector3(0.0, 4.4, 3.6)
const CAMERA_INCLINACAO_GRAUS: float = -50.0
const CLOSE_DISTANCIA: float = 3.2
const CLOSE_FOV_GRAUS: float = 62.0
const CLOSE_ELEVACAO_GRAUS: float = -20.0
const CLOSE_GIRO_GRAUS: float = 40.0
const LUZ_ROTACAO_GRAUS: Vector3 = Vector3(-55.0, -35.0, 0.0)
const ALTURA_GALO: float = 1.87
const GIRO_GALO_GRAUS: float = 90.0

# Modos do toque de debug da prova, na ordem do ciclo (cada toque avanca um; do ultimo volta ao primeiro)
enum Modo { JOGO_PARADO, JOGO_ANDAR, JOGO_GOLPE, CLOSE_ANDAR, CLOSE_GOLPE }

const CICLO: Array[int] = [Modo.JOGO_PARADO, Modo.JOGO_ANDAR, Modo.JOGO_GOLPE, Modo.CLOSE_ANDAR, Modo.CLOSE_GOLPE]
const MODO_TEXTOS: Array[String] = ["jogo parado", "jogo + andar", "jogo + golpe", "close + andar", "close + golpe"]
# Clip do `.glb` de cada modo ("" = sem animacao)
const MODO_CLIPS: Array[String] = ["", "andar", "golpe", "andar", "golpe"]
const MODO_CLOSE: Array[bool] = [false, false, false, true, true]

var galo: Node3D = null
var overlay_fps: FpsOverlay = null
var modo: int = Modo.JOGO_PARADO

@onready var _mundo: SubViewport = $Mundo
@onready var _camera: Camera3D = $Mundo/Camera
@onready var _camera_close: Camera3D = $Mundo/CameraClose
@onready var _luz: DirectionalLight3D = $Mundo/Luz
@onready var _ponto_galo: Node3D = $Mundo/PontoGalo
@onready var _tela: TextureRect = $Tela


func _ready() -> void:
	_mundo.size = MUNDO_TAMANHO
	_camera.position = CAMERA_POSICAO
	_camera.rotation_degrees = Vector3(CAMERA_INCLINACAO_GRAUS, 0.0, 0.0)
	_luz.rotation_degrees = LUZ_ROTACAO_GRAUS
	_montar_galo()
	_repetir_clips()
	_montar_camera_close()
	_montar_tela()
	_montar_overlay_fps()
	# Ponte do smoke: sem uma fase publicada, `fps.*` nunca chega a `window.__GAME_STATE__`
	GameState.publicar(PonteEstado.FASE_PROVA)
	_aplicar_modo()


## Controle de debug da prova (nao e a camada de toque do jogo): um toque, ou clique de mouse real, avanca o modo.
## O mouse emulado a partir do toque e ignorado, senao cada toque avancaria dois modos.
func _input(evento: InputEvent) -> void:
	var avancar: bool = false
	if evento is InputEventScreenTouch:
		avancar = (evento as InputEventScreenTouch).pressed
	elif evento is InputEventMouseButton:
		var clique: InputEventMouseButton = evento as InputEventMouseButton
		avancar = (
			clique.pressed and clique.button_index == MOUSE_BUTTON_LEFT and clique.device != InputEvent.DEVICE_ID_EMULATION
		)
	if avancar:
		modo = proximo_modo(modo)
		_aplicar_modo()


## Proximo modo do ciclo; do ultimo (ou de valor fora do ciclo) volta ao primeiro.
static func proximo_modo(atual: int) -> int:
	var indice: int = CICLO.find(atual)
	if indice < 0 or indice >= CICLO.size() - 1:
		return CICLO[0]
	return CICLO[indice + 1]


## Aplica o modo atual: camera (jogo ou close), clip do galo (parado = sem clip) e texto do overlay.
func _aplicar_modo() -> void:
	var indice: int = maxi(CICLO.find(modo), 0)
	if MODO_CLOSE[indice]:
		_camera_close.make_current()
	else:
		_camera.make_current()
	var reprodutor_galo: AnimationPlayer = reprodutor()
	if reprodutor_galo != null:
		var clip: String = MODO_CLIPS[indice]
		if clip != "" and reprodutor_galo.has_animation(clip):
			reprodutor_galo.play(clip)
		else:
			reprodutor_galo.stop()
	if overlay_fps != null:
		overlay_fps.definir_modo(MODO_TEXTOS[indice])


## Em memoria (o `.glb` nao muda): os clips dos modos repetem, para o dono medir FPS sem o clip acabar.
func _repetir_clips() -> void:
	var reprodutor_galo: AnimationPlayer = reprodutor()
	if reprodutor_galo == null:
		return
	for clip: String in MODO_CLIPS:
		if clip != "" and reprodutor_galo.has_animation(clip):
			reprodutor_galo.get_animation(clip).loop_mode = Animation.LOOP_LINEAR


## Overlay de FPS: so em build debug (release nunca instancia).
func _montar_overlay_fps() -> void:
	overlay_fps = FpsOverlay.montar_em(self, OS.is_debug_build())


## Copia o material importado do `.glb` (textura embutida) e fixa sombreamento por pixel e filtro linear com mipmap.
static func criar_material(base: Material) -> StandardMaterial3D:
	var material: StandardMaterial3D = null
	if base is StandardMaterial3D:
		material = (base as StandardMaterial3D).duplicate() as StandardMaterial3D
	else:
		material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return material


## Materiais em uso nas superficies do galo.
func materiais_do_galo() -> Array[BaseMaterial3D]:
	var achados: Array[BaseMaterial3D] = []
	for malha: MeshInstance3D in _malhas():
		if malha.mesh == null:
			continue
		for s: int in malha.mesh.get_surface_count():
			var material: BaseMaterial3D = malha.get_active_material(s) as BaseMaterial3D
			if material != null:
				achados.append(material)
	return achados


## Quadro atual do mundo 3D (640x360), antes da ampliacao.
func imagem_mundo() -> Image:
	return _mundo.get_texture().get_image()


## AnimationPlayer que o Godot cria ao importar as animacoes do `.glb` (`andar`, `golpe`); null sem galo ou sem clips.
func reprodutor() -> AnimationPlayer:
	if galo == null:
		return null
	var achados: Array[Node] = galo.find_children("*", "AnimationPlayer", true, false)
	if achados.is_empty():
		return null
	return achados[0] as AnimationPlayer


## Centro da caixa do galo, em coordenadas do mundo.
func centro_do_galo() -> Vector3:
	var caixa: AABB = _caixa_do_galo()
	return caixa.position + caixa.size / 2.0


## Altura do galo em pixels do mundo 640x360 vista pela camera do jogo (8 cantos da caixa projetados).
func altura_projetada_px() -> float:
	var caixa: AABB = _caixa_do_galo()
	var menor: float = INF
	var maior: float = -INF
	for i: int in 8:
		var y: float = _camera.unproject_position(caixa.get_endpoint(i)).y
		menor = minf(menor, y)
		maior = maxf(maior, y)
	return maior - menor


## Os 8 cantos da caixa do galo projetados em pixels do mundo pela camera dada.
func cantos_na_camera(camera: Camera3D) -> Array[Vector2]:
	var caixa: AABB = _caixa_do_galo()
	var cantos: Array[Vector2] = []
	for i: int in 8:
		cantos.append(camera.unproject_position(caixa.get_endpoint(i)))
	return cantos


## Camera 3/4 de perto, de cima para baixo (elevacao negativa), mirando o centro do galo.
func _montar_camera_close() -> void:
	var centro: Vector3 = centro_do_galo()
	var elevacao: float = deg_to_rad(-CLOSE_ELEVACAO_GRAUS)
	var giro: float = deg_to_rad(CLOSE_GIRO_GRAUS)
	var direcao: Vector3 = Vector3(sin(giro) * cos(elevacao), sin(elevacao), cos(giro) * cos(elevacao))
	_camera_close.fov = CLOSE_FOV_GRAUS
	_camera_close.look_at_from_position(centro + direcao * CLOSE_DISTANCIA, centro)


func _montar_tela() -> void:
	_tela.texture = _mundo.get_texture()
	_tela.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tela.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tela.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED


func _montar_galo() -> void:
	var cena: PackedScene = load(CAMINHO_GALO) as PackedScene
	if cena == null:
		push_error("galo.glb nao carregou: %s" % CAMINHO_GALO)
		return
	galo = cena.instantiate() as Node3D
	galo.rotation_degrees = Vector3(0.0, GIRO_GALO_GRAUS, 0.0)
	_ponto_galo.add_child(galo)
	for malha: MeshInstance3D in _malhas():
		if malha.mesh == null:
			continue
		for s: int in malha.mesh.get_surface_count():
			malha.set_surface_override_material(s, criar_material(malha.get_active_material(s)))
	var caixa: AABB = _caixa_do_galo()
	if caixa.size.y > 0.0:
		galo.scale = Vector3.ONE * (ALTURA_GALO / caixa.size.y)
	# apoia o galo no centro da arena: base no ponto, centro horizontal sobre o ponto
	caixa = _caixa_do_galo()
	var centro: Vector3 = caixa.position + caixa.size / 2.0
	var alvo: Vector3 = _ponto_galo.global_position
	galo.position += Vector3(alvo.x - centro.x, alvo.y - caixa.position.y, alvo.z - centro.z)


func _malhas() -> Array[MeshInstance3D]:
	var achadas: Array[MeshInstance3D] = []
	if galo == null:
		return achadas
	if galo is MeshInstance3D:
		achadas.append(galo as MeshInstance3D)
	for filho: Node in galo.find_children("*", "MeshInstance3D", true, false):
		achadas.append(filho as MeshInstance3D)
	return achadas


func _caixa_do_galo() -> AABB:
	var caixa: AABB = AABB()
	var primeira: bool = true
	for malha: MeshInstance3D in _malhas():
		var parte: AABB = malha.global_transform * malha.get_aabb()
		if primeira:
			caixa = parte
			primeira = false
		else:
			caixa = caixa.merge(parte)
	return caixa
