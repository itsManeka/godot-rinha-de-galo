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
@export var fator_vitoria: float = 0.25
@export var fator_empate: float = 0.1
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

@export_group("Movimento")
@export var aceleracao: float = 500.0
@export var friccao: float = 500.0
@export var freio_ao_ser_atacado: float = 200.0

@export_group("IA")
@export var troca_de_estado_min: float = 0.2
@export var troca_de_estado_max: float = 0.7
@export var perambular_min: float = 0.5
@export var perambular_max: float = 4.0
@export var perambular_chegada: float = 3.0
@export var atacar: float = 0.1
@export var centro_ringue_x_min: float = 92.0
@export var centro_ringue_x_max: float = 225.0
@export var centro_ringue_y_min: float = 50.0
@export var centro_ringue_y_max: float = 125.0
# Area onde o adversario sorteia o destino de perambular (px do mundo, de 0 ate o limite). Congelada no quadro em que a
# mecanica foi calibrada (nao segue o quadro da UI); a f855 recalcula como dado do quadro novo.
@export var perambular_limite_x: float = 320.0
@export var perambular_limite_y: float = 180.0


# Instancia unica carregada do .tres. Quem precisar alterar valores usa duplicate().
static func padrao() -> Balanceamento:
	if _padrao == null:
		_padrao = load(CAMINHO) as Balanceamento
	return _padrao
