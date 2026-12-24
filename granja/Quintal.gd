class_name Quintal
extends Node2D

## O chao da granja: construcoes e galos ordenados pelo y da base (`y_sort`). Os galos do plantel passeiam sozinhos
## (mesmo visual da luta, `GaloVisual`); os que trabalham ficam no milharal ciscando. So enfeite: nada aqui muda o
## estado do jogo, e o sorteio do passeio e proprio (nao consome a RNG global).

const MAX_GALOS: int = 6
const ESCALA_DO_PORTE: float = 1.15
const PORTE_MINIMO: float = 0.9
const PORTE_MAXIMO: float = 1.1
## Onde o pe do galo pode parar: o terreiro da frente e a faixa de baixo, entre os botoes da base.
const AREA_PASSEIO: Rect2 = Rect2(112.0, 134.0, 220.0, 122.0)
const TENTATIVAS_DE_DESTINO: int = 30
## Passo (px) da varredura quando o sorteio nao acha lugar livre.
const PASSO_DA_BUSCA: float = 4.0
## Corpo do galo parado, relativo ao pe, no porte 1: o que nao pode ficar em cima de construcao nem de etiqueta.
const CORPO: Rect2 = Rect2(-16.0, -30.0, 32.0, 32.0)
const AREA_MILHARAL: Rect2 = Rect2(346.0, 160.0, 92.0, 38.0)
const VELOCIDADE: float = 22.0
const ESPERA_MINIMA: float = 0.8
const ESPERA_MAXIMA: float = 2.6
const CHANCE_DE_CISCAR: float = 0.6
const CLIPE_ANDAR: String = "walk"
const CLIPE_PARADO: String = "idle"
const CLIPE_CISCAR: String = "attack"

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Um por galo: {visual: GaloVisual, pos, alvo: Vector2, espera: float, trabalha: bool, ciscando: float}.
var bichos: Array[Dictionary] = []
## Retangulos (quadro) de construcoes e etiquetas em que galo nenhum para; o milharal tem os seus (la se trabalha).
var zonas: Array[Rect2] = []
var zonas_do_milharal: Array[Rect2] = []
var _zonas_postas: bool = false


func _init() -> void:
	name = "Quintal"
	y_sort_enabled = true
	rng.randomize()


## Poe ate `MAX_GALOS` galos no terreno; `trabalhando` deles vao para o milharal. Recebe sempre o plantel inteiro (a
## chave de cada galo depende dos anteriores): quem ja esta no terreno fica, so os novos entram.
func povoar(galos: Array[Galo], trabalhando: int) -> void:
	var chaves: PackedStringArray = LotesRegras.chaves(galos)
	for galo: Galo in galos.slice(bichos.size(), MAX_GALOS):
		var visual: GaloVisual = GaloVisual.new()
		visual.name = "Galo%d" % bichos.size()
		visual.configurar(galo)
		# No quintal o porte e aproximado: o galo gigante da luta taparia as construcoes
		visual.tamanho = clampf(galo.tamanho * ESCALA_DO_PORTE, PORTE_MINIMO, PORTE_MAXIMO)
		add_child(visual)
		var indice: int = bichos.size()
		# Espalhados de saida: tres colunas, duas fileiras
		var partida: Vector2 = AREA_PASSEIO.position + Vector2(
			24.0 + 58.0 * float(indice % 3), 18.0 + 32.0 * float(indice / 3)
		)
		var bicho: Dictionary = {
			"visual": visual, "pos": partida, "alvo": partida, "espera": rng.randf_range(0.2, ESPERA_MAXIMA),
			"trabalha": false, "ciscando": 0.0, "raca": chaves[bichos.size()],
		}
		bichos.append(bicho)
		visual.girar(GaloVisual.yaw_do_angulo(rng.randf_range(0.0, PI)))
		_desenhar(bicho)
	definir_trabalhando(trabalhando, true)


## Os ultimos `quantos` galos desenhados (fora os que estao num lote) trabalham no milharal. `ja_la` poe no lugar sem
## caminhar (abertura da tela).
func definir_trabalhando(quantos: int, ja_la: bool = false) -> void:
	var total: int = bichos.size()
	var faltam: int = quantos
	for i: int in range(total - 1, -1, -1):
		var bicho: Dictionary = bichos[i]
		var trabalha: bool = faltam > 0 and (bicho["visual"] as GaloVisual).visible
		faltam -= 1 if trabalha else 0
		if trabalha == bool(bicho["trabalha"]):
			continue
		bicho["trabalha"] = trabalha
		bicho["alvo"] = _ponto_na_area(bicho)
		bicho["espera"] = 0.0
		if ja_la:
			bicho["pos"] = bicho["alvo"]
			bicho["espera"] = rng.randf_range(0.2, ESPERA_MAXIMA)
		_desenhar(bicho)


## O corpo de um galo de porte `porte` com o pe em `pe`.
static func corpo_do_galo(pe: Vector2, porte: float) -> Rect2:
	return Rect2(pe + CORPO.position * porte, CORPO.size * porte)


## O galo parado em `pe` nao cobre nenhuma das zonas do seu lugar.
func lugar_livre(pe: Vector2, porte: float, trabalha: bool) -> bool:
	var corpo: Rect2 = corpo_do_galo(pe, porte)
	for zona: Rect2 in (zonas_do_milharal if trabalha else zonas):
		if corpo.intersects(zona):
			return false
	return true


## Zonas novas (a granja as recalcula quando uma obra ou uma etiqueta muda): quem ia parar em cima de uma ganha outro
## destino. Na abertura da tela o galo ja nasce no lugar livre.
func definir_zonas(gerais: Array[Rect2], do_milharal: Array[Rect2]) -> void:
	zonas = gerais
	zonas_do_milharal = do_milharal
	for bicho: Dictionary in bichos:
		var trabalha: bool = bool(bicho["trabalha"])
		if lugar_livre(bicho["alvo"], (bicho["visual"] as GaloVisual).tamanho, trabalha):
			continue
		bicho["alvo"] = _ponto_na_area(bicho)
		bicho["ciscando"] = 0.0
		if not _zonas_postas:
			bicho["pos"] = bicho["alvo"]
			_desenhar(bicho)
		else:
			bicho["espera"] = 0.0
	_zonas_postas = true


## Galos ocupados fora do quintal (lotes de mato) somem do passeio ate voltarem.
func definir_fora(racas: PackedStringArray) -> void:
	for bicho: Dictionary in bichos:
		(bicho["visual"] as GaloVisual).visible = not racas.has(str(bicho["raca"]))


func trabalhadores() -> int:
	var total: int = 0
	for bicho: Dictionary in bichos:
		if bool(bicho["trabalha"]):
			total += 1
	return total


func _process(delta: float) -> void:
	for bicho: Dictionary in bichos:
		if (bicho["visual"] as GaloVisual).visible:
			_passo(bicho, delta)


func _passo(bicho: Dictionary, delta: float) -> void:
	var visual: GaloVisual = bicho["visual"]
	if float(bicho["ciscando"]) > 0.0:
		bicho["ciscando"] = float(bicho["ciscando"]) - delta
		visual.avancar(delta)
		if float(bicho["ciscando"]) <= 0.0:
			_parar(visual)
		return
	if float(bicho["espera"]) > 0.0:
		bicho["espera"] = float(bicho["espera"]) - delta
		if float(bicho["espera"]) <= 0.0:
			_decidir(bicho)
		return
	var de: Vector2 = bicho["pos"]
	var ate: Vector2 = bicho["alvo"]
	var nova: Vector2 = de.move_toward(ate, VELOCIDADE * delta)
	bicho["pos"] = nova
	visual.tocar(CLIPE_ANDAR)
	visual.avancar(delta)
	if nova.is_equal_approx(ate):
		bicho["espera"] = rng.randf_range(ESPERA_MINIMA, ESPERA_MAXIMA)
		_parar(visual)
	_desenhar(bicho)


func _decidir(bicho: Dictionary) -> void:
	var visual: GaloVisual = bicho["visual"]
	if bool(bicho["trabalha"]) and rng.randf() < CHANCE_DE_CISCAR:
		visual.tocar(CLIPE_CISCAR)
		bicho["ciscando"] = maxf(visual.duracao(CLIPE_CISCAR), 0.5)
		bicho["espera"] = rng.randf_range(ESPERA_MINIMA, ESPERA_MAXIMA)
		return
	bicho["alvo"] = _ponto_na_area(bicho)
	var rumo: Vector2 = (bicho["alvo"] as Vector2) - (bicho["pos"] as Vector2)
	visual.girar(GaloVisual.yaw_do_angulo(rumo.angle()))


# Parado, a pose e desenhada uma vez e o clipe nao avanca (cada quadro novo custa um render do modelo).
func _parar(visual: GaloVisual) -> void:
	visual.tocar(CLIPE_PARADO)
	visual.avancar(0.0)


## Destino livre na area (fora de construcao e etiqueta), o mais longe dos destinos dos outros entre algumas
## tentativas (galo nao para em cima de galo). Se o sorteio nao acha lugar livre, varre a area.
func _ponto_na_area(bicho: Dictionary) -> Vector2:
	var trabalha: bool = bool(bicho["trabalha"])
	var porte: float = (bicho["visual"] as GaloVisual).tamanho
	var area: Rect2 = AREA_MILHARAL if trabalha else AREA_PASSEIO
	var candidatos: Array[Vector2] = []
	for tentativa: int in TENTATIVAS_DE_DESTINO:
		var ponto: Vector2 = Vector2(
			rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y)
		).round()
		if lugar_livre(ponto, porte, trabalha):
			candidatos.append(ponto)
	if candidatos.is_empty():
		var y: float = area.position.y
		while y <= area.end.y:
			var x: float = area.position.x
			while x <= area.end.x:
				if lugar_livre(Vector2(x, y), porte, trabalha):
					candidatos.append(Vector2(x, y))
				x += PASSO_DA_BUSCA
			y += PASSO_DA_BUSCA
	var melhor: Vector2 = area.get_center()
	var melhor_folga: float = -1.0
	for ponto: Vector2 in candidatos:
		var folga: float = INF
		for outro: Dictionary in bichos:
			if not is_same(outro, bicho):
				folga = minf(folga, ponto.distance_to(outro["alvo"]))
		if folga > melhor_folga:
			melhor = ponto
			melhor_folga = folga
	return melhor


# O no fica no pe do galo (e por ele que o y_sort ordena); o sprite sobe o apoio.
func _desenhar(bicho: Dictionary) -> void:
	var visual: GaloVisual = bicho["visual"]
	visual.position = (bicho["pos"] as Vector2).round()
	if visual.sprite != null:
		visual.sprite.position = (-visual.apoio()).round()
