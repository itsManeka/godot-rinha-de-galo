class_name SimuladorLuta
extends RefCounted

## Luta IA contra IA sem cena, sem fisica do motor e sem visual: dois `Lutador` fora da arvore, integrados a mao.
## Serve para medir balanceamento (duracao, empates, vitorias por raca) em milhares de lutas por segundo e para os testes
## de regra. Usa as mesmas regras e a mesma IA do jogo; a diferenca para o jogo real e so a colisao entre os corpos
## (aqui um afastamento simples) e a saida do ringue (aqui distancia do centro).

const PASSO: float = 1.0 / 60.0
## O galo sai quando a area de limite (circulo de ~7 px atras do centro) deixa o ringue.
const FOLGA_SAIDA: float = 4.0
## Distancia minima entre os centros, por unidade de tamanho somado.
const CONTATO: float = 9.0

enum Fim { A_VENCEU, B_VENCEU, EMPATE }


## Resultado de uma luta: {fim, saiu_sozinho, duracao, golpes_a, golpes_b, tontura_a, tontura_b, pesados_a, pesados_b, esquivas_a, esquivas_b}.
static func lutar(
	galo_a: Galo,
	galo_b: Galo,
	nivel_a: int,
	nivel_b: int,
	semente: int,
	bal: Balanceamento = null,
	controlador_a: Controlador = null,
	truque_b: String = ""
) -> Dictionary:
	var regras: Balanceamento = bal if bal != null else Balanceamento.padrao()
	var centro: Vector2 = Vector2.ZERO
	var rng_a: RandomNumberGenerator = RandomNumberGenerator.new()
	rng_a.seed = semente
	var rng_b: RandomNumberGenerator = RandomNumberGenerator.new()
	rng_b.seed = semente + 7919
	var era_sem_visual: bool = Lutador.sem_visual
	Lutador.sem_visual = true
	var a: Lutador = Lutador.new()
	var b: Lutador = Lutador.new()
	var dirige_a: Controlador = controlador_a
	if dirige_a == null:
		dirige_a = _ia(galo_a, nivel_a, rng_a, centro)
	a.configurar(galo_a, dirige_a, regras)
	b.configurar(galo_b, _ia(galo_b, nivel_b, rng_b, centro), regras)
	b.truque = TruqueChefe.criar(truque_b)
	a.fisica_manual = true
	b.fisica_manual = true
	a.centro_do_ringue = centro
	b.centro_do_ringue = centro
	a.oponente = b
	b.oponente = a
	a.position = centro - Vector2(GeometriaRingue.DISTANCIA_ENTRADA, 0.0)
	b.position = centro + Vector2(GeometriaRingue.DISTANCIA_ENTRADA, 0.0)
	var limite: float = GeometriaRingue.raio_colisao() + FOLGA_SAIDA
	var tempo: float = 0.0
	var fim: Fim = Fim.EMPATE
	while tempo < float(regras.tempo_rinha):
		tempo += PASSO
		a.passo(a.controlador.comando(a, b, PASSO), PASSO)
		b.passo(b.controlador.comando(b, a, PASSO), PASSO)
		_afastar(a, b)
		var a_fora: bool = a.position.distance_to(centro) > limite
		var b_fora: bool = b.position.distance_to(centro) > limite
		if a_fora or b_fora:
			# Os dois no mesmo tick: perde quem esta mais longe
			if a_fora and (not b_fora or a.position.distance_to(centro) >= b.position.distance_to(centro)):
				fim = Fim.B_VENCEU
			else:
				fim = Fim.A_VENCEU
			break
	# Saiu sem ter sido empurrado (andando, esquivando ou no proprio golpe): erro de quem dirige, nao merito do outro
	var perdedor: Lutador = a if fim == Fim.B_VENCEU else b
	var saiu_sozinho: bool = fim != Fim.EMPATE and perdedor.estado != Lutador.Estado.ATORDOADO
	var resultado: Dictionary = {
		"fim": fim,
		"saiu_sozinho": saiu_sozinho,
		"estado_do_perdedor": perdedor.estado,
		"duracao": tempo,
		"golpes_a": a.golpes_acertados,
		"golpes_b": b.golpes_acertados,
		"tontura_a": a.tontura,
		"tontura_b": b.tontura,
		"pesados_a": a.pesados_acertados,
		"pesados_b": b.pesados_acertados,
		"esquivas_a": a.esquivas_boas,
		"esquivas_b": b.esquivas_boas,
	}
	a.free()
	b.free()
	Lutador.sem_visual = era_sem_visual
	return resultado


## Resumo de `quantas` lutas do mesmo confronto: {lutas, vitorias_a, vitorias_b, empates, saidas_sozinho, duracao_media, duracao_min, duracao_max}.
static func serie(
	galo_a: Galo, galo_b: Galo, nivel_a: int, nivel_b: int, quantas: int, semente: int, bal: Balanceamento = null,
	truque_b: String = ""
) -> Dictionary:
	var resumo: Dictionary = {
		"lutas": quantas, "vitorias_a": 0, "vitorias_b": 0, "empates": 0, "saidas_sozinho": 0,
		"duracao_media": 0.0, "duracao_min": INF, "duracao_max": 0.0,
	}
	var soma: float = 0.0
	for i: int in quantas:
		var r: Dictionary = lutar(galo_a, galo_b, nivel_a, nivel_b, semente + i * 104729, bal, null, truque_b)
		match r["fim"] as Fim:
			Fim.A_VENCEU:
				resumo["vitorias_a"] = int(resumo["vitorias_a"]) + 1
			Fim.B_VENCEU:
				resumo["vitorias_b"] = int(resumo["vitorias_b"]) + 1
			_:
				resumo["empates"] = int(resumo["empates"]) + 1
		if bool(r["saiu_sozinho"]):
			resumo["saidas_sozinho"] = int(resumo["saidas_sozinho"]) + 1
		var duracao: float = r["duracao"]
		soma += duracao
		resumo["duracao_min"] = minf(float(resumo["duracao_min"]), duracao)
		resumo["duracao_max"] = maxf(float(resumo["duracao_max"]), duracao)
	resumo["duracao_media"] = soma / maxf(float(quantas), 1.0)
	return resumo


static func _ia(galo: Galo, nivel: int, rng: RandomNumberGenerator, centro: Vector2) -> ControladorIA:
	var ia: ControladorIA = ControladorIA.new(Temperamento.por_id(galo.temperamento), NivelIA.por_numero(nivel), rng)
	ia.centro_do_ringue = centro
	return ia


static func _afastar(a: Lutador, b: Lutador) -> void:
	var minimo: float = (a.tamanho + b.tamanho) * CONTATO
	var entre: Vector2 = b.position - a.position
	var distancia: float = entre.length()
	if distancia >= minimo or distancia < 0.001:
		return
	var empurra: Vector2 = entre / distancia * (minimo - distancia) / 2.0
	a.position -= empurra
	b.position += empurra
