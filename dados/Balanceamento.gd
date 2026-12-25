extends Resource

class_name Balanceamento

# Valores de economia e luta do jogo (f638). Fonte unica: dados/balanceamento.tres.
# Intervalos sao pares de float `<nome>_min`/`<nome>_max` (Vector2 e float32: 0.2 viraria 0.20000000298 e mudaria o
# valor passado a randf_range).

const CAMINHO := "res://dados/balanceamento.tres"

static var _padrao: Balanceamento = null

@export_group("Economia")
@export var dinheiro_inicial: float = 160.0
@export var entrada_rinha: float = 20.0
@export var pote_inicial_esquerda: float = 20.0
@export var pote_inicial_direita: float = 20.0
@export var preco_galo: float = 200.0
@export var preco_galo_especial: float = 500.0
@export var preco_racao: float = 100.0
@export var premio_rei_dos_galos: float = 5000.0
@export var fator_racao: float = 0.1
@export var cheat_dinheiro: float = 500.0

@export_group("Plateia")
@export var aposta_plateia_min: float = 2.0
@export var aposta_plateia_max: float = 20.0
@export var intervalo_aposta_min: float = 1.5
@export var intervalo_aposta_max: float = 3.5

@export_group("Luta")
@export var tempo_rinha: int = 60
@export var tempo_ko: float = 1.5
## Minuto final: nos ultimos `minuto_final_segundos` o raio do ringue encolhe `minuto_final_encolhe` (fracao) em
## `minuto_final_duracao` segundos.
@export var minuto_final_segundos: float = 15.0
@export var minuto_final_encolhe: float = 0.2
@export var minuto_final_duracao: float = 3.0
## Trena do Fiscal: no fim do tempo, com diferenca de tontura menor que `trena_diferenca`, vence quem esta mais perto do
## centro; empate so se a distancia tambem empatar (diferenca menor que `trena_empate_px`).
@export var trena_diferenca: float = 5.0
@export var trena_empate_px: float = 1.0

@export_group("Movimento")
@export var aceleracao: float = 900.0
@export var friccao: float = 900.0
@export var freio_ao_ser_atacado: float = 400.0

@export_group("IA")
@export var troca_de_estado_min: float = 0.2
@export var troca_de_estado_max: float = 0.7
@export var perambular_min: float = 0.5
@export var perambular_max: float = 4.0
@export var perambular_chegada: float = 3.0
@export var atacar: float = 0.1
@export_group("Golpe")
## Golpe leve: preparo (visivel), janela ativa (acerta 1 vez) e recuperacao (aberto), em s.
@export var golpe_preparo: float = 0.16
@export var golpe_ativo: float = 0.08
@export var golpe_recuperacao: float = 0.22
## Alcance extra alem do contato dos corpos (px, multiplicado pelo tamanho do atacante).
@export var golpe_alcance: float = 14.0
## Meio-angulo do cone do golpe, em graus, a partir da direcao travada no inicio do golpe.
@export var golpe_cone_graus: float = 55.0
## Velocidade do passo a frente durante a janela ativa (px/s).
@export var golpe_avanco: float = 70.0
## Golpe carregado: segurar o ataque alem do preparo carrega; soltar dispara.
@export var carga_max: float = 0.9
@export var carga_movimento: float = 0.35
@export var pesado_preparo: float = 0.1
@export var pesado_ativo: float = 0.1
@export var pesado_recuperacao: float = 0.42
@export var pesado_mult_min: float = 1.25
@export var pesado_mult_max: float = 1.6
## Empurrao (px/s) = base + por_ponto * (forca do atacante - resistencia do alvo), nunca abaixo de metade da base.
@export var empurrao_base: float = 45.0
@export var empurrao_por_ponto: float = 0.25
## Tempo que um aperto de ataque fora de hora fica guardado (s).
@export var buffer_ataque: float = 0.15

@export_group("Tontura")
@export var tontura_leve: float = 11.0
@export var tontura_pesado_min: float = 16.0
@export var tontura_pesado_max: float = 30.0
## Quanto cada 100% de tontura soma ao multiplicador do empurrao.
@export var tontura_fator_empurrao: float = 1.0
## Ganho de tontura = base * ref / (ref + resistencia).
@export var tontura_resistencia_ref: float = 50.0
## A partir desta tontura o galo parado mostra o clipe de tonto.
@export var tontura_perigo: float = 100.0

@export_group("Folego")
@export var folego_max: float = 100.0
## Recuperacao por segundo para um galo de velocidade 80.
@export var folego_regen: float = 22.0
@export var folego_pausa: float = 0.5
@export var custo_leve: float = 14.0
@export var custo_pesado: float = 30.0
@export var custo_esquiva: float = 24.0

@export_group("Esquiva")
@export var esquiva_duracao: float = 0.24
@export var esquiva_invulneravel: float = 0.18
@export var esquiva_velocidade: float = 160.0
@export var esquiva_recuperacao: float = 0.1

@export_group("Sensacao")
@export var hitstop_leve: float = 0.05
@export var hitstop_pesado: float = 0.11
@export var tremida_leve: float = 1.5
@export var tremida_pesado: float = 4.0
@export var tremida_duracao: float = 0.18

@export_group("Pagamento")
## Cache fixo por vitoria na luta de rua; a gorjeta da torcida soma por cima.
@export var cache_vitoria: float = 30.0
@export var cache_empate: float = 10.0
## Gorjeta: fracao do pote da torcida entregue por cada feito de estilo.
@export var gorjeta_base: float = 0.1
@export var gorjeta_vitoria_rapida: float = 0.15
@export var tempo_vitoria_rapida: float = 20.0
@export var gorjeta_virada: float = 0.15
## Vitoria por saida do ringue (nao por tempo): fracao extra da gorjeta, e +fama na primeira vitoria de campanha.
@export var gorjeta_saida_do_ringue: float = 0.2
@export var fama_saida_do_ringue: int = 1
@export var gorjeta_por_pesado: float = 0.03
@export var gorjeta_pesados_max: int = 5
@export var gorjeta_por_esquiva: float = 0.02
@export var gorjeta_esquivas_max: int = 5

@export_group("Racao")
## Maximo de racoes por galo.
@export var racao_teto: int = 5

# Geometria do ringue (centro, limites de perambular e de retorno ao centro): `GeometriaRingue`, nao mora aqui (f855 T4).


# Instancia unica carregada do .tres. Quem precisar alterar valores usa duplicate().
static func padrao() -> Balanceamento:
	if _padrao == null:
		_padrao = load(CAMINHO) as Balanceamento
	return _padrao
