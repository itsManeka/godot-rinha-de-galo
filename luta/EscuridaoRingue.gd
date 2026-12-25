class_name EscuridaoRingue
extends Node2D

## Desenho da regra `escuro`: a noite cai sobre tudo fora do circulo de luz do lampiao (inclusive o chao e a beira do
## ringue, que seguem legiveis), com a borda da luz pontilhada no chao e vaga-lumes. Fica abaixo do HUD e dos textos.

const PROFUNDIDADE: int = 990
## Cor da noite (o alfa e a forca do escuro): deixa a borda do ringue e os galos pretos ainda visiveis.
const COR_NOITE: Color = Color(0.03, 0.04, 0.13, 0.62)
const COR_LUZ: Color = Color(1.0, 0.82, 0.4, 0.55)
const COR_VAGALUME: Color = Color(0.85, 1.0, 0.45, 1.0)
## Largura da passagem da luz para o escuro, em fracao do raio da luz.
const PENUMBRA: float = 0.55
const PONTOS_DA_BORDA: int = 40
const VAGALUMES: int = 14
## Area coberta: a janela inteira, inclusive o que passa do quadro logico.
const AREA: Rect2 = Rect2(-360.0, -200.0, 1200.0, 680.0)

const SHADER: String = """
shader_type canvas_item;
uniform vec2 centro;
uniform vec2 raios;
uniform vec2 origem;
uniform vec4 cor : source_color;
uniform float penumbra;
varying vec2 ponto;

void vertex() {
	ponto = VERTEX + origem;
}

void fragment() {
	float r = length((ponto - centro) / raios);
	float forca = floor(clamp((r - 1.0) / penumbra, 0.0, 1.0) * 4.0 + 0.5) / 4.0;
	COLOR = vec4(cor.rgb, cor.a * forca);
}
"""

var _tempo: float = 0.0
var _enfeites: Node2D = null
## Fracao do raio do ringue que a luz cobre (`RegraRingue.fracao_da_luz`).
var fracao: float = RegraRingue.LUZ_FRACAO


## Semieixos (px na tela) do circulo de luz para um ringue de raio `raio` no plano.
static func raios_da_luz(raio: float, fracao_coberta: float = RegraRingue.LUZ_FRACAO) -> Vector2:
	var luz: float = raio * fracao_coberta
	return Vector2(luz, luz * ProjecaoChao.fator_vertical())


func _init(fracao_coberta: float = RegraRingue.LUZ_FRACAO) -> void:
	name = "Escuridao"
	z_index = PROFUNDIDADE
	fracao = fracao_coberta


func _ready() -> void:
	var noite: ColorRect = ColorRect.new()
	noite.name = "Noite"
	noite.position = AREA.position
	noite.size = AREA.size
	noite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sombreador: Shader = Shader.new()
	sombreador.code = SHADER
	var material_da_noite: ShaderMaterial = ShaderMaterial.new()
	material_da_noite.shader = sombreador
	material_da_noite.set_shader_parameter("centro", GeometriaRingue.centro())
	material_da_noite.set_shader_parameter("raios", raios_da_luz(GeometriaRingue.raio_colisao(), fracao))
	material_da_noite.set_shader_parameter("origem", AREA.position)
	material_da_noite.set_shader_parameter("cor", COR_NOITE)
	material_da_noite.set_shader_parameter("penumbra", PENUMBRA)
	noite.material = material_da_noite
	add_child(noite)
	_enfeites = Node2D.new()
	_enfeites.name = "Enfeites"
	_enfeites.draw.connect(_desenhar_enfeites)
	add_child(_enfeites)


func _process(delta: float) -> void:
	_tempo += delta
	var material_da_noite: ShaderMaterial = (get_node("Noite") as ColorRect).material as ShaderMaterial
	# O minuto final encolhe o ringue, e a luz junto
	material_da_noite.set_shader_parameter("raios", raios_da_luz(GeometriaRingue.raio_colisao(), fracao))
	_enfeites.queue_redraw()


func _desenhar_enfeites() -> void:
	var centro: Vector2 = GeometriaRingue.centro()
	var raios: Vector2 = raios_da_luz(GeometriaRingue.raio_colisao(), fracao)
	for i: int in PONTOS_DA_BORDA:
		var angulo: float = TAU * float(i) / float(PONTOS_DA_BORDA)
		var ponto: Vector2 = centro + Vector2(cos(angulo), sin(angulo)) * raios
		_enfeites.draw_rect(Rect2(ponto.round(), Vector2(2.0, 1.0)), COR_LUZ)
	var quadro: Vector2 = Quadro.logico()
	for i: int in VAGALUMES:
		var semente: float = float(i) * 2.399
		# Voam em volta do ringue, nunca por cima do meio dele
		var angulo: float = semente + _tempo * (0.12 if i % 2 == 0 else -0.09)
		var folga: float = 1.9 + fmod(float(i) * 0.37, 1.3)
		var ponto: Vector2 = centro + Vector2(cos(angulo), sin(angulo)) * raios * folga
		ponto += Vector2(sin(_tempo * 1.7 + semente), cos(_tempo * 1.3 + semente)) * 4.0
		if ponto.x < 0.0 or ponto.x > quadro.x or ponto.y < 50.0 or ponto.y > quadro.y:
			continue
		var brilho: float = 0.35 + 0.65 * absf(sin(_tempo * 2.1 + semente))
		_enfeites.draw_rect(Rect2(ponto.round(), Vector2(2.0, 2.0)), Color(COR_VAGALUME, brilho))
