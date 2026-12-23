class_name Classe
extends RefCounted

## Classe do Sindicato (game design, secao 10): vem da historia, derivada do progresso da campanha (nada vai ao save).
## Zero no inicio; Delta ao registrar-se (introducao da Vila Pintinho); Gama ao vencer o Wendel; Beta ao fechar a
## Estrada Velha (Wilk); Alpha ao fechar a Arena (Laerte). As duas ultimas fases ainda nao tem dado.

enum { ZERO, DELTA, GAMA, BETA, ALPHA }

const NOMES: PackedStringArray = ["Zero", "Delta", "Gama", "Beta", "Alpha"]
const LETRAS: PackedStringArray = ["0", "Δ", "Γ", "β", "α"]
## Grau maximo de treino por Classe.
const GRAU_DE_TREINO: PackedInt32Array = [0, 2, 4, 6, 8]
## Nivel maximo das estruturas da granja por Classe (secao 7.2: 2 na fase 3, 3 na 5, 4 na 6, 5 na 7).
const NIVEL_DE_ESTRUTURA: PackedInt32Array = [1, 2, 2, 4, 5]
const NUMERO_DA_FICHA: int = 13
const FASE_DO_REGISTRO: String = "vila_pintinho"
const CHEFE_DA_GAMA: String = "vila_wendel"
const FASE_DA_BETA: String = "estrada_velha"
const FASE_DA_ALPHA: String = "arena_alpha_zero"


static func do_progresso(
	campanha: CampanhaDef, vencidas: PackedStringArray, feitas: PackedStringArray, vistas: PackedStringArray
) -> int:
	if _concluida(campanha, FASE_DA_ALPHA, vencidas):
		return ALPHA
	if _concluida(campanha, FASE_DA_BETA, vencidas):
		return BETA
	if vencidas.has(CHEFE_DA_GAMA):
		return GAMA
	if vistas.has(FASE_DO_REGISTRO):
		return DELTA
	var vila: BairroDef = Campanha.bairro_por_id(campanha, FASE_DO_REGISTRO)
	if vila != null and Campanha.progresso_do_bairro(vila, feitas).x > 0:
		return DELTA
	return ZERO


static func _concluida(campanha: CampanhaDef, id: String, vencidas: PackedStringArray) -> bool:
	var bairro: BairroDef = Campanha.bairro_por_id(campanha, id)
	return bairro != null and Campanha.bairro_concluido(bairro, vencidas)


## "Delta Δ  Nº 13" (a ficha do roteiro).
static func cracha(classe: int) -> String:
	var c: int = clampi(classe, ZERO, ALPHA)
	return "%s %s · Nº %d" % [LETRAS[c], NOMES[c], NUMERO_DA_FICHA]
