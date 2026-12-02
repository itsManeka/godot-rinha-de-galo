class_name FpsOverlay
extends CanvasLayer

## Overlay de FPS da prova 3D no celular: um Label no canto superior esquerdo com os quadros por segundo atuais e o
## menor valor desde o inicio. So existe em build debug (`montar_em` nao instancia em release) e nao captura toque
## (`mouse_filter` ignorar), para nao atrapalhar o toque que a prova usa para avancar de modo. Ao entrar na arvore liga
## a medicao da ponte (`GameState.medir_fps`); ao sair, desliga. O texto usa um medidor proprio, alimentado pelo mesmo
## `delta`, porque o medidor do `GameState` e privado.

# Camada acima da cena da prova
const CAMADA: int = 100
# Tamanho da fonte (px logicos do viewport 320x180, ampliados pelo stretch) e o piso que o teste confere
const FONTE_TAMANHO: int = 10
const FONTE_MINIMA: int = 8
# Distancia do canto (px logicos): fora de notch/barra do navegador na ampliacao do celular
const MARGEM: int = 8

var _label: Label = null
var _fps_texto: String = texto_para(0, 0)
var _modo_texto: String = ""
var _medidor: FpsMedidor = FpsMedidor.new()


func _init() -> void:
	layer = CAMADA
	_label = Label.new()
	_label.name = "Texto"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.position = Vector2(MARGEM, MARGEM)
	_label.add_theme_font_size_override("font_size", FONTE_TAMANHO)
	_label.text = _fps_texto
	add_child(_label)


func _ready() -> void:
	GameState.medir_fps(true)


func _exit_tree() -> void:
	GameState.medir_fps(false)


func _process(delta: float) -> void:
	if _medidor.registrar(delta):
		_fps_texto = texto_para(_medidor.atual, _medidor.minimo)
		_label.text = texto_com_modo(_fps_texto, _modo_texto)


## Mostra o modo atual da prova numa segunda linha (para o dono anotar o FPS por modo); vazio some a linha.
func definir_modo(modo: String) -> void:
	_modo_texto = modo
	_label.text = texto_com_modo(_fps_texto, _modo_texto)


## Texto do FPS com o modo na segunda linha; modo vazio = so o FPS.
static func texto_com_modo(fps_texto: String, modo: String) -> String:
	if modo == "":
		return fps_texto
	return "%s\n%s" % [fps_texto, modo]


## Decisor puro: o overlay so aparece em build debug.
static func deve_mostrar(is_debug: bool) -> bool:
	return is_debug


## Instancia o overlay como filho de `pai` se `deve_mostrar(is_debug)`; em release devolve null e nao toca a arvore.
static func montar_em(pai: Node, is_debug: bool) -> FpsOverlay:
	if not deve_mostrar(is_debug):
		return null
	var overlay: FpsOverlay = FpsOverlay.new()
	pai.add_child(overlay)
	return overlay


## Texto exibido; 0 = ainda sem janela fechada.
static func texto_para(atual: int, minimo: int) -> String:
	if atual <= 0:
		return "FPS --"
	return "FPS %d  min %d" % [atual, minimo]


## Label do overlay (para o teste e para quem precisar anexar texto).
func rotulo() -> Label:
	return _label
