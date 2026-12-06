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
const CLIPES_EM_LACO: PackedStringArray = ["idle", "walk"]
const YAW_INICIAL_GRAUS: float = 90.0

## Caminho (res://) do .glb da raca (Galo.modelo).
@export var modelo: String = ""
## Porte da raca (Galo.tamanho): muda a resolucao do quadro, nao a escala.
@export var tamanho: float = 1.0

var quadro: QuadroLinhas = null
var sprite: Sprite2D = null
var lado_quadro: int = QUADRO_BASE
var px_por_unidade: float = PX_BASE
var sem_gpu: bool = false
var clipe_atual: String = ""
var tempo_clipe: float = 0.0
var _duracao: float = 1.0


static func lado_do_quadro(porte: float) -> int:
	return roundi(QUADRO_BASE * porte)


static func px_do_quadro(porte: float) -> float:
	return PX_BASE * porte


## Define raca (modelo e porte). Antes do add_child o quadro monta no _ready; depois, remonta na hora.
func configurar(galo: Galo) -> void:
	modelo = galo.modelo
	tamanho = galo.tamanho
	if is_node_ready():
		_montar()


func _ready() -> void:
	_montar()


func _montar() -> void:
	if sprite != null:
		sprite.queue_free()
		sprite = null
	if quadro != null:
		quadro.queue_free()
		quadro = null
	clipe_atual = ""
	tempo_clipe = 0.0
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
	tocar("idle")
	avancar(0.0)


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
	_duracao = duracao(clipe)
	if _duracao <= 0.0:
		push_warning("GaloVisual: clipe sem duracao: %s" % clipe)
		_duracao = 1.0


## Avanca o clipe `dt` s: idle/walk repetem; os demais ficam no ultimo quadro. Pousa a pose no quadro.
func avancar(dt: float) -> void:
	if quadro == null or clipe_atual == "":
		return
	tempo_clipe += dt
	if clipe_atual in CLIPES_EM_LACO:
		tempo_clipe = fmod(tempo_clipe, _duracao)
	else:
		tempo_clipe = minf(tempo_clipe, maxf(_duracao - 0.001, 0.0))
	quadro.tocar(clipe_atual, tempo_clipe)


## Yaw continuo em graus (0 = frente para a camera). Vai ao kit como esta: sem passo de 45 graus.
func girar(yaw_graus: float) -> void:
	if quadro == null:
		return
	quadro.girar(yaw_graus)


## Deslocamento (px) do ponto de apoio (pe do galo, origem do modelo) em relacao ao centro do quadro.
func apoio() -> Vector2:
	return Vector2(0.0, CENTRO_MODELO.y * cos(deg_to_rad(ProjecaoChao.ANGULO_CAMERA_GRAUS)) * px_por_unidade)


## Poe o pe do galo no `ponto_plano` (coordenada do plano da fisica, no espaco do pai): projeta pelo chao
## (ProjecaoChao) e arredonda o Sprite2D ao pixel (sem tremor ao andar). Profundidade de desenho = y projetado.
func posicionar(ponto_plano: Vector2) -> void:
	if sprite == null:
		return
	var ponto: Vector2 = ProjecaoChao.plano_para_tela(ponto_plano)
	sprite.position = (ponto - apoio()).round()
	z_index = roundi(ponto.y)
