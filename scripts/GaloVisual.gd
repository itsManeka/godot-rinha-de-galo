class_name GaloVisual
extends Node2D

# Galo da luta como Sprite2D do kit esteira3d (f685 T5): um QuadroLinhas mostrado na tela logica.
# Porte = resolucao do quadro (96 * tamanho) e px = 20 * tamanho, nunca scale do no: o filtro Nearest deixaria
# pixel de tamanho desigual. Yaw continuo (girar), sem passo de 45 graus; o no nunca gira (rotation = 0).
# Sem GPU (DisplayServer "headless") o quadro nao e montado; os numeros e a posicao seguem valendo.
# Nao consome RNG algum. Quem dirige o tempo e a cena: tocar() e avancar(dt).
# Uso: GaloVisual.new(), configurar(galo), add_child(...), posicionar(ponto_plano).

const QUADRO_BASE: int = 96
const PX_BASE: float = 20.0
const CENTRO_MODELO: Vector3 = Vector3(0.0, 1.2, 0.0)
const CLIPES_EM_LACO: PackedStringArray = ["idle", "walk", "dizzy"]
const YAW_INICIAL_GRAUS: float = 90.0
## Giro (graus) minimo desde o ultimo render para renderizar de novo dentro do mesmo quadro do clipe (< 1 px no porte 1).
const YAW_MIN_RENDER: float = 0.5
## Clipe da vitoria: o galo gira em direcao a camera (yaw 0) e volta ao yaw do jogo no ultimo quadro.
const CLIPE_VITORIA: String = "powerup"
## Giro (graus) por quadro do `powerup`, absoluto por quadro (nunca somado ao anterior): o yaw enviado ao kit e
## `move_toward(_yaw, 0, GIRO_VITORIA[indice])`. O ultimo quadro (0.0) devolve o yaw do jogo.
const GIRO_VITORIA: Array[float] = [43.0, 57.3, 63.0, 65.9, 65.9, 57.3, 45.8, 0.0]

## Caminho (res://) do .glb da raca (Galo.modelo).
@export var modelo: String = ""
## Porte da raca (Galo.tamanho): muda a resolucao do quadro, nao a escala.
@export var tamanho: float = 1.0
## `Galo.deslocamento_sprite`: px (porte 1) que o desenho recua na direcao em que o galo olha.
var deslocamento: float = 0.0
## Remontagem (truque do chefe): o quadro antigo so e liberado depois do desenho. Liberado no quadro em que nasceu, o
## renderer acusa `Parameter "material" is null`. Headless nao emite `frame_post_draw`: libera na troca.
var adiar_descarte: bool = DisplayServer.get_name() != "headless"

var quadro: QuadroLinhas = null
var sprite: Sprite2D = null
var lado_quadro: int = QUADRO_BASE
var px_por_unidade: float = PX_BASE
var sem_gpu: bool = false
var clipe_atual: String = ""
var tempo_clipe: float = 0.0
var _duracao: float = 1.0
## `frame_ms` do clipe atual, lido do sidecar no tocar (nao a cada quadro de jogo).
var _frame_ms: Array = []
var _yaw: float = YAW_INICIAL_GRAUS
var _viewports: Array[SubViewport] = []
var _ultimo_render: Dictionary = {}
var _tremor_px: float = 0.0
var _tremor_total: float = 0.001
var _tremor_resto: float = 0.0


static func lado_do_quadro(porte: float) -> int:
	return roundi(QUADRO_BASE * porte)


static func px_do_quadro(porte: float) -> float:
	return PX_BASE * porte


## Yaw do kit (graus, faixa -180..180) para o angulo `angulo_rad` do plano (0 = olhando +x = yaw 90; sul = yaw 0, de
## frente para a camera). Mesma conta do Jogador e do Inimigo.
static func yaw_do_angulo(angulo_rad: float) -> float:
	return wrapf(YAW_INICIAL_GRAUS - rad_to_deg(angulo_rad), -180.0, 180.0)


## Fator de tempo do clipe `attack`: o kit e esticado/encolhido para caber na `janela` (s) do relogio do jogo.
static func escala_tempo_ataque(duracao_clipe: float, janela: float) -> float:
	if duracao_clipe <= 0.0:
		return 1.0
	return duracao_clipe / janela


## Define raca (modelo e porte). Antes do add_child o quadro monta no _ready; depois, remonta na hora.
func configurar(galo: Galo) -> void:
	modelo = galo.modelo
	tamanho = galo.tamanho
	deslocamento = galo.deslocamento_sprite
	if is_node_ready():
		_montar()


func _ready() -> void:
	_montar()


## Troca o modelo no meio da luta (truque do chefe), mantendo clipe, tempo e giro.
func trocar_modelo(caminho: String) -> void:
	if caminho == modelo:
		return
	var clipe: String = clipe_atual
	var tempo: float = tempo_clipe
	var yaw: float = _yaw
	var posicao: Vector2 = position
	modelo = caminho
	_montar()
	position = posicao
	if quadro != null:
		tocar(clipe if clipe != "" else "idle")
		avancar(tempo)
		girar(yaw)


func _montar() -> void:
	if sprite != null:
		sprite.queue_free()
		sprite = null
	if quadro != null:
		_descartar_quadro(quadro)
		quadro = null
	clipe_atual = ""
	tempo_clipe = 0.0
	_frame_ms = []
	lado_quadro = lado_do_quadro(tamanho)
	px_por_unidade = px_do_quadro(tamanho)
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
	add_child(sprite)
	sem_gpu = DisplayServer.get_name() == "headless"
	if sem_gpu:
		return
	var novo: QuadroLinhas = QuadroLinhas.new()
	add_child(novo)
	novo.montar(Vector2i(lado_quadro, lado_quadro))
	if not novo.carregar(modelo, px_por_unidade):
		push_error("GaloVisual: nao carregou %s" % modelo)
		novo.queue_free()
		return
	novo.girar(YAW_INICIAL_GRAUS)
	novo.apontar(CENTRO_MODELO, ProjecaoChao.ANGULO_CAMERA_GRAUS)
	novo.luz_do_estilo()
	novo.sombra_de_contato()
	quadro = novo
	sprite.texture = novo.textura()
	_coletar_viewports()
	tocar("idle")
	avancar(0.0)


## A conexao e por objeto (duas trocas no mesmo quadro nao colidem) e some sozinha se o no for liberado junto com o pai.
func _descartar_quadro(velho: QuadroLinhas) -> void:
	if adiar_descarte:
		RenderingServer.frame_post_draw.connect(velho.queue_free, CONNECT_ONE_SHOT)
	else:
		velho.queue_free()


## Troca o quadro (teste com espiao). Libera o anterior; o novo entra como filho se ainda nao tiver pai.
func injetar_quadro(novo: QuadroLinhas) -> void:
	if quadro != null and quadro != novo:
		quadro.queue_free()
	quadro = novo
	if sprite != null:
		sprite.texture = null
	if novo.get_parent() == null:
		add_child(novo)
	clipe_atual = ""
	tempo_clipe = 0.0
	_frame_ms = []
	_coletar_viewports()


## Duracao (s) do clipe; 0 sem quadro (headless) ou clipe ausente.
func duracao(clipe: String) -> float:
	if quadro == null or quadro.cor == null:
		return 0.0
	return quadro.cor.duracao(clipe)


## Troca o clipe (reinicia do quadro 0). Mesmo clipe = no-op.
func tocar(clipe: String) -> void:
	if clipe == clipe_atual or quadro == null:
		return
	clipe_atual = clipe
	tempo_clipe = 0.0
	_frame_ms = _ler_frame_ms(clipe)
	_duracao = duracao(clipe)
	if _duracao <= 0.0:
		push_warning("GaloVisual: clipe sem duracao: %s" % clipe)
		_duracao = 1.0


## Avanca o clipe `dt` s: idle/walk repetem; os demais ficam no ultimo quadro. Pousa a pose no quadro.
func avancar(dt: float) -> void:
	if _tremor_resto > 0.0:
		_tremor_resto = maxf(_tremor_resto - dt, 0.0)
	if quadro == null or clipe_atual == "":
		return
	tempo_clipe += dt
	if clipe_atual in CLIPES_EM_LACO:
		tempo_clipe = fmod(tempo_clipe, _duracao)
	else:
		tempo_clipe = minf(tempo_clipe, maxf(_duracao - 0.001, 0.0))
	if _viewports.is_empty():
		quadro.tocar(clipe_atual, tempo_clipe)
		if clipe_atual == CLIPE_VITORIA:
			quadro.girar(_yaw_enviado(indice_do_quadro(_frame_ms, tempo_clipe)))
		return
	_sincronizar_quadro()


## Yaw que vai ao kit: `_yaw` do jogo, exceto no `powerup`, onde o giro do quadro `indice` o aproxima de 0 sem passar
## dele. `_yaw` nunca recebe o giro (o jogo segue girando o galo pela direcao).
func _yaw_enviado(indice: int) -> float:
	if clipe_atual != CLIPE_VITORIA or indice < 0 or indice >= GIRO_VITORIA.size():
		return _yaw
	return move_toward(_yaw, 0.0, GIRO_VITORIA[indice])


## Yaw continuo em graus (0 = frente para a camera). Vai ao kit como esta: sem passo de 45 graus.
func girar(yaw_graus: float) -> void:
	if quadro == null:
		return
	_yaw = yaw_graus
	if _viewports.is_empty():
		quadro.girar(_yaw_enviado(indice_do_quadro(_frame_ms, tempo_clipe)))
		return
	_sincronizar_quadro()


## Indice do quadro do clipe em que o `tempo` cai (`frame_ms` do sidecar); -1 sem a lista (renderiza sempre).
static func indice_do_quadro(frame_ms: Array, tempo: float) -> int:
	if frame_ms.is_empty():
		return -1
	var indice: int = 0
	var acumulado: float = 0.0
	for i: int in frame_ms.size():
		if acumulado <= tempo * 1000.0 + 0.001:
			indice = i
		acumulado += float(frame_ms[i])
	return indice


## O quadro so precisa de novo render quando o clipe, o quadro do clipe ou o yaw (>= YAW_MIN_RENDER) mudam: as tres
## SubViewports de cada galo custam caro por render (no web sem GPU, ~140 ms por quadro de jogo com os dois galos).
static func precisa_renderizar(anterior: Dictionary, clipe: String, indice: int, tempo: float, yaw: float) -> bool:
	if anterior.is_empty() or anterior["clipe"] != clipe:
		return true
	if indice < 0:
		return not is_equal_approx(float(anterior["tempo"]), tempo)
	if int(anterior["indice"]) != indice:
		return true
	return absf(wrapf(yaw - float(anterior["yaw"]), -180.0, 180.0)) >= YAW_MIN_RENDER


## Com as SubViewports sob pedido, o kit so recebe pose e yaw quando vai renderizar (o AnimationPlayer e o esqueleto
## dos dois modelos nao refazem a pose a cada quadro de jogo).
func _sincronizar_quadro() -> void:
	if clipe_atual == "":
		return
	var indice: int = indice_do_quadro(_frame_ms, tempo_clipe)
	var yaw: float = _yaw_enviado(indice)
	if not precisa_renderizar(_ultimo_render, clipe_atual, indice, tempo_clipe, yaw):
		return
	_ultimo_render = {"clipe": clipe_atual, "indice": indice, "tempo": tempo_clipe, "yaw": yaw}
	quadro.tocar(clipe_atual, tempo_clipe)
	quadro.girar(yaw)
	for v: SubViewport in _viewports:
		v.render_target_update_mode = SubViewport.UPDATE_ONCE


## Pede o quadro atual outra vez: o primeiro render de um modelo recem-montado pode sair incompleto.
func renderizar_de_novo() -> void:
	_ultimo_render = {}
	avancar(0.0)


## `frame_ms` do `clipe` no sidecar do modelo; vazio sem quadro, sem modelo ou sem a lista.
func _ler_frame_ms(clipe: String) -> Array:
	if quadro == null or quadro.cor == null:
		return []
	var info: Variant = (quadro.cor.sidecar.get("animacoes", {}) as Dictionary).get(clipe)
	if info is Dictionary:
		return ((info as Dictionary).get("frame_ms", []) as Array).duplicate()
	return []


## Guarda as SubViewports do quadro e as deixa paradas: so renderizam sob pedido (_renderizar_se_mudou).
func _coletar_viewports() -> void:
	_viewports.clear()
	_ultimo_render = {}
	if quadro == null:
		return
	for filho: Node in quadro.get_children():
		if filho is SubViewport:
			var v: SubViewport = filho as SubViewport
			v.render_target_update_mode = SubViewport.UPDATE_DISABLED
			_viewports.append(v)


## Deslocamento (px) do ponto de apoio (pe do galo, origem do modelo) em relacao ao centro do quadro.
func apoio() -> Vector2:
	return Vector2(0.0, CENTRO_MODELO.y * cos(deg_to_rad(ProjecaoChao.ANGULO_CAMERA_GRAUS)) * px_por_unidade)


## Poe o pe do galo no `ponto_plano` (coordenada do plano da fisica, no espaco do pai): projeta pelo chao
## (ProjecaoChao) e arredonda o Sprite2D ao pixel (sem tremor ao andar). Profundidade de desenho = y projetado.
func posicionar(ponto_plano: Vector2) -> void:
	if sprite == null:
		return
	var ponto: Vector2 = GeometriaRingue.plano_para_tela(ponto_plano)
	sprite.position = (ponto - apoio() - recuo()).round() + _deslocamento_do_tremor()
	z_index = roundi(ponto.y)


## Quanto o desenho recua (px na tela) para o corpo de cauda longa ficar sobre o pe: na direcao em que o galo olha,
## achatada no eixo da profundidade como o chao.
func recuo() -> Vector2:
	if deslocamento == 0.0:
		return Vector2.ZERO
	var frente: Vector2 = Vector2.from_angle(deg_to_rad(YAW_INICIAL_GRAUS - _yaw))
	return Vector2(frente.x, frente.y * ProjecaoChao.fator_vertical()) * deslocamento * tamanho


## Tremor curto do sprite (so visual, aviso do truque): sacode em x com amplitude que cai ate zero em `segundos`.
func tremer(px: float, segundos: float) -> void:
	_tremor_px = px
	_tremor_total = maxf(segundos, 0.001)
	_tremor_resto = segundos


func _deslocamento_do_tremor() -> Vector2:
	if _tremor_resto <= 0.0:
		return Vector2.ZERO
	var lado: float = 1.0 if int(_tremor_resto * 60.0) % 2 == 0 else -1.0
	return Vector2(lado * _tremor_px * _tremor_resto / _tremor_total, 0.0).round()
