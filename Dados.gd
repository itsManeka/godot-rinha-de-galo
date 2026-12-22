extends Node

# Estado do usuario (dinheiro, galos, racao) com autosave em JSON (f639). Cada mudanca chama salva(); o _ready so le.
# Nada de Global/GameState no save: so o que SaveUsuario guarda.
const CAMINHO_SAVE_PADRAO: String = "user://save.json"
const RACA_INICIAL: String = "Rhode Island Red"
const BLOCO_CAMPANHA: String = "campanha"
const BLOCO_GRANJA: String = "granja"

var caminho_save: String = CAMINHO_SAVE_PADRAO
var dinheiro: float = Balanceamento.padrao().dinheiro_inicial
var galos: Array[Galo] = []
var qtd_racao_especial: int = 0

# Campanha e granja (ADR 0013): blocos opcionais `campanha` e `granja` do mesmo arquivo de save.
var fama: int = 0
var lutas_vencidas: PackedStringArray = []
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
		galos.append(item as Galo)
	var progresso: Dictionary = Campanha.progresso_de_dicionario(
		SaveUsuario.bloco(caminho_save, BLOCO_CAMPANHA), CampanhaDef.padrao()
	)
	lutas_vencidas = progresso["vencidas"]
	fama = progresso["fama"]
	prologo_visto = progresso["prologo_visto"]
	protagonista = progresso["protagonista"]
	granja = GranjaRegras.de_dicionario(SaveUsuario.bloco(caminho_save, BLOCO_GRANJA), EstruturaDef.catalogo(), agora())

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
	galos.append(GaloManager.get_galo_por_raca(RACA_INICIAL))
	fama = 0
	lutas_vencidas = PackedStringArray()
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
	d[BLOCO_CAMPANHA] = Campanha.progresso_para_dicionario(lutas_vencidas, fama, prologo_visto, protagonista)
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

## Registra a vitoria numa luta da campanha. So a primeira vitoria da fama e o premio; devolve true nela.
func registra_vitoria_campanha(luta: LutaDef) -> bool:
	if luta == null or lutas_vencidas.has(luta.id):
		return false
	lutas_vencidas.append(luta.id)
	fama += luta.fama
	if luta.premio_raca != "" and not racas_do_plantel().has(luta.premio_raca):
		var premio: Galo = GaloManager.get_galo_por_raca(luta.premio_raca)
		if premio != null:
			galos.append(premio)
	salva()
	return true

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
