class_name TelaDebugPosJogo
extends RefCounted

## Alvos `?tela=` do pos-jogo (so build debug, chamados pela `TelaDebug`, que ja isolou o save): a Defesa e cada
## revanche, as coroas na granja, o ninhal, o album, a luta secreta, o mapa depois do fim e o evento.

const DEFESA_LISTA: String = "defesa_lista"
const PREFIXO_LUTA_DEFESA: String = "luta_defesa_"
const GRANJA_COROAS: String = "granja_coroas"
const GRANJA_PRATA: String = "granja_prata"
const NINHAL: String = "ninhal_pos_jogo"
const ALBUM: String = "album_racas"
const ALBUM_COMPLETO: String = "album_familia_completa"
const LUTA_SECRETA: String = "luta_secreta"
const DIALOGO_SECRETA: String = "dialogo_secreta"
const MAPA: String = "mapa_pos_jogo"
const EVENTO: String = "evento_galactico"
const LUTA_EVENTO: String = "luta_evento"
const SIMPLES: Array[String] = [
	DEFESA_LISTA, GRANJA_COROAS, GRANJA_PRATA, NINHAL, ALBUM, ALBUM_COMPLETO, LUTA_SECRETA, DIALOGO_SECRETA, MAPA,
	EVENTO, LUTA_EVENTO,
]
## Parte da Turma do Esporte e a Prata da Casa inteira (seis: o poleiro cheio).
const GALOS_DO_ALBUM: Array[String] = [
	"indio_combatente", "american_game", "hatch", "peloco", "canela_preta", "barbuda",
]
## No alvo do album misto, so as fases ate aqui contam como feitas: sobra raca desconhecida na pagina.
const FASES_DO_ALBUM: int = 4
const PAGINA_MISTA: int = 4
const PAGINA_COMPLETA: int = 0
const RELIQUIAS_DO_PRINT: int = 5
const COROAS_DO_PRINT: int = 3
const DINHEIRO: float = 2400.0
const ROLAGEM_DA_ESTANTE: float = 130.0
const AJUSTE_DA_LUTA: Dictionary = {
	"ia_parada": true, "congela": true, "rival_no_centro": true, "jogador_no_centro": 34.0, "faixa_pos": true,
}


static func reconhece(tipo: String) -> bool:
	if tipo.begins_with(PREFIXO_LUTA_DEFESA):
		return PosJogo.COROAS.has(tipo.substr(PREFIXO_LUTA_DEFESA.length()))
	return SIMPLES.has(tipo)


static func cena(tipo: String) -> String:
	if tipo.begins_with(PREFIXO_LUTA_DEFESA) or tipo == LUTA_SECRETA or tipo == LUTA_EVENTO:
		return Global.CENA_RINGUE
	match tipo:
		DEFESA_LISTA:
			return Global.CENA_DEFESA
		NINHAL:
			return "res://menus/Ninhal.tscn"
		ALBUM, ALBUM_COMPLETO:
			return Global.CENA_ALBUM
		DIALOGO_SECRETA:
			return Global.CENA_DIALOGO
		MAPA:
			return Global.CENA_CAMPANHA
		EVENTO:
			return Global.CENA_EVENTO
	return Global.CENA_GRANJA


## Semeia a historia acabada e o que o alvo precisa; `galos` e o plantel do album.
static func aplicar(tipo: String, galos: Array[Galo]) -> void:
	Dados.prologo_visto = true
	Dados.protagonista = "m"
	var bairros: Array[BairroDef] = CampanhaDef.padrao().bairros
	var feitas: int = FASES_DO_ALBUM if tipo == ALBUM else bairros.size()
	for i: int in feitas:
		Dados.introducoes_vistas.append(bairros[i].id)
		for luta: LutaDef in bairros[i].lutas:
			Dados.lutas_vencidas.append(luta.id)
	var reliquias: int = LotesRegras.RELIQUIAS.size()
	if tipo != LUTA_SECRETA and tipo != DIALOGO_SECRETA and tipo != GRANJA_PRATA:
		reliquias = RELIQUIAS_DO_PRINT
	Dados.granja["reliquias"] = Array(LotesRegras.RELIQUIAS).slice(0, reliquias)
	Dados.posjogo = PosJogo.concluir(Dados.posjogo, Dados.reliquias())
	Dados.galos.clear()
	for galo: Galo in galos:
		Dados.galos.append(galo)
	var protagonista: Galo = Dados.galos[0]
	protagonista.nome = Dados.NOME_INICIAL
	protagonista.conexao = Conexao.LIMIARES[Conexao.NIVEL_GARRA - 1]
	protagonista.desperto = true
	Dados.dinheiro = DINHEIRO
	Dados.granja["niveis"][EstruturaDef.POLEIRO] = 3
	Dados.marca_tutorial_granja_visto()
	var coroas: int = COROAS_DO_PRINT
	if tipo.begins_with(PREFIXO_LUTA_DEFESA):
		coroas = PosJogo.COROAS.find(tipo.substr(PREFIXO_LUTA_DEFESA.length()))
	for i: int in coroas:
		Dados.posjogo = PosJogo.com_coroa(Dados.posjogo, PosJogo.COROAS[i])
	_abrir(tipo, protagonista)


static func _abrir(tipo: String, protagonista: Galo) -> void:
	if tipo.begins_with(PREFIXO_LUTA_DEFESA):
		_lutar(DefesaCinturao.luta(tipo.substr(PREFIXO_LUTA_DEFESA.length())), protagonista)
		return
	match tipo:
		LUTA_SECRETA:
			_lutar(LutaSecreta.luta(), protagonista)
		LUTA_EVENTO:
			_lutar(EventoCatalogo.TODOS[0].luta(0), protagonista)
		DIALOGO_SECRETA:
			Global.falas_pendentes = LutaSecreta.FALAS_ANTES
			Global.fundo_falas = LutaSecreta.luta().fundo
			Global.cena_apos_falas = Global.CENA_GRANJA
		GRANJA_COROAS:
			TelaDebug.ajuste_granja = {"rolagem": ROLAGEM_DA_ESTANTE}
		GRANJA_PRATA:
			TelaDebug.ajuste_granja = {"album": 0}
		ALBUM:
			TelaDebug.ajuste_album = {"pagina": PAGINA_MISTA}
		ALBUM_COMPLETO:
			TelaDebug.ajuste_album = {"pagina": PAGINA_COMPLETA}
		EVENTO:
			Dados.posjogo = PosJogo.com_lutas_do_evento(Dados.posjogo, EventoCatalogo.TODOS[0].id, 1)


static func _lutar(luta: LutaPosJogo, galo: Galo) -> void:
	Global.prepara_luta_campanha(luta)
	Global.set_galo_selecionado(galo)
	TelaDebug.ajuste_luta = AJUSTE_DA_LUTA.duplicate()
