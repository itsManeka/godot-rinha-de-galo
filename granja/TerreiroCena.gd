class_name TerreiroCena
extends Node

## O terreiro desenhado na granja (arte da esteira: `terreiro_vazio` e, com galo em treino, `terreiro_treinando`), a
## etiqueta e o alvo de toque; o primeiro Galo em treino aparece bicando no circulo.

signal tocado

const POSICAO: Vector2 = Vector2(404.0, 92.0)
## Pixel do PNG (96x90) no centro do circulo, como em `assets/granja/manifesto.json`.
const ANCORA: Vector2 = Vector2(48.0, 52.0)
const ARTE_VAZIO: String = "terreiro_vazio"
const ARTE_TREINANDO: String = "terreiro_treinando"
const ALVO: Rect2 = Rect2(-48.0, -44.0, 96.0, 76.0)
## Na frente e a direita do boneco de palha, virado para ele.
const GALO_POSICAO: Vector2 = Vector2(14.0, 20.0)
const ETIQUETA_Y: float = 30.0
const PAUSA_DO_GALO: float = 0.5

var alvo: Button = null
var etiqueta: Label = null
var galo_visual: GaloVisual = null
var sprite: Sprite2D = null

var _quintal: Node2D = null
var _galo: Galo = null
var _relogio: float = 0.0


func montar(chao: Node2D, quintal: Node2D, frente: Control) -> void:
	_quintal = quintal
	sprite = Sprite2D.new()
	sprite.name = "Terreiro"
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture = ArteLotes.textura(ARTE_VAZIO)
	sprite.position = POSICAO - ANCORA
	chao.add_child(sprite)
	alvo = PecasUI.alvo(frente, Rect2(POSICAO + ALVO.position, ALVO.size))
	alvo.name = "Alvo_terreiro"
	alvo.pressed.connect(func() -> void: tocado.emit())
	etiqueta = PecasUI.rotulo(frente, "", Rect2(), HORIZONTAL_ALIGNMENT_CENTER)
	etiqueta.name = "Etiqueta_terreiro"
	etiqueta.add_theme_stylebox_override("normal", PecasUI.caixa_escura())


## Texto da etiqueta: o tempo do treino que acaba primeiro, se ha.
static func texto(galos: Array[Galo], agora: int) -> String:
	var menor: int = 0
	for galo: Galo in galos:
		if Treino.treinando(galo, agora):
			var restam: int = Treino.restam(galo, agora)
			menor = restam if menor == 0 else mini(menor, restam)
	return "Terreiro" if menor == 0 else "Terreiro: %s" % ArteLotes.texto_do_tempo(menor)


## Chaves (`LotesRegras.chaves`) dos galos em treino: somem do passeio do quintal.
static func em_treino(galos: Array[Galo], agora: int) -> PackedStringArray:
	var chaves: PackedStringArray = LotesRegras.chaves(galos)
	var fora: PackedStringArray = []
	for i: int in galos.size():
		if Treino.treinando(galos[i], agora):
			fora.append(chaves[i])
	return fora


func atualizar(galos: Array[Galo], agora: int) -> void:
	etiqueta.text = texto(galos, agora)
	etiqueta.size = Vector2.ZERO
	etiqueta.size = etiqueta.get_combined_minimum_size()
	etiqueta.position = (POSICAO + Vector2(-etiqueta.size.x / 2.0, ETIQUETA_Y)).round()
	var treinando: Galo = null
	for galo: Galo in galos:
		if Treino.treinando(galo, agora):
			treinando = galo
			break
	sprite.texture = ArteLotes.textura(ARTE_VAZIO if treinando == null else ARTE_TREINANDO)
	if treinando == _galo:
		return
	_galo = treinando
	if galo_visual != null:
		_quintal.remove_child(galo_visual)
		galo_visual.queue_free()
		galo_visual = null
	if treinando == null:
		return
	galo_visual = GaloVisual.new()
	galo_visual.name = "GaloNoTerreiro"
	galo_visual.configurar(treinando)
	galo_visual.tamanho = clampf(treinando.tamanho * Quintal.ESCALA_DO_PORTE, Quintal.PORTE_MINIMO, Quintal.PORTE_MAXIMO)
	_quintal.add_child(galo_visual)
	galo_visual.girar(GaloVisual.yaw_do_angulo(PI))
	galo_visual.position = POSICAO + GALO_POSICAO
	if galo_visual.sprite != null:
		galo_visual.sprite.position = (-galo_visual.apoio()).round()


# Bica o saco, respira e bica de novo.
func _process(delta: float) -> void:
	if galo_visual == null:
		return
	_relogio -= delta
	if _relogio <= 0.0:
		var bicando: bool = galo_visual.clipe_atual == Quintal.CLIPE_CISCAR
		galo_visual.tocar(Quintal.CLIPE_PARADO if bicando else Quintal.CLIPE_CISCAR)
		_relogio = PAUSA_DO_GALO if bicando else maxf(galo_visual.duracao(Quintal.CLIPE_CISCAR), 0.5)
		galo_visual.avancar(0.0)
	elif galo_visual.clipe_atual == Quintal.CLIPE_CISCAR:
		galo_visual.avancar(delta)
