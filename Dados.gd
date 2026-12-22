extends Node

# Estado do usuario (dinheiro, galos, racao) com autosave em JSON (f639). Cada mudanca chama salva(); o _ready so le.
# Nada de Global/GameState no save: so o que SaveUsuario guarda.
const CAMINHO_SAVE_PADRAO: String = "user://save.json"
const RACA_INICIAL: String = "Rhode Island Red"

var caminho_save: String = CAMINHO_SAVE_PADRAO
var dinheiro: float = Balanceamento.padrao().dinheiro_inicial
var galos: Array[Galo] = []
var qtd_racao_especial: int = 0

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

# Grava o estado atual. Falha de escrita nao derruba o jogo: avisa e segue com o valor em memoria.
func salva() -> void:
	var d: Dictionary = SaveUsuario.para_dicionario(dinheiro, galos, qtd_racao_especial)
	var erro: Error = SaveUsuario.grava(caminho_save, d)
	if erro != OK:
		push_warning("Dados: falha ao gravar o save (%s): %s" % [caminho_save, error_string(erro)])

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
