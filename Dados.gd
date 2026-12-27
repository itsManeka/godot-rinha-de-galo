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
const BLOCO_TORNEIO: String = "torneio"
const BLOCO_POSJOGO: String = "posjogo"
## O que o jogador ja escolheu entre duas lutas do torneio ("" = nada ainda).
const ESCOLHA_DESCANSO: String = "descanso"
const ESCOLHA_TROCA: String = "troca"

var caminho_save: String = CAMINHO_SAVE_PADRAO
var dinheiro: float = Balanceamento.padrao().dinheiro_inicial
var galos: Array[Galo] = []
var qtd_racao_especial: int = 0

# Campanha e granja (ADR 0013): blocos opcionais `campanha` e `granja` do mesmo arquivo de save.
var fama: int = 0
var lutas_vencidas: PackedStringArray = []
const MOTIVO_PAIOL: String = "Paiol cheio: libere %d de milho ou melhore o paiol."
const MOTIVO_OVOS: String = "Ovos demais guardados: choque um antes."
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
## Intervalo do torneio: {"veio": raca de quem lutou, "galo": raca de quem entra, "escolha": `ESCOLHA_*`}; {} = fora.
var torneio: Dictionary = {}
## Marcos do fim da historia (`PosJogo`); {} antes do final.
var posjogo: Dictionary = {}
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
	torneio = torneio_de_dicionario(SaveUsuario.bloco(caminho_save, BLOCO_TORNEIO))
	posjogo = PosJogo.de_dicionario(SaveUsuario.bloco(caminho_save, BLOCO_POSJOGO))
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
	torneio = {}
	posjogo = {}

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
	d[BLOCO_TORNEIO] = torneio
	d[BLOCO_POSJOGO] = posjogo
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

## O final da historia: marca o que ele destrava e o Galo do protagonista fica desperto (Conexao 5) de vez.
func _conclui_a_historia() -> void:
	posjogo = PosJogo.concluir(posjogo, granja.get("reliquias", []) as Array)
	var parceiro: Galo = galo_por_raca_no_plantel(RACA_INICIAL)
	if parceiro != null:
		parceiro.desperto = true


# --- Pos-jogo (M6) ---

## A historia acabou (o chefe final caiu): abre a Defesa, o album, o ninhal completo e os eventos.
func pos_jogo_aberto() -> bool:
	return bool(posjogo.get(PosJogo.HISTORIA, false))


func coroas() -> PackedStringArray:
	return PosJogo.coroas(posjogo)


## As reliquias da Lenora ja achadas.
func reliquias() -> Array:
	return granja.get("reliquias", []) as Array


## A luta secreta: historia acabada, as 12 reliquias e o Prata ainda nao vencido.
func luta_secreta_aberta() -> bool:
	return pos_jogo_aberto() and PosJogo.tem_todas(reliquias()) and not bool(posjogo.get(PosJogo.CHAVE_PRATA, false))


## Vitoria numa luta do pos-jogo. Devolve o premio que ela deu agora: {texto, dinheiro} (dinheiro ja somado ao saldo).
func registra_vitoria_pos_jogo(luta: LutaPosJogo) -> Dictionary:
	var premio: Dictionary = {"texto": "", "dinheiro": 0.0}
	match luta.modo:
		LutaPosJogo.MODO_DEFESA:
			if not coroas().has(luta.chave):
				posjogo = PosJogo.com_coroa(posjogo, luta.chave)
				premio["texto"] = "Coroa de %s!" % str(DefesaCinturao.chefe(luta.chave).get("curto", ""))
		LutaPosJogo.MODO_SECRETA:
			if not bool(posjogo.get(PosJogo.CHAVE_PRATA, false)):
				posjogo[PosJogo.CHAVE_PRATA] = true
				# O Prata entra mesmo com o poleiro cheio: e unico e nao volta ao ovo
				var prata: Galo = GaloManager.get_galo_por_raca(LutaSecreta.RACA)
				if prata != null and not racas_do_plantel().has(LutaSecreta.RACA):
					prata.nome = LutaSecreta.NOME_DO_GALO
					galos.append(prata)
				premio["texto"] = "O Prata é seu!"
		LutaPosJogo.MODO_EVENTO:
			var evento: EventoDef = EventoCatalogo.por_id(luta.chave)
			if evento != null and PosJogo.lutas_do_evento(posjogo, evento.id) == luta.indice:
				posjogo = PosJogo.com_lutas_do_evento(posjogo, evento.id, luta.indice + 1)
				if luta.indice + 1 == evento.lutas.size():
					dinheiro += evento.premio_dinheiro
					premio["dinheiro"] = evento.premio_dinheiro
					premio["texto"] = "Circuito completo!"
	salva()
	return premio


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
	if luta.truque == TruqueChefe.TIGRINHO:
		_conclui_a_historia()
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

## Poe o ovo `indice` da lista na chocadeira. Devolve o motivo de nao poder; vazio = esta chocando. `duracao_fixa` > 0
## troca o tempo do ovo (so o tutorial).
func poe_para_chocar(indice: int, duracao_fixa: int = 0) -> String:
	if not chocadeira_aberta():
		return "A chocadeira ainda não é sua."
	if indice < 0 or indice >= ovos.size():
		return "Não há ovo para chocar."
	if GranjaRegras.chocando(granja) != "":
		return "A chocadeira já está ocupada."
	var id: String = ovos[indice]
	var segundos: int = duracao_fixa if duracao_fixa > 0 else roundi(float(Ovos.segundos(id)) * fator_da_chocadeira())
	granja = GranjaRegras.por_para_chocar(granja, id, segundos, agora())
	ovos.remove_at(indice)
	salva()
	return ""

## Deixa o ovo que ja esta chocando a no maximo `segundos` de nascer (so o tutorial). Devolve true se o tempo mudou.
func encurta_chocadeira(segundos: int) -> bool:
	var antes: int = GranjaRegras.segundos_para_chocar(granja, agora())
	granja = GranjaRegras.encurtar_chocadeira(granja, segundos, agora())
	if GranjaRegras.segundos_para_chocar(granja, agora()) == antes:
		return false
	salva()
	return true

## Fator de tempo da chocadeira: Choco, se ha no plantel um galo das Ocultas.
func fator_da_chocadeira() -> float:
	var fator: float = 1.0
	for galo: Galo in galos:
		fator = minf(fator, Familias.fator_chocadeira(galo.familia))
	return fator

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

## Galos ocupados fora do milharal: com tarefa num lote de mato, treinando no terreiro ou no banho de areia.
func galos_nos_lotes() -> int:
	var total: int = 0
	var chaves: PackedStringArray = LotesRegras.chaves(galos)
	for i: int in galos.size():
		var galo: Galo = galos[i]
		var ocupado: bool = galo.no_banho() or Treino.treinando(galo, agora())
		if ocupado or LotesRegras.galo_ocupado(granja["lotes"], chaves[i], agora()):
			total += 1
	return total

## Recalcula o que os Dons somam no milharal: quem trabalha sao os galos livres (fora dos lotes) que mais rendem,
## Colheita (mais milho) e Fôlego (10% mais rapido).
func _atualiza_bonus_do_milharal() -> void:
	var ganhos: Array[float] = []
	var chaves: PackedStringArray = LotesRegras.chaves(galos)
	for i: int in galos.size():
		var galo: Galo = galos[i]
		var livre: bool = not galo.no_banho() and not Treino.treinando(galo, agora())
		if livre and not LotesRegras.galo_ocupado(granja["lotes"], chaves[i], agora()):
			ganhos.append(Familias.fator_colheita(galo.familia) / Familias.fator_trabalho(galo.familia) - 1.0)
	ganhos.sort()
	ganhos.reverse()
	var bonus: float = 0.0
	for i: int in mini(int(granja["trabalhando"]), ganhos.size()):
		bonus += ganhos[i]
	if bonus > 0.0:
		granja[GranjaRegras.CHAVE_BONUS_MILHO] = bonus
	else:
		granja.erase(GranjaRegras.CHAVE_BONUS_MILHO)

## Quem foi para um lote sai do milharal: guarda o milho ja produzido e corta o excedente.
func _tira_do_milharal_quem_foi_ao_lote() -> void:
	var catalogo: Array[EstruturaDef] = EstruturaDef.catalogo()
	var teto: int = GranjaRegras.teto_no_milharal(granja, catalogo, galos.size(), galos_nos_lotes())
	if int(granja["trabalhando"]) > teto:
		granja["trabalhando"] = teto
	_atualiza_bonus_do_milharal()

## Guarda o milho produzido desde a ultima coleta. Devolve quanto entrou.
func coleta_milho() -> float:
	_atualiza_bonus_do_milharal()
	var pendente: float = GranjaRegras.milho_pendente(granja, EstruturaDef.catalogo(), agora())
	granja = GranjaRegras.coletar(granja, EstruturaDef.catalogo(), agora())
	salva()
	return pendente

## Sobe a estrutura um nivel, cobrando dinheiro e milho. Devolve o motivo de nao poder; vazio = melhorou.
func melhora_estrutura(def: EstruturaDef) -> String:
	granja = GranjaRegras.coletar(granja, EstruturaDef.catalogo(), agora())
	var motivo: String = GranjaRegras.motivo_para_nao_melhorar(granja, def, dinheiro, fama, teto_de_estrutura())
	if motivo != "":
		return motivo
	var feito: Dictionary = GranjaRegras.melhorar(granja, def, dinheiro, fama)
	granja = feito["estado"]
	dinheiro -= float(feito["dinheiro"])
	salva()
	return ""

## Poe `quantos` galos para trabalhar no milharal (limitado pelas vagas e pelo plantel).
func define_trabalhando(quantos: int) -> void:
	_atualiza_bonus_do_milharal()
	granja = GranjaRegras.definir_trabalhando(
		granja, EstruturaDef.catalogo(), quantos, galos.size(), agora(), galos_nos_lotes()
	)
	_atualiza_bonus_do_milharal()
	salva()

# --- Lotes de mato, achados e banca (M3) ---

## Estado dos lotes em `agora` (tarefa que terminou ja conta como espera).
func lotes() -> Dictionary:
	return LotesRegras.atualizar(granja["lotes"], agora())

## Manda o galo `raca` (chave de `LotesRegras.chaves`) roçar o lote `id`. Devolve o motivo de nao poder; vazio = comecou.
func roca_lote(id: String, raca: String, duracao_fixa: int = 0) -> String:
	var galo: Galo = LotesRegras.galo_da_chave(galos, raca)
	if galo == null:
		return LotesRegras.MOTIVO_SEM_GALO
	if Treino.treinando(galo, agora()):
		return Treino.MOTIVO_JA_TREINA
	if galo.no_banho():
		return MOTIVO_NO_BANHO
	var resultado: Dictionary = LotesRegras.rocar(
		granja["lotes"], id, raca, galo.familia, fama, agora(), duracao_fixa
	)
	if str(resultado["motivo"]) != "":
		return str(resultado["motivo"])
	granja = GranjaRegras.coletar(granja, EstruturaDef.catalogo(), agora())
	granja["lotes"] = resultado["lotes"]
	_tira_do_milharal_quem_foi_ao_lote()
	salva()
	return ""

## Manda o galo `raca` (com Faro) ciscar o lote limpo `id`. Devolve o motivo de nao poder; vazio = comecou.
func cisca_lote(id: String, raca: String, duracao_fixa: int = 0) -> String:
	var galo: Galo = LotesRegras.galo_da_chave(galos, raca)
	if galo == null:
		return LotesRegras.MOTIVO_SEM_GALO
	if Treino.treinando(galo, agora()):
		return Treino.MOTIVO_JA_TREINA
	if galo.no_banho():
		return MOTIVO_NO_BANHO
	var resultado: Dictionary = LotesRegras.ciscar(
		granja["lotes"], id, raca, galo.familia, fama, agora(), duracao_fixa
	)
	if str(resultado["motivo"]) != "":
		return str(resultado["motivo"])
	granja = GranjaRegras.coletar(granja, EstruturaDef.catalogo(), agora())
	granja["lotes"] = resultado["lotes"]
	_tira_do_milharal_quem_foi_ao_lote()
	salva()
	return ""

## Recolhe o achado pronto do lote `id`, aplica o efeito (dinheiro, milho, ovo, enfeite, reliquia) e grava.
## Devolve {motivo, achado}; motivo vazio = recolheu e `achado` e o item (ex.: "moedas"). Sem lugar para o achado
## (paiol sem espaco para o saco inteiro, estoque de ovos cheio) nada e consumido: a lista de achados e fixa.
func recolhe_achado(id: String) -> Dictionary:
	var resultado: Dictionary = LotesRegras.recolher(granja["lotes"], id, agora())
	if str(resultado["motivo"]) != "":
		return {"motivo": str(resultado["motivo"]), "achado": ""}
	var item: String = str(resultado["achado"])
	var sem_lugar: String = _motivo_sem_lugar(item)
	if sem_lugar != "":
		return {"motivo": sem_lugar, "achado": ""}
	granja["lotes"] = resultado["lotes"]
	_aplica_achado(item)
	salva()
	return {"motivo": "", "achado": item}

func _motivo_sem_lugar(item: String) -> String:
	var efeito: Dictionary = LotesRegras.efeito(item)
	var milho: float = float(efeito["milho"])
	var espaco: float = GranjaRegras.capacidade_milho(granja, EstruturaDef.catalogo()) - float(granja["milho"])
	if milho > 0.0 and milho > espaco:
		return MOTIVO_PAIOL % ceili(milho - espaco)
	if str(efeito["ovo"]) != "" and ovos.size() >= Ovos.MAX_GUARDADOS:
		return MOTIVO_OVOS
	return ""

func _aplica_achado(item: String) -> void:
	var efeito: Dictionary = LotesRegras.efeito(item)
	dinheiro += float(efeito["dinheiro"])
	var milho: float = float(efeito["milho"])
	if milho > 0.0:
		granja["milho"] = minf(float(granja["milho"]) + milho, GranjaRegras.capacidade_milho(granja, EstruturaDef.catalogo()))
	var ovo: String = str(efeito["ovo"])
	if ovo != "":
		ovos.append(ovo)
	var enfeite: String = str(efeito["enfeite"])
	if enfeite != "" and not (granja["enfeites"] as Array).has(enfeite):
		(granja["enfeites"] as Array).append(enfeite)
	var reliquia: String = str(efeito["reliquia"])
	if reliquia != "" and not (granja["reliquias"] as Array).has(reliquia):
		(granja["reliquias"] as Array).append(reliquia)

## Racas ja apresentadas na historia (`BancaRegras.racas_da_historia`): o que a banca pode vender.
func racas_apresentadas() -> PackedStringArray:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	var feitas: PackedStringArray = lutas_feitas()
	var fase: int = 0
	var enfrentadas: PackedStringArray = []
	for indice: int in campanha.bairros.size():
		var bairro: BairroDef = campanha.bairros[indice]
		if Campanha.bairro_concluido(bairro, feitas):
			fase = maxi(fase, indice)
		for luta: LutaDef in bairro.lutas:
			if feitas.has(luta.id):
				enfrentadas.append(luta.raca)
	return BancaRegras.racas_da_historia(fase, enfrentadas)

## Plantel mais as racas de ovo de familia ainda por chocar (estoque e chocadeira): a banca nao vende a mesma duas vezes.
func racas_garantidas() -> PackedStringArray:
	var racas: PackedStringArray = racas_do_plantel()
	var pendentes: PackedStringArray = ovos.duplicate()
	pendentes.append(GranjaRegras.chocando(granja))
	for id: String in pendentes:
		if id.begins_with(Ovos.PREFIXO_FAMILIA):
			racas.append(Ovos.raca_que_nasce(id, racas))
	return racas

## Vitrine de ovos da banca para o save atual.
func vitrine_da_banca() -> Array:
	return BancaRegras.vitrine(racas_garantidas(), racas_apresentadas(), GaloManager.catalogo)

## Compra um ovo da familia na banca: a raca que nasce e a primeira ainda nao possuida e apresentada (`BancaRegras`).
## Devolve o motivo de nao poder; vazio = comprou e o ovo foi para o estoque.
func compra_ovo_familia(familia: String) -> String:
	var possuidas: PackedStringArray = racas_garantidas()
	var apresentadas: PackedStringArray = racas_apresentadas()
	var raca: String = BancaRegras.raca_da_familia(familia, possuidas, apresentadas, GaloManager.catalogo)
	var preco: float = preco_na_banca(BancaRegras.PRECO_OVO_FAMILIA)
	var situacao: String = BancaRegras.situacao(familia, possuidas, apresentadas, GaloManager.catalogo)
	var motivo: String = BancaRegras.motivo_compra_ovo(situacao, dinheiro, preco)
	if motivo != "":
		return motivo
	if ovos.size() >= Ovos.MAX_GUARDADOS:
		return "Não cabe mais ovo guardado."
	dinheiro -= preco
	ovos.append(Ovos.de_familia(familia, raca))
	salva()
	return ""

## Compra no ninhal do Wilk o ovo de `raca` (comum, ainda nao garantida). Devolve o motivo de nao poder; vazio = comprou.
func compra_ovo_ninhal(raca: String, preco: float) -> String:
	var galo: Galo = GaloManager.get_galo_por_raca(raca)
	if galo == null or racas_garantidas().has(raca):
		return BancaRegras.MOTIVO_SEM_OVO
	if dinheiro < preco:
		return BancaRegras.MOTIVO_DINHEIRO
	if ovos.size() >= Ovos.MAX_GUARDADOS:
		return "Não cabe mais ovo guardado."
	dinheiro -= preco
	ovos.append(Ovos.de_familia(galo.familia, raca))
	salva()
	return ""

## Compra uma racao na banca, com o desconto da granja. Devolve o motivo de nao poder; vazio = comprou.
func compra_racao() -> String:
	var preco: float = preco_na_banca(Balanceamento.padrao().preco_racao)
	var motivo: String = BancaRegras.motivo_compra_racao(dinheiro, preco)
	if motivo != "":
		return motivo
	dinheiro -= preco
	add_racao()
	return ""

# --- Classe e terreiro (M4) ---

## Classe do Sindicato (`Classe`), derivada do progresso da campanha.
func classe() -> int:
	return Classe.do_progresso(CampanhaDef.padrao(), lutas_vencidas, lutas_feitas(), introducoes_vistas)

## Nivel maximo que as estruturas podem ter na fase em que o jogador esta. Save com nivel acima (de antes do teto)
## nao e rebaixado: so nao sobe mais ate o teto alcancar.
func teto_de_estrutura() -> int:
	return GranjaRegras.teto_da_fase(
		Campanha.fase_alcancada(CampanhaDef.padrao(), lutas_feitas(), introducoes_vistas)
	)

## O Galo do protagonista no plantel (o primeiro da raca inicial); null se nao houver.
func galo_protagonista() -> Galo:
	for galo: Galo in galos:
		if galo.get_raca() == RACA_INICIAL:
			return galo
	return null

## A Conexao de `galo` esta rachada (virada do Centrao): so vale para o Galo do protagonista.
func conexao_rachada(galo: Galo) -> bool:
	return (
		galo != null
		and galo == galo_protagonista()
		and Campanha.conexao_rachada(CampanhaDef.padrao(), lutas_feitas())
	)

## A Conexao de `galo` ja foi remendada (fim da Estrada Velha): so o Galo do protagonista.
func conexao_reparada(galo: Galo) -> bool:
	return (
		galo != null
		and galo == galo_protagonista()
		and Campanha.conexao_reparada(CampanhaDef.padrao(), lutas_feitas())
	)

## O terreiro abre com o registro no Sindicato, na granja ja sua.
func terreiro_aberto() -> bool:
	return granja_aberta() and classe() >= Classe.DELTA

func grau_maximo_de_treino() -> int:
	return Classe.GRAU_DE_TREINO[classe()]

## Segundos do proximo grau de `atributo` para `galo` (Mestre: outro Mestre do Oriente treinando ao lado acelera).
func segundos_de_treino(galo: Galo, atributo: String) -> int:
	var segundos: int = Treino.segundos(Treino.grau(galo, atributo))
	for outro: Galo in galos:
		if outro != galo and outro.familia == Familias.MESTRES_DO_ORIENTE and Treino.treinando(outro, agora()):
			return roundi(float(segundos) * Treino.FATOR_MESTRE)
	return segundos

## Por que `galo` nao pode treinar `atributo`; vazio = pode.
func motivo_para_nao_treinar(galo: Galo, atributo: String) -> String:
	var indice: int = galos.find(galo)
	if indice < 0:
		return Treino.MOTIVO_SEM_GALO
	if galo.no_banho():
		return MOTIVO_NO_BANHO
	var no_lote: bool = LotesRegras.galo_ocupado(granja["lotes"], LotesRegras.chaves(galos)[indice], agora())
	return Treino.motivo(galo, atributo, grau_maximo_de_treino(), float(granja["milho"]), no_lote, agora())

## Comeca o treino: cobra o milho e carimba o fim. Devolve o motivo de nao poder; vazio = comecou.
func treina(galo: Galo, atributo: String) -> String:
	if not terreiro_aberto():
		return "O terreiro ainda não é seu."
	conclui_treinos()
	granja = GranjaRegras.coletar(granja, EstruturaDef.catalogo(), agora())
	var motivo: String = motivo_para_nao_treinar(galo, atributo)
	if motivo != "":
		return motivo
	var segundos: int = segundos_de_treino(galo, atributo)
	granja = GranjaRegras.gasta_milho(granja, float(Treino.custo(Treino.grau(galo, atributo))))
	galo.treinando = atributo
	galo.treino_fim = agora() + segundos
	_tira_do_milharal_quem_foi_ao_lote()
	salva()
	return ""

## Entrega os graus dos treinos que terminaram (inclusive com o jogo fechado). Devolve as frases de aviso.
func conclui_treinos() -> PackedStringArray:
	var avisos: PackedStringArray = []
	for galo: Galo in galos:
		var feito: String = Treino.concluir(galo, agora())
		if feito != "":
			avisos.append("%s: %s no grau %d!" % [galo.get_raca(), str(Treino.NOMES[feito]), Treino.grau(galo, feito)])
	if not avisos.is_empty():
		salva()
	return avisos

# --- Banho de areia (fase 6): descansar rende Conexao ---

const MOTIVO_NO_BANHO: String = "Ele está no banho de areia."
const MOTIVO_BANHO_CHEIO: String = "Só cabe um Galo no banho de areia."
## Conexao por dia de descanso e quantos dias acumulam com o jogo fechado.
const CONEXAO_POR_DIA_DE_BANHO: int = 1
const DIAS_DE_BANHO_ACUMULADOS: int = 7

## O banho de areia abre quando o Maneka e vencido, na granja ja sua.
func banho_aberto() -> bool:
	return granja_aberta() and Campanha.maneka_vencido(lutas_vencidas)

## Por que `galo` nao pode ir para o banho; vazio = pode.
func motivo_para_nao_descansar(galo: Galo) -> String:
	var indice: int = galos.find(galo)
	if not banho_aberto() or indice < 0:
		return Treino.MOTIVO_SEM_GALO
	if galos.any(func(outro: Galo) -> bool: return outro.no_banho()):
		return MOTIVO_BANHO_CHEIO
	if Treino.treinando(galo, agora()):
		return Treino.MOTIVO_JA_TREINA
	if LotesRegras.galo_ocupado(granja["lotes"], LotesRegras.chaves(galos)[indice], agora()):
		return "Ele está trabalhando no mato."
	return ""

## Poe `galo` no banho. Devolve o motivo de nao poder; vazio = foi.
func descansa(galo: Galo) -> String:
	granja = GranjaRegras.coletar(granja, EstruturaDef.catalogo(), agora())
	var motivo: String = motivo_para_nao_descansar(galo)
	if motivo != "":
		return motivo
	galo.banho_dia = dia_de_hoje()
	# O banho de areia tira o cansaco do torneio
	galo.cansaco = 0
	_tira_do_milharal_quem_foi_ao_lote()
	salva()
	return ""

func levanta(galo: Galo) -> void:
	conclui_banho()
	galo.banho_dia = -1
	salva()

## Soma a Conexao dos dias descansados desde a ultima conta. Devolve as frases de aviso.
func conclui_banho() -> PackedStringArray:
	var avisos: PackedStringArray = []
	var hoje: int = dia_de_hoje()
	for galo: Galo in galos:
		if not galo.no_banho():
			continue
		var dias: int = mini(hoje - galo.banho_dia, DIAS_DE_BANHO_ACUMULADOS)
		if dias <= 0:
			continue
		var ganho: int = dias * CONEXAO_POR_DIA_DE_BANHO
		galo.conexao = mini(galo.conexao + ganho, SaveUsuario.MAX_ATRIBUTO)
		galo.banho_dia = hoje
		galo.cansaco = 0
		avisos.append("%s descansou no banho de areia: Conexão +%d." % [galo.get_raca(), ganho])
	if not avisos.is_empty():
		salva()
	return avisos

# --- Torneio (fase 7) ---

static func torneio_de_dicionario(bruto: Dictionary) -> Dictionary:
	var veio: Variant = bruto.get("veio")
	var galo: Variant = bruto.get("galo")
	var escolha: Variant = bruto.get("escolha")
	if typeof(veio) != TYPE_STRING or typeof(galo) != TYPE_STRING or typeof(escolha) != TYPE_STRING:
		return {}
	if not ["", ESCOLHA_DESCANSO, ESCOLHA_TROCA].has(escolha):
		return {}
	return {"veio": veio, "galo": galo, "escolha": escolha}

## Luta vencida do torneio: quem lutou cansa, o resto descansa, e um intervalo novo abre.
func registra_luta_do_torneio(lutador: Galo) -> void:
	if lutador == null:
		return
	Cansaco.apos_luta(galos, lutador)
	torneio = {"veio": lutador.get_raca(), "galo": lutador.get_raca(), "escolha": ""}
	salva()

func galo_por_raca_no_plantel(raca: String) -> Galo:
	for galo: Galo in galos:
		if galo.get_raca() == raca:
			return galo
	return null

## Quem entra na proxima luta do torneio: o escolhido no intervalo; sem intervalo, o primeiro do plantel.
func galo_do_torneio() -> Galo:
	var galo: Galo = galo_por_raca_no_plantel(str(torneio.get("galo", "")))
	if galo == null and not galos.is_empty():
		return galos[0]
	return galo

func escolha_do_torneio() -> String:
	return str(torneio.get("escolha", ""))

## Descansa no caixote quem vai lutar; uma vez por intervalo e em vez de trocar. Devolve se descansou.
func descansa_no_caixote() -> bool:
	var galo: Galo = galo_do_torneio()
	if torneio.is_empty() or galo == null or escolha_do_torneio() != "" or galo.cansaco <= 0:
		return false
	Cansaco.descansar(galo)
	torneio["escolha"] = ESCOLHA_DESCANSO
	salva()
	return true

## Manda outro Galo para a proxima luta, em vez de descansar; voltar a quem veio desfaz a escolha.
func troca_no_torneio(galo: Galo) -> bool:
	if torneio.is_empty() or galo == null or not galos.has(galo) or escolha_do_torneio() == ESCOLHA_DESCANSO:
		return false
	var veio: String = str(torneio.get("veio", ""))
	torneio = {"veio": veio, "galo": galo.get_raca(), "escolha": "" if galo.get_raca() == veio else ESCOLHA_TROCA}
	salva()
	return true

## Torneio terminado: todo mundo descansa.
func encerra_torneio() -> void:
	for galo: Galo in galos:
		galo.cansaco = 0
	torneio = {}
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
