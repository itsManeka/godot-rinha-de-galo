extends GutHookScript

# Pre-run do GUT (.gutconfig.json), antes de qualquer teste. Leva os autoloads `Dados` e `Global` ao estado
# inicial, para que a suite nao dependa do que o boot ou um teste anterior deixou neles.
# O save do usuario (Dados.caminho_save) e redirecionado para um temporario antes do reset, para que nenhum teste
# grave o save real.

const SAVE_TMP: String = "user://gut_save_tmp.json"


func run() -> void:
	# Janela da suite = a do projeto (960x540, 16:9): sob a variante A (padrao, `aspect=expand`) a area visivel e o quadro so em
	# 16:9; a janela virtual do headless nasce quadrada e alargaria a area visivel de todo teste de layout. Teste de janela
	# larga/alta muda o tamanho e o restaura.
	var arvore: SceneTree = Engine.get_main_loop() as SceneTree
	arvore.root.size = Vector2i(960, 540)
	for caminho: String in [SAVE_TMP, SAVE_TMP + ".tmp"]:
		if FileAccess.file_exists(caminho):
			DirAccess.remove_absolute(caminho)
	Dados.caminho_save = SAVE_TMP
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
