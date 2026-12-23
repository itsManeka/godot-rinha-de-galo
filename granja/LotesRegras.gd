class_name LotesRegras
extends RefCounted

## Lotes de mato da granja (M3): doze lotes alem do espaco inicial, em grade. Cada lote segue mato -> roçando -> limpo;
## um galo com Faro cisca o lote limpo e acha, em ordem fixa, os tesouros da lista do lote (sem sorteio).
## Estado no save (`granja.lotes`, chave = id do lote): {"estado", "galo", "fim", "achados"}. Roçar e ciscar sao tempo
## real: `fim` e o instante (unix s) em que a tarefa termina, e o estado vira sozinho quando o relogio passa dele
## (`atualizar`), com o jogo fechado ou nao. Nenhuma funcao le o relogio: quem chama passa `agora`.

const ESTADO_MATO: String = "mato"
const ESTADO_ROCANDO: String = "rocando"
const ESTADO_CISCANDO: String = "ciscando"
const ESTADO_LIMPO: String = "limpo"
## Ciscagem terminada: o tesouro esta no chao, esperando o jogador recolher.
const ESTADO_ACHADO: String = "achado"
const ESTADOS: PackedStringArray = [ESTADO_MATO, ESTADO_ROCANDO, ESTADO_CISCANDO, ESTADO_LIMPO, ESTADO_ACHADO]

const DISTANCIA_MAX: int = 12
## Roçar: 30 min no lote mais perto, 8 h no mais longe. Ciscar: 2 h a 8 h.
const ROCAR_MIN_S: int = 1800
const ROCAR_MAX_S: int = 28800
const CISCAR_MIN_S: int = 7200
const CISCAR_MAX_S: int = 28800
## Teto de uma tarefa guardada no save: nunca mais longe que a maior duracao (relogio adulterado nao prende o lote).
const TETO_TAREFA_S: int = 28800

const MOTIVO_FAMA: String = "Falta fama: %d."
const MOTIVO_LOTE: String = "Lote desconhecido."
const MOTIVO_JA_ROCADO: String = "Este lote já está roçado."
const MOTIVO_MATO: String = "Roce o lote antes de ciscar."
const MOTIVO_SEM_FARO: String = "Só galo com Faro acha coisa no chão."
const MOTIVO_ESGOTADO: String = "Nada mais para achar aqui."
const MOTIVO_SEM_GALO: String = "Escolha um galo."
const MOTIVO_GALO_OCUPADO: String = "Esse galo já está trabalhando."
const MOTIVO_NADA_A_RECOLHER: String = "Nada para recolher aqui."

## Achados: moedas (dinheiro), saco de milho (milho), ovo enterrado (ovo misterioso), bugiganga (enfeite, prefixo
## "bugiganga:") e reliquia da Lenora (prefixo "reliquia:", doze no total, uma por lote).
const MOEDAS: String = "moedas"
const SACO_MILHO: String = "saco_milho"
const OVO_ENTERRADO: String = "ovo_enterrado"
const PREFIXO_BUGIGANGA: String = "bugiganga:"
const PREFIXO_RELIQUIA: String = "reliquia:"
const VALOR_MOEDAS: float = 40.0
const VALOR_SACO_MILHO: float = 25.0

## Os doze lotes, do mais perto ao mais longe. `fama` e a fama minima para o lote aparecer desbloqueado; `achados` e a
## lista fixa e ordenada (cada ciscagem tira o proximo).
const LOTES: Array = [
	{"id": "lote_01", "distancia": 1, "fama": 0, "achados": ["moedas", "bugiganga:pedra_pintada", "reliquia:r01"]},
	{"id": "lote_02", "distancia": 2, "fama": 0, "achados": ["saco_milho", "moedas", "reliquia:r02"]},
	{"id": "lote_03", "distancia": 3, "fama": 1, "achados": ["moedas", "ovo_enterrado", "reliquia:r03"]},
	{"id": "lote_04", "distancia": 4, "fama": 2, "achados": ["bugiganga:ferradura", "saco_milho", "reliquia:r04"]},
	{"id": "lote_05", "distancia": 5, "fama": 3, "achados": ["moedas", "moedas", "reliquia:r05"]},
	{"id": "lote_06", "distancia": 6, "fama": 4, "achados": ["ovo_enterrado", "bugiganga:bule", "reliquia:r06"]},
	{"id": "lote_07", "distancia": 7, "fama": 5, "achados": ["saco_milho", "moedas", "reliquia:r07"]},
	{"id": "lote_08", "distancia": 8, "fama": 6, "achados": ["bugiganga:sino", "ovo_enterrado", "reliquia:r08"]},
	{"id": "lote_09", "distancia": 9, "fama": 7, "achados": ["moedas", "saco_milho", "reliquia:r09"]},
	{"id": "lote_10", "distancia": 10, "fama": 8, "achados": ["bugiganga:chapeu", "moedas", "reliquia:r10"]},
	{"id": "lote_11", "distancia": 11, "fama": 9, "achados": ["ovo_enterrado", "saco_milho", "reliquia:r11"]},
	{"id": "lote_12", "distancia": 12, "fama": 10, "achados": ["moedas", "bugiganga:estrela", "reliquia:r12"]},
]

## Nomes das bugigangas (enfeite no lote e na granja).
const NOMES_BUGIGANGAS: Dictionary = {
	"bugiganga:pedra_pintada": "Pedra pintada",
	"bugiganga:ferradura": "Ferradura",
	"bugiganga:bule": "Bule de lata",
	"bugiganga:sino": "Sininho",
	"bugiganga:chapeu": "Chapéu de palha",
	"bugiganga:estrela": "Estrela de latão",
}

## As doze reliquias da Lenora, na ordem dos lotes. Titulos e textos de cena ficam no album (`RelíquiasLenora`).
const RELIQUIAS: PackedStringArray = [
	"reliquia:r01", "reliquia:r02", "reliquia:r03", "reliquia:r04", "reliquia:r05", "reliquia:r06",
	"reliquia:r07", "reliquia:r08", "reliquia:r09", "reliquia:r10", "reliquia:r11", "reliquia:r12",
]


static func definicao(id: String) -> Dictionary:
	for lote: Dictionary in LOTES:
		if str(lote["id"]) == id:
			return lote
	return {}


static func fama_exigida(id: String) -> int:
	return int(definicao(id).get("fama", 0))


static func desbloqueado(id: String, fama: int) -> bool:
	return not definicao(id).is_empty() and fama >= fama_exigida(id)


static func entrada_vazia() -> Dictionary:
	return {"estado": ESTADO_MATO, "galo": "", "fim": 0, "achados": 0}


## Lotes com todas as entradas (lote que o save nao tem vira mato).
static func inicial() -> Dictionary:
	var lotes: Dictionary = {}
	for lote: Dictionary in LOTES:
		lotes[str(lote["id"])] = entrada_vazia()
	return lotes


## Estado de um lote em `agora`: roçar ou ciscar que ja terminou conta como o estado de espera.
static func estado_em(entrada: Dictionary, agora: int) -> String:
	var estado: String = str(entrada.get("estado", ESTADO_MATO))
	var fim: int = int(entrada.get("fim", 0))
	if estado == ESTADO_ROCANDO and agora >= fim:
		return ESTADO_LIMPO
	if estado == ESTADO_CISCANDO and agora >= fim:
		return ESTADO_ACHADO
	return estado


## Normaliza os lotes em `agora`: tarefa que terminou vira o estado de espera e libera o galo. Idempotente.
static func atualizar(lotes: Dictionary, agora: int) -> Dictionary:
	var novo: Dictionary = {}
	for lote: Dictionary in LOTES:
		var id: String = str(lote["id"])
		var entrada: Dictionary = _entrada_de(lotes, id)
		var estado: String = estado_em(entrada, agora)
		if estado != str(entrada["estado"]):
			entrada = {"estado": estado, "galo": "", "fim": 0, "achados": int(entrada["achados"])}
		novo[id] = entrada
	return novo


static func _entrada_de(lotes: Dictionary, id: String) -> Dictionary:
	var lido: Variant = lotes.get(id)
	if typeof(lido) != TYPE_DICTIONARY:
		return entrada_vazia()
	return (lido as Dictionary).duplicate()


## Chave de cada galo do plantel, na ordem: a raca; a segunda copia da mesma raca e "raca#2", e assim por diante. O
## plantel so cresce (ninguem sai), entao a chave e estavel; a 1a copia tem a chave igual a raca (save anterior vale).
static func chaves(galos: Array[Galo]) -> PackedStringArray:
	var vistas: Dictionary = {}
	var lista: PackedStringArray = []
	for galo: Galo in galos:
		var raca: String = galo.get_raca()
		var quantos: int = int(vistas.get(raca, 0)) + 1
		vistas[raca] = quantos
		lista.append(raca if quantos == 1 else "%s#%d" % [raca, quantos])
	return lista


## Galo do plantel com essa chave, ou null.
static func galo_da_chave(galos: Array[Galo], chave: String) -> Galo:
	var indice: int = chaves(galos).find(chave)
	return galos[indice] if indice >= 0 else null


## Galo (chave de `chaves`) com tarefa de roçar ou ciscar em andamento. Galo fica indisponivel para as outras tarefas
## da granja; lutar ele continua podendo (a selecao de galo nao olha os lotes).
static func galo_ocupado(lotes: Dictionary, raca: String, agora: int) -> bool:
	if raca == "":
		return false
	for lote: Dictionary in LOTES:
		var entrada: Dictionary = _entrada_de(lotes, str(lote["id"]))
		var estado: String = estado_em(entrada, agora)
		var em_tarefa: bool = estado == ESTADO_ROCANDO or estado == ESTADO_CISCANDO
		if em_tarefa and str(entrada["galo"]) == raca:
			return true
	return false


## Tempo de roçar (segundos) do lote `distancia` com o galo de `familia`: Roçado e Fôlego encurtam.
static func segundos_rocar(distancia: int, familia: String) -> int:
	return roundi(lerpf(float(ROCAR_MIN_S), float(ROCAR_MAX_S), _fracao(distancia)) * Familias.fator_rocar(familia))


## Tempo de ciscar (segundos): de 2 h no lote mais perto a 8 h no mais longe; Fôlego encurta.
static func segundos_ciscar(distancia: int, familia: String) -> int:
	return roundi(lerpf(float(CISCAR_MIN_S), float(CISCAR_MAX_S), _fracao(distancia)) * Familias.fator_trabalho(familia))


static func _fracao(distancia: int) -> float:
	return float(clampi(distancia, 1, DISTANCIA_MAX) - 1) / float(DISTANCIA_MAX - 1)


## Manda o galo roçar o lote mato. Devolve {lotes, motivo}; motivo vazio = comecou. `duracao_fixa` > 0 troca o tempo
## da tabela (so o tutorial).
static func rocar(
	lotes: Dictionary, id: String, raca: String, familia: String, fama: int, agora: int, duracao_fixa: int = 0
) -> Dictionary:
	var atual: Dictionary = atualizar(lotes, agora)
	var def: Dictionary = definicao(id)
	if def.is_empty():
		return _recusa(atual, MOTIVO_LOTE)
	if not desbloqueado(id, fama):
		return _recusa(atual, MOTIVO_FAMA % fama_exigida(id))
	if estado_em(_entrada_de(atual, id), agora) != ESTADO_MATO:
		return _recusa(atual, MOTIVO_JA_ROCADO)
	if raca == "":
		return _recusa(atual, MOTIVO_SEM_GALO)
	if galo_ocupado(atual, raca, agora):
		return _recusa(atual, MOTIVO_GALO_OCUPADO)
	var duracao: int = duracao_fixa if duracao_fixa > 0 else segundos_rocar(int(def["distancia"]), familia)
	atual[id] = {"estado": ESTADO_ROCANDO, "galo": raca, "fim": agora + duracao, "achados": 0}
	return {"lotes": atual, "motivo": ""}


## Manda o galo com Faro ciscar o lote limpo. Devolve {lotes, motivo}.
static func ciscar(
	lotes: Dictionary, id: String, raca: String, familia: String, fama: int, agora: int, duracao_fixa: int = 0
) -> Dictionary:
	var atual: Dictionary = atualizar(lotes, agora)
	var def: Dictionary = definicao(id)
	if def.is_empty():
		return _recusa(atual, MOTIVO_LOTE)
	if not desbloqueado(id, fama):
		return _recusa(atual, MOTIVO_FAMA % fama_exigida(id))
	var entrada: Dictionary = _entrada_de(atual, id)
	var estado: String = str(entrada["estado"])
	if estado == ESTADO_MATO:
		return _recusa(atual, MOTIVO_MATO)
	if estado != ESTADO_LIMPO:
		return _recusa(atual, MOTIVO_JA_ROCADO)
	if not Familias.pode_ciscar(familia):
		return _recusa(atual, MOTIVO_SEM_FARO)
	if restantes(id, atual) <= 0:
		return _recusa(atual, MOTIVO_ESGOTADO)
	if raca == "":
		return _recusa(atual, MOTIVO_SEM_GALO)
	if galo_ocupado(atual, raca, agora):
		return _recusa(atual, MOTIVO_GALO_OCUPADO)
	var duracao: int = duracao_fixa if duracao_fixa > 0 else segundos_ciscar(int(def["distancia"]), familia)
	atual[id] = {"estado": ESTADO_CISCANDO, "galo": raca, "fim": agora + duracao, "achados": int(entrada["achados"])}
	return {"lotes": atual, "motivo": ""}


## Recolhe o achado pronto: devolve o item (`achado`) da lista do lote, na ordem, e o lote volta a limpo.
static func recolher(lotes: Dictionary, id: String, agora: int) -> Dictionary:
	var atual: Dictionary = atualizar(lotes, agora)
	var def: Dictionary = definicao(id)
	var entrada: Dictionary = _entrada_de(atual, id)
	if def.is_empty() or str(entrada["estado"]) != ESTADO_ACHADO:
		return {"lotes": atual, "achado": "", "motivo": MOTIVO_NADA_A_RECOLHER}
	var lista: Array = def["achados"]
	var indice: int = int(entrada["achados"])
	var item: String = str(lista[indice])
	atual[id] = {"estado": ESTADO_LIMPO, "galo": "", "fim": 0, "achados": indice + 1}
	return {"lotes": atual, "achado": item, "motivo": ""}


## Achados que ainda faltam no lote (a ficha mostra "faltam N").
static func restantes(id: String, lotes: Dictionary) -> int:
	var def: Dictionary = definicao(id)
	if def.is_empty():
		return 0
	return maxi((def["achados"] as Array).size() - int(_entrada_de(lotes, id)["achados"]), 0)


## Lista completa do lote, na ordem (a ficha preenche os ja achados e deixa os futuros em silhueta).
static func achados_do_lote(id: String) -> Array:
	var def: Dictionary = definicao(id)
	return (def["achados"] as Array).duplicate() if not def.is_empty() else []


## O que um achado faz: {dinheiro, milho, ovo, enfeite, reliquia}. Campo sem efeito = vazio ou 0.
static func efeito(item: String) -> Dictionary:
	var resultado: Dictionary = {"dinheiro": 0.0, "milho": 0.0, "ovo": "", "enfeite": "", "reliquia": ""}
	if item == MOEDAS:
		resultado["dinheiro"] = VALOR_MOEDAS
	elif item == SACO_MILHO:
		resultado["milho"] = VALOR_SACO_MILHO
	elif item == OVO_ENTERRADO:
		resultado["ovo"] = Ovos.MISTERIOSO
	elif item.begins_with(PREFIXO_BUGIGANGA):
		resultado["enfeite"] = item
	elif item.begins_with(PREFIXO_RELIQUIA):
		resultado["reliquia"] = item
	return resultado


static func item_valido(item: String) -> bool:
	if item == MOEDAS or item == SACO_MILHO or item == OVO_ENTERRADO:
		return true
	if item.begins_with(PREFIXO_BUGIGANGA):
		return NOMES_BUGIGANGAS.has(item)
	return RELIQUIAS.has(item)


static func nome_bugiganga(item: String) -> String:
	return str(NOMES_BUGIGANGAS.get(item, ""))


static func _recusa(lotes: Dictionary, motivo: String) -> Dictionary:
	return {"lotes": lotes, "motivo": motivo}


# --- Save: leitura tolerante (dado de arquivo nao e confiavel). Ausente ou invalido = mato / vazio.

## Bloco `granja.lotes` do save. Lote ausente ou invalido vira mato; tarefa sem galo vira mato; numeros sao cortados
## nos limites. Migracao idempotente: save sem o bloco sai com os doze lotes em mato.
static func de_dicionario(bruto: Variant, agora: int) -> Dictionary:
	var resultado: Dictionary = inicial()
	if typeof(bruto) != TYPE_DICTIONARY:
		return resultado
	var d: Dictionary = bruto
	for lote: Dictionary in LOTES:
		var id: String = str(lote["id"])
		var lido: Variant = d.get(id)
		if typeof(lido) == TYPE_DICTIONARY:
			resultado[id] = _entrada_lida(lido, lote, agora)
	return atualizar(resultado, agora)


static func _entrada_lida(lido: Dictionary, def: Dictionary, agora: int) -> Dictionary:
	var estado: Variant = lido.get("estado")
	if typeof(estado) != TYPE_STRING or not ESTADOS.has(estado):
		return entrada_vazia()
	var feitos: int = _inteiro_entre(lido.get("achados"), 0, (def["achados"] as Array).size())
	var galo_lido: Variant = lido.get("galo")
	var galo: String = galo_lido if typeof(galo_lido) == TYPE_STRING else ""
	if estado == ESTADO_ROCANDO or estado == ESTADO_CISCANDO:
		if galo == "":
			return entrada_vazia()
		var fim: int = _inteiro_entre(lido.get("fim"), 0, agora + TETO_TAREFA_S)
		return {"estado": estado, "galo": galo, "fim": fim, "achados": feitos}
	if estado == ESTADO_MATO:
		return entrada_vazia()
	return {"estado": estado, "galo": "", "fim": 0, "achados": feitos}


## Lista `granja.enfeites` do save: so bugigangas conhecidas, sem repetir. Ausente ou invalida = vazia.
static func enfeites_de(bruto: Variant) -> Array:
	var lista: Array = []
	if typeof(bruto) != TYPE_ARRAY:
		return lista
	for item: Variant in bruto:
		if typeof(item) == TYPE_STRING and (item as String).begins_with(PREFIXO_BUGIGANGA) and NOMES_BUGIGANGAS.has(item) and not lista.has(item):
			lista.append(item)
	return lista


## Lista `granja.reliquias` do save: so reliquias do catalogo, sem repetir.
static func reliquias_de(bruto: Variant) -> Array:
	var lista: Array = []
	if typeof(bruto) != TYPE_ARRAY:
		return lista
	for item: Variant in bruto:
		if typeof(item) == TYPE_STRING and RELIQUIAS.has(item) and not lista.has(item):
			lista.append(item)
	return lista


static func _inteiro_entre(valor: Variant, minimo: int, maximo: int) -> int:
	if typeof(valor) != TYPE_INT and typeof(valor) != TYPE_FLOAT:
		return minimo
	var f: float = valor
	if not is_finite(f):
		return minimo
	return clampi(int(f), minimo, maximo)
