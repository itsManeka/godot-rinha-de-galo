class_name SaveUsuario
extends RefCounted

# Save do usuario em JSON versionado (f639). Logica pura: o caminho vem por parametro e nunca e res://.
# Formato: { "versao": int, "dinheiro": float, "racao": int,
#            "galos": [ { "raca": String, "forca": int, "velocidade_maxima": int, "resistencia": int } ] }
# Guarda so a raca e os atributos mutaveis; sprite, descricao e demais campos vem do catalogo (GaloManager).

const VERSAO: int = 1
# Maior inteiro que o float do JSON representa sem perda; acima disso int(f) nao e confiavel.
const LIMITE_INTEIRO: float = 9007199254740992.0


static func para_dicionario(dinheiro: float, galos: Array, racao: int) -> Dictionary:
	var lista: Array = []
	for galo: Galo in galos:
		lista.append(
			{
				"raca": galo.get_raca(),
				"forca": galo.get_forca(),
				"velocidade_maxima": galo.get_velocidade_maxima(),
				"resistencia": galo.get_resistencia(),
			}
		)
	return {"versao": VERSAO, "dinheiro": dinheiro, "racao": racao, "galos": lista}


# Valida e reconstroi o estado. Devolve { "dinheiro": float, "racao": int, "galos": Array[Galo] } ou null
# (save invalido: o chamador cai no estado inicial). Dado de arquivo nao e confiavel.
static func de_dicionario(dados: Variant) -> Variant:
	if typeof(dados) != TYPE_DICTIONARY: return null
	var d: Dictionary = dados
	var versao: Variant = _inteiro(d.get("versao"))
	if versao == null or versao != VERSAO: return null
	var dinheiro: Variant = _numero(d.get("dinheiro"))
	if dinheiro == null: return null
	var racao: Variant = _inteiro(d.get("racao"))
	if racao == null or racao < 0: return null
	if typeof(d.get("galos")) != TYPE_ARRAY: return null
	var itens: Array = d["galos"]
	var galos: Array[Galo] = []
	for item: Variant in itens:
		if typeof(item) != TYPE_DICTIONARY: return null
		var e: Dictionary = item
		if typeof(e.get("raca")) != TYPE_STRING: return null
		var forca: Variant = _inteiro(e.get("forca"))
		var velocidade: Variant = _inteiro(e.get("velocidade_maxima"))
		var resist: Variant = _inteiro(e.get("resistencia"))
		if forca == null or velocidade == null or resist == null: return null
		var galo: Galo = GaloManager.get_galo_por_raca(e["raca"])
		if galo == null: continue
		galo.forca = int(forca)
		galo.velocidade_maxima = int(velocidade)
		galo.resistencia = int(resist)
		galos.append(galo)
	if galos.is_empty(): return null
	var din: float = dinheiro
	return {"dinheiro": maxf(din, 0.0), "racao": int(racao), "galos": galos}


static func caminho_valido(caminho: String) -> bool:
	return caminho != "" and not caminho.begins_with("res://")


# Gravacao atomica: escreve em <caminho>.tmp e renomeia sobre o destino, entao um save bom nunca e truncado
# por uma escrita que falha. Devolve OK ou o erro (res:// recusado: ERR_UNAUTHORIZED).
static func grava(caminho: String, dados: Dictionary) -> Error:
	if not caminho_valido(caminho): return ERR_UNAUTHORIZED
	var tmp: String = caminho + ".tmp"
	var arquivo: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if arquivo == null: return FileAccess.get_open_error()
	var escreveu: bool = arquivo.store_string(JSON.stringify(dados))
	arquivo.close()
	if not escreveu:
		DirAccess.remove_absolute(tmp)
		return ERR_FILE_CANT_WRITE
	var erro: Error = DirAccess.rename_absolute(tmp, caminho)
	if erro != OK: DirAccess.remove_absolute(tmp)
	return erro


# Le e valida o save. Arquivo ausente, vazio, JSON invalido, raiz que nao e objeto ou versao desconhecida = null.
static func le(caminho: String) -> Variant:
	if not caminho_valido(caminho): return null
	var arquivo: FileAccess = FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null: return null
	var texto: String = arquivo.get_as_text()
	arquivo.close()
	if texto.strip_edges().is_empty(): return null
	var json: JSON = JSON.new()
	if json.parse(texto) != OK: return null
	return de_dicionario(json.data)


# int exato (o JSON devolve todo numero como float): 80.0 vira 80; 80.5, NaN, inf, bool e texto = null.
static func _inteiro(valor: Variant) -> Variant:
	if typeof(valor) == TYPE_INT:
		return valor
	if typeof(valor) == TYPE_FLOAT:
		var f: float = valor
		if is_finite(f) and absf(f) <= LIMITE_INTEIRO and f == floorf(f):
			return int(f)
	return null


# float finito (aceita int do JSON/dicionario); NaN, inf, bool e texto = null.
static func _numero(valor: Variant) -> Variant:
	var tipo: int = typeof(valor)
	if tipo != TYPE_INT and tipo != TYPE_FLOAT:
		return null
	var f: float = valor
	if not is_finite(f):
		return null
	return f
