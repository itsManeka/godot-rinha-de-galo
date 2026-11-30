extends GutTest

# Guarda de literais de economia e luta (f638 T6). Varre os .gd do jogo (raiz res://, fora de addons/ e test/) e
# reprova literal que pertence a dados/balanceamento.tres. Le o texto dos arquivos com FileAccess; nao carrega scripts.

const PADROES: Array = [
	"160.00",
	"* 0.25",
	"* 0.1",
	"5000.00",
	"200.00",
	"500.00",
	"randf_range(2, 20)",
	"randf_range(1.5, 3.5)",
	"randf_range(0.2, 0.7)",
	"randf_range(0.5, 4)",
	"var tempo: int = 60",
]

# Excecoes fechadas: caminho relativo a res:// -> linhas permitidas. Qualquer outro arquivo com literal falha.
const EXCECOES := {
	# Cheat macacoagiota (+500.00 na Loja): dono e a f640-cheats-e-typos.
	"menus/Loja.gd": [65, 66],
}


func _violacoes(caminho: String, texto: String) -> Array[String]:
	var achados: Array[String] = []
	var permitidas: Array = EXCECOES.get(caminho, [])
	var linhas: PackedStringArray = texto.split("\n")
	for i in linhas.size():
		var numero: int = i + 1
		if numero in permitidas:
			continue
		var linha: String = linhas[i]
		for j in PADROES.size():
			var p: String = PADROES[j]
			if linha.find(p) >= 0:
				achados.append("%s:%d (%s)" % [caminho, numero, p])
	return achados


func _arquivos_gd(pasta: String, saida: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(pasta)
	if dir == null:
		return
	dir.list_dir_begin()
	var nome: String = dir.get_next()
	while nome != "":
		var caminho: String = pasta.path_join(nome)
		if dir.current_is_dir():
			if not nome.begins_with(".") and not (caminho in ["res://addons", "res://test"]):
				_arquivos_gd(caminho, saida)
		elif nome.ends_with(".gd"):
			saida.append(caminho)
		nome = dir.get_next()
	dir.list_dir_end()


func _achados_do_jogo() -> Array[String]:
	var arquivos: Array[String] = []
	_arquivos_gd("res://", arquivos)
	assert_gt(arquivos.size(), 0, "achou os .gd do jogo")
	var achados: Array[String] = []
	for arq in arquivos:
		var texto: String = FileAccess.get_file_as_string(arq)
		achados.append_array(_violacoes(arq.trim_prefix("res://"), texto))
	return achados


func test_varredura_do_jogo_sem_literal_de_economia_fora_do_tres() -> void:
	var achados: Array[String] = _achados_do_jogo()
	assert_eq(achados.size(), 0, "literal de economia fora do .tres: %s" % "; ".join(PackedStringArray(achados)))


func test_varredura_reprova_var_tempo_60_no_jogo() -> void:
	var tempo_achados: Array[String] = []
	for achado in _achados_do_jogo():
		if achado.ends_with("(var tempo: int = 60)"):
			tempo_achados.append(achado)
	assert_eq(tempo_achados.size(), 0, "tempo de rinha fora do .tres: %s" % "; ".join(PackedStringArray(tempo_achados)))


func test_padrao_pega_cada_literal_proibido() -> void:
	for j in PADROES.size():
		var p: String = PADROES[j]
		var achados: Array[String] = _violacoes("dados/x.gd", p)
		assert_eq(achados.size(), 1, "padrao '%s' reprovado" % p)


func test_texto_vazio_e_linha_limpa_passam() -> void:
	assert_eq(_violacoes("dados/x.gd", "").size(), 0, "texto vazio nao reprova")
	var limpa: String = "var x: float = Balanceamento.padrao().aceleracao"
	assert_eq(_violacoes("jogador/Jogador.gd", limpa).size(), 0, "linha que le do recurso passa")


func test_excecao_e_so_loja_linhas_65_66() -> void:
	assert_eq(EXCECOES.keys(), ["menus/Loja.gd"], "lista de excecoes fechada")
	assert_eq(EXCECOES["menus/Loja.gd"], [65, 66], "so as linhas do cheat")
	var linhas: Array[String] = []
	for i in 64:
		linhas.append("")
	linhas.append("Dados.soma_dinheiro(500.00)")
	linhas.append("atualiza_mensagem(\"Adicionou R$ 500.00.\")")
	linhas.append("Dados.soma_dinheiro(500.00)")
	var texto: String = "\n".join(PackedStringArray(linhas))
	var na_loja: Array[String] = _violacoes("menus/Loja.gd", texto)
	assert_eq(na_loja, ["menus/Loja.gd:67 (500.00)"], "na Loja so a linha 67 falha")
	var fora: Array[String] = _violacoes("menus/Outra.gd", texto)
	assert_eq(fora.size(), 3, "arquivo fora da lista com literal falha nas 3 linhas")
