extends Node

# Estado do usuario (dinheiro, galos, racao) com autosave em JSON (f639). Cada mudanca chama salva(); o _ready so le.
# Nada de Global/GameState no save: so o que SaveUsuario guarda.
const CAMINHO_SAVE_PADRAO: String = "user://save.json"
## O Galo do protagonista (o que nasce do ovo do prologo).
const RACA_INICIAL: String = "Índio Combatente"
## Nome padrao do Galo do protagonista (`01-universo.md`: o jogador pode trocar; por ora so o padrao).
const NOME_INICIAL: String = "Treze"
const BLOCO_CAMPANHA: String = "campanha"
const BLOCO_GRANJA: String = "granja"

var caminho_save: String = CAMINHO_SAVE_PADRAO
var dinheiro: float = Balanceamento.padrao().dinheiro_inicial
var galos: Array[Galo] = []
var qtd_racao_especial: int = 0

# Campanha e granja (ADR 0013): blocos opcionais `campanha` e `granja` do mesmo arquivo de save.
var fama: int = 0
var lutas_vencidas: PackedStringArray = []
## Lutas que ja nao seguram a historia sem terem sido vencidas: perdidas que seguem na derrota e as puladas na
## migracao de um save antigo. Seguem abertas para a revanche.
var lutas_passadas: PackedStringArray = []
## Fases cuja introducao o jogador ja viu.
var introducoes_vistas: PackedStringArray = []
## Ovos guardados (`Ovos`), a espera da chocadeira.
var ovos: PackedStringArray = []
## Derrotas seguidas por luta da campanha (id -> quantas); zera na vitoria.
var derrotas_seguidas: Dictionary = {}
var prologo_visto: bool = false
## Quem o jogador escolheu ser: "" (ainda nao escolheu), "m" ou "f". Decide o retrato de "VOCÊ" nas falas.
var protagonista: String = ""
## Estado da granja (`GranjaRegras`): niveis das estruturas, milho, instante da ultima coleta, galos trabalhando.
var granja: Dictionary = {}
## Relogio em segundos unix; vazio usa o do sistema. Teste injeta um.
var relogio: Callable = Callable()

func _ready() -> void:
	# `--save=<caminho>` (so build debug nativo) troca o arquivo do save; o boot so le, nunca grava.
	var outro: Variant = caminho_do_arg(OS.has_feature("web"), OS.is_debug_build(), OS.get_cmdline_user_args())
	if outro != null:
		caminho_save = outro
	_estado_inicial()
	var lido: Variant = SaveUsuario.le(caminho_save)
	if typeof(lido) != TYPE_DICTIONARY: return
	var estado: Dictionary = lido
	dinheiro = estado["dinheiro"]
	qtd_racao_especial = estado["racao"]
	galos.clear()
	var lista: Array = estado["galos"]
	for item: Variant in lista:
		var galo_lido: Galo = item as Galo
		# Save antigo: o Galo do protagonista sem nome ganha o padrao
		if galo_lido.get_raca() == RACA_INICIAL and galo_lido.nome == "":
			galo_lido.nome = NOME_INICIAL
		galos.append(galo_lido)
	var progresso: Dictionary = Campanha.progresso_de_dicionario(
		SaveUsuario.bloco(caminho_save, BLOCO_CAMPANHA), CampanhaDef.padrao()
	)
	lutas_vencidas = progresso["vencidas"]
	lutas_passadas = progresso["passadas"]
	introducoes_vistas = progresso["vistas"]
	ovos = progresso["ovos"]
	derrotas_seguidas = progresso["derrotas"]
	fama = progresso["fama"]
	prologo_visto = progresso["prologo_visto"]
	protagonista = progresso["protagonista"]
	granja = GranjaRegras.de_dicionario(SaveUsuario.bloco(caminho_save, BLOCO_GRANJA), EstruturaDef.catalogo(), agora())
	# Save de antes do Galo do protagonista: ele entra no plantel (as lutas de historia marcadas pedem por ele)
	if bool(progresso["migrado"]) and not racas_do_plantel().has(RACA_INICIAL):
		var parceiro: Galo = _galo_inicial()
		if parceiro != null:
			galos.append(parceiro)

## Copia do Galo do protagonista com o nome padrao ("Treze", roteiro fase 0/1). Galo sem nome de save antigo
## da mesma raca tambem ganha o padrao ao carregar.
func _galo_inicial() -> Galo:
	var galo: Galo = GaloManager.get_galo_por_raca(RACA_INICIAL)
	if galo != null and galo.nome == "":
		galo.nome = NOME_INICIAL
	return galo

# Caminho pedido por `--save=<caminho>` ou null. Web, release, ausente, vazio e caminho fora de `user://` (regra de `SaveUsuario.caminho_valido`) nao substituem o save.
func caminho_do_arg(is_web: bool, is_debug: bool, args: PackedStringArray) -> Variant:
	var bruto: Variant = DebugArgs.fonte(is_web, is_debug, args, "save")
	if typeof(bruto) != TYPE_STRING: return null
	var caminho: String = bruto
	if not SaveUsuario.caminho_valido(caminho): return null
	return caminho

func _estado_inicial() -> void:
	dinheiro = Balanceamento.padrao().dinheiro_inicial
	qtd_racao_especial = 0
	galos.clear()
	var inicial: Galo = _galo_inicial()
	if inicial != null:
		galos.append(inicial)
	fama = 0
	lutas_vencidas = PackedStringArray()
	lutas_passadas = PackedStringArray()
	introducoes_vistas = PackedStringArray()
	ovos = PackedStringArray()
	derrotas_seguidas = {}
	prologo_visto = false
	protagonista = ""
	granja = GranjaRegras.estado_inicial(EstruturaDef.catalogo(), agora())

## Agora, em segundos unix (relogio injetavel).
func agora() -> int:
	if relogio.is_valid():
		return int(relogio.call())
	return int(Time.get_unix_time_from_system())

# Grava o estado atual. Falha de escrita nao derruba o jogo: avisa e segue com o valor em memoria.
func salva() -> void:
	var d: Dictionary = SaveUsuario.para_dicionario(dinheiro, galos, qtd_racao_especial)
	d[BLOCO_CAMPANHA] = Campanha.progresso_para_dicionario(
		lutas_vencidas, fama, prologo_visto, protagonista, lutas_passadas, introducoes_vistas, ovos, derrotas_seguidas
	)
	d[BLOCO_GRANJA] = granja
	var erro: Error = SaveUsuario.grava(caminho_save, d)
	if erro != OK:
		push_warning("Dados: falha ao gravar o save (%s): %s" % [caminho_save, error_string(erro)])

## Apaga o progresso (dinheiro, galos, racao, campanha e granja) e grava o estado inicial. As opcoes de toque ficam no
## mesmo arquivo: `salva()` nao as carrega, e `SaveUsuario.grava` as preserva do que ja esta gravado.
func apaga_progresso() -> void:
	_estado_inicial()
	salva()

func adiciona_galo(galo : Galo) -> void:
	galos.append(galo)
	salva()

func deduz_dinheiro(valor: float) -> void:
	dinheiro -= valor
	salva()

func soma_dinheiro(valor: float) -> void:
	dinheiro += valor
	salva()

func get_dinheiro() -> float:
	return dinheiro

func get_galos() -> Array[Galo]:
	return galos

## Racas que o jogador ja tem (a loja nao vende repetido).
func racas_do_plantel() -> PackedStringArray:
	var racas: PackedStringArray = []
	for galo: Galo in galos:
		racas.append(galo.get_raca())
	return racas

func get_qtd_racao() -> int:
	return qtd_racao_especial

func add_racao() -> void:
	qtd_racao_especial += 1
	salva()

func deduz_racao() -> void:
	qtd_racao_especial -= 1
	salva()

# Melhora o galo com 1 racao: sem galo, sem racao ou com o galo no teto de racoes nao faz nada e devolve false. Grava o save uma vez.
func melhora_galo(galo: Galo) -> bool:
	if galo == null or qtd_racao_especial <= 0 or galo.racoes >= Balanceamento.padrao().racao_teto:
		return false
	qtd_racao_especial -= 1
	galo.aplica_racao()
	salva()
	return true


# --- Campanha ---

func escolhe_protagonista(qual: String) -> void:
	if not Campanha.PROTAGONISTAS.has(qual) or protagonista == qual:
		return
	protagonista = qual
	salva()

func marca_prologo_visto() -> void:
	if prologo_visto:
		return
	prologo_visto = true
	salva()

## Lutas que ja nao seguram a historia (vencidas e passadas): decidem a proxima luta e o que esta aberto.
func lutas_feitas() -> PackedStringArray:
	return Campanha.feitas(lutas_vencidas, lutas_passadas)

## Marca o tutorial da granja como visto (uma vez: o save guarda, e a tela nao repete).
func marca_tutorial_granja_visto() -> void:
	if bool(granja.get(TutorialGranja.CHAVE_VISTO, false)):
		return
	granja[TutorialGranja.CHAVE_VISTO] = true
	salva()

## A granja ja e do jogador (a fase que a entrega foi concluida).
func granja_aberta() -> bool:
	return Campanha.desbloqueado(CampanhaDef.padrao(), lutas_feitas(), Campanha.ABRE_GRANJA)

func mapa_aberto() -> bool:
	return Campanha.desbloqueado(CampanhaDef.padrao(), lutas_feitas(), Campanha.ABRE_MAPA)

func chocadeira_aberta() -> bool:
	return Campanha.desbloqueado(CampanhaDef.padrao(), lutas_feitas(), Campanha.ABRE_CHOCADEIRA)

func marca_introducao_vista(id_bairro: String) -> void:
	if id_bairro == "" or introducoes_vistas.has(id_bairro):
		return
	introducoes_vistas.append(id_bairro)
	salva()

## Registra a vitoria numa luta da campanha. So a primeira vitoria da fama e o premio; devolve true nela. Vitoria por
## saida do ringue soma a fama extra (`Balanceamento.fama_saida_do_ringue`) so nessa primeira vitoria.
func registra_vitoria_campanha(luta: LutaDef, saiu_do_ringue: bool = false) -> bool:
	if luta == null:
		return false
	derrotas_seguidas.erase(luta.id)
	if lutas_vencidas.has(luta.id):
		salva()
		return false
	lutas_vencidas.append(luta.id)
	var indice: int = lutas_passadas.find(luta.id)
	if indice >= 0:
		lutas_passadas.remove_at(indice)
	fama += luta.fama + (Balanceamento.padrao().fama_saida_do_ringue if saiu_do_ringue else 0)
	if luta.premio_raca != "" and not racas_do_plantel().has(luta.premio_raca):
		var premio: Galo = GaloManager.get_galo_por_raca(luta.premio_raca)
		if premio != null:
			galos.append(premio)
	if luta.premio_ovo != "" and Ovos.valido(luta.premio_ovo) and ovos.size() < Ovos.MAX_GUARDADOS:
		ovos.append(luta.premio_ovo)
	salva()
	return true

## Registra a derrota (ou o empate) numa luta da campanha. Devolve true quando a luta `segue_na_derrota` e passou
## agora: a historia anda mesmo assim, e a luta continua aberta para a revanche.
func registra_derrota_campanha(luta: LutaDef) -> bool:
	if luta == null:
		return false
	derrotas_seguidas[luta.id] = mini(int(derrotas_seguidas.get(luta.id, 0)) + 1, Campanha.MAX_DERROTAS)
	var passou: bool = luta.segue_na_derrota and not lutas_feitas().has(luta.id)
	if passou:
		lutas_passadas.append(luta.id)
	salva()
	return passou

## Derrotas seguidas do jogador nesta luta.
func derrotas_na_luta(luta: LutaDef) -> int:
	return int(derrotas_seguidas.get(luta.id, 0)) if luta != null else 0

# --- Ovos e chocadeira ---

## Poe o ovo `indice` da lista na chocadeira. Devolve o motivo de nao poder; vazio = esta chocando.
func poe_para_chocar(indice: int) -> String:
	if not chocadeira_aberta():
		return "A chocadeira ainda não é sua."
	if indice < 0 or indice >= ovos.size():
		return "Não há ovo para chocar."
	if GranjaRegras.chocando(granja) != "":
		return "A chocadeira já está ocupada."
	var id: String = ovos[indice]
	granja = GranjaRegras.por_para_chocar(granja, id, Ovos.segundos(id), agora())
	ovos.remove_at(indice)
	salva()
	return ""

## Tira da chocadeira o Galo que nasceu e o poe no plantel. Devolve o Galo, ou null se nada esta pronto, se o plantel
## esta cheio (o ovo espera: ninguem e descartado) ou se a raca nao existe.
func recolhe_da_chocadeira() -> Galo:
	if not GranjaRegras.ovo_pronto(granja, agora()) or plantel_cheio():
		return null
	var raca: String = Ovos.raca_que_nasce(GranjaRegras.chocando(granja), racas_do_plantel())
	var nascido: Galo = GaloManager.get_galo_por_raca(raca)
	if nascido == null:
		return null
	granja = GranjaRegras.esvaziar_chocadeira(granja)
	galos.append(nascido)
	salva()
	return nascido

# --- Granja ---

## Quantos galos cabem no plantel (nivel do poleiro).
func capacidade_plantel() -> int:
	return GranjaRegras.capacidade_plantel(granja, EstruturaDef.catalogo())

func plantel_cheio() -> bool:
	return galos.size() >= capacidade_plantel()

## Preco de loja com o desconto da banca.
func preco_na_banca(preco: float) -> float:
	return GranjaRegras.preco_com_desconto(preco, granja, EstruturaDef.catalogo())

## Guarda o milho produzido desde a ultima coleta. Devolve quanto entrou.
func coleta_milho() -> float:
	var pendente: float = GranjaRegras.milho_pendente(granja, EstruturaDef.catalogo(), agora())
	granja = GranjaRegras.coletar(granja, EstruturaDef.catalogo(), agora())
	salva()
	return pendente

## Sobe a estrutura um nivel, cobrando dinheiro e milho. Devolve o motivo de nao poder; vazio = melhorou.
func melhora_estrutura(def: EstruturaDef) -> String:
	granja = GranjaRegras.coletar(granja, EstruturaDef.catalogo(), agora())
	var motivo: String = GranjaRegras.motivo_para_nao_melhorar(granja, def, dinheiro, fama)
	if motivo != "":
		return motivo
	var feito: Dictionary = GranjaRegras.melhorar(granja, def, dinheiro, fama)
	granja = feito["estado"]
	dinheiro -= float(feito["dinheiro"])
	salva()
	return ""

## Poe `quantos` galos para trabalhar no milharal (limitado pelas vagas e pelo plantel).
func define_trabalhando(quantos: int) -> void:
	granja = GranjaRegras.definir_trabalhando(granja, EstruturaDef.catalogo(), quantos, galos.size(), agora())
	salva()

# --- Conexao (M2) ---

## Dia de hoje (`Conexao.dia`) no fuso do aparelho; o relogio injetavel vale aqui.
func dia_de_hoje() -> int:
	return Conexao.dia(agora(), Time.get_time_zone_from_system().bias)

## Soma a Conexao do Galo numa luta terminada (campanha, rua ou Rei): uma vez por luta, vitoria, derrota ou empate.
## Devolve {pontos, nivel_antes, nivel_depois, primeira_do_dia}. A Conexao nunca desce.
func registra_conexao_da_luta(galo: Galo, venceu: bool, feitos_do_gosto: int) -> Dictionary:
	if galo == null:
		return {"pontos": 0, "nivel_antes": Conexao.NIVEL_MINIMO, "nivel_depois": Conexao.NIVEL_MINIMO, "primeira_do_dia": false}
	var hoje: int = dia_de_hoje()
	var primeira: bool = galo.dia_da_ultima_luta != hoje
	var antes: int = galo.nivel_de_conexao()
	var pontos: int = Conexao.pontos_da_luta(venceu, feitos_do_gosto, primeira)
	galo.conexao = mini(galo.conexao + pontos, SaveUsuario.MAX_ATRIBUTO)
	galo.dia_da_ultima_luta = hoje
	salva()
	return {
		"pontos": pontos,
		"nivel_antes": antes,
		"nivel_depois": galo.nivel_de_conexao(),
		"primeira_do_dia": primeira,
	}

## "Dividir o milho" com o Galo: uma vez por dia por Galo, custa `Conexao.CUSTO_MILHO` de milho da granja e soma
## `Conexao.PONTOS_MILHO`. Devolve o motivo de nao poder; vazio = dividiu.
func divide_o_milho(galo: Galo) -> String:
	if galo == null:
		return "Escolha um galo."
	var hoje: int = dia_de_hoje()
	if galo.dia_do_milho == hoje:
		return "Hoje ele já comeu com você."
	if float(granja["milho"]) < Conexao.CUSTO_MILHO:
		return GranjaRegras.MOTIVO_MILHO
	granja = GranjaRegras.gasta_milho(granja, Conexao.CUSTO_MILHO)
	galo.conexao = mini(galo.conexao + Conexao.PONTOS_MILHO, SaveUsuario.MAX_ATRIBUTO)
	galo.dia_do_milho = hoje
	salva()
	return ""
