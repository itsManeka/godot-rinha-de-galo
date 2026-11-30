extends GutHookScript

# Pre-run do GUT (.gutconfig.json), antes de qualquer teste. Leva os autoloads `Dados` e `Global` ao estado
# inicial, para que a suite nao dependa do que o boot ou um teste anterior deixou neles.
# Ponto de extensao (f639-save-user): quando o save em user:// existir, redirecione aqui o caminho do save
# para um arquivo temporario, antes do reset, para que nenhum teste grave o save real.


func run() -> void:
	Dados.dinheiro = 160.00
	Dados.qtd_racao_especial = 0
	Dados.galos.clear()
	Dados.galos.append(GaloManager.get_galo_por_raca("Rhode Island Red"))
	Global.resultado_luta = null
	Global.valor_aposta = 0.00
	Global.galo_selecionado = null
	Global.galo_inimigo = null
	Global.tipo_luta_iniciado = null
	Global.reseta_campeao()
