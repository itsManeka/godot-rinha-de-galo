class_name SaveUsuario
extends RefCounted

# Save do usuario em JSON versionado (f639). Logica pura: o caminho vem por parametro e nunca e res://.
# Formato: { "versao": int, "dinheiro": float, "racao": int,
#            "galos": [ { "raca": String, "forca": int, "velocidade_maxima": int, "resistencia": int, "racoes": int,
#                         "conexao": int, "desperto": bool, "dia_da_ultima_luta": int, "dia_do_milho": int } ] }
# Os campos por galo depois de "racoes" sao opcionais: save antigo carrega com zeros (dias = -1).
# Guarda so a raca e os atributos mutaveis; sprite, descricao e demais campos vem do catalogo (GaloManager).

const VERSAO: int = 1
# Maior inteiro que o float do JSON representa sem perda; acima disso int(f) nao e confiavel.
const LIMITE_INTEIRO: float = 9007199254740992.0
# Tetos de um save lido: valor acima e cortado no teto (nao invalida, senao o proximo autosave apagaria o save).
const MAX_ATRIBUTO: int = 1000000000
const MAX_DINHEIRO: float = 1e12
const MAX_RACAO: int = 1000000
const MAX_GALOS: int = 1000
const MAX_NOME: int = 24
# Opcoes de toque (f684): campos opcionais do mesmo arquivo, sem subir VERSAO. Ausente ou invalido = padrao do `ControlesToqueConfig`.
const CHAVE_MODO: String = "modo_stick"
const CHAVE_CANHOTO: String = "canhoto"


static func para_dicionario(dinheiro: float, galos: Array, racao: int) -> Dictionary:
	var lista: Array = []
	for galo: Galo in galos:
		lista.append(
			{
				"raca": galo.get_raca(),
				"forca": galo.get_forca(),
				"velocidade_maxima": galo.get_velocidade_maxima(),
				"resistencia": galo.get_resistencia(),
				"racoes": galo.racoes,
				"conexao": galo.conexao,
				"desperto": galo.desperto,
				"dia_da_ultima_luta": galo.dia_da_ultima_luta,
				"dia_do_milho": galo.dia_do_milho,
				"nome": galo.nome,
				"treino_forca": galo.treino_forca,
				"treino_velocidade": galo.treino_velocidade,
				"treino_resistencia": galo.treino_resistencia,
				"treinando": galo.treinando,
				"treino_fim": galo.treino_fim,
				"banho_dia": galo.banho_dia,
				"cansaco": galo.cansaco,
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
	if racao > MAX_RACAO: racao = MAX_RACAO
	if typeof(d.get("galos")) != TYPE_ARRAY: return null
	var itens: Array = d["galos"]
	if itens.size() > MAX_GALOS: itens = itens.slice(0, MAX_GALOS)
	var galos: Array[Galo] = []
	for item: Variant in itens:
		if typeof(item) != TYPE_DICTIONARY: return null
		var e: Dictionary = item
		if typeof(e.get("raca")) != TYPE_STRING: return null
		var forca: Variant = _inteiro(e.get("forca"))
		var velocidade: Variant = _inteiro(e.get("velocidade_maxima"))
		var resist: Variant = _inteiro(e.get("resistencia"))
		if forca == null or velocidade == null or resist == null: return null
		if forca < 0 or velocidade < 0 or resist < 0: return null
		var galo: Galo = GaloManager.get_galo_por_raca(e["raca"])
		if galo == null: continue
		galo.forca = int(forca)
		galo.velocidade_maxima = int(velocidade)
		galo.resistencia = int(resist)
		galo.forca = mini(galo.forca, MAX_ATRIBUTO)
		galo.velocidade_maxima = mini(galo.velocidade_maxima, MAX_ATRIBUTO)
		galo.resistencia = mini(galo.resistencia, MAX_ATRIBUTO)
		# Campo opcional (save anterior ao nome do galo nao tem): ausente ou invalido = vazio
		var nome_lido: Variant = e.get("nome")
		galo.nome = (nome_lido as String).left(MAX_NOME) if typeof(nome_lido) == TYPE_STRING else ""
		# Campo opcional (save anterior ao teto de racao nao tem): ausente ou invalido = 0
		var racoes: Variant = _inteiro(e.get("racoes"))
		galo.racoes = clampi(int(racoes), 0, MAX_RACAO) if racoes != null else 0
		# Conexao: ausente, invalida ou negativa = 0; acima do teto e cortada (nunca invalida o save)
		var conexao: Variant = _inteiro(e.get("conexao"))
		galo.conexao = clampi(int(conexao), 0, MAX_ATRIBUTO) if conexao != null else 0
		var desperto: Variant = e.get("desperto")
		galo.desperto = (desperto as bool) if typeof(desperto) == TYPE_BOOL else false
		galo.dia_da_ultima_luta = _dia(e.get("dia_da_ultima_luta"))
		galo.dia_do_milho = _dia(e.get("dia_do_milho"))
		# Treino (M4): ausente ou invalido = sem treino (save antigo)
		for atributo: String in Treino.ATRIBUTOS:
			var grau: Variant = _inteiro(e.get("treino_" + atributo))
			Treino.definir_grau(galo, atributo, int(grau) if grau != null else 0)
		var treinando: Variant = e.get("treinando")
		var fim: Variant = _inteiro(e.get("treino_fim"))
		var vale: bool = typeof(treinando) == TYPE_STRING and Treino.ATRIBUTOS.has(treinando) and fim != null
		galo.treinando = (treinando as String) if vale else ""
		galo.treino_fim = maxi(int(fim), 0) if vale else 0
		galo.banho_dia = _dia(e.get("banho_dia"))
		var cansaco: Variant = _inteiro(e.get("cansaco"))
		galo.cansaco = Cansaco.valido(int(cansaco)) if cansaco != null else 0
		galos.append(galo)
	if galos.is_empty(): return null
	var din: float = dinheiro
	din = minf(din, MAX_DINHEIRO)
	return {"dinheiro": maxf(din, 0.0), "racao": int(racao), "galos": galos}


# So `user://` (esquema exato, minusculo: a Godot nao reconhece outra caixa), sem segmento `..` e sem `\`; res://, absoluto, relativo e vazio = false.
static func caminho_valido(caminho: String) -> bool:
	if not caminho.begins_with("user://"): return false
	if caminho.contains("\\"): return false
	if caminho.substr(7).split("/").has(".."): return false
	return true


# Gravacao atomica: escreve em <caminho>.tmp e renomeia sobre o destino, entao um save bom nunca e truncado
# por uma escrita que falha. Devolve OK ou o erro (res:// recusado: ERR_UNAUTHORIZED).
static func grava(caminho: String, dados: Dictionary) -> Error:
	if not caminho_valido(caminho): return ERR_UNAUTHORIZED
	var completo: Dictionary = dados
	if not (dados.has(CHAVE_MODO) and dados.has(CHAVE_CANHOTO)):
		# O autosave do estado (dinheiro, galos, racao) nao conhece as opcoes: preserva as que ja estao no arquivo.
		completo = dados.duplicate()
		var antigo: Dictionary = _le_cru(caminho)
		for chave: String in [CHAVE_MODO, CHAVE_CANHOTO]:
			if not completo.has(chave) and antigo.has(chave):
				completo[chave] = antigo[chave]
	var tmp: String = caminho + ".tmp"
	var arquivo: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if arquivo == null: return FileAccess.get_open_error()
	var escreveu: bool = arquivo.store_string(JSON.stringify(completo))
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


# Opcoes de toque `{ "modo": ControlesToqueConfig.ModoStick, "canhoto": bool }` de um dicionario de save. Campo ausente,
# modo fora do enum ou canhoto que nao e bool = padrao (nunca invalida o save).
static func opcoes_de_dicionario(dados: Variant) -> Dictionary:
	var modo: ControlesToqueConfig.ModoStick = ControlesToqueConfig.MODO_PADRAO
	var canhoto: bool = ControlesToqueConfig.CANHOTO_PADRAO
	if typeof(dados) == TYPE_DICTIONARY:
		var d: Dictionary = dados
		var nome: Variant = d.get(CHAVE_MODO)
		if typeof(nome) == TYPE_STRING:
			var nome_modo: String = nome
			if ControlesToqueConfig.ModoStick.has(nome_modo):
				modo = ControlesToqueConfig.ModoStick[nome_modo]
		var lido: Variant = d.get(CHAVE_CANHOTO)
		if typeof(lido) == TYPE_BOOL:
			canhoto = lido
	return {"modo": modo, "canhoto": canhoto}


# Le so as opcoes do arquivo (independe de o resto do save ser valido). Arquivo ausente ou ilegivel = padroes.
static func le_opcoes(caminho: String) -> Dictionary:
	return opcoes_de_dicionario(_le_cru(caminho))


# Grava as opcoes sem tocar no resto do arquivo (dinheiro, galos e racao seguem como estavam).
static func grava_opcoes(caminho: String, modo: ControlesToqueConfig.ModoStick, canhoto: bool) -> Error:
	var cru: Dictionary = _le_cru(caminho)
	cru[CHAVE_MODO] = str(ControlesToqueConfig.ModoStick.find_key(modo))
	cru[CHAVE_CANHOTO] = canhoto
	return grava(caminho, cru)


# Bloco opcional do arquivo (`campanha`, `granja`): dicionario cru, sem validar; ausente ou de outro tipo = {}. Quem le
# valida (`Campanha.progresso_de_dicionario`, `GranjaRegras.de_dicionario`). Como as opcoes de toque, nao sobe VERSAO.
static func bloco(caminho: String, chave: String) -> Dictionary:
	var valor: Variant = _le_cru(caminho).get(chave)
	if typeof(valor) != TYPE_DICTIONARY: return {}
	var lido: Dictionary = valor
	return lido


# JSON do arquivo como dicionario, sem validar o save; qualquer falha (caminho, ausente, vazio, invalido, raiz) = {}.
static func _le_cru(caminho: String) -> Dictionary:
	if not caminho_valido(caminho): return {}
	var arquivo: FileAccess = FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null: return {}
	var texto: String = arquivo.get_as_text()
	arquivo.close()
	var json: JSON = JSON.new()
	if texto.strip_edges().is_empty() or json.parse(texto) != OK: return {}
	if typeof(json.data) != TYPE_DICTIONARY: return {}
	var cru: Dictionary = json.data
	return cru


# Dia de luta ou de milho (`Conexao.dia`): inteiro exato; ausente, invalido ou abaixo de -1 = -1 (nunca).
static func _dia(valor: Variant) -> int:
	var dia: Variant = _inteiro(valor)
	if dia == null or dia < -1:
		return -1
	return int(dia)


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
