class_name MarcaJogador
extends Node2D

## Marca "VOCÊ" sobre o galo do jogador: aparece no começo da luta, some depois de `DURACAO` e volta quando o galo sai
## do ringue ou se recupera de um golpe. Enquanto um texto de golpe está em cima dela, a marca cede a vez (o relógio
## continua contando).

const NOME: String = "marca_seu_galo"
const DURACAO: float = 4.0
## Px na tela do pé à ponta da seta, para um galo de porte 1.
const ALTURA: float = 34.0
const PROFUNDIDADE: int = 999
## Placa escura atras da palavra: o cenario do ringue (o carrinho de pipoca da praca) a engolia. A folha tem 30x24
## com a ancora na ponta da seta; a palavra ocupa as linhas de cima.
const AREA_DA_PLACA: Rect2 = Rect2(-16.0, -24.0, 32.0, 11.0)
## Placa e seta juntas, a partir da ponta da seta; a folha passa 1 px abaixo da âncora.
const AREA_DA_MARCA: Rect2 = Rect2(-16.0, -24.0, 32.0, 25.0)
## Contorno do texto (3 px) mais 1 px: o texto ainda sobe por tween depois do `_process` da marca.
const FOLGA_DO_TEXTO: float = 4.0
## Decide depois de quem anda o galo ou cria o texto no mesmo quadro.
const PRIORIDADE: int = 100

var galo: Lutador = null
var resta: float = DURACAO
var _atordoado_antes: bool = false


func ligar(galo_jogador: Lutador) -> void:
	galo = galo_jogador
	z_index = PROFUNDIDADE
	process_priority = PRIORIDADE
	PecasUI.faixa(self, AREA_DA_PLACA)
	var seta: EfeitoLuta = EfeitoLuta.criar(NOME, ManifestoArte.HUD)
	if seta != null:
		add_child(seta)
	mostrar()


func mostrar() -> void:
	resta = DURACAO
	_seguir()
	_decidir_se_aparece()


func _process(delta: float) -> void:
	passar(delta)


## Avança o relógio da marca. Público para o teste.
func passar(delta: float) -> void:
	if galo == null:
		return
	var atordoado: bool = galo.estado == Lutador.Estado.ATORDOADO
	if _atordoado_antes and not atordoado:
		mostrar()
	_atordoado_antes = atordoado
	resta = maxf(resta - delta, 0.0)
	_seguir()
	_decidir_se_aparece()


func _decidir_se_aparece() -> void:
	visible = resta > 0.0 and not _coberta()


func _coberta() -> bool:
	if not is_inside_tree():
		return false
	var area: Rect2 = get_global_transform() * AREA_DA_MARCA
	for no: Node in get_tree().get_nodes_in_group(LeituraLuta.GRUPO_TEXTO):
		var texto: Control = no as Control
		if texto == null or texto.is_queued_for_deletion():
			continue
		if texto.get_global_rect().grow(FOLGA_DO_TEXTO).intersects(area):
			return true
	return false


func _seguir() -> void:
	if galo == null or not galo.is_inside_tree():
		return
	var pe: Vector2 = GeometriaRingue.plano_para_tela(galo.global_position)
	position = (pe - Vector2(0.0, ALTURA * galo.tamanho)).round()
