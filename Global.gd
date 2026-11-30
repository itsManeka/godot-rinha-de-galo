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

func _ready() -> void:
	var semente: Variant = SeedSource.decide(SeedSource.read_raw(), OS.is_debug_build())
	if semente == null:
		randomize()
	else:
		var valor_semente: int = semente
		seed(valor_semente)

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
