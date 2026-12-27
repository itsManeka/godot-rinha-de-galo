class_name BanhoCena
extends Node

## O banho de areia no quintal: o cercadinho (arte da esteira), a etiqueta e o alvo de toque. Com um Galo descansando
## a arte troca para a que ja traz o galo deitado na areia.

signal tocado

## Centro do cercadinho no quadro da granja.
const POSICAO: Vector2 = Vector2(306.0, 232.0)
const ALVO: Rect2 = Rect2(-36.0, -26.0, 72.0, 46.0)
const ETIQUETA_Y: float = 17.0
const VAZIO: Texture2D = preload("res://assets/granja/banho_areia_vazio.png")
const DESCANSANDO: Texture2D = preload("res://assets/granja/banho_areia_descansando.png")
## Ponto do PNG (94x84) que fica em `POSICAO`.
const ANCORA: Vector2 = Vector2(47.0, 53.0)

var alvo: Button = null
var etiqueta: Label = null
var desenho: Sprite2D = null


func montar(chao: Node2D, frente: Control) -> void:
	desenho = Sprite2D.new()
	desenho.name = "BanhoDeAreia"
	desenho.texture = VAZIO
	desenho.centered = false
	desenho.offset = -ANCORA
	desenho.position = POSICAO
	chao.add_child(desenho)
	alvo = PecasUI.alvo(frente, Rect2(POSICAO + ALVO.position, ALVO.size))
	alvo.name = "Alvo_banho"
	alvo.pressed.connect(func() -> void: tocado.emit())
	etiqueta = PecasUI.rotulo(frente, "", Rect2(), HORIZONTAL_ALIGNMENT_CENTER)
	etiqueta.name = "Etiqueta_banho"
	etiqueta.add_theme_stylebox_override("normal", PecasUI.caixa_escura())


func atualizar(galos: Array[Galo]) -> void:
	var descansando: bool = galos.any(func(galo: Galo) -> bool: return galo.no_banho())
	desenho.texture = DESCANSANDO if descansando else VAZIO
	etiqueta.text = "Banho: descansando" if descansando else "Banho de areia"
	etiqueta.size = Vector2.ZERO
	etiqueta.size = etiqueta.get_combined_minimum_size()
	etiqueta.position = (POSICAO + Vector2(-etiqueta.size.x / 2.0, ETIQUETA_Y)).round()
