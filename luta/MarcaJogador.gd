class_name MarcaJogador
extends Node2D

## Marca "VOCÊ" sobre o galo do jogador: aparece no começo da luta, some depois de `DURACAO` e volta quando o galo sai
## do ringue ou se recupera de um golpe.

const NOME: String = "marca_seu_galo"
const DURACAO: float = 4.0
## Px na tela do pé à ponta da seta, para um galo de porte 1.
const ALTURA: float = 34.0
const PROFUNDIDADE: int = 999
## Placa escura atras da palavra: o cenario do ringue (o carrinho de pipoca da praca) a engolia. A folha tem 30x24
## com a ancora na ponta da seta; a palavra ocupa as linhas de cima.
const AREA_DA_PLACA: Rect2 = Rect2(-16.0, -24.0, 32.0, 11.0)

var galo: Lutador = null
var resta: float = DURACAO
var _atordoado_antes: bool = false


func ligar(galo_jogador: Lutador) -> void:
	galo = galo_jogador
	z_index = PROFUNDIDADE
	PecasUI.faixa(self, AREA_DA_PLACA)
	var seta: EfeitoLuta = EfeitoLuta.criar(NOME, ManifestoArte.HUD)
	if seta != null:
		add_child(seta)
	mostrar()


func mostrar() -> void:
	resta = DURACAO
	visible = true
	_seguir()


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
	visible = resta > 0.0
	_seguir()


func _seguir() -> void:
	if galo == null or not galo.is_inside_tree():
		return
	var pe: Vector2 = GeometriaRingue.plano_para_tela(galo.global_position)
	position = (pe - Vector2(0.0, ALTURA * galo.tamanho)).round()
