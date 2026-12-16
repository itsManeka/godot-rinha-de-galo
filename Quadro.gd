class_name Quadro
extends RefCounted

## Fonte unica do quadro logico da UI (ADR 0011): le `display/window/size/viewport_*` do `project.godot` em runtime.
## Nenhum script guarda o tamanho do quadro em literal; `ControlesToqueConfig.logico()`, `SafeAreaFonte.tamanho_logico()`,
## os defaults da ponte de estado e o overlay de pausa da luta passam por aqui.
## Area visivel x retangulo seguro (decisao do dono no portao T7 da f851, ADR 0011 adendo): na variante A o raiz roda com
## `aspect=expand` e a janela inteira mostra cenario (sem barras); o quadro 480x270 vira o RETANGULO SEGURO, centrado na area
## visivel, onde ficam todos os itens-chave. Em janela 16:9 (ou sem `expand`) a area visivel e o proprio quadro.

const CHAVE_LARGURA: String = "display/window/size/viewport_width"
const CHAVE_ALTURA: String = "display/window/size/viewport_height"

## Tamanho do quadro logico em px logicos (o motor ja registra o viewport do projeto como setting).
static func tamanho() -> Vector2i:
	return Vector2i(int(ProjectSettings.get_setting(CHAVE_LARGURA)), int(ProjectSettings.get_setting(CHAVE_ALTURA)))


## Mesmo tamanho, em float (layout dos controles).
static func logico() -> Vector2:
	return Vector2(tamanho())


## Area visivel em px logicos para uma janela (px fisicos) com `aspect=expand`: o eixo limitante fica exatamente no do quadro
## e o outro cresce (nunca abaixo do quadro). A origem medida do motor e (0,0): a extensao vai para a direita/baixo.
static func area_visivel_de(janela: Vector2, quadro: Vector2) -> Rect2:
	if quadro.x <= 0.0 or quadro.y <= 0.0 or janela.x <= 0.0 or janela.y <= 0.0:
		return Rect2(Vector2.ZERO, quadro)
	# O motor guarda a area visivel em px inteiros (o eixo que cresce e truncado: 3202x1442 -> 599x270, medido)
	var tamanho_visivel: Vector2 = quadro
	if janela.x * quadro.y > janela.y * quadro.x:
		tamanho_visivel = Vector2(floorf(janela.x * quadro.y / janela.y), quadro.y)
	else:
		tamanho_visivel = Vector2(quadro.x, floorf(janela.y * quadro.x / janela.x))
	return Rect2(Vector2.ZERO, tamanho_visivel.max(quadro))


## Retangulo seguro (quadro) centrado na area visivel; a origem arredonda para baixo (pixel inteiro, sem borrar o pixel art).
static func seguro_em(visivel: Rect2, quadro: Vector2) -> Rect2:
	return Rect2(visivel.position + ((visivel.size - quadro) / 2.0).floor(), quadro)


## O raiz esta em `aspect=expand` agora (so a variante A liga isso, em runtime)?
static func raiz_expandido() -> bool:
	var arvore: SceneTree = Engine.get_main_loop() as SceneTree
	return arvore != null and arvore.root.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_EXPAND


## Area visivel agora, em px logicos do raiz: a janela inteira com `expand`; sem ele, o proprio quadro.
static func area_visivel() -> Rect2:
	var quadro: Vector2 = logico()
	if not raiz_expandido():
		return Rect2(Vector2.ZERO, quadro)
	var arvore: SceneTree = Engine.get_main_loop() as SceneTree
	return area_visivel_de(Vector2(arvore.root.size), quadro)


## Retangulo seguro agora (coordenadas do raiz): `Rect2(0, 0, quadro)` em janela 16:9 ou sem `expand`.
static func retangulo_seguro() -> Rect2:
	return seguro_em(area_visivel(), logico())
