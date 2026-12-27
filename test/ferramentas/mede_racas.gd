extends SceneTree

## Medicao de equilibrio das racas com Dom (rodada de calibracao): cada raca contra as outras 10, IA nivel 3, sem janela.
## Uso: <godot> --headless --fixed-fps 600 --path . -s test/ferramentas/mede_racas.gd -- [--lutas=N] [--conexao=0|4] [--nivel=N] [--seed=N] [--so=A,B] [--fora=A,B]
## Saida: uma linha por raca com a taxa de vitoria (%) contra todas as outras e a media do conjunto.

const LUTAS_PADRAO: int = 60
const NIVEL_PADRAO: int = 3
const SEMENTE_PADRAO: int = 1000


func _initialize() -> void:
	var lutas: int = _arg_int("lutas", LUTAS_PADRAO)
	var nivel: int = _arg_int("nivel", NIVEL_PADRAO)
	var semente: int = _arg_int("seed", SEMENTE_PADRAO)
	var conexao: int = _arg_int("conexao", 4)
	var opcoes: Dictionary = {}
	if conexao > 0:
		opcoes = {"conexao_a": conexao, "conexao_b": conexao, "dom_b": true, "canto_b": true}
	var simulador: GDScript = load("res://luta/SimuladorLuta.gd") as GDScript
	var gerente: Node = root.get_node("GaloManager")
	var racas: Array = Dom.TABELA.keys()
	# `--so=A,B`: so os pares com essas racas (ajuste rapido; a taxa delas sai igual a da rodada completa)
	# `--fora=A,B`: sem os pares com essas racas; somado ao `--so` das mesmas, da a rodada completa
	var so: PackedStringArray = _arg("so", "").split(",", false)
	var fora: PackedStringArray = _arg("fora", "").split(",", false)
	# Raca sem Dom (adversario como o Ganso) so entra quando pedida no `--so`, no fim: as sementes das outras nao mudam
	for pedida: String in so:
		if not racas.has(pedida):
			racas.append(pedida)
	var vitorias: Dictionary = {}
	var jogos: Dictionary = {}
	for raca: String in racas:
		vitorias[raca] = 0
		jogos[raca] = 0
	for i: int in racas.size():
		for j: int in range(i + 1, racas.size()):
			if not so.is_empty() and not so.has(racas[i]) and not so.has(racas[j]):
				continue
			if fora.has(racas[i]) or fora.has(racas[j]):
				continue
			var galo_a: Galo = gerente.call("get_galo_por_raca", racas[i]) as Galo
			var galo_b: Galo = gerente.call("get_galo_por_raca", racas[j]) as Galo
			if galo_a == null or galo_b == null:
				print("PULADO %s x %s (sem galo no catalogo)" % [racas[i], racas[j]])
				continue
			var serie: Dictionary = simulador.call(
				"serie", galo_a, galo_b, nivel, nivel, lutas, semente + i * 100 + j, null, "", opcoes
			)
			vitorias[racas[i]] = int(vitorias[racas[i]]) + int(serie["vitorias_a"])
			vitorias[racas[j]] = int(vitorias[racas[j]]) + int(serie["vitorias_b"])
			jogos[racas[i]] = int(jogos[racas[i]]) + lutas
			jogos[racas[j]] = int(jogos[racas[j]]) + lutas
	print("MEDICAO conexao=%d nivel=%d lutas_por_par=%d seed=%d" % [conexao, nivel, lutas, semente])
	for raca: String in racas:
		var taxa: float = 100.0 * float(vitorias[raca]) / maxf(float(jogos[raca]), 1.0)
		print("TAXA %-18s %5.1f%%  (%d/%d)" % [raca, taxa, vitorias[raca], jogos[raca]])
	quit(0)


func _arg(nome: String, padrao: String) -> String:
	var prefixo: String = "--%s=" % nome
	for bruto: String in OS.get_cmdline_user_args():
		if bruto.begins_with(prefixo):
			return bruto.substr(prefixo.length())
	return padrao


func _arg_int(nome: String, padrao: int) -> int:
	var texto: String = _arg(nome, "")
	return texto.to_int() if texto.is_valid_int() else padrao
