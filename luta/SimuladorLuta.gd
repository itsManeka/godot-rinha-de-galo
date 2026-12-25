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


## Opcoes (todas desligadas por padrao, e nesse caso a luta e a mesma de antes): `conexao_a` e `conexao_b` (nivel 1 a 5
## do vinculo; ausente = sem Conexao), `garra_a` (false = Conexao rachada do jogador: sem Garra nem Canto), `dom_b` e `canto_b` (o rival so tem o que a luta libera), `trena` e
## `minuto_final` (regras novas do fim de luta), `regra` (`RegraRingue.TORCIDA`: liga o apoio da plateia, que comeca
## onde o truque do chefe mandar).
## Resultado de uma luta: {fim, saiu_sozinho, duracao, golpes_a, golpes_b, tontura_a, tontura_b, pesados_a, pesados_b, esquivas_a, esquivas_b, canto_a, canto_b, pela_trena}.
static func lutar(
	galo_a: Galo,
	galo_b: Galo,
	nivel_a: int,
	nivel_b: int,
	semente: int,
	bal: Balanceamento = null,
	controlador_a: Controlador = null,
	truque_b: String = "",
	opcoes: Dictionary = {}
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
	if b.truque != null:
		b.truque.preparar(b)
		b.truque.semear(semente)
		var padrao: ControladorIA = b.truque.criar_controlador(
			Temperamento.por_id(galo_b.temperamento), NivelIA.por_numero(nivel_b)
		)
		if padrao != null:
			padrao.centro_do_ringue = centro
			padrao.rng = rng_b
			b.controlador = padrao
	# Dom Arvore confusa: o sorteio sai da semente, para a mesma semente repetir a luta
	a.atributo_sorteado = posmod(semente, Dom.ATRIBUTOS_DO_SORTEIO)
	b.atributo_sorteado = posmod(semente / Dom.ATRIBUTOS_DO_SORTEIO, Dom.ATRIBUTOS_DO_SORTEIO)
	if opcoes.has("conexao_a"):
		a.aplicar_conexao(int(opcoes["conexao_a"]), true, bool(opcoes.get("garra_a", true)))
	if opcoes.has("conexao_b"):
		b.aplicar_conexao(int(opcoes["conexao_b"]), bool(opcoes.get("dom_b", false)), bool(opcoes.get("canto_b", false)))
	# Cansaco do torneio do lado do jogador (depois da Conexao, que nao mexe no folego)
	a.cansar(int(opcoes.get("cansaco_a", 0)))
	# Reforco do rival no pos-jogo (`LutaPosJogo`), como no ringue
	b.turbinar(float(opcoes.get("fator_velocidade_b", 1.0)), float(opcoes.get("fator_forca_b", 1.0)))
	b.resistencia = roundi(float(b.resistencia) * float(opcoes.get("fator_resistencia_b", 1.0)))
	var com_trena: bool = bool(opcoes.get("trena", false))
	var com_minuto: bool = bool(opcoes.get("minuto_final", false))
	a.fisica_manual = true
	b.fisica_manual = true
	a.centro_do_ringue = centro
	b.centro_do_ringue = centro
	a.oponente = b
	b.oponente = a
	var apoio: ApoioDaTorcida = null
	if str(opcoes.get("regra", "")) == RegraRingue.TORCIDA:
		apoio = ApoioDaTorcida.new(b.truque.torcida_inicial() if b.truque != null else 0)
		apoio.ligar(a, b)
	var amplificadores: Amplificadores = null
	if str(opcoes.get("regra", "")) == RegraRingue.AMPLIFICADORES:
		amplificadores = Amplificadores.new()
	a.position = centro - Vector2(GeometriaRingue.DISTANCIA_ENTRADA, 0.0)
	b.position = centro + Vector2(GeometriaRingue.DISTANCIA_ENTRADA, 0.0)
	var tempo_total: float = float(
		b.truque.tempo_da_luta(regras.tempo_rinha) if b.truque != null else regras.tempo_rinha
	)
	var tempo: float = 0.0
	# Regra `torre`: o circulo encolhe; segundos que uma trapaca cortou do relogio
	var encolhido: float = 1.0
	var cortes: Array[int] = [0]
	var despertou: bool = false
	if b.truque != null:
		b.truque.cortou_o_relogio.connect(func(segundos: int) -> void: cortes[0] += segundos)
	var fim: Fim = Fim.EMPATE
	var pela_trena: bool = false
	GeometriaRingue.definir_fator_raio(1.0)
	var rounds: MelhorDeTres = null
	var duracao_anterior: float = 0.0
	if b.truque != null and b.truque.em_rounds():
		rounds = MelhorDeTres.new()
		b.truque.comecar_round(b, 0)
	while true:
		tempo += PASSO
		if com_minuto:
			GeometriaRingue.definir_fator_raio(GeometriaRingue.fator_minuto_final(tempo, tempo_total, regras))
		a.fracao_da_luta = tempo / tempo_total
		b.fracao_da_luta = tempo / tempo_total
		var regra: String = str(opcoes.get("regra", ""))
		# Depois do Despertar a casa para de mexer no ringue
		if regra == RegraRingue.TORRE and not despertou:
			encolhido = RegraRingue.encolher(
				encolhido, PASSO, b.truque.ritmo_do_encolhimento() if b.truque != null else 1.0
			)
			GeometriaRingue.definir_fator_raio(encolhido)
		if amplificadores != null:
			amplificadores.passo(PASSO, [a, b], centro)
		a.na_sombra = RegraRingue.na_sombra(regra, a.position.distance_to(centro), GeometriaRingue.raio_colisao())
		b.na_sombra = RegraRingue.na_sombra(regra, b.position.distance_to(centro), GeometriaRingue.raio_colisao())
		a.passo(a.controlador.comando(a, b, PASSO), PASSO)
		b.passo(b.controlador.comando(b, a, PASSO), PASSO)
		_afastar(a, b)
		var limite: float = GeometriaRingue.raio_colisao() + FOLGA_SAIDA
		var a_fora: bool = a.position.distance_to(centro) > limite
		var b_fora: bool = b.position.distance_to(centro) > limite
		# Truque do chefe: o continue segura a primeira saida
		if b_fora and b.truque != null and b.truque.segura_saida(b, centro):
			b_fora = false
			a_fora = a.position.distance_to(centro) > limite
		if a_fora or b_fora:
			# Os dois no mesmo tick: perde quem esta mais longe
			if a_fora and (not b_fora or a.position.distance_to(centro) >= b.position.distance_to(centro)):
				fim = Fim.B_VENCEU
			else:
				fim = Fim.A_VENCEU
		if fim == Fim.EMPATE:
			# A casa nao deixa o tempo acabar (PRORROGACAO) e a prateleira 13 abre o segundo tempo
			if tempo + float(cortes[0]) >= tempo_total and b.truque != null and b.truque.acabou_o_tempo(b):
				duracao_anterior += tempo
				tempo = 0.0
				cortes[0] = 0
			if b.truque != null and b.truque.pede_despertar():
				b.truque.despertar(b)
				despertou = true
				a.reposicionar(centro - Vector2(GeometriaRingue.DISTANCIA_ENTRADA, 0.0))
				b.reposicionar(centro + Vector2(GeometriaRingue.DISTANCIA_ENTRADA, 0.0))
				tempo_total = float(regras.tempo_rinha)
				duracao_anterior += tempo
				tempo = 0.0
				cortes[0] = 0
			if tempo + float(cortes[0]) < tempo_total:
				continue
		# Fim do tempo sem saida: a trena decide
		if fim == Fim.EMPATE and com_trena:
			var sentido: int = GeometriaRingue.decide_trena(
				a.tontura, b.tontura, a.position.distance_to(centro), b.position.distance_to(centro), regras
			)
			if sentido != 0:
				pela_trena = true
				fim = Fim.A_VENCEU if sentido > 0 else Fim.B_VENCEU
		if rounds == null or rounds.registrar(_sentido(fim)):
			break
		# Melhor de tres: os dois voltam inteiros e o chefe troca de jeito
		a.novo_round(centro - Vector2(GeometriaRingue.DISTANCIA_ENTRADA, 0.0))
		b.novo_round(centro + Vector2(GeometriaRingue.DISTANCIA_ENTRADA, 0.0))
		b.truque.comecar_round(b, rounds.jogados)
		duracao_anterior += tempo
		tempo = 0.0
		fim = Fim.EMPATE
		pela_trena = false
	if rounds != null:
		fim = _fim_do_sentido(rounds.vencedor())
	GeometriaRingue.definir_fator_raio(1.0)
	# Saiu sem ter sido empurrado (andando, esquivando ou no proprio golpe): erro de quem dirige, nao merito do outro
	var perdedor: Lutador = a if fim == Fim.B_VENCEU else b
	var saiu_sozinho: bool = fim != Fim.EMPATE and not pela_trena and perdedor.estado != Lutador.Estado.ATORDOADO
	var resultado: Dictionary = {
		"fim": fim,
		"saiu_sozinho": saiu_sozinho,
		"estado_do_perdedor": perdedor.estado,
		"duracao": duracao_anterior + tempo,
		"rounds": rounds.jogados if rounds != null else 1,
		"golpes_a": a.golpes_acertados,
		"golpes_b": b.golpes_acertados,
		"tontura_a": a.tontura,
		"tontura_b": b.tontura,
		"pesados_a": a.pesados_acertados,
		"pesados_b": b.pesados_acertados,
		"esquivas_a": a.esquivas_boas,
		"esquivas_b": b.esquivas_boas,
		"canto_a": a.canto_usado,
		"canto_b": b.canto_usado,
		"pela_trena": pela_trena,
		"torcida": apoio.valor if apoio != null else 0,
	}
	a.free()
	b.free()
	Lutador.sem_visual = era_sem_visual
	return resultado


## Resumo de `quantas` lutas do mesmo confronto: {lutas, vitorias_a, vitorias_b, empates, saidas_sozinho, duracao_media, duracao_min, duracao_max}.
static func serie(
	galo_a: Galo, galo_b: Galo, nivel_a: int, nivel_b: int, quantas: int, semente: int, bal: Balanceamento = null,
	truque_b: String = "", opcoes: Dictionary = {}
) -> Dictionary:
	var resumo: Dictionary = {
		"lutas": quantas, "vitorias_a": 0, "vitorias_b": 0, "empates": 0, "saidas_sozinho": 0,
		"duracao_media": 0.0, "duracao_min": INF, "duracao_max": 0.0,
	}
	var soma: float = 0.0
	for i: int in quantas:
		var r: Dictionary = lutar(galo_a, galo_b, nivel_a, nivel_b, semente + i * 104729, bal, null, truque_b, opcoes)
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


static func _sentido(fim: Fim) -> int:
	if fim == Fim.EMPATE:
		return 0
	return 1 if fim == Fim.A_VENCEU else -1


static func _fim_do_sentido(sentido: int) -> Fim:
	if sentido == 0:
		return Fim.EMPATE
	return Fim.A_VENCEU if sentido > 0 else Fim.B_VENCEU


static func _afastar(a: Lutador, b: Lutador) -> void:
	var minimo: float = (a.tamanho + b.tamanho) * CONTATO
	var entre: Vector2 = b.position - a.position
	var distancia: float = entre.length()
	if distancia >= minimo or distancia < 0.001:
		return
	var empurra: Vector2 = entre / distancia * (minimo - distancia) / 2.0
	a.position -= empurra
	b.position += empurra
