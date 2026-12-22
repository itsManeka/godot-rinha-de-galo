extends SceneTree

## Medicao de balanceamento: todas as racas contra todas, IA contra IA, sem janela.
## Uso: <godot> --headless --path . -s test/simulacao/simular_lutas.gd -- [--lutas=N] [--nivel=N] [--seed=N] [--json=<arquivo user://>]
## Saida: uma linha por raca (vitorias %, empates %, duracao media) e o total. Ver test/simulacao/LEIAME.md.

const LUTAS_PADRAO: int = 20


func _initialize() -> void:
	var lutas: int = _arg_int("lutas", LUTAS_PADRAO)
	# Carregado aqui, com os autoloads ja registrados (o script de linha de comando compila antes deles)
	var simulador: GDScript = load("res://luta/SimuladorLuta.gd") as GDScript
	var nivel: int = _arg_int("nivel", 2)
	var semente: int = _arg_int("seed", 42)
	var racas: Array[Resource] = []
	var gerente: Node = root.get_node("GaloManager")
	for galo: Variant in gerente.get("catalogo") as Array:
		racas.append(galo as Resource)
	var por_raca: Dictionary = {}
	for galo: Resource in racas:
		por_raca[_raca(galo)] = {"lutas": 0, "vitorias": 0, "empates": 0, "duracao": 0.0}
	var total_lutas: int = 0
	var total_empates: int = 0
	var total_sozinho: int = 0
	var total_duracao: float = 0.0
	var mais_longa: float = 0.0
	var mais_curta: float = INF
	for i: int in racas.size():
		for j: int in range(i + 1, racas.size()):
			var r: Dictionary = simulador.call(
				"serie", racas[i], racas[j], nivel, nivel, lutas, semente + i * 1000 + j, null
			)
			_somar(por_raca[_raca(racas[i])] as Dictionary, r, "vitorias_a")
			_somar(por_raca[_raca(racas[j])] as Dictionary, r, "vitorias_b")
			total_lutas += lutas
			total_empates += int(r["empates"])
			total_sozinho += int(r["saidas_sozinho"])
			total_duracao += float(r["duracao_media"]) * lutas
			mais_longa = maxf(mais_longa, float(r["duracao_max"]))
			mais_curta = minf(mais_curta, float(r["duracao_min"]))
	print("SIMULACAO nivel=%d lutas_por_confronto=%d seed=%d" % [nivel, lutas, semente])
	print("%-18s %8s %8s %8s" % ["raca", "vit%", "emp%", "dur(s)"])
	for raca: String in por_raca:
		var d: Dictionary = por_raca[raca]
		var n: float = maxf(float(d["lutas"]), 1.0)
		print("%-18s %8.1f %8.1f %8.1f" % [
			raca, 100.0 * float(d["vitorias"]) / n, 100.0 * float(d["empates"]) / n, float(d["duracao"]) / n
		])
	print("TOTAL lutas=%d empates=%.1f%% saidas_sozinho=%.1f%% duracao_media=%.1fs min=%.1fs max=%.1fs" % [
		total_lutas, 100.0 * total_empates / maxf(float(total_lutas), 1.0),
		100.0 * total_sozinho / maxf(float(total_lutas), 1.0),
		total_duracao / maxf(float(total_lutas), 1.0), mais_curta, mais_longa
	])
	var destino: String = _arg("json", "")
	if destino.begins_with("user://"):
		var arquivo: FileAccess = FileAccess.open(destino, FileAccess.WRITE)
		if arquivo != null:
			arquivo.store_string(JSON.stringify({"nivel": nivel, "lutas": lutas, "seed": semente, "racas": por_raca}, "  "))
	quit(0)


func _raca(galo: Resource) -> String:
	return str(galo.get("raca"))


func _somar(destino: Dictionary, serie: Dictionary, chave_vitorias: String) -> void:
	var lutas: int = serie["lutas"]
	destino["lutas"] = int(destino["lutas"]) + lutas
	destino["vitorias"] = int(destino["vitorias"]) + int(serie[chave_vitorias])
	destino["empates"] = int(destino["empates"]) + int(serie["empates"])
	destino["duracao"] = float(destino["duracao"]) + float(serie["duracao_media"]) * lutas


func _arg(nome: String, padrao: String) -> String:
	var prefixo: String = "--%s=" % nome
	for bruto: String in OS.get_cmdline_user_args():
		if bruto.begins_with(prefixo):
			return bruto.substr(prefixo.length())
	return padrao


func _arg_int(nome: String, padrao: int) -> int:
	var texto: String = _arg(nome, "")
	return texto.to_int() if texto.is_valid_int() else padrao
