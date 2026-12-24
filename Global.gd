extends Node

enum resultado {
	GANHOU,
	PERDEU,
	EMPATE,
	REI_DOS_GALOS
}

enum tipo_luta {
	RINHA,
	REI_DOS_GALOS,
	CAMPANHA
}

const CENA_MENU: String = "res://menus/MenuIniciar.tscn"
const CENA_GRANJA: String = "res://granja/Granja.tscn"
const CENA_CAMPANHA: String = "res://campanha/CampanhaTela.tscn"
const CENA_DIALOGO: String = "res://campanha/Dialogo.tscn"
const CENA_NOTIFICACAO: String = "res://campanha/Notificacao.tscn"
const CENA_CREDITOS: String = "res://campanha/Creditos.tscn"
const CENA_PROTAGONISTA: String = "res://campanha/EscolhaProtagonista.tscn"
const CENA_SELECAO: String = "res://menus/SelecionarGalo.tscn"
const CENA_RINGUE: String = "res://Ringue.tscn"
## O corner do ringue entre duas lutas do torneio.
const CENA_TORNEIO: String = "res://campanha/Torneio.tscn"
const CENA_DEFESA: String = "res://posjogo/DefesaTela.tscn"
const CENA_EVENTO: String = "res://posjogo/EventoTela.tscn"
const CENA_ALBUM: String = "res://posjogo/AlbumTela.tscn"

var resultado_luta: Variant = null
var valor_aposta : float = 0.00
var galo_selecionado : Galo = null
var galo_inimigo: Galo = null
var tipo_luta_iniciado: Variant = null
var campeao: int = -1
## Nivel da IA do adversario da proxima luta (1 a 5; `dados/ia/`). Quem abre a luta define.
var nivel_ia: int = NivelIA.PADRAO
## Feitos de estilo da ultima luta (`Ringue.feitos`), lidos pela tela de resultado para a gorjeta da torcida.
var feitos_luta: Dictionary = {}
## Resultado da Conexao da luta publicada (`Dados.registra_conexao_da_luta`): registrado uma vez; reabrir a tela de
## resultado le este valor e nao soma de novo. Zera quando a proxima luta termina (`Ringue.prepara_destino`).
var conexao_da_luta: Dictionary = {}
## Luta da campanha em curso (tipo CAMPANHA); null fora dela.
var luta_campanha: LutaDef = null
## Falas que a cena de dialogo mostra e a cena que abre depois da ultima.
var falas_pendentes: PackedStringArray = []
var cena_apos_falas: String = CENA_MENU
## As falas pendentes sao o prologo: ao terminar, `Dialogo` grava `Dados.prologo_visto`.
var marcar_prologo_ao_concluir: bool = false
## Fase cuja introducao esta nas falas pendentes: ao terminar, `Dialogo` a grava como vista ("" = nenhuma).
var introducao_a_marcar: String = ""
## Oferta do tigrinho a mostrar (`Notificacao`): [texto, reacao do Galo]; vazio = nenhuma. E a cena que vem depois.
var oferta_pendente: PackedStringArray = []
var cena_apos_oferta: String = CENA_MENU
## Falas depois de recusada a oferta (antes de `cena_apos_oferta`) e o fundo delas; vazio = nenhuma.
var falas_apos_oferta: PackedStringArray = []
var fundo_apos_oferta: String = ""
## Rotulo do unico botao da notificacao ("" = a oferta comum: "Recusar" e o aceitar que foge).
var oferta_unico_botao: String = ""
## Creditos do fim da historia: as falas depois deles e a cena que vem no fim.
var falas_apos_creditos: PackedStringArray = []
var cena_apos_creditos: String = CENA_MENU
## Tela de onde o jogador saiu para a loja, o aviario ou uma luta avulsa; vazio = ainda nao saiu de nenhuma.
var origem: String = ""
## Fundo em que as falas pendentes comecam.
var fundo_falas: String = ""

# Seed efetiva do boot (decidida ou sorteada).
var semente_rng: int = 0

# RNG da plateia (f642): vive no Global para a sequencia continuar entre lutas; o Ringue so a usa, sem consumir a RNG global.
var rng_plateia: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	aplicar_semente(SeedSource.decide(SeedSource.read_raw(), OS.is_debug_build()))
	# Entrada direta de debug (`--tela=`/`?tela=`): adiada ate todos os autoloads estarem prontos; release ignora
	var alvo_tela: Dictionary = TelaDebug.alvo_do_ambiente()
	if not alvo_tela.is_empty():
		_abrir_tela_debug.call_deferred(alvo_tela)

func _abrir_tela_debug(alvo: Dictionary) -> void:
	TelaDebug.aplicar(alvo, get_tree().change_scene_to_file)

# Em runtime so o _ready chama: recriar rng_plateia reinicia a sequencia da plateia (os testes chamam direto).
func aplicar_semente(semente: Variant) -> void:
	if semente == null:
		randomize()
		semente_rng = randi()
	else:
		var valor_semente: int = semente
		seed(valor_semente)
		semente_rng = valor_semente
	rng_plateia = RandomNumberGenerator.new()
	rng_plateia.seed = semente_rng

func set_dados_luta(resultado_: Variant, aposta: float) -> void:
	resultado_luta = resultado_
	valor_aposta = aposta

func get_resultado_luta() -> Variant:
	return resultado_luta
	
func get_valor_aposta() -> float:
	return valor_aposta
	
func set_galo_selecionado(galo : Galo) -> void:
	galo_selecionado = galo

func get_galo_selecionado() -> Galo:
	return galo_selecionado
	
func set_galo_inimigo(galo : Galo) -> void:
	galo_inimigo = galo
	
func get_galo_inimigo() -> Galo:
	return galo_inimigo

func set_tipo_luta_iniciado(tipo: Variant) -> void:
	tipo_luta_iniciado = tipo
	
func get_tipo_luta_iniciado() -> Variant:
	return tipo_luta_iniciado

func reseta_campeao() -> void:
	campeao = -1

func proximo_campeao() -> void:
	campeao += 1

func get_campeao() -> int:
	return campeao

func get_nome_campeao() -> Variant:
	match campeao:
		0:
			return "Wendel"
		1:
			return "Viniboy"
		2:
			return "Wilk"
		3:
			return "Maneka"
		4:
			return "Laerte"
	return null

func get_galo_campeao() -> Galo:
	match campeao:
		0:
			return GaloManager.get_galo_por_raca("Galo 16 Bits")
		1:
			return GaloManager.get_galo_por_raca("e-Galo")
		2:
			return GaloManager.get_galo_por_raca("Galo-sem-cabeça")
		3:
			return GaloManager.get_galo_por_raca("HellGalo")
		4:
			return GaloManager.get_galo_por_raca("Galo 3D")
	return null


## Abre a cena de dialogo com as falas dadas e segue para `destino` depois da ultima. Sem falas, devolve o destino
## direto. `fundo` e o lugar em que as falas comecam (`assets/campanha/fundo_<id>.png`; vazio = sem imagem).
## Quem chama troca de cena para o caminho devolvido.
func cena_com_falas(falas: PackedStringArray, destino: String, fundo: String = "") -> String:
	if falas.is_empty():
		return destino
	falas_pendentes = falas
	fundo_falas = fundo
	cena_apos_falas = destino
	return CENA_DIALOGO

## Abre a introducao da historia (prologo) e segue para `destino`. Quem ainda nao escolheu o protagonista passa antes
## pela escolha. `marcar` grava o prologo como visto quando ele termina (ou e pulado), nunca antes.
func cena_da_abertura(destino: String, marcar: bool = true) -> String:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	marcar_prologo_ao_concluir = marcar
	var cena: String = cena_com_falas(campanha.prologo, destino, campanha.fundo_prologo)
	if Dados.protagonista == "":
		return CENA_PROTAGONISTA
	return cena

## Prepara a luta da campanha: adversario, nivel da IA e tipo. O galo do jogador e escolhido na selecao (ou por
## `galo_da_luta_campanha`). Quem perdeu tres vezes seguidas na mesma luta encontra o adversario um nivel mais facil.
func prepara_luta_campanha(luta: LutaDef) -> void:
	luta_campanha = luta
	tipo_luta_iniciado = tipo_luta.CAMPANHA
	galo_inimigo = GaloManager.get_galo_por_raca(luta.raca)
	nivel_ia = Campanha.nivel_com_ajuda(luta.nivel_ia, Dados.derrotas_na_luta(luta))

## Galo com que o jogador entra na luta sem passar pela selecao: o obrigatorio da luta, ou o unico do plantel; null
## quando ha o que escolher.
func galo_da_luta_campanha(luta: LutaDef) -> Galo:
	var plantel: Array[Galo] = Dados.get_galos()
	if luta.galo_obrigatorio != "":
		for galo: Galo in plantel:
			if galo.get_raca() == luta.galo_obrigatorio:
				return galo
	if plantel.size() == 1:
		return plantel[0]
	return null

## Cena que comeca a luta da campanha ja preparada com o galo `galo`: as falas do adversario e, depois, o ringue.
func cena_da_luta_campanha(galo: Galo) -> String:
	galo_selecionado = galo
	var bairro: BairroDef = Campanha.bairro_da_luta(CampanhaDef.padrao(), luta_campanha)
	var fundo: String = bairro.fundo if bairro != null else ""
	if luta_campanha is LutaPosJogo:
		fundo = (luta_campanha as LutaPosJogo).fundo
	return cena_com_falas(luta_campanha.falas_antes, CENA_RINGUE, fundo)

## Prepara a luta e devolve a cena que a comeca: direto as falas quando nao ha o que escolher, senao a selecao.
func cena_para_lutar(luta: LutaDef) -> String:
	prepara_luta_campanha(luta)
	var galo: Galo = galo_da_luta_campanha(luta)
	return cena_da_luta_campanha(galo) if galo != null else CENA_SELECAO

## Tela de onde sai uma luta do pos-jogo (e para onde ela volta).
func cena_do_pos_jogo(luta: LutaPosJogo) -> String:
	match luta.modo:
		LutaPosJogo.MODO_DEFESA:
			return CENA_DEFESA
		LutaPosJogo.MODO_EVENTO:
			return CENA_EVENTO
	return CENA_GRANJA

## Cena da historia: a introducao da fase em curso, se o jogador ainda nao a viu, e depois a tela da campanha (o
## cartaz da fase ou o mapa).
func cena_da_campanha() -> String:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	var bairro: BairroDef = Campanha.bairro_da_luta(campanha, Campanha.proxima_luta(campanha, Dados.lutas_feitas()))
	if not Campanha.introducao_pendente(bairro, Dados.introducoes_vistas):
		return CENA_CAMPANHA
	introducao_a_marcar = bairro.id
	return cena_com_falas(Campanha.falas_da_introducao(bairro), CENA_CAMPANHA, bairro.fundo)

## Prepara a luta de rua avulsa (adversario sorteado, nivel padrao).
func prepara_luta_de_rua() -> void:
	luta_campanha = null
	tipo_luta_iniciado = tipo_luta.RINHA
	# Rival sorteado aqui (e nao no ringue) para a revanche repetir o mesmo galo
	galo_inimigo = GaloManager.get_galo_aleatorio_normal()
	nivel_ia = NivelIA.PADRAO

## Base do jogador: para onde "Voltar" e o fim de luta levam. O menu ate a granja abrir (a fase que a entrega); a
## granja depois.
func cena_base() -> String:
	return CENA_GRANJA if Dados.granja_aberta() else CENA_MENU

## Marca a tela de onde o jogador saiu para a loja, o aviario ou uma luta avulsa (`CENA_MENU` ou `CENA_GRANJA`).
func sair_de(cena: String) -> void:
	origem = cena

## Para onde "Voltar" e o fim de uma luta avulsa levam: a tela de onde o jogador veio; sem origem marcada, a base.
func cena_de_volta() -> String:
	return origem if origem != "" else cena_base()
