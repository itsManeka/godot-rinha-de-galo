class_name RegrasLuta
extends RefCounted

## Regras puras da luta: alcance, empurrao, tontura, folego e gorjeta. Sem no, sem RNG e sem relogio: tudo o que o
## `Lutador` decide com numero sai daqui, para o GUT e a simulacao medirem o mesmo calculo que o jogo usa.
## Papel de cada atributo: forca = empurrao; resistencia = absorve empurrao e segura a tontura; velocidade = movimento e
## recuperacao de folego; tamanho = alcance do golpe e tamanho do alvo.

## Meio comprimento do corpo de um galo de tamanho 1 (capsula de 26 px ao longo da frente).
const MEIO_CORPO: float = 13.0
## Velocidade de referencia para a recuperacao de folego.
const VELOCIDADE_REFERENCIA: float = 80.0


## Distancia maxima entre os centros para o golpe alcancar: contato dos corpos + alcance extra do atacante.
static func alcance(tamanho_atacante: float, tamanho_alvo: float, bal: Balanceamento) -> float:
	return (tamanho_atacante + tamanho_alvo) * MEIO_CORPO + bal.golpe_alcance * tamanho_atacante


## O golpe acerta? `direcao_golpe` e o angulo (rad) travado no inicio do golpe.
static func acerta(
	origem: Vector2, direcao_golpe: float, alvo: Vector2, alcance_px: float, bal: Balanceamento
) -> bool:
	var ate_alvo: Vector2 = alvo - origem
	if ate_alvo.length() > alcance_px:
		return false
	if ate_alvo.is_zero_approx():
		return true
	var desvio: float = absf(angle_difference(direcao_golpe, ate_alvo.angle()))
	return desvio <= deg_to_rad(bal.golpe_cone_graus)


## Multiplicador do golpe carregado para uma carga de 0 a `carga_max` segundos.
static func mult_pesado(carga: float, bal: Balanceamento) -> float:
	var fracao: float = clampf(carga / maxf(bal.carga_max, 0.001), 0.0, 1.0)
	return lerpf(bal.pesado_mult_min, bal.pesado_mult_max, fracao)


## Tontura base do golpe carregado para a mesma carga.
static func tontura_pesado(carga: float, bal: Balanceamento) -> float:
	var fracao: float = clampf(carga / maxf(bal.carga_max, 0.001), 0.0, 1.0)
	return lerpf(bal.tontura_pesado_min, bal.tontura_pesado_max, fracao)


## Quanto a tontura do alvo sobe: a resistencia segura.
static func ganho_tontura(base: float, resistencia_alvo: float, bal: Balanceamento) -> float:
	var ref: float = bal.tontura_resistencia_ref
	return base * ref / (ref + maxf(resistencia_alvo, 0.0))


## Velocidade inicial do empurrao (px/s). `tontura_alvo` ja com o ganho deste golpe.
static func empurrao(
	forca_atacante: float, resistencia_alvo: float, mult_golpe: float, tontura_alvo: float, bal: Balanceamento
) -> float:
	var base: float = maxf(
		bal.empurrao_base + bal.empurrao_por_ponto * (forca_atacante - resistencia_alvo), bal.empurrao_base * 0.5
	)
	return base * mult_golpe * (1.0 + tontura_alvo / 100.0 * bal.tontura_fator_empurrao)


## Distancia que o alvo desliza ate parar com a velocidade inicial `v` (freio constante).
static func distancia_do_empurrao(v: float, bal: Balanceamento) -> float:
	return v * v / (2.0 * maxf(bal.freio_ao_ser_atacado, 0.001))


## Recuperacao de folego por segundo de um galo com essa velocidade maxima.
static func regen_folego(velocidade_maxima: float, bal: Balanceamento) -> float:
	return bal.folego_regen * velocidade_maxima / VELOCIDADE_REFERENCIA


## Gorjeta da torcida: fracao do pote por feito de estilo. `feitos` = {vitoria: bool, duracao: float, virada: bool,
## pesados: int, esquivas: int}. Sem vitoria nao ha gorjeta.
static func fracao_gorjeta(feitos: Dictionary, bal: Balanceamento) -> float:
	if not bool(feitos.get("vitoria", false)):
		return 0.0
	var fracao: float = bal.gorjeta_base
	if float(feitos.get("duracao", INF)) <= bal.tempo_vitoria_rapida:
		fracao += bal.gorjeta_vitoria_rapida
	if bool(feitos.get("virada", false)):
		fracao += bal.gorjeta_virada
	if bool(feitos.get("saiu_do_ringue", false)):
		fracao += bal.gorjeta_saida_do_ringue
	fracao += bal.gorjeta_por_pesado * mini(int(feitos.get("pesados", 0)), bal.gorjeta_pesados_max)
	fracao += bal.gorjeta_por_esquiva * mini(int(feitos.get("esquivas", 0)), bal.gorjeta_esquivas_max)
	return fracao
