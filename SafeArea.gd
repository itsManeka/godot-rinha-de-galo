class_name SafeArea
extends RefCounted

## Funcao pura de safe area (ADR 0006): converte o retangulo seguro da janela em insets em px logicos,
## ja descontando as barras do letterbox/pillarbox. Nao toca arvore de cena, `DisplayServer`,
## `JavaScriptBridge` nem resolucao do mundo 3D: so recebe numeros.
##
## Quadro em px = logico x fator, centralizado na janela.
## inset = max(0, borda da area segura - borda do quadro) / fator, arredondado com `ceil`
## (nunca invade a faixa insegura). Barra que ja cobre o notch rende 0.
## Entrada degenerada (fator <= 0, janela ou logico vazios, seguro vazio ou maior que a janela) rende 0.

const EPS: float = 0.000001


## Insets zerados `{esq, topo, dir, base}` (int).
static func zerados() -> Dictionary:
	return {"esq": 0, "topo": 0, "dir": 0, "base": 0}


## Insets logicos `{esq, topo, dir, base}` (int) para a janela `janela` (px), o retangulo seguro `seguro`
## (px da janela), o tamanho logico `logico` (o quadro do projeto, `Quadro.tamanho()`) e o `fator` de escala.
static func insets_logicos(janela: Vector2, seguro: Rect2, logico: Vector2, fator: float) -> Dictionary:
	if fator <= 0.0:
		return zerados()
	if logico.x <= 0.0 or logico.y <= 0.0:
		return zerados()
	if seguro.size.x <= 0.0 or seguro.size.y <= 0.0:
		return zerados()
	# Cobre tambem a janela vazia: seguro nao vazio e sempre maior que uma janela de 0 px.
	if seguro.size.x > janela.x or seguro.size.y > janela.y:
		return zerados()
	var quadro: Vector2 = logico * fator
	var origem: Vector2 = (janela - quadro) / 2.0
	var quadro_fim: Vector2 = origem + quadro
	var seguro_fim: Vector2 = seguro.position + seguro.size
	return {
		"esq": _para_logico(maxf(0.0, seguro.position.x - origem.x), fator),
		"topo": _para_logico(maxf(0.0, seguro.position.y - origem.y), fator),
		"dir": _para_logico(maxf(0.0, quadro_fim.x - seguro_fim.x), fator),
		"base": _para_logico(maxf(0.0, quadro_fim.y - seguro_fim.y), fator),
	}


## Converte insets em CSS px (`env(safe-area-inset-*)`) para px do canvas: multiplica por `devicePixelRatio`.
## Entrada `{esq, topo, dir, base}`; saida com as mesmas chaves (float).
static func css_para_px(insets_css: Dictionary, dpr: float) -> Dictionary:
	return {
		"esq": float(insets_css.get("esq", 0.0)) * dpr,
		"topo": float(insets_css.get("topo", 0.0)) * dpr,
		"dir": float(insets_css.get("dir", 0.0)) * dpr,
		"base": float(insets_css.get("base", 0.0)) * dpr,
	}


## Retangulo seguro (px da janela) a partir de insets em px da janela `{esq, topo, dir, base}`.
static func seguro_de_insets_px(janela: Vector2, insets_px: Dictionary) -> Rect2:
	var esq: float = float(insets_px.get("esq", 0.0))
	var topo: float = float(insets_px.get("topo", 0.0))
	var dir: float = float(insets_px.get("dir", 0.0))
	var base: float = float(insets_px.get("base", 0.0))
	return Rect2(esq, topo, janela.x - esq - dir, janela.y - topo - base)


static func _para_logico(px: float, fator: float) -> int:
	return ceili(px / fator - EPS)
