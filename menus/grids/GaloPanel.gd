extends Panel

# Item da lista de galos (f684 T4, D8=A): so o retrato; o nome fica no PainelGalo. O toque so vira `pressed` quando o dedo
# soltou sem andar mais que LIMIAR_ARRASTE_PX; acima disso e arraste e a lista rola (`arrastou`), sem selecionar.
# Toque chega aqui como mouse emulado (`emulate_mouse_from_touch`); o evento de toque puro nao e tratado para nao contar 2x.

signal pressed
signal arrastou(relativo: Vector2)
signal selecionou(galo: Galo)

## Deslocamento em px logicos a partir do qual o gesto deixa de ser toque e passa a ser arraste.
const LIMIAR_ARRASTE_PX: float = 6.0

const PASTA_ICONES: String = "res://assets/composicao/icones/"

@onready var sprite: Sprite2D = $Sprite2D
@onready var selecionado: Panel = $Seleciona

var galo: Galo = null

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


func seleciona() -> void:
	set_selecionado(true)
	selecionou.emit(galo)


func set_selecionado(b: bool) -> void:
	selecionado.visible = b


func _aplica_dados() -> void:
	if galo == null:
		return
	# Icone 48 da composicao (`<raca>_icone_galo.png`); raca sem icone segue com o quadro de frente do sprite do jogo.
	var slug: String = galo.get_raca().to_lower().replace(" ", "_")
	var caminho: String = "%s%s_icone_galo.png" % [PASTA_ICONES, slug]
	if ResourceLoader.exists(caminho):
		sprite.texture = load(caminho) as Texture2D
		sprite.hframes = 1
		sprite.vframes = 1
		sprite.frame = 0
		sprite.scale = Vector2.ONE
	else:
		sprite.texture = galo.get_sprite()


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
