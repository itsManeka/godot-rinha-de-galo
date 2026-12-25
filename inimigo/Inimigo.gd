class_name Inimigo
extends Lutador

## O adversario: galo definido pela luta (`Global.get_galo_inimigo`; sem ele, uma raca normal sorteada), dirigido pela
## `ControladorIA` com o temperamento da raca e o nivel da luta (`Global.nivel_ia`). Regra da luta: `Lutador`.

# Costura de teste: valor cru da flag `iaparada` e `is_debug`, injetados antes do _ready.
var _flag_ia_injetada: bool = false
var _is_debug_injetado: bool = true
var _valor_flag_injetado: Variant = null


func _galo_da_luta() -> Galo:
	var definido: Galo = Global.get_galo_inimigo()
	if definido != null:
		return definido
	return GaloManager.get_galo_aleatorio_normal()


## Vinculo do rival: so o que a `LutaDef` libera (`rival_com_dom`, `rival_com_canto`). Sem a flag, o rival segue neutro.
## Com Canto, o rival fica no reforco (Conexao 4); so com Dom, na Conexao 2.
func _aplicar_vinculo() -> void:
	var luta: LutaDef = Global.luta_campanha if Global.get_tipo_luta_iniciado() == Global.tipo_luta.CAMPANHA else null
	var dom_liberado: bool = Lutador.flag_do_recurso(luta, "rival_com_dom")
	var canto_liberado: bool = Lutador.flag_do_recurso(luta, "rival_com_canto")
	var nivel: int = Conexao.NIVEL_MINIMO
	if canto_liberado:
		nivel = Conexao.NIVEL_REFORCO
	elif dom_liberado:
		nivel = Conexao.NIVEL_DOM
	aplicar_conexao(nivel, dom_liberado, canto_liberado, _derrotas_da_luta())


func _controlador_padrao() -> Controlador:
	var ia: ControladorIA = ControladorIA.new(
		Temperamento.por_id(dados_galo.temperamento), NivelIA.por_numero(Global.nivel_ia)
	)
	if _flag_ia_injetada:
		ia.parada = ia_parada_por_flag(_is_debug_injetado, _valor_flag_injetado)
	else:
		ia.parada = ia_parada_por_flag(OS.is_debug_build(), DebugArgs.param("iaparada"))
	return ia


## Decisor puro da flag de debug `iaparada` (valor de `DebugArgs.param("iaparada")`: String ou null): so build debug com
## a flag presente (valor vazio vale). Release devolve false mesmo com a flag.
static func ia_parada_por_flag(is_debug: bool, valor_flag: Variant) -> bool:
	return is_debug and valor_flag != null


## Teste: injeta `is_debug` e o valor cru da flag; vale so se chamado antes de entrar na arvore (o _ready le).
func configurar_flag_ia_parada(is_debug: bool, valor_flag: Variant) -> void:
	_flag_ia_injetada = true
	_is_debug_injetado = is_debug
	_valor_flag_injetado = valor_flag


## A IA esta parada pela flag de debug?
func ia_parada() -> bool:
	return controlador is ControladorIA and (controlador as ControladorIA).parada


## O `Ringue` ainda avisa a entrada e a saida do `LimiteIA`; a IA mede a borda sozinha (`ControladorIA.BORDA_PERIGO`),
## entao o aviso nao muda nada.
func set_dentro_area_controle(_dentro: bool) -> void:
	pass


func inicia(ringue_da_luta: Ringue) -> void:
	super.inicia(ringue_da_luta)
	oponente = ringue_da_luta.get_jogador()
