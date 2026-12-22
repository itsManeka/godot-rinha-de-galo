extends Node

enum resultado {
	GANHOU,
	PERDEU,
	EMPATE,
	REI_DOS_GALOS
}

enum tipo_luta {
	RINHA,
	REI_DOS_GALOS
}

var resultado_luta: Variant = null
var valor_aposta : float = 0.00
var galo_selecionado : Galo = null
var galo_inimigo: Galo = null
var tipo_luta_iniciado: Variant = null
var campeao: int = -1
## Nivel da IA do adversario da proxima luta (1 a 5; `dados/ia/`). Quem abre a luta define.
var nivel_ia: int = NivelIA.PADRAO
## Feitos de estilo da ultima luta (`Ringue.feitos`), lidos pela tela de resultado para a gorjeta da torcida.
var feitos_luta: Dictionary = {}

# Seed efetiva do boot (decidida ou sorteada).
var semente_rng: int = 0

# RNG da plateia (f642): vive no Global para a sequencia continuar entre lutas; o Ringue so a usa, sem consumir a RNG global.
var rng_plateia: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	aplicar_semente(SeedSource.decide(SeedSource.read_raw(), OS.is_debug_build()))
	# Entrada direta de debug (`--tela=`/`?tela=`): adiada ate todos os autoloads estarem prontos; release ignora
	var alvo_tela: Dictionary = TelaDebug.alvo_do_ambiente()
	if not alvo_tela.is_empty():
		_abrir_tela_debug.call_deferred(alvo_tela)

func _abrir_tela_debug(alvo: Dictionary) -> void:
	TelaDebug.aplicar(alvo, get_tree().change_scene_to_file)

# Em runtime so o _ready chama: recriar rng_plateia reinicia a sequencia da plateia (os testes chamam direto).
func aplicar_semente(semente: Variant) -> void:
	if semente == null:
		randomize()
		semente_rng = randi()
	else:
		var valor_semente: int = semente
		seed(valor_semente)
		semente_rng = valor_semente
	rng_plateia = RandomNumberGenerator.new()
	rng_plateia.seed = semente_rng

func set_dados_luta(resultado_: Variant, aposta: float) -> void:
	resultado_luta = resultado_
	valor_aposta = aposta

func get_resultado_luta() -> Variant:
	return resultado_luta
	
func get_valor_aposta() -> float:
	return valor_aposta
	
func set_galo_selecionado(galo : Galo) -> void:
	galo_selecionado = galo

func get_galo_selecionado() -> Galo:
	return galo_selecionado
	
func set_galo_inimigo(galo : Galo) -> void:
	galo_inimigo = galo
	
func get_galo_inimigo() -> Galo:
	return galo_inimigo

func set_tipo_luta_iniciado(tipo: Variant) -> void:
	tipo_luta_iniciado = tipo
	
func get_tipo_luta_iniciado() -> Variant:
	return tipo_luta_iniciado

func reseta_campeao() -> void:
	campeao = -1

func proximo_campeao() -> void:
	campeao += 1

func get_campeao() -> int:
	return campeao

func get_nome_campeao() -> Variant:
	match campeao:
		0:
			return "Wendel"
		1:
			return "Viniboy"
		2:
			return "Wilk"
		3:
			return "Maneka"
		4:
			return "Laerte"
	return null

func get_galo_campeao() -> Galo:
	match campeao:
		0:
			return GaloManager.get_galo_por_raca("Galo 16 Bits")
		1:
			return GaloManager.get_galo_por_raca("e-Galo")
		2:
			return GaloManager.get_galo_por_raca("Galo-sem-cabeça")
		3:
			return GaloManager.get_galo_por_raca("HellGalo")
		4:
			return GaloManager.get_galo_por_raca("Galo 3D")
	return null
