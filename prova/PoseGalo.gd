class_name PoseGalo
extends RefCounted

# Pose procedural do galo 3D low-poly (f678 T3). Funcao pura: fase -> pose, sem AnimationPlayer, sem RNG, sem estado.
# Pose = Dictionary {nome_da_parte: {"posicao": Vector3, "rotacao": Vector3}}, deslocamento em metros e rotacao em
# radianos relativos ao repouso. Os nomes de parte sao os de MontadorGalo (chaves para aplicar em T4).
# Lado esquerdo = espelho do direito: X da posicao invertido, Y e Z da rotacao invertidos, o resto igual.

const PARTES: PackedStringArray = ["PernaEsq", "PernaDir", "Corpo", "Pescoco", "Cabeca", "Bico", "Crista", "Cauda"]

const ANDAR_AMP_PERNA: float = 0.5
const ANDAR_AMP_CABECA: float = 0.08
const ANDAR_AMP_CAUDA: float = 0.15
const ANDAR_AMP_SOBE_CORPO: float = 0.02
const GOLPE_AVANCO_CORPO: float = 0.12
const GOLPE_AVANCO_CABECA: float = 0.2
const GOLPE_BICO_BAIXO: float = 0.45
const GOLPE_CAUDA: float = 0.2


static func pose_andar(fase: float, espelho: bool = false) -> Dictionary:
	var t: float = TAU * fposmod(fase, 1.0)
	var balanco: float = sin(t)
	var sobe: float = ANDAR_AMP_SOBE_CORPO * (1.0 - cos(2.0 * t)) * 0.5
	var cabeca_rot: Vector3 = Vector3(-ANDAR_AMP_CABECA * balanco, 0.0, 0.0)
	var pose: Dictionary = {
		"PernaEsq": _parte(Vector3.ZERO, Vector3(ANDAR_AMP_PERNA * balanco, 0.0, 0.0)),
		"PernaDir": _parte(Vector3.ZERO, Vector3(-ANDAR_AMP_PERNA * balanco, 0.0, 0.0)),
		"Corpo": _parte(Vector3(0.0, sobe, 0.0), Vector3.ZERO),
		"Pescoco": _parte(Vector3.ZERO, cabeca_rot),
		"Cabeca": _parte(Vector3.ZERO, cabeca_rot),
		"Bico": _parte(Vector3.ZERO, cabeca_rot),
		"Crista": _parte(Vector3.ZERO, cabeca_rot),
		"Cauda": _parte(Vector3.ZERO, Vector3(0.0, ANDAR_AMP_CAUDA * balanco, 0.0)),
	}
	return _espelhar(pose) if espelho else pose


static func pose_golpe(fase: float, espelho: bool = false) -> Dictionary:
	var g: float = sin(PI * fposmod(fase, 1.0))
	var avanco_cabeca: Vector3 = Vector3(0.0, 0.0, -GOLPE_AVANCO_CABECA * g)
	var bico_rot: Vector3 = Vector3(GOLPE_BICO_BAIXO * g, 0.0, 0.0)
	var pose: Dictionary = {
		"PernaEsq": _parte(Vector3.ZERO, Vector3.ZERO),
		"PernaDir": _parte(Vector3.ZERO, Vector3.ZERO),
		"Corpo": _parte(Vector3(0.0, 0.0, -GOLPE_AVANCO_CORPO * g), Vector3.ZERO),
		"Pescoco": _parte(avanco_cabeca * 0.5, Vector3.ZERO),
		"Cabeca": _parte(avanco_cabeca, bico_rot),
		"Bico": _parte(avanco_cabeca, bico_rot),
		"Crista": _parte(avanco_cabeca, bico_rot),
		"Cauda": _parte(Vector3.ZERO, Vector3(GOLPE_CAUDA * g, 0.0, 0.0)),
	}
	return _espelhar(pose) if espelho else pose


static func _parte(posicao: Vector3, rotacao: Vector3) -> Dictionary:
	return {"posicao": posicao, "rotacao": rotacao}


static func _espelhar(pose: Dictionary) -> Dictionary:
	var espelhada: Dictionary = {}
	for nome: String in PARTES:
		var parte: Dictionary = pose[nome]
		var pos: Vector3 = parte["posicao"]
		var rot: Vector3 = parte["rotacao"]
		espelhada[nome] = _parte(Vector3(-pos.x, pos.y, pos.z), Vector3(rot.x, -rot.y, -rot.z))
	return espelhada
