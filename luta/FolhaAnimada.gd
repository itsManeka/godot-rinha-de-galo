class_name FolhaAnimada
extends RefCounted

## Leitor puro da folha da esteira (JSON do spritekiln ao lado da textura): `frames` traz o retangulo e a duracao (ms) de
## cada quadro; `meta.animations` traz, por clipe, o laco e as direcoes com as chaves dos quadros; `meta.mirrors` traz a
## direcao espelhada e a de origem (`w` = `e` com flip). Nao toca em no: quem usa pede o quadro (Rect2) e o tempo. Arquivo
## ausente ou JSON invalido devolve folha vazia (sem clipe, sem quadro).

var _quadros: Dictionary = {}
var _clipes: Dictionary = {}
var _espelhos: Dictionary = {}


static func de_texto(texto: String) -> FolhaAnimada:
	return de_dados(JSON.parse_string(texto))


## Folha de um `JSON` ja lido (`JSON.data`). Dado que nao e dicionario: folha vazia.
static func de_dados(dados: Variant) -> FolhaAnimada:
	var folha: FolhaAnimada = FolhaAnimada.new()
	if dados is Dictionary:
		folha._ler(dados as Dictionary)
	return folha


## Carrega o JSON como recurso (como o `ManifestoArte`: o arquivo da esteira entra no pck). Ausente ou ilegivel: vazia.
static func carregar(caminho: String) -> FolhaAnimada:
	if not ResourceLoader.exists(caminho):
		return FolhaAnimada.new()
	var recurso: JSON = load(caminho) as JSON
	if recurso == null:
		return FolhaAnimada.new()
	return de_dados(recurso.data)


## Indice do quadro que mostra o instante `ms` (contado desde o inicio do clipe). Com laco, o tempo volta ao primeiro
## quadro; sem laco, devolve -1 quando o clipe ja passou do fim (o chamador volta ao parado). Lista vazia: -1.
static func quadro_em(lista: Array[Dictionary], ms: float, em_laco: bool) -> int:
	if lista.is_empty():
		return -1
	var total: float = 0.0
	for quadro: Dictionary in lista:
		total += float(quadro["ms"])
	if total <= 0.0:
		return 0
	if not em_laco and ms >= total:
		return -1
	var t: float = fmod(maxf(ms, 0.0), total) if em_laco else maxf(ms, 0.0)
	var acumulado: float = 0.0
	for i: int in lista.size():
		acumulado += float(lista[i]["ms"])
		if t < acumulado:
			return i
	return lista.size() - 1


func clipes() -> PackedStringArray:
	return PackedStringArray(_clipes.keys())


func tem_clipe(clipe: String) -> bool:
	return _clipes.has(clipe)


func laco(clipe: String) -> bool:
	var entrada: Variant = _clipes.get(clipe, {})
	return entrada is Dictionary and bool((entrada as Dictionary).get("loop", false))


func direcoes(clipe: String) -> PackedStringArray:
	return PackedStringArray(_direcoes_do(clipe).keys())


## Quadros de `clipe` na direcao `direcao` (uma espelhada usa a origem): {"rect": Rect2, "ms": int} em ordem. Vazio se
## o clipe ou a direcao nao existem.
func quadros(clipe: String, direcao: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var dirs: Dictionary = _direcoes_do(clipe)
	var base: String = direcao_base(direcao)
	if not dirs.has(base):
		return lista
	for chave: String in dirs[base]:
		if _quadros.has(chave):
			lista.append(_quadros[chave] as Dictionary)
	return lista


func espelhada(direcao: String) -> bool:
	return _espelhos.has(direcao)


func direcao_base(direcao: String) -> String:
	return str(_espelhos.get(direcao, direcao))


## Direcao (sem espelho) cujo quadro tem exatamente o retangulo `rect`; "" se nenhum casa. Serve para saber em que
## direcao um no ja esta mostrando, a partir da regiao que a cena guarda.
func direcao_do_rect(rect: Rect2) -> String:
	for clipe: String in _clipes.keys():
		var dirs: Dictionary = _direcoes_do(clipe)
		for dir: String in dirs.keys():
			for chave: String in dirs[dir]:
				if _quadros.has(chave) and (_quadros[chave] as Dictionary)["rect"] == rect:
					return dir
	return ""


func _direcoes_do(clipe: String) -> Dictionary:
	var entrada: Variant = _clipes.get(clipe, {})
	if entrada is Dictionary:
		return (entrada as Dictionary).get("direcoes", {}) as Dictionary
	return {}


func _ler(dados: Dictionary) -> void:
	var frames: Variant = dados.get("frames", {})
	if frames is Dictionary:
		var mapa: Dictionary = frames as Dictionary
		for chave: String in mapa.keys():
			var entrada: Variant = mapa[chave]
			if entrada is Dictionary:
				_quadros[chave] = _quadro(entrada as Dictionary)
	# Clipes e espelhos ficam no bloco `spritekiln` do JSON da esteira (o `meta` traz so o tamanho e as tags)
	var bruto: Variant = dados.get("spritekiln", dados.get("meta", {}))
	if not (bruto is Dictionary):
		return
	var bloco: Dictionary = bruto as Dictionary
	var animacoes: Variant = bloco.get("animations", {})
	if animacoes is Dictionary:
		var mapa_clipes: Dictionary = animacoes as Dictionary
		for nome: String in mapa_clipes.keys():
			var clipe: Variant = mapa_clipes[nome]
			if clipe is Dictionary:
				_ler_clipe(nome, clipe as Dictionary)
	var espelhos: Variant = bloco.get("mirrors", {})
	if espelhos is Dictionary:
		var mapa_espelhos: Dictionary = espelhos as Dictionary
		for dir: String in mapa_espelhos.keys():
			_espelhos[dir] = str(mapa_espelhos[dir])


func _ler_clipe(nome: String, clipe: Dictionary) -> void:
	var direcoes_lidas: Dictionary = {}
	var bruto: Variant = clipe.get("directions", {})
	if bruto is Dictionary:
		var mapa_dirs: Dictionary = bruto as Dictionary
		for dir: String in mapa_dirs.keys():
			var entrada: Variant = mapa_dirs[dir]
			if not (entrada is Dictionary):
				continue
			var chaves: Array[String] = []
			var lista: Variant = (entrada as Dictionary).get("frames", [])
			if lista is Array:
				for chave: Variant in lista as Array:
					chaves.append(str(chave))
			direcoes_lidas[dir] = chaves
	_clipes[nome] = {"loop": bool(clipe.get("loop", false)), "direcoes": direcoes_lidas}


static func _quadro(entrada: Dictionary) -> Dictionary:
	var retangulo: Rect2 = Rect2()
	var bruto: Variant = entrada.get("frame", {})
	if bruto is Dictionary:
		var d: Dictionary = bruto as Dictionary
		retangulo = Rect2(float(d.get("x", 0)), float(d.get("y", 0)), float(d.get("w", 0)), float(d.get("h", 0)))
	return {"rect": retangulo, "ms": int(entrada.get("duration", 0))}
