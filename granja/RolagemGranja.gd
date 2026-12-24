class_name RolagemGranja
extends Node

## Camera horizontal da granja: arrastar o terreno (dedo ou mouse) ou tocar as setas das bordas. Move so o `mundo`; a
## barra, os botoes e os paineis ficam parados. A seta some quando nao ha para onde ir.

const SETA: Vector2 = Vector2(40.0, 56.0)
const SETA_Y: float = 106.0
const MARGEM: float = 3.0
## Quanto o dedo anda (px logicos) antes de virar arrasto em vez de toque.
const LIMIAR: float = 6.0
## Um toque na seta anda tres colunas de lotes (quase a tela).
const PASSO: float = ArteLotes.PASSO_X * 3.0
const SEGUNDOS: float = 0.3

var mundo: Control = null
var fundo: Control = null
## Quanto a camera andou para a direita (px logicos).
var posicao: float = 0.0
## O gesto atual virou arrasto: o toque solto nao aciona o que estiver embaixo.
var arrastando: bool = false
## Falso com painel aberto ou tutorial em curso.
var ligada: bool = true
## O dedo (ou o botao do mouse) esta na tela agora.
var apertado: bool = false
var seta_esquerda: Button = null
var seta_direita: Button = null
## Altura da seta da direita (a granja com a estante das coroas a sobe para nao cobri-la).
var seta_direita_y: float = SETA_Y

var _inicio_x: float = 0.0
var _inicio_posicao: float = 0.0
var _tween: Tween = null


func montar(tela: Control, mundo_: Control, fundo_: Control) -> void:
	mundo = mundo_
	fundo = fundo_
	seta_esquerda = _seta(tela, "SetaEsquerda", -1.0)
	seta_direita = _seta(tela, "SetaDireita", 1.0)
	ajustar()


func _seta(tela: Control, nome: String, lado: float) -> Button:
	var botao: Button = PecasUI.botao(tela, "", Rect2(Vector2(0.0, SETA_Y), SETA))
	botao.name = nome
	var caixa: StyleBoxFlat = PecasUI.caixa_escura()
	caixa.set_corner_radius_all(6)
	for estado: String in ["normal", "hover", "pressed"]:
		botao.add_theme_stylebox_override(estado, caixa)
	var ponta: Polygon2D = Polygon2D.new()
	ponta.polygon = PackedVector2Array([Vector2(-7.0 * lado, -12.0), Vector2(8.0 * lado, 0.0), Vector2(-7.0 * lado, 12.0)])
	ponta.color = PecasUI.COR_DESTAQUE
	ponta.position = SETA / 2.0
	botao.add_child(ponta)
	botao.pressed.connect(func() -> void: rolar_para(posicao + PASSO * lado, true))
	return botao


## Ultima posicao: a borda direita da janela encosta no fim do mundo.
func maximo() -> float:
	return maxf(ArteLotes.MUNDO_FIM - (fundo.position.x + fundo.size.x), 0.0)


func rolar_para(destino: float, suave: bool = false) -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	var fim: float = clampf(destino, 0.0, maximo())
	if suave and is_inside_tree():
		_tween = create_tween()
		_tween.tween_method(_por, posicao, fim, SEGUNDOS).set_trans(Tween.TRANS_SINE)
	else:
		_por(fim)


func _por(valor: float) -> void:
	posicao = valor
	ajustar()


## Aplica a posicao ao mundo e encosta as setas nas bordas da janela.
func ajustar() -> void:
	posicao = clampf(posicao, 0.0, maximo())
	mundo.position.x = -roundf(posicao)
	seta_esquerda.position.x = fundo.position.x + MARGEM
	seta_direita.position.x = fundo.position.x + fundo.size.x - SETA.x - MARGEM
	seta_direita.position.y = seta_direita_y
	seta_esquerda.visible = ligada and posicao > 0.5
	seta_direita.visible = ligada and posicao < maximo() - 0.5


## Traz para a tela o trecho `[esquerda, direita]` do mundo (foco do teclado num lote fora da vista).
func mostrar(esquerda: float, direita: float) -> void:
	var vista_esquerda: float = fundo.position.x + posicao
	var vista_direita: float = vista_esquerda + fundo.size.x
	if esquerda < vista_esquerda:
		rolar_para(posicao - (vista_esquerda - esquerda))
	elif direita > vista_direita:
		rolar_para(posicao + (direita - vista_direita))


func _process(_delta: float) -> void:
	# A janela pode mudar de tamanho a qualquer momento
	ajustar()


# O toque chega tambem como mouse emulado: so o mouse e ouvido.
func _input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton:
		var botao: InputEventMouseButton = evento
		if botao.button_index != MOUSE_BUTTON_LEFT:
			return
		if botao.pressed:
			apertado = ligada
			arrastando = false
			_inicio_x = botao.position.x
			_inicio_posicao = posicao
		else:
			apertado = false
			# Depois do `pressed` do botao embaixo do dedo, que sai neste mesmo evento
			set_deferred("arrastando", false)
	elif evento is InputEventMouseMotion and apertado and ligada:
		var andou: float = (evento as InputEventMouseMotion).position.x - _inicio_x
		if not arrastando and absf(andou) > LIMIAR:
			arrastando = true
			# O botao em que o dedo desceu nao fica com o contorno de foco
			get_viewport().gui_release_focus()
		if arrastando:
			rolar_para(_inicio_posicao - andou)
