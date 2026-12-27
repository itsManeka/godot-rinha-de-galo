class_name Campanha
extends RefCounted

## Regras puras da campanha sobre o dado (`CampanhaDef`) e o progresso do jogador (listas de `id` de luta).
## A ordem e linear: a proxima luta e a primeira ainda nao feita; uma fase abre quando as anteriores foram feitas.
## Os parametros `vencidas` das funcoes de ordem recebem as lutas FEITAS (`feitas`): vencidas e passadas.

## Proxima luta a vencer; null quando todas as lutas disponiveis foram vencidas.
static func proxima_luta(campanha: CampanhaDef, vencidas: PackedStringArray) -> LutaDef:
	for bairro: BairroDef in campanha.bairros:
		for luta: LutaDef in bairro.lutas:
			if not vencidas.has(luta.id):
				return luta
	return null


## Numero da fase no design (beco e Sarjeta sao a fase 1).
const NUMERO_DA_FASE: Dictionary = {
	"beco": 1, "sarjeta": 1, "granja_lenora": 2, "vila_pintinho": 3, "centrao": 4, "estrada_velha": 5,
	"baixada_metal": 6, "arena_alpha_zero": 7, "torre_tigrinho": 8,
}
## Vencer o Maneka libera o banho de areia e abre o Desafio Alpha Zero (fase 7, na Arena).
const LUTA_DO_MANEKA: String = "baixada_maneka"
const PONTO_DA_ARENA: String = "arena_alpha_zero"
## A virada do Centrao racha a Conexao do Galo do protagonista; o fim da Estrada Velha a refaz.
const LUTA_DA_RACHADURA: String = "centrao_viniboy"
const FASE_DO_REPARO: String = "estrada_velha"


## Fase mais adiantada em que o jogador ja entrou (viu a introducao ou fez uma luta); 1 no comeco.
static func fase_alcancada(campanha: CampanhaDef, lutas_feitas: PackedStringArray, vistas: PackedStringArray) -> int:
	var fase: int = 1
	for bairro: BairroDef in campanha.bairros:
		if vistas.has(bairro.id) or progresso_do_bairro(bairro, lutas_feitas).x > 0:
			fase = maxi(fase, int(NUMERO_DA_FASE.get(bairro.id, 1)))
	return fase


## A Conexao do Galo do protagonista esta rachada (sem Canto). Derivado do progresso: nada vai ao save.
static func conexao_rachada(campanha: CampanhaDef, lutas_feitas: PackedStringArray) -> bool:
	if not lutas_feitas.has(LUTA_DA_RACHADURA):
		return false
	var reparo: BairroDef = bairro_por_id(campanha, FASE_DO_REPARO)
	return reparo == null or not bairro_concluido(reparo, lutas_feitas)


## O Maneka foi vencido: banho de areia e inscricao no Desafio Alpha Zero.
static func maneka_vencido(lutas_vencidas: PackedStringArray) -> bool:
	return lutas_vencidas.has(LUTA_DO_MANEKA)


## A Conexao rachou e ja foi remendada (o marco do Vinculo mostra o remendo dourado).
static func conexao_reparada(campanha: CampanhaDef, lutas_feitas: PackedStringArray) -> bool:
	return lutas_feitas.has(LUTA_DA_RACHADURA) and not conexao_rachada(campanha, lutas_feitas)


## Bairro da luta dada; null se a luta nao pertence a campanha. Vale tambem para as fases em producao.
static func bairro_da_luta(campanha: CampanhaDef, luta: LutaDef) -> BairroDef:
	if luta == null:
		return null
	for bairro: BairroDef in campanha.bairros + campanha.bairros_em_producao:
		for candidata: LutaDef in bairro.lutas:
			if candidata.id == luta.id:
				return bairro
	return null


static func luta_por_id(campanha: CampanhaDef, id_luta: String) -> LutaDef:
	for bairro: BairroDef in campanha.bairros:
		for luta: LutaDef in bairro.lutas:
			if luta.id == id_luta:
				return luta
	return null


## Lutas vencidas e total de lutas do bairro: Vector2i(vencidas, total).
static func progresso_do_bairro(bairro: BairroDef, vencidas: PackedStringArray) -> Vector2i:
	var contadas: int = 0
	for luta: LutaDef in bairro.lutas:
		if vencidas.has(luta.id):
			contadas += 1
	return Vector2i(contadas, bairro.lutas.size())


## O bairro esta aberto: e o primeiro, ou todas as lutas dos anteriores foram vencidas.
static func bairro_aberto(campanha: CampanhaDef, bairro: BairroDef, vencidas: PackedStringArray) -> bool:
	for anterior: BairroDef in campanha.bairros:
		if anterior.id == bairro.id:
			return true
		var p: Vector2i = progresso_do_bairro(anterior, vencidas)
		if p.x < p.y:
			return false
	return false


static func concluida(campanha: CampanhaDef, vencidas: PackedStringArray) -> bool:
	return proxima_luta(campanha, vencidas) == null


## O que uma fase abre ao ser concluida (`BairroDef.abre`).
const ABRE_GRANJA: String = "granja"
const ABRE_MAPA: String = "mapa"
const ABRE_CHOCADEIRA: String = "chocadeira"
## Versao do bloco `campanha` do save. A 2 trouxe as fases antes da Vila Pintinho (prologo jogavel, Sarjeta, Granja).
const VERSAO_PROGRESSO: int = 3
## A 3 pos duas lutas no meio da Vila Pintinho: quem ja tinha passado delas nao volta (seguem abertas).
const LUTAS_NOVAS_DA_VILA: PackedStringArray = ["vila_zuleide", "vila_juninho"]
const LUTAS_DEPOIS_DAS_NOVAS: PackedStringArray = ["vila_kelly", "vila_wendel"]
## Derrotas seguidas na mesma luta a partir das quais o adversario fica um nivel de IA mais facil.
const DERROTAS_PARA_AJUDA: int = 3
const MAX_DERROTAS: int = 99


## Lutas que ja nao seguram a historia: as vencidas e as passadas (perdidas que seguem na derrota, ou puladas na
## migracao de um save antigo). E o que decide a proxima luta e a fase aberta.
static func feitas(vencidas: PackedStringArray, passadas: PackedStringArray) -> PackedStringArray:
	var todas: PackedStringArray = vencidas.duplicate()
	for id_luta: String in passadas:
		if not todas.has(id_luta):
			todas.append(id_luta)
	return todas


## Todas as lutas da fase ja foram feitas (vencidas ou passadas).
static func bairro_concluido(bairro: BairroDef, lutas_feitas: PackedStringArray) -> bool:
	var p: Vector2i = progresso_do_bairro(bairro, lutas_feitas)
	return p.x >= p.y


## Alguma fase concluida abre `o_que` (`ABRE_*`).
static func desbloqueado(campanha: CampanhaDef, lutas_feitas: PackedStringArray, o_que: String) -> bool:
	for bairro: BairroDef in campanha.bairros:
		if bairro.abre.has(o_que) and bairro_concluido(bairro, lutas_feitas):
			return true
	return false


static func bairro_por_id(campanha: CampanhaDef, id_bairro: String) -> BairroDef:
	for bairro: BairroDef in campanha.bairros:
		if bairro.id == id_bairro:
			return bairro
	return null


## Primeira luta da fase que o jogador ainda nao venceu de verdade (a revanche de uma luta passada); null = todas.
static func pendente_do_bairro(bairro: BairroDef, vencidas: PackedStringArray) -> LutaDef:
	for luta: LutaDef in bairro.lutas:
		if not vencidas.has(luta.id):
			return luta
	return null


## Fase seguinte a `bairro` na ordem da campanha; null na ultima.
static func bairro_seguinte(campanha: CampanhaDef, bairro: BairroDef) -> BairroDef:
	for i: int in campanha.bairros.size() - 1:
		if campanha.bairros[i].id == bairro.id:
			return campanha.bairros[i + 1]
	return null


## A fase tem introducao que o jogador ainda nao viu.
static func introducao_pendente(bairro: BairroDef, vistas: PackedStringArray) -> bool:
	return bairro != null and not bairro.introducao.is_empty() and not vistas.has(bairro.id)


## Falas da introducao da fase, comecando no fundo dela.
static func falas_da_introducao(bairro: BairroDef) -> PackedStringArray:
	var falas: PackedStringArray = []
	if bairro.fundo != "":
		falas.append(DIRETIVA_FUNDO + bairro.fundo)
	falas.append_array(bairro.introducao)
	return falas


## O que acontece depois de uma luta da campanha, ja com o progresso atualizado (`lutas_feitas` inclui esta luta
## quando ela foi vencida ou passada): {falas, intro}. `falas` junta as do adversario (so na vitoria), o encerramento
## da fase que fechou, o fim de conteudo e a introducao da fase seguinte; `intro` e o id da fase cuja introducao
## entrou nas falas ("" = nenhuma). `com_base` = o jogador ja tem a granja: a introducao seguinte fica para quando
## ele for ate a fase.
static func roteiro_apos_luta(
	campanha: CampanhaDef,
	luta: LutaDef,
	venceu: bool,
	fechou_agora: bool,
	lutas_feitas: PackedStringArray,
	vistas: PackedStringArray,
	com_base: bool
) -> Dictionary:
	var falas: PackedStringArray = []
	var intro: String = ""
	var bairro: BairroDef = bairro_da_luta(campanha, luta)
	if venceu:
		falas.append_array(luta.falas_depois)
	if bairro != null and fechou_agora and bairro_concluido(bairro, lutas_feitas):
		var encerramento: PackedStringArray = bairro.encerramento_vitoria if venceu else bairro.encerramento_derrota
		if not encerramento.is_empty():
			if bairro.fundo_encerramento != "":
				falas.append(DIRETIVA_FUNDO + bairro.fundo_encerramento)
			falas.append_array(encerramento)
		# Com falas depois da oferta, o fim provisorio vem depois delas (`LutaConcluida`)
		if concluida(campanha, lutas_feitas) and not (venceu and not bairro.falas_apos_oferta.is_empty()):
			falas.append_array(campanha.fim_por_enquanto)
		var seguinte: BairroDef = bairro_seguinte(campanha, bairro)
		if not com_base and introducao_pendente(seguinte, vistas):
			falas.append_array(falas_da_introducao(seguinte))
			intro = seguinte.id
	return {"falas": falas, "intro": intro}


## Nivel da IA da luta para quem ja perdeu `derrotas` vezes seguidas nela: um nivel a menos a partir da terceira.
static func nivel_com_ajuda(nivel: int, derrotas: int) -> int:
	return maxi(nivel - 1, 1) if derrotas >= DERROTAS_PARA_AJUDA else nivel


## Progresso valido a partir do bloco `campanha` do save: {vencidas, passadas, vistas: PackedStringArray, fama: int,
## prologo_visto: bool, protagonista: String ("" sem escolha, "m" ou "f"), ovos: PackedStringArray,
## derrotas: Dictionary (id da luta -> derrotas seguidas), migrado: bool}.
## Campo ausente ou invalido cai no padrao; `id` desconhecido e descartado; a fama nunca e negativa.
## Bloco sem `versao` e de antes das fases novas: quem ja jogava (prologo visto ou luta vencida) tem as fases
## `campanha.fases_novas_v2` dadas como passadas e vistas, para nao voltar ao comeco nem perder a granja e o mapa
## (`migrado` = true; as lutas seguem abertas para vencer de verdade).
static func progresso_de_dicionario(bruto: Variant, campanha: CampanhaDef) -> Dictionary:
	var vencidas: PackedStringArray = []
	var passadas: PackedStringArray = []
	var vistas: PackedStringArray = []
	var ovos: PackedStringArray = []
	var derrotas: Dictionary = {}
	var fama: int = 0
	var prologo_visto: bool = false
	var protagonista: String = ""
	var migrado: bool = false
	if typeof(bruto) == TYPE_DICTIONARY:
		var d: Dictionary = bruto
		vencidas = _ids_de_luta(d.get("vencidas"), campanha, PackedStringArray())
		passadas = _ids_de_luta(d.get("passadas"), campanha, vencidas)
		var lista_vistas: Variant = d.get("vistas")
		if typeof(lista_vistas) == TYPE_ARRAY:
			for item: Variant in lista_vistas as Array:
				if typeof(item) == TYPE_STRING and bairro_por_id(campanha, item) != null and not vistas.has(item):
					vistas.append(item)
		var lista_ovos: Variant = d.get("ovos")
		if typeof(lista_ovos) == TYPE_ARRAY:
			for item: Variant in lista_ovos as Array:
				if typeof(item) == TYPE_STRING and Ovos.valido(item) and ovos.size() < Ovos.MAX_GUARDADOS:
					ovos.append(item)
		var mapa_derrotas: Variant = d.get("derrotas")
		if typeof(mapa_derrotas) == TYPE_DICTIONARY:
			for chave: Variant in mapa_derrotas as Dictionary:
				var valor: Variant = (mapa_derrotas as Dictionary)[chave]
				if typeof(chave) != TYPE_STRING or luta_por_id(campanha, chave) == null:
					continue
				if typeof(valor) == TYPE_INT or typeof(valor) == TYPE_FLOAT:
					derrotas[chave] = clampi(int(valor), 0, MAX_DERROTAS)
		var fama_lida: Variant = d.get("fama")
		if typeof(fama_lida) == TYPE_INT or typeof(fama_lida) == TYPE_FLOAT:
			fama = maxi(int(fama_lida), 0)
		if typeof(d.get("prologo_visto")) == TYPE_BOOL:
			prologo_visto = d["prologo_visto"]
		if typeof(d.get("protagonista")) == TYPE_STRING and PROTAGONISTAS.has(d["protagonista"]):
			protagonista = d["protagonista"]
		if not d.has("versao") and (prologo_visto or not vencidas.is_empty()):
			migrado = true
			for id_bairro: String in campanha.fases_novas_v2:
				var bairro: BairroDef = bairro_por_id(campanha, id_bairro)
				if bairro == null:
					continue
				if not vistas.has(id_bairro):
					vistas.append(id_bairro)
				for luta: LutaDef in bairro.lutas:
					if not vencidas.has(luta.id) and not passadas.has(luta.id):
						passadas.append(luta.id)
	if typeof(bruto) == TYPE_DICTIONARY:
		_migra_lutas_da_vila(bruto as Dictionary, campanha, vencidas, passadas)
	return {
		"vencidas": vencidas,
		"passadas": passadas,
		"vistas": vistas,
		"ovos": ovos,
		"derrotas": derrotas,
		"fama": fama,
		"prologo_visto": prologo_visto,
		"protagonista": protagonista,
		"migrado": migrado,
	}


static func _migra_lutas_da_vila(
	bloco: Dictionary, campanha: CampanhaDef, vencidas: PackedStringArray, passadas: PackedStringArray
) -> void:
	var versao: Variant = bloco.get("versao", 1)
	if (typeof(versao) == TYPE_INT or typeof(versao) == TYPE_FLOAT) and int(versao) >= 3:
		return
	var passou: bool = false
	for id_luta: String in LUTAS_DEPOIS_DAS_NOVAS:
		passou = passou or vencidas.has(id_luta)
	if not passou:
		return
	for id_luta: String in LUTAS_NOVAS_DA_VILA:
		if luta_por_id(campanha, id_luta) != null and not vencidas.has(id_luta) and not passadas.has(id_luta):
			passadas.append(id_luta)


static func _ids_de_luta(lista: Variant, campanha: CampanhaDef, fora: PackedStringArray) -> PackedStringArray:
	var ids: PackedStringArray = []
	if typeof(lista) != TYPE_ARRAY:
		return ids
	for item: Variant in lista as Array:
		if typeof(item) != TYPE_STRING:
			continue
		var id_luta: String = item
		if luta_por_id(campanha, id_luta) != null and not ids.has(id_luta) and not fora.has(id_luta):
			ids.append(id_luta)
	return ids


static func progresso_para_dicionario(
	vencidas: PackedStringArray,
	fama: int,
	prologo_visto: bool,
	protagonista: String = "",
	passadas: PackedStringArray = PackedStringArray(),
	vistas: PackedStringArray = PackedStringArray(),
	ovos: PackedStringArray = PackedStringArray(),
	derrotas: Dictionary = {}
) -> Dictionary:
	return {
		"versao": VERSAO_PROGRESSO,
		"vencidas": Array(vencidas),
		"passadas": Array(passadas),
		"vistas": Array(vistas),
		"ovos": Array(ovos),
		"derrotas": derrotas,
		"fama": fama,
		"prologo_visto": prologo_visto,
		"protagonista": protagonista,
	}


## Linha especial das falas que troca o lugar ao fundo (`@fundo:rua_noite`); nunca aparece como texto.
const DIRETIVA_FUNDO: String = "@fundo:"
## Linha especial que mostra a ficha do Sindicato (`@ficha:delta`) no lugar de uma fala.
const DIRETIVA_FICHA: String = "@ficha:"
## Escolhas validas de protagonista no save ("" = ainda nao escolheu).
const PROTAGONISTAS: PackedStringArray = ["m", "f"]


## Separa `Quem: texto` em {quem, texto}; sem `Quem:` e narracao (quem vazio). A diretiva de fundo vem com quem e
## texto vazios e a chave `fundo`.
static func fala(bruta: String) -> Dictionary:
	if bruta.begins_with(DIRETIVA_FUNDO):
		return {"quem": "", "texto": "", "fundo": bruta.trim_prefix(DIRETIVA_FUNDO).strip_edges()}
	if bruta.begins_with(DIRETIVA_FICHA):
		return {"quem": "", "texto": "", "ficha": bruta.trim_prefix(DIRETIVA_FICHA).strip_edges()}
	var corte: int = bruta.find(": ")
	# Nome curto e em maiusculas antes dos dois pontos: evita cortar uma narracao que tenha ": " no meio
	if corte > 0 and corte <= 24 and bruta.substr(0, corte) == bruta.substr(0, corte).to_upper():
		return {"quem": bruta.substr(0, corte), "texto": bruta.substr(corte + 2)}
	return {"quem": "", "texto": bruta}


## Lugar cuja arte ainda nao chegou e o fundo que o representa ate la.
const FUNDO_PROVISORIO: Dictionary = {"centrao": "rua_noite"}


## `fundo_<id>.png` (lugares) ou `<id>.png` (ilustracoes de tela cheia, como `abertura_ovo`), em `assets/campanha/`.
## Sem nenhum dos dois, o provisorio de `FUNDO_PROVISORIO`: basta o arquivo chegar para ele valer. `existe` troca a
## consulta ao disco nos testes.
static func caminho_do_fundo(id: String, existe: Callable = Callable()) -> String:
	var ha: Callable = existe if existe.is_valid() else func(caminho: String) -> bool: return ResourceLoader.exists(caminho)
	var lugar: String = "res://assets/campanha/fundo_" + id + ".png"
	if ha.call(lugar):
		return lugar
	var cheia: String = "res://assets/campanha/" + id + ".png"
	if ha.call(cheia) or not FUNDO_PROVISORIO.has(id):
		return cheia
	return caminho_do_fundo(str(FUNDO_PROVISORIO[id]), existe)
