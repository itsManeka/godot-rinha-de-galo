class_name ControlesToqueConfig
extends RefCounted

## Constantes e layout puro dos controles de toque da luta (ADR 0007 d1-d8, ADR 0008:58, ADR 0006 d6).
## Fonte unica: nenhum script de cena guarda numero de tamanho, posicao ou separacao dos controles.
## Funcoes puras (sem no, sem arvore): recebem os insets de `SafeArea` `{esq, topo, dir, base}` em px logicos
## e devolvem `Rect2` em px logicos (quadro do projeto, `logico()`). Os controles ficam nas BORDAS do quadro, nao do
## conteudo legado centralizado (`LayoutLegado`): o polegar fica na borda fisica.

enum ModoStick { FIXO, FLUTUANTE }

## Quadro logico da UI (ADR 0006/0011): fonte unica em `Quadro` (le o `project.godot`).
static func logico() -> Vector2:
	return Quadro.logico()


## Fator de escala em que o quadro logico vale 1 px logico = 2 px de janela (ADR 0006).
const FATOR_PADRAO: float = 2.0
## Alvo tocavel minimo em dp (ADR 0007 d3): 48 dp; em px logicos vale `48 dp / k` (ADR 0008:58).
const ALVO_DP: float = 48.0
## Alvo no fator padrao: 24 px logicos.
const ALVO: float = ALVO_DP / FATOR_PADRAO
## Separacao minima entre alvos: 4 px logicos = 8 dp (ADR 0007 d4).
const SEPARACAO: float = 4.0
## Distancia entre stick/ataque e a borda FISICA lateral da tela (quadro): 24 px logicos = 48 dp. Se o inset da
## safe area obriga mais, o alvo fica `SEPARACAO` (4 px) dentro da area segura (ver `x_lado_esquerdo`/`x_lado_direito`).
## Decisao do dono no QA no celular (2026-12-15); a ADR 0007 traz a nota. Nao e separacao entre alvos (essa e `SEPARACAO`).
const MARGEM_BORDA_LATERAL: float = 24.0
## Distancia entre stick/ataque e a borda inferior da area segura (`limite_inferior`): 12 px logicos = 24 dp.
## Decisao do dono no QA no celular (2026-12-15): a distancia inferior ja estava boa.
const MARGEM_BORDA_BASE: float = 12.0
## Distancia entre o slot reservado do E3 e o botao de ataque (ADR 0007 d4).
const DISTANCIA_SLOT_ATAQUE: float = 6.0
## Deslocamento do slot para a esquerda do ataque (o slot fica acima e a esquerda).
const DESLOCAMENTO_SLOT_X: float = 12.0

## Anel da luta (`Ringue.tscn`, AreaRingue): centro e raio, da fonte unica `GeometriaRingue`.
static func anel_centro() -> Vector2:
	return GeometriaRingue.anel_centro()


static func anel_raio() -> float:
	return GeometriaRingue.anel_raio()


## Faixa do indicador de Home no pe do quadro: nenhum controle passa de `logico().y - MARGEM_HOME_Y` (ADR 0006 d6).
const MARGEM_HOME_Y: float = 12.0

## Stick virtual (valores iniciais, calibragem no playtest: ADR 0007 d2).
const DEADZONE_RATIO: float = 0.2
const JOYSTICK_SIZE: float = ALVO
const TIP_SIZE: float = ALVO / 2.0
const CLAMPZONE_SIZE: float = ALVO / 2.0
## Modo padrao do stick: flutuante (ADR 0007 d1).
const MODO_PADRAO: ModoStick = ModoStick.FLUTUANTE
## Canhoto desligado por padrao (ADR 0007 d5).
const CANHOTO_PADRAO: bool = false


## Alvo em px logicos para o fator de escala `fator` (`48 dp / k`). Fator invalido (<= 0) rende 0.
static func alvo_para_fator(fator: float) -> float:
	if fator <= 0.0:
		return 0.0
	return ALVO_DP / fator


## `dp` em px logicos para o dpr e o fator reais: `ceil(dp * dpr / fator)` (ADR 0011 item 11; teto, nunca abaixo
## do dp convertido). `fator <= 0` ou `dpr <= 0` rende 0. Infraestrutura: nenhum consumidor de layout ainda.
static func dp_para_px_logicos(dp: float, dpr: float, fator: float) -> int:
	if fator <= 0.0 or dpr <= 0.0:
		return 0
	return ceili(dp * dpr / fator)


## Area segura em px logicos a partir dos insets, dentro do retangulo seguro (`Quadro.retangulo_seguro()`: o quadro centrado
## na area visivel; na janela 16:9 e `Rect2(0, 0, quadro)`). Inset da safe area do aparelho e medido a partir da borda da
## JANELA: a folga entre a borda da area visivel e o retangulo seguro ja o absorve (so o que passa dela desloca a area).
static func area_segura(insets: Dictionary) -> Rect2:
	return area_segura_em(insets, Quadro.area_visivel(), Quadro.retangulo_seguro())


## Mesma conta de `area_segura` para uma area visivel e um retangulo seguro dados (puro; os testes e a metrica com `janela`).
static func area_segura_em(insets: Dictionary, visivel: Rect2, seguro: Rect2) -> Rect2:
	var esq: float = float(insets.get("esq", 0))
	var topo: float = float(insets.get("topo", 0))
	var dir: float = float(insets.get("dir", 0))
	var base: float = float(insets.get("base", 0))
	esq = maxf(0.0, esq - (seguro.position.x - visivel.position.x))
	topo = maxf(0.0, topo - (seguro.position.y - visivel.position.y))
	dir = maxf(0.0, dir - (visivel.end.x - seguro.end.x))
	base = maxf(0.0, base - (visivel.end.y - seguro.end.y))
	return Rect2(seguro.position + Vector2(esq, topo), seguro.size - Vector2(esq + dir, topo + base))


## Linha inferior que os controles nao ultrapassam: fim da area segura, limitado ao indicador de Home.
static func limite_inferior(insets: Dictionary) -> float:
	var seguro: Rect2 = area_segura(insets)
	return minf(seguro.end.y, Quadro.retangulo_seguro().end.y - MARGEM_HOME_Y)


## Borda esquerda de um alvo do lado esquerdo: 24 px da borda do retangulo seguro; se o inset esquerdo obriga, `SEPARACAO`
## da area segura.
static func x_lado_esquerdo(insets: Dictionary) -> float:
	var seguro: Rect2 = area_segura(insets)
	return maxf(Quadro.retangulo_seguro().position.x + MARGEM_BORDA_LATERAL, seguro.position.x + SEPARACAO)


## Borda esquerda de um alvo do lado direito: 24 px da borda do retangulo seguro (fim em largura do quadro - 24); se o
## inset direito obriga, `SEPARACAO` da area segura.
static func x_lado_direito(insets: Dictionary) -> float:
	var seguro: Rect2 = area_segura(insets)
	return minf(Quadro.retangulo_seguro().end.x - MARGEM_BORDA_LATERAL, seguro.end.x - SEPARACAO) - ALVO


## Botao de ataque: canto inferior direito (destro).
static func rect_ataque(insets: Dictionary) -> Rect2:
	return Rect2(
		x_lado_direito(insets),
		limite_inferior(insets) - MARGEM_BORDA_BASE - ALVO,
		ALVO,
		ALVO
	)


## Slot reservado e vazio do E3 (esquiva/golpe carregado): acima e a esquerda do ataque (destro).
static func rect_slot_e3(insets: Dictionary) -> Rect2:
	var ataque: Rect2 = rect_ataque(insets)
	return Rect2(
		ataque.position.x - DESLOCAMENTO_SLOT_X,
		ataque.position.y - DISTANCIA_SLOT_ATAQUE - ALVO,
		ALVO,
		ALVO
	)


## Zona do stick: canto inferior esquerdo (destro).
static func rect_stick(insets: Dictionary) -> Rect2:
	return Rect2(
		x_lado_esquerdo(insets),
		limite_inferior(insets) - MARGEM_BORDA_BASE - ALVO,
		ALVO,
		ALVO
	)


## Espelha `rect` em x dentro da area segura (canhoto). Y nao muda.
static func espelhar(rect: Rect2, insets: Dictionary) -> Rect2:
	var seguro: Rect2 = area_segura(insets)
	var novo_x: float = seguro.position.x + seguro.end.x - rect.position.x - rect.size.x
	return Rect2(novo_x, rect.position.y, rect.size.x, rect.size.y)


## Layout completo `{stick, ataque, slot}` (`Rect2`). Canhoto: stick a direita, ataque e slot a esquerda.
## A regiao da pausa nao entra aqui e nunca espelha (`Ringue.regiao_pausa()`).
static func layout(insets: Dictionary, canhoto: bool = CANHOTO_PADRAO) -> Dictionary:
	var stick: Rect2 = rect_stick(insets)
	var ataque: Rect2 = rect_ataque(insets)
	if canhoto:
		# Canhoto troca o lado de stick e ataque; cada um segue a regra do lado onde cai (borda fisica de 24, minimo 4
		# da area segura). Espelhar a posicao destra nao serve: os insets podem ser assimetricos.
		var troca: Rect2 = stick
		stick = ataque
		ataque = troca
	var slot: Rect2 = rect_slot_e3(insets)
	if canhoto:
		# Slot segue o ataque canhoto: 6 px acima e deslocado para dentro (espelho do destro).
		slot = Rect2(ataque.position.x + DESLOCAMENTO_SLOT_X, slot.position.y, ALVO, ALVO)
	return {"stick": stick, "ataque": ataque, "slot": slot}


## True se `rect` toca o circulo do anel (distancia do ponto do rect mais proximo do centro < raio).
static func intersecta_anel(rect: Rect2) -> bool:
	var centro: Vector2 = anel_centro()
	var mais_perto: Vector2 = Vector2(
		clampf(centro.x, rect.position.x, rect.end.x),
		clampf(centro.y, rect.position.y, rect.end.y)
	)
	return mais_perto.distance_to(centro) < anel_raio()


## Menor distancia entre dois retangulos (0 se tocam ou se sobrepoem).
static func distancia_entre(a: Rect2, b: Rect2) -> float:
	var dx: float = maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy: float = maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return Vector2(dx, dy).length()


# --- Layout em dp (ADR 0011 itens 10 e 11): tamanhos e margens em dp, convertidos por `dp_para_px_logicos` ---
# As funcoes/constantes em px fixos acima continuam valendo para quem ainda as usa.

## Stick: zona de toque (valor de partida, a calibragem e do playtest no aparelho).
const STICK_DP: float = 80.0
## Botao de ataque (decisao do dono no G1).
const ATAQUE_DP: float = 64.0
## Slot reservado do E3: nao muda com o ataque.
const SLOT_DP: float = 48.0
## Ponta e clamp do stick: metade da zona (proporcional, como `ALVO / 2` de hoje).
const TIP_DP: float = STICK_DP / 2.0
const CLAMP_DP: float = STICK_DP / 2.0
## Distancia entre stick/ataque e a borda lateral da area segura.
const MARGEM_LATERAL_DP: float = 48.0
## Distancia entre stick/ataque e a linha inferior, somada a `MARGEM_HOME_Y` (px).
const MARGEM_BASE_DP: float = 24.0
## Separacao entre alvos: 8 dp (ADR 0007 d4); o slot fica essa distancia acima do ataque.
const SEPARACAO_DP: float = 8.0
## Deslocamento do slot para dentro do ataque (destro: para a esquerda).
const DESLOCAMENTO_SLOT_DP: float = 24.0
## Metrica de REFERENCIA `{dpr, fator}`: janela 960x540 do GUT e dos smokes (1 px logico = 2 px). Valor padrao dos testes.
const METRICA_REFERENCIA: Dictionary = {"dpr": 1.0, "fator": 2.0}


## Metrica do ambiente agora (so o runtime chama): fator efetivo da janela e dpr REAL (nunca `dpr_para_ponte`).
static func metrica_atual() -> Dictionary:
	return {"dpr": SafeAreaFonte.dpr_atual(), "fator": SafeAreaFonte.fator_efetivo_atual()}


## Metrica valida `{dpr, fator[, janela]}`: dpr ou fator ausente, <= 0, NaN ou infinito caem na referencia.
static func metrica_normalizada(metrica: Dictionary) -> Dictionary:
	var dpr: float = float(metrica.get("dpr", METRICA_REFERENCIA["dpr"]))
	var fator: float = float(metrica.get("fator", METRICA_REFERENCIA["fator"]))
	if is_nan(dpr) or is_inf(dpr) or dpr <= 0.0:
		dpr = float(METRICA_REFERENCIA["dpr"])
	if is_nan(fator) or is_inf(fator) or fator <= 0.0:
		fator = float(METRICA_REFERENCIA["fator"])
	var saida: Dictionary = {"dpr": dpr, "fator": fator}
	if metrica.has("janela"):
		saida["janela"] = metrica["janela"]
	return saida


## `dp` em px logicos (inteiro, teto) pela metrica.
static func px_de_dp(dp: float, metrica: Dictionary = METRICA_REFERENCIA) -> float:
	var m: Dictionary = metrica_normalizada(metrica)
	return float(dp_para_px_logicos(dp, m["dpr"], m["fator"]))


static func alvo_px(metrica: Dictionary = METRICA_REFERENCIA) -> float:
	return px_de_dp(ALVO_DP, metrica)


static func separacao_px(metrica: Dictionary = METRICA_REFERENCIA) -> float:
	return px_de_dp(SEPARACAO_DP, metrica)


static func stick_px(metrica: Dictionary = METRICA_REFERENCIA) -> float:
	return px_de_dp(STICK_DP, metrica)


static func tip_px(metrica: Dictionary = METRICA_REFERENCIA) -> float:
	return px_de_dp(TIP_DP, metrica)


static func clamp_px(metrica: Dictionary = METRICA_REFERENCIA) -> float:
	return px_de_dp(CLAMP_DP, metrica)


static func ataque_px(metrica: Dictionary = METRICA_REFERENCIA) -> float:
	return px_de_dp(ATAQUE_DP, metrica)


static func slot_px(metrica: Dictionary = METRICA_REFERENCIA) -> float:
	return px_de_dp(SLOT_DP, metrica)


## Area visivel e retangulo seguro da metrica: com `janela` (px fisicos, so teste/matriz) vem do calculo puro da variante A;
## sem ela, o ambiente (`Quadro`).
static func _areas(metrica: Dictionary) -> Array[Rect2]:
	if metrica.has("janela"):
		var visivel: Rect2 = Quadro.area_visivel_de(Vector2(metrica["janela"]), logico())
		return [visivel, Quadro.seguro_em(visivel, logico())]
	return [Quadro.area_visivel(), Quadro.retangulo_seguro()]


## Linha inferior dos controles: fim da area segura limitado ao indicador de Home.
static func _limite_inferior_dp(insets: Dictionary, metrica: Dictionary) -> float:
	var areas: Array[Rect2] = _areas(metrica)
	var area: Rect2 = area_segura_em(insets, areas[0], areas[1])
	return minf(area.end.y, areas[1].end.y - MARGEM_HOME_Y)


## Regra margem x inset (c): a margem lateral conta a partir da area segura, que ja descontou a folga entre a area visivel e o
## retangulo seguro; so o inset que passa dessa folga empurra o controle para dentro.
static func _x_esquerdo_dp(insets: Dictionary, metrica: Dictionary) -> float:
	var areas: Array[Rect2] = _areas(metrica)
	return area_segura_em(insets, areas[0], areas[1]).position.x + px_de_dp(MARGEM_LATERAL_DP, metrica)


static func _x_direito_dp(insets: Dictionary, metrica: Dictionary, largura: float) -> float:
	var areas: Array[Rect2] = _areas(metrica)
	return area_segura_em(insets, areas[0], areas[1]).end.x - px_de_dp(MARGEM_LATERAL_DP, metrica) - largura


static func _y_base_dp(insets: Dictionary, metrica: Dictionary, altura: float) -> float:
	return _limite_inferior_dp(insets, metrica) - px_de_dp(MARGEM_BASE_DP, metrica) - altura


## Stick destro: canto inferior esquerdo.
static func rect_stick_dp(insets: Dictionary, metrica: Dictionary = METRICA_REFERENCIA) -> Rect2:
	var lado: float = stick_px(metrica)
	return Rect2(_x_esquerdo_dp(insets, metrica), _y_base_dp(insets, metrica, lado), lado, lado)


## Ataque destro: canto inferior direito.
static func rect_ataque_dp(insets: Dictionary, metrica: Dictionary = METRICA_REFERENCIA) -> Rect2:
	var lado: float = ataque_px(metrica)
	return Rect2(_x_direito_dp(insets, metrica, lado), _y_base_dp(insets, metrica, lado), lado, lado)


## Slot destro do E3: `SEPARACAO_DP` acima do ataque e `DESLOCAMENTO_SLOT_DP` para a esquerda dele.
static func rect_slot_e3_dp(insets: Dictionary, metrica: Dictionary = METRICA_REFERENCIA) -> Rect2:
	var ataque: Rect2 = rect_ataque_dp(insets, metrica)
	var lado: float = slot_px(metrica)
	return Rect2(
		ataque.position.x - px_de_dp(DESLOCAMENTO_SLOT_DP, metrica),
		ataque.position.y - separacao_px(metrica) - lado,
		lado,
		lado
	)


## Layout completo `{stick, ataque, slot}` em dp. Canhoto: stick a direita, ataque e slot a esquerda; cada lado segue a margem do
## proprio inset (nunca espelha o inset do outro lado). O slot canhoto e o espelho do destro em relacao ao ataque.
static func layout_dp(
	insets: Dictionary, canhoto: bool = CANHOTO_PADRAO, metrica: Dictionary = METRICA_REFERENCIA
) -> Dictionary:
	var stick: Rect2 = rect_stick_dp(insets, metrica)
	var ataque: Rect2 = rect_ataque_dp(insets, metrica)
	var slot: Rect2 = rect_slot_e3_dp(insets, metrica)
	if canhoto:
		var lado_stick: float = stick.size.x
		var lado_ataque: float = ataque.size.x
		stick = Rect2(_x_direito_dp(insets, metrica, lado_stick), stick.position.y, lado_stick, lado_stick)
		ataque = Rect2(_x_esquerdo_dp(insets, metrica), ataque.position.y, lado_ataque, lado_ataque)
		var lado_slot: float = slot.size.x
		var desloc: float = px_de_dp(DESLOCAMENTO_SLOT_DP, metrica)
		slot = Rect2(ataque.end.x + desloc - lado_slot, slot.position.y, lado_slot, lado_slot)
	return {"stick": stick, "ataque": ataque, "slot": slot}
