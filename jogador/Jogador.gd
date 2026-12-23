class_name Jogador
extends Lutador

## O galo do jogador: o galo selecionado, dirigido pelo `ControladorHumano`. Toda a regra da luta esta no `Lutador`.


func _galo_da_luta() -> Galo:
	# Treino que terminou (inclusive com o jogo fechado) ja vale nesta luta
	Dados.conclui_treinos()
	return Global.get_galo_selecionado()


func _controlador_padrao() -> Controlador:
	return ControladorHumano.new()


## Vinculo do galo do jogador: a Conexao do galo (`conexao`, `desperto`) manda; Dom e Garra ficam liberados no nivel.
## Sem os campos (save antigo), o nivel e 1 e nada muda.
func _aplicar_vinculo() -> void:
	var pontos_bruto: Variant = dados_galo.get("conexao")
	var pontos: int = int(pontos_bruto) if pontos_bruto != null else 0
	var desperto_bruto: Variant = dados_galo.get("desperto")
	var desperto: bool = desperto_bruto is bool and bool(desperto_bruto)
	aplicar_conexao(Conexao.nivel(pontos, desperto), true, true, _derrotas_da_luta())


func inicia(ringue_da_luta: Ringue) -> void:
	super.inicia(ringue_da_luta)
	oponente = ringue_da_luta.get_inimigo()
