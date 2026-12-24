class_name ControladorIA
extends Controlador

## IA da luta. Usa o mesmo `Lutador` do jogador: todo golpe dela tem o preparo visivel e gasta folego.
## `Temperamento` (da raca) diz o jeito; `NivelIA` (da luta) diz a competencia. Toda escolha por sorteio acontece nas
## decisoes (a cada `tempo_reacao`), nunca por frame: o comportamento nao muda com o fps. `rng` e injetavel.
##
## Ordem do tick: (1) segurar/soltar a carga em curso; (2) reagir a golpe que ve sair (esquiva, com atraso de reacao);
## (3) punir golpe errado; (4) decidir de tempos em tempos (atacar, leve ou carregado, e como se mover); (5) mover.

enum Intencao { APROXIMAR, MANTER, RECUAR, CENTRO, PARAR }

## Acima desta fracao do raio do ringue a IA larga tudo e volta para o centro.
const BORDA_PERIGO: float = 0.72
## Adversario acima desta fracao do raio esta "na borda": vale a pena apertar.
const BORDA_ALVO: float = 0.6
## Faixa em torno da distancia preferida em que a IA so circula.
const FAIXA: float = 0.15
const RECUO_APOS_GOLPE: float = 0.45
## Finta (Gambá Fingido): o preparo do golpe leve e desfeito este tempo depois de comecar (o preparo leve dura 0,16 s).
const FINTA_CANCELA_EM: float = 0.08
## Regra `escuro`: o golpe de um rival fora da luz aparece este tanto (s) mais tarde.
const ATRASO_NO_ESCURO: float = 0.06
## Dom Barba de Mestre: a chance de esquivar do golpe carregado cresce por este fator.
const CHANCE_DA_BARBA: float = 1.4

var temperamento: Temperamento = null
var nivel: NivelIA = null
var rng: RandomNumberGenerator = null
## Flag de debug `iaparada`: nao inicia nada (nem anda, nem ataca, nem esquiva).
var parada: bool = false
## Multiplica o intervalo entre golpes do nível (o tutorial deixa a IA lenta).
var fator_intervalo: float = 1.0
## Manja o rival (truque `manjado`): esquiva mais do golpe que ele mais usa.
var estuda_o_rival: bool = false
## Golpes do rival antes de haver um mais usado, e quanto a chance de esquiva cresce quando o golpe e esse.
const GOLPES_PARA_MANJAR: int = 3
const FATOR_DO_MANJADO: float = 2.0
## Centro e raio do ringue; vazio usa `GeometriaRingue`.
var centro_do_ringue: Variant = null
## Finta a cada N s (0 = nenhuma): comeca um golpe leve e o desfaz logo no preparo, para atrair a esquiva do rival.
var finta_intervalo: float = 0.0
var _proxima_finta: float = 0.0
var _finta_em: float = 0.0

var _relogio: float = 0.0
var _proxima_decisao: float = 0.0
var _proximo_ataque: float = 0.0
var _intencao: Intencao = Intencao.APROXIMAR
var _lado: float = 1.0
var _quer_atacar: bool = false
var _quer_pesado: bool = false
var _soltar_em: float = 0.0
var _recuar_ate: float = 0.0
var _golpe_visto: int = -1
var _vai_esquivar: bool = false
var _esquivar_em: float = 0.0
var _erros_vistos: int = 0
var _meus_golpes: int = 0


## Quanto do reflexo de esquiva vale contra um Canto (o grito avisa: mais facil de ler que um golpe comum).
const REACAO_AO_CANTO: float = 1.5

var _canto_visto: bool = false
var _reage_ao_canto: bool = false

## Regra `amplificadores`: acima desta fracao do raio o tranco pode jogar o galo para fora.
const BORDA_DO_TRANCO: float = 0.4
## Chance de perceber o aviso = `mult_esquiva` do nivel vezes isto (no maximo `PERCEBE_MAXIMO`).
const PERCEBE_O_TRANCO: float = 0.75
const PERCEBE_MAXIMO: float = 0.95

var _aviso_visto: bool = false
var _foge_do_aviso: bool = false
var _foge_em: float = 0.0


func _foge_do_tranco(eu: Lutador, minha_borda: float) -> bool:
	if eu.tranco_em == INF:
		_aviso_visto = false
		return false
	if not _aviso_visto:
		_aviso_visto = true
		_foge_do_aviso = rng.randf() < minf(nivel.mult_esquiva * PERCEBE_O_TRANCO, PERCEBE_MAXIMO)
		_foge_em = _relogio + nivel.tempo_reacao
	return (
		_foge_do_aviso
		and _relogio >= _foge_em
		and eu.estado == Lutador.Estado.LIVRE
		and minha_borda > BORDA_DO_TRANCO
	)


func _init(
	temperamento_da_raca: Temperamento = null, nivel_da_luta: NivelIA = null, sorteio: RandomNumberGenerator = null
) -> void:
	temperamento = temperamento_da_raca if temperamento_da_raca != null else Temperamento.por_id("")
	nivel = nivel_da_luta if nivel_da_luta != null else NivelIA.por_numero(NivelIA.PADRAO)
	rng = sorteio
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.seed = randi()


func comando(eu: Lutador, outro: Lutador, delta: float) -> Comando:
	var cmd: Comando = Comando.new()
	if parada or outro == null:
		return cmd
	# Dom Franja: o rival que perdeu a mira nao decide nada por um instante
	if eu.sem_mira():
		return cmd
	_relogio += delta
	var bal: Balanceamento = eu.bal
	var ate_outro: Vector2 = outro.global_position - eu.global_position
	var distancia: float = ate_outro.length()
	var frente: Vector2 = ate_outro / distancia if distancia > 0.001 else Vector2.RIGHT
	var alcance: float = RegrasLuta.alcance(eu.tamanho, outro.tamanho, bal) * eu.valor_do_dom(Dom.ALCANCE)
	var centro: Vector2 = _centro()
	var raio: float = GeometriaRingue.raio_colisao()
	var minha_borda: float = eu.global_position.distance_to(centro) / raio
	var borda_do_outro: float = outro.global_position.distance_to(centro) / raio

	# (0) Finta: comeca um golpe leve e o desfaz no comeco do preparo (ver `FINTA_CANCELA_EM`)
	if _finta_em > 0.0:
		if eu.estado == Lutador.Estado.PREPARANDO:
			if _relogio >= _finta_em:
				_finta_em = 0.0
				eu.cancelar_preparo()
			return cmd
		_finta_em = 0.0
	elif (
		finta_intervalo > 0.0
		and _relogio >= _proxima_finta
		and eu.estado == Lutador.Estado.LIVRE
		and not _quer_atacar
		and distancia <= alcance * 0.92
	):
		_proxima_finta = _relogio + finta_intervalo
		_finta_em = _relogio + FINTA_CANCELA_EM
		cmd.atacar = true
		return cmd

	# (1) Golpe em curso: segura o botao pelo preparo se quer carregar e solta na hora marcada
	if eu.estado == Lutador.Estado.PREPARANDO:
		cmd.atacar = _quer_pesado
		return cmd
	if eu.estado == Lutador.Estado.CARREGANDO:
		_quer_pesado = false
		# Solta antes se o alvo fugiu do alcance ou vai golpear primeiro
		var fugiu: bool = distancia > alcance * 1.35
		cmd.atacar = _relogio < _soltar_em and not fugiu
		cmd.direcao = frente
		return cmd
	if eu.ataques_iniciados != _meus_golpes:
		# Acabou de golpear: bate e sai, conforme o temperamento
		_meus_golpes = eu.ataques_iniciados
		if rng.randf() < temperamento.recuar_apos_golpe:
			_recuar_ate = _relogio + RECUO_APOS_GOLPE

	# (1a) Tranco anunciado no chao: quem percebe a tempo (nivel alto percebe mais e antes) sai da borda
	if _foge_do_tranco(eu, minha_borda):
		cmd.direcao = (centro - eu.global_position).normalized()
		return cmd

	# (1b) Canto: so com a Garra cheia e o rival no alcance do Canto deste temperamento (espelho: so contra golpe)
	var canto_id: String = eu.canto_do_temperamento()
	if (
		eu.pode_cantar()
		and distancia <= alcance * Canto.alcance_da_ia(canto_id)
		and (canto_id != Canto.ESPELHO or outro.esta_golpeando())
	):
		cmd.canto = true
		return cmd

	# (2) Reacao ao golpe do adversario: uma decisao de esquiva por golpe visto
	if outro.esta_golpeando() and distancia <= alcance * 1.4:
		# Quem estuda o rival decide de novo quando a bicada vira golpe carregado
		var visto: int = outro.ataques_iniciados * 2 + int(estuda_o_rival and outro.golpe_pesado())
		if _golpe_visto != visto:
			_golpe_visto = visto
			var chance: float = temperamento.chance_esquiva * nivel.mult_esquiva
			if estuda_o_rival and manjou(outro.ataques_iniciados, outro.golpes_carregados, outro.golpe_pesado()):
				chance *= FATOR_DO_MANJADO
			var antes: float = eu.valor_do_dom(Dom.ANTECIPA_CARREGADO) if outro.golpe_pesado() else 0.0
			if antes > 0.0:
				chance *= CHANCE_DA_BARBA
			_vai_esquivar = rng.randf() < chance
			# Dom Plymouth Rock: o golpe do rival aparece mais tarde para a IA (0 sem Dom); no escuro tambem
			_esquivar_em = (
				_relogio + nivel.tempo_reacao * rng.randf_range(0.5, 1.0) + outro.valor_do_dom(Dom.AVISO_ATRASADO) - antes
				+ (ATRASO_NO_ESCURO if outro.na_sombra else 0.0)
			)
		if _vai_esquivar and _relogio >= _esquivar_em and eu.estado == Lutador.Estado.LIVRE:
			_vai_esquivar = false
			if eu.pode_pagar(eu.custo_da_esquiva()):
				cmd.esquivar = true
				cmd.direcao = _lado_seguro(eu.global_position, frente, centro)
				return cmd

	# (2b) Canto do adversario: o nome gritado avisa. Uma decisao por Canto: sair do caminho (ou, contra o espelho,
	# segurar o golpe ate a postura acabar).
	if outro.estado == Lutador.Estado.CANTANDO:
		if not _canto_visto:
			_canto_visto = true
			_reage_ao_canto = rng.randf() < temperamento.chance_esquiva * nivel.mult_esquiva * REACAO_AO_CANTO
		if _reage_ao_canto:
			if outro.canto_do_temperamento() == Canto.ESPELHO:
				cmd.direcao = -frente
				return cmd
			if eu.estado == Lutador.Estado.LIVRE and eu.pode_pagar(eu.custo_da_esquiva()):
				_reage_ao_canto = false
				cmd.esquivar = true
				cmd.direcao = _lado_seguro(eu.global_position, frente, centro)
				return cmd
	else:
		_canto_visto = false

	# (3) Punir golpe errado do adversario
	if outro.golpes_errados != _erros_vistos:
		_erros_vistos = outro.golpes_errados
		if rng.randf() < temperamento.chance_punir:
			_quer_atacar = true
			_quer_pesado = false
			_proximo_ataque = minf(_proximo_ataque, _relogio + nivel.tempo_reacao * 0.5)

	# (4) Decisao periodica
	if _relogio >= _proxima_decisao:
		_proxima_decisao = _relogio + nivel.tempo_reacao
		_decidir(minha_borda, borda_do_outro)

	# Golpe decidido, no alcance e com folego
	if (
		_quer_atacar
		and eu.estado == Lutador.Estado.LIVRE
		and distancia <= alcance * 0.92
		and _relogio >= _proximo_ataque
	):
		var custo: float = bal.custo_pesado if _quer_pesado else bal.custo_leve
		if eu.pode_pagar(custo):
			_quer_atacar = false
			_proximo_ataque = _relogio + nivel.intervalo_ataque * fator_intervalo
			if _quer_pesado:
				_soltar_em = _relogio + bal.golpe_preparo + rng.randf_range(0.35, 1.0) * bal.carga_max
			cmd.atacar = true
			return cmd

	# (5) Movimento
	cmd.direcao = _mover(eu, frente, distancia, alcance, centro, minha_borda)
	return cmd


func _decidir(minha_borda: float, borda_do_outro: float) -> void:
	if rng.randf() < nivel.hesitacao:
		_intencao = Intencao.PARAR
		return
	if rng.randf() < 0.35:
		_lado = -_lado
	var vontade: float = temperamento.agressividade
	if borda_do_outro >= BORDA_ALVO:
		vontade += 0.3
	if not _quer_atacar and rng.randf() < vontade:
		_quer_atacar = true
		var pesado: float = temperamento.chance_pesado
		if borda_do_outro >= BORDA_ALVO:
			pesado += 0.2
		_quer_pesado = rng.randf() < pesado
	if minha_borda > BORDA_PERIGO or (minha_borda > 0.4 and rng.randf() < temperamento.guarda_centro):
		_intencao = Intencao.CENTRO
	elif _quer_atacar:
		_intencao = Intencao.APROXIMAR
	else:
		_intencao = Intencao.MANTER


func _mover(
	eu: Lutador, frente: Vector2, distancia: float, alcance: float, centro: Vector2, minha_borda: float
) -> Vector2:
	var para_o_centro: Vector2 = (centro - eu.global_position).normalized()
	var de_lado: Vector2 = frente.orthogonal() * _lado
	if minha_borda > BORDA_PERIGO:
		# Na borda: sai pelo lado que leva ao centro, sem dar as costas de graca
		return (para_o_centro + de_lado * 0.4).normalized()
	if _relogio < _recuar_ate:
		return (-frente + de_lado * 0.6).normalized()
	match _intencao:
		Intencao.PARAR:
			return Vector2.ZERO
		Intencao.CENTRO:
			if minha_borda < 0.15:
				return Vector2.ZERO
			return para_o_centro
		Intencao.APROXIMAR:
			return frente
		Intencao.RECUAR:
			return -frente
	var preferida: float = alcance * temperamento.distancia_preferida
	if distancia > preferida * (1.0 + FAIXA):
		return frente
	if distancia < preferida * (1.0 - FAIXA):
		return (-frente + de_lado * temperamento.circular).normalized()
	return de_lado * temperamento.circular


## O golpe que vem (`pesado` ou bicada) e o que o rival mais usou ate aqui.
static func manjou(golpes: int, carregados: int, pesado: bool) -> bool:
	if golpes < GOLPES_PARA_MANJAR:
		return false
	return (carregados * 2 > golpes) == pesado


## Direcao de esquiva: de lado em relacao ao golpe, para o lado que aproxima do centro.
func _lado_seguro(posicao: Vector2, frente: Vector2, centro: Vector2) -> Vector2:
	var lado: Vector2 = frente.orthogonal()
	if (posicao + lado).distance_to(centro) > (posicao - lado).distance_to(centro):
		lado = -lado
	return lado


func _centro() -> Vector2:
	if centro_do_ringue != null:
		return centro_do_ringue as Vector2
	return GeometriaRingue.centro()
