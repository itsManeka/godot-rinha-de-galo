class_name ArteRingue
extends RefCounted

## Arte do ringue por fase (`BairroDef.ringue`): o ladrilho do chao e o circulo. Cada ringue da esteira entrega dois PNG
## com as mesmas medidas do padrao; id vazio, desconhecido ou sem arquivo cai no padrao.

const PADRAO: String = "padrao"
const CHAO_PADRAO: String = "res://assets/luta480/chao_ringue.png"
const CIRCULO_PADRAO: String = "res://assets/ringue/ringue_padrao.png"
const CHAO: String = "res://assets/luta480/chao_%s.png"
const CIRCULO: String = "res://assets/ringue/ringue_%s.png"


static func e_padrao(id: String) -> bool:
	return id == "" or id == PADRAO or not ResourceLoader.exists(CIRCULO % id) or not ResourceLoader.exists(CHAO % id)


static func chao(id: String) -> Texture2D:
	return load(CHAO_PADRAO if e_padrao(id) else CHAO % id) as Texture2D


static func circulo(id: String) -> Texture2D:
	return load(CIRCULO_PADRAO if e_padrao(id) else CIRCULO % id) as Texture2D
