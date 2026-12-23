class_name LotesCena
extends Node

## Os doze lotes desenhados na granja: o desenho do estado (chao abaixo de todos, capim em pe no `y_sort` do quintal),
## o galo escalado trabalhando, a barra com o tempo que falta, a plaquinha de fama dos trancados e o alvo de toque.
## So mostra: quem decide e `LotesRegras`, quem reage ao toque e a `Granja`.

signal lote_tocado(id: String)

const ESCURO: Color = Color(0.42, 0.42, 0.5)
const BARRA: Vector2 = Vector2(58.0, 16.0)
const BARRA_Y: float = 28.0
const PAUSA_DO_GALO: float = 0.9

## Por id: {chao, pe: Node2D, sprite_chao, sprite_pe: Sprite2D, alvo: Button, placa: Label, barra: Panel,
## tempo: Label, cheio: ColorRect, aviso: Label, galo: GaloVisual, raca, estado: String, relogio: float}.
var vistas: Dictionary = {}

var _quintal: Node2D = null


## `chao` fica abaixo do `quintal`; alvos e textos vao no `frente` (acima dele).
func montar(chao: Node2D, quintal: Node2D, frente: Control) -> void:
	_quintal = quintal
	for def: Dictionary in LotesRegras.LOTES:
		var id: String = str(def["id"])
		var centro: Vector2 = ArteLotes.centro(id)
		var sprite_chao: Sprite2D = _sprite()
		chao.add_child(sprite_chao)
		var pe: Node2D = Node2D.new()
		pe.name = "Lote_" + id
		pe.position = centro + Vector2(0.0, ArteLotes.BASE_DO_CAPIM)
		quintal.add_child(pe)
		var sprite_pe: Sprite2D = _sprite()
		pe.add_child(sprite_pe)
		var alvo: Button = PecasUI.alvo(frente, Rect2(centro + ArteLotes.ALVO_DESLOCAMENTO, ArteLotes.ALVO))
		alvo.name = "Alvo_" + id
		alvo.pressed.connect(func() -> void: lote_tocado.emit(id))
		vistas[id] = {
			"sprite_chao": sprite_chao, "sprite_pe": sprite_pe, "alvo": alvo, "galo": null, "raca": "", "estado": "",
			"relogio": 0.0,
		}
	# Textos por cima de todos os alvos
	for def: Dictionary in LotesRegras.LOTES:
		_monta_textos(frente, str(def["id"]))


func _sprite() -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sprite


func _monta_textos(frente: Control, id: String) -> void:
	var centro: Vector2 = ArteLotes.centro(id)
	var placa: Label = PecasUI.rotulo(frente, "", Rect2(), HORIZONTAL_ALIGNMENT_CENTER)
	placa.name = "Placa_" + id
	placa.add_theme_stylebox_override("normal", PecasUI.caixa_escura())
	var cadeado: TextureRect = PecasUI.icone(placa, "cadeado", Vector2(4.0, 2.0))
	cadeado.name = "Cadeado"
	var barra: Panel = PecasUI.faixa(frente, Rect2(centro + Vector2(-BARRA.x / 2.0, BARRA_Y), BARRA))
	barra.name = "Barra_" + id
	var tempo: Label = PecasUI.rotulo(barra, "", Rect2(0.0, -1.0, BARRA.x, 13.0), HORIZONTAL_ALIGNMENT_CENTER)
	var trilho: ColorRect = ColorRect.new()
	trilho.color = PecasUI.COR_CONTORNO
	trilho.position = Vector2(4.0, BARRA.y - 4.0)
	trilho.size = Vector2(BARRA.x - 8.0, 3.0)
	trilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.add_child(trilho)
	var cheio: ColorRect = ColorRect.new()
	cheio.color = PecasUI.COR_DESTAQUE
	cheio.position = trilho.position
	cheio.size = Vector2(0.0, 3.0)
	cheio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.add_child(cheio)
	var aviso: Label = PecasUI.rotulo(frente, "Recolher!", Rect2(), HORIZONTAL_ALIGNMENT_CENTER)
	aviso.name = "Aviso_" + id
	aviso.add_theme_stylebox_override("normal", PecasUI.caixa_escura())
	aviso.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)
	aviso.size = aviso.get_combined_minimum_size()
	aviso.position = (centro + Vector2(-aviso.size.x / 2.0, 24.0)).round()
	var vista: Dictionary = vistas[id]
	vista["placa"] = placa
	vista["barra"] = barra
	vista["tempo"] = tempo
	vista["cheio"] = cheio
	vista["aviso"] = aviso


## Sprite visivel do lote (o do chao ou o do capim em pe).
func sprite_de(id: String) -> Sprite2D:
	var vista: Dictionary = vistas[id]
	var pe: Sprite2D = vista["sprite_pe"]
	return pe if pe.visible else vista["sprite_chao"] as Sprite2D


## Redesenha os lotes. `lotes` ja normalizado em `agora`; `galos` e o plantel.
func atualizar(lotes: Dictionary, fama: int, agora: int, galos: Array[Galo]) -> void:
	for id: String in vistas:
		var vista: Dictionary = vistas[id]
		var entrada: Dictionary = lotes.get(id, LotesRegras.entrada_vazia())
		var estado: String = str(entrada.get("estado", LotesRegras.ESTADO_MATO))
		var livre: bool = LotesRegras.desbloqueado(id, fama)
		if not livre:
			estado = LotesRegras.ESTADO_MATO
		vista["estado"] = estado
		_desenhar(vista, id, estado, livre)
		var galo: Galo = null
		if estado == LotesRegras.ESTADO_ROCANDO or estado == LotesRegras.ESTADO_CISCANDO:
			galo = _galo_de(galos, str(entrada.get("galo", "")))
		_escalar(vista, id, estado, galo)
		_barra(vista, id, entrada, galo, agora)
		(vista["aviso"] as Label).visible = estado == LotesRegras.ESTADO_ACHADO


func _desenhar(vista: Dictionary, id: String, estado: String, livre: bool) -> void:
	var nome: String = ArteLotes.DESENHOS[estado]
	var em_pe: bool = ArteLotes.em_pe(estado)
	var chao: Sprite2D = vista["sprite_chao"]
	var pe: Sprite2D = vista["sprite_pe"]
	var sprite: Sprite2D = pe if em_pe else chao
	chao.visible = not em_pe
	pe.visible = em_pe
	sprite.texture = ArteLotes.textura(nome)
	sprite.position = -(ArteLotes.ANCORAS[nome] as Vector2)
	if em_pe:
		sprite.position.y -= ArteLotes.BASE_DO_CAPIM
	else:
		sprite.position += ArteLotes.centro(id)
	sprite.modulate = Color.WHITE if livre else ESCURO
	var placa: Label = vista["placa"]
	placa.visible = not livre
	if not livre:
		# Os espacos a esquerda abrem lugar para o cadeado
		placa.text = "    Fama %d" % LotesRegras.fama_exigida(id)
		placa.size = Vector2.ZERO
		placa.size = placa.get_combined_minimum_size()
		placa.position = (ArteLotes.centro(id) - placa.size / 2.0).round()


func _galo_de(galos: Array[Galo], raca: String) -> Galo:
	for galo: Galo in galos:
		if galo.get_raca() == raca:
			return galo
	return null


func _escalar(vista: Dictionary, id: String, estado: String, galo: Galo) -> void:
	var raca: String = galo.get_raca() if galo != null else ""
	var visual: GaloVisual = vista["galo"]
	if raca != str(vista["raca"]) and visual != null:
		_quintal.remove_child(visual)
		visual.queue_free()
		visual = null
	vista["raca"] = raca
	if galo != null and visual == null:
		visual = GaloVisual.new()
		visual.name = "GaloDo_" + id
		visual.configurar(galo)
		visual.tamanho = clampf(galo.tamanho * Quintal.ESCALA_DO_PORTE, Quintal.PORTE_MINIMO, Quintal.PORTE_MAXIMO)
		_quintal.add_child(visual)
		# De lado, virado para o trabalho
		visual.girar(GaloVisual.yaw_do_angulo(0.5))
	vista["galo"] = visual
	if visual != null:
		visual.position = ArteLotes.centro(id) + (ArteLotes.PE_DO_GALO[estado] as Vector2)
		if visual.sprite != null:
			visual.sprite.position = (-visual.apoio()).round()


func _barra(vista: Dictionary, id: String, entrada: Dictionary, galo: Galo, agora: int) -> void:
	var barra: Panel = vista["barra"]
	barra.visible = galo != null
	if galo == null:
		return
	var restam: int = maxi(int(entrada.get("fim", 0)) - agora, 0)
	(vista["tempo"] as Label).text = ArteLotes.texto_do_tempo(restam)
	var total: int = duracao(id, str(entrada["estado"]), galo.familia)
	(vista["cheio"] as ColorRect).size.x = roundf((BARRA.x - 8.0) * progresso(restam, total))


## Duracao total da tarefa do lote (a barra mede o quanto dela ja passou).
static func duracao(id: String, estado: String, familia: String) -> int:
	var distancia: int = int(LotesRegras.definicao(id)["distancia"])
	if estado == LotesRegras.ESTADO_ROCANDO:
		return LotesRegras.segundos_rocar(distancia, familia)
	return LotesRegras.segundos_ciscar(distancia, familia)


static func progresso(restam: int, total: int) -> float:
	return clampf(1.0 - float(restam) / float(maxi(total, 1)), 0.0, 1.0)


## Racas escaladas em algum lote (somem do passeio do quintal).
func escalados() -> PackedStringArray:
	var racas: PackedStringArray = []
	for id: String in vistas:
		if str(vistas[id]["raca"]) != "":
			racas.append(str(vistas[id]["raca"]))
	return racas


# O galo do lote cisca, para um instante e cisca de novo.
func _process(delta: float) -> void:
	for id: String in vistas:
		var vista: Dictionary = vistas[id]
		var visual: GaloVisual = vista["galo"]
		if visual == null:
			continue
		vista["relogio"] = float(vista["relogio"]) - delta
		if float(vista["relogio"]) <= 0.0:
			var ciscando: bool = visual.clipe_atual == Quintal.CLIPE_CISCAR
			visual.tocar(Quintal.CLIPE_PARADO if ciscando else Quintal.CLIPE_CISCAR)
			vista["relogio"] = PAUSA_DO_GALO if ciscando else maxf(visual.duracao(Quintal.CLIPE_CISCAR), 0.5)
			visual.avancar(0.0)
		elif visual.clipe_atual == Quintal.CLIPE_CISCAR:
			visual.avancar(delta)
