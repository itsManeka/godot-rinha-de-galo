extends Panel

# Item da lista de galos (f684 T4, D8=A): so o retrato; o nome fica no PainelGalo. O toque so vira `pressed` quando o dedo
# soltou sem andar mais que LIMIAR_ARRASTE_PX; acima disso e arraste e a lista rola (`arrastou`), sem selecionar.
# Toque chega aqui como mouse emulado (`emulate_mouse_from_touch`); o evento de toque puro nao e tratado para nao contar 2x.

signal pressed
signal arrastou(relativo: Vector2)
signal selecionou(galo: Galo)

## Deslocamento em px logicos a partir do qual o gesto deixa de ser toque e passa a ser arraste.
const LIMIAR_ARRASTE_PX: float = 6.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var selecionado: Panel = $Seleciona

var galo: Galo = null
var trancado: bool = false

const CAMINHO_CADEADO: String = "res://assets/hud_luta/ic_cadeado_16.png"
const COR_TRANCADO: Color = Color(0.35, 0.35, 0.35, 1.0)

var _apertado: bool = false
var _arrastando: bool = false
var _inicio: Vector2 = Vector2.ZERO


func _ready() -> void:
	selecionado.visible = false
	pressed.connect(seleciona)
	_aplica_dados()


func set_dados(galo_: Galo) -> void:
	galo = galo_
	if is_node_ready():
		_aplica_dados()


func get_galo() -> Galo:
	return galo


## Fora desta luta (Galo obrigatorio de historia): retrato apagado, cadeado em cima, o toque nao seleciona.
func trancar() -> void:
	if trancado:
		return
	trancado = true
	($Sprite2D as Sprite2D).modulate = COR_TRANCADO
	var cadeado: TextureRect = TextureRect.new()
	cadeado.name = "Cadeado"
	cadeado.texture = load(CAMINHO_CADEADO) as Texture2D
	cadeado.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cadeado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadeado.position = Vector2(36.0, 36.0)
	add_child(cadeado)


func seleciona() -> void:
	if trancado:
		return
	set_selecionado(true)
	selecionou.emit(galo)


func set_selecionado(b: bool) -> void:
	selecionado.visible = b


func _aplica_dados() -> void:
	if galo == null:
		return
	# Icone da composicao (quadro 48x48 de `<raca>_icone_galo.png`); raca sem icone segue com o quadro de frente (32x32) da
	# folha 3x3 do jogo. Os dois ramos setam textura, grade, quadro e escala: o no e reusado entre galos.
	var icone: Texture2D = RecorteFolha.icone_composicao(galo.get_raca())
	var retrato: Texture2D = RecorteFolha.retrato_composicao(galo.get_raca()) if icone == null else null
	sprite.scale = Vector2.ONE
	if icone != null:
		sprite.texture = icone
		sprite.hframes = 1
		sprite.vframes = 1
		sprite.frame = 0
	elif retrato != null:
		# Raca com retrato 96x96 e sem icone: o retrato pela metade, antes de cair no sprite antigo
		sprite.texture = retrato
		sprite.hframes = 1
		sprite.vframes = 1
		sprite.frame = 0
		sprite.scale = Vector2(0.5, 0.5)
		return
	else:
		sprite.texture = galo.get_sprite()
		sprite.hframes = RecorteFolha.FRAMES_SHEET
		sprite.vframes = RecorteFolha.FRAMES_SHEET
		sprite.frame = RecorteFolha.INDICE_FRENTE
	sprite.scale = Vector2.ONE


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton:
		var botao: InputEventMouseButton = evento as InputEventMouseButton
		if botao.button_index != MOUSE_BUTTON_LEFT:
			return
		if botao.pressed:
			_apertado = true
			_arrastando = false
			_inicio = botao.position
		else:
			var foi_toque: bool = _apertado and not _arrastando
			_apertado = false
			_arrastando = false
			if foi_toque:
				pressed.emit()
	elif evento is InputEventMouseMotion and _apertado:
		var movimento: InputEventMouseMotion = evento as InputEventMouseMotion
		if not _arrastando and movimento.position.distance_to(_inicio) > LIMIAR_ARRASTE_PX:
			_arrastando = true
		if _arrastando:
			arrastou.emit(movimento.relative)
