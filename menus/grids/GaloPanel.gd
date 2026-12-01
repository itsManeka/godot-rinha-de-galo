extends Panel

signal selecionou(galo: Galo)

@onready var sprite: Sprite2D = $Sprite2D
@onready var label_nome: Label = $Nome
@onready var selecionado: Panel = $Seleciona

var galo : Galo = null
var setou_dados: bool = false

func _ready() -> void:
	selecionado.visible = false

func set_dados(galo_ : Galo) -> void:
	galo = galo_

func _process(_delta: float) -> void:
	if !setou_dados:
		if galo:
			setou_dados = true
			sprite.texture = galo.get_sprite()
			label_nome.text = galo.get_raca()

func get_galo() -> Galo:
	return galo

func _on_TouchScreenButton_pressed() -> void:
	seleciona()

func seleciona() -> void:
	set_selecionado(true)

	emit_signal("selecionou", galo)

func set_selecionado(b: bool) -> void:
	selecionado.visible = b
