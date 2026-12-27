extends SceneTree

## Medicao da campanha como ela e jogada (rodada de calibracao): cada luta de cada fase (`dados/campanha/bairros/*.tres`),
## a luta de rua (uma amostra por raca comum) e os 5 campeoes do Rei dos Galos. Em cada uma, a taxa de vitoria do
## jogador em tres condicoes de Conexao: 1 (sem nada), 2 (Dom), 4 (Dom reforcado + Garra + Canto).
## Jogador = IA nivel 3 com o Indio Combatente de catalogo (o galo nao tem progressao alem da Conexao). Rival = galo da
## luta, com o nivel e o truque dela e as flags de Dom/Canto da `LutaDef` (mesma regra do `Inimigo`).
## Uso: <godot> --headless --fixed-fps 600 --path . -s test/ferramentas/mede_campanha.gd -- [--lutas=N] [--seed=N]
##      [--varre=1] [--dom=1] [--canto=1] [--treino=N] [--rachada=1] [--defesa=1] [--secreta=1]
## `--defesa=1` mede so os sete chefes da Defesa do cinturao; `--secreta=1`, so o Prata (os dois podem ir juntos;
## `--varre=1` passa o rival pelos niveis 1 a 5, `--luta=<id>` fica com uma so).
## Luta depois da virada do Centrao sai marcada `(rachada)`: o jogador mede sem Garra nem Canto (o Dom fica).
## `--rachada=1` forca essa condicao em todas.
## `--treino=N`: o Galo do jogador treinado no grau N nos tres atributos (`Treino`; 2 = teto da Classe Delta).
## `--varre=1`: so as lutas da campanha, nos niveis 1 a 5 do rival (sem rua e Rei). `--dom=1` / `--canto=1`: forca a
## flag no rival de todas as lutas da campanha (experimento; a `LutaDef` nao muda).
## Saida: uma linha `CAMP` por luta (e nivel), com a taxa (%) e o total nas tres condicoes.

const LUTAS_PADRAO: int = 100
const SEMENTE_PADRAO: int = 4242
const NIVEL_JOGADOR: int = 3
const RACA_JOGADOR: String = "Índio Combatente"
const CONEXOES: PackedInt32Array = [1, 3, 4]

## Catalogo de racas (autoload): lido por `root` porque o autoload nao existe na compilacao do `-s`.
var _gerente: Node = null


func _catalogo_galo(raca: String) -> Galo:
	return _gerente.call("get_galo_por_raca", raca) as Galo


func _initialize() -> void:
	var lutas: int = _arg_int("lutas", LUTAS_PADRAO)
	var semente: int = _arg_int("seed", SEMENTE_PADRAO)
	_gerente = root.get_node("GaloManager")
	print("CAMP cabecalho lutas_por_condicao=%d seed=%d jogador=%s nivel_jogador=%d conexoes=1,3,4 varre=%d dom=%d canto=%d"
		% [lutas, semente, RACA_JOGADOR, NIVEL_JOGADOR, _arg_int("varre", 0), _arg_int("dom", 0), _arg_int("canto", 0)])
	print("CAMP treino=%d" % _arg_int("treino", 0))
	var varre: bool = _arg_int("varre", 0) == 1
	var forca_dom: bool = _arg_int("dom", 0) == 1
	var forca_canto: bool = _arg_int("canto", 0) == 1
	# `--fase=<id>`: so uma fase (ex.: sarjeta), sem rua nem Rei. Sem ele, tudo.
	var fase_alvo: String = _arg("fase", "")
	var campanha: CampanhaDef = CampanhaDef.padrao()
	if _arg_int("defesa", 0) == 1 or _arg_int("secreta", 0) == 1:
		_mede_pos_jogo(varre, lutas, semente)
		quit(0)
		return
	for bairro: BairroDef in campanha.bairros:
		if fase_alvo != "" and bairro.id != fase_alvo:
			continue
		for luta: LutaDef in bairro.lutas:
			# `--luta=<id>`: so essa luta
			if _arg("luta", "") != "" and luta.id != _arg("luta", ""):
				continue
			var rival: Galo = _catalogo_galo(luta.raca)
			var flags: Dictionary = {
				"dom": luta.rival_com_dom or forca_dom, "canto": luta.rival_com_canto or forca_canto,
				"regra": bairro.regra_ringue, "rachada": _rachada_antes_de(campanha, luta) or _arg_int("rachada", 0) == 1,
				"cansaco": _cansaco_na_luta(bairro, luta),
			}
			var niveis: PackedInt32Array = [1, 2, 3, 4, 5] if varre else [luta.nivel_ia]
			for nivel: int in niveis:
				_linha("%s/%s" % [bairro.id, luta.id], luta.raca, nivel, luta.truque, rival, flags, lutas, semente)
	if varre or fase_alvo != "":
		quit(0)
		return
	var racas: PackedStringArray = _gerente.call("racas_comuns") as PackedStringArray
	for raca: String in racas:
		var rival_rua: Galo = _catalogo_galo(raca)
		_linha("rua", raca, NivelIA.PADRAO, "", rival_rua, {"dom": false, "canto": false}, lutas, semente)
	var global: Node = root.get_node("Global")
	var rei: GDScript = load("res://menus/ReiDosGalos.gd") as GDScript
	var campeao_antes: Variant = global.get("campeao")
	for indice: int in 5:
		global.set("campeao", indice)
		var rival_rei: Galo = global.call("get_galo_campeao") as Galo
		var nivel_rei: int = int(rei.call("nivel_do_campeao", indice))
		var nome_rei: String = str(global.call("get_nome_campeao"))
		_linha("rei/%s" % nome_rei, rival_rei.get_raca(), nivel_rei, "", rival_rei, {"dom": false, "canto": false}, lutas, semente)
	global.set("campeao", campeao_antes)
	quit(0)


## Defesa do cinturao e luta secreta, com o ringue, a regra e o reforco de cada `LutaPosJogo`.
func _mede_pos_jogo(varre: bool, lutas: int, semente: int) -> void:
	# `load` em tempo de execucao: as classes citam autoloads, que nao existem na compilacao do `-s`
	var defesa: GDScript = load("res://dados/posjogo/DefesaCinturao.gd") as GDScript
	var secreta: GDScript = load("res://dados/posjogo/LutaSecreta.gd") as GDScript
	var lista: Array = []
	if _arg_int("defesa", 0) == 1:
		for id: String in ["rei", "lenora", "wendel", "viniboy", "wilk", "maneka", "laerte"]:
			lista.append(defesa.call("luta", id))
	if _arg_int("secreta", 0) == 1:
		lista.append(secreta.call("luta"))
	for luta: Resource in lista:
		if _arg("luta", "") != "" and str(luta.get("id")) != _arg("luta", ""):
			continue
		var raca: String = str(luta.get("raca"))
		var flags: Dictionary = {"dom": true, "canto": true}
		var extras: Dictionary = luta.call("opcoes_do_simulador") as Dictionary
		flags.merge(extras)
		var niveis: PackedInt32Array = [1, 2, 3, 4, 5] if varre else [int(luta.get("nivel_ia"))]
		for nivel: int in niveis:
			_linha(str(luta.get("id")), raca, nivel, str(luta.get("truque")), _catalogo_galo(raca), flags, lutas, semente)


## Cansaco com que um so Galo chega a luta do torneio descansando no caixote a cada intervalo (+2 por luta, -1 no
## caixote): o indice da luta, ate o teto. `--cansaco=N` forca o valor.
func _cansaco_na_luta(bairro: BairroDef, luta: LutaDef) -> int:
	if bairro.regra_ringue != RegraRingue.TORNEIO:
		return 0
	var forcado: int = _arg_int("cansaco", -1)
	return forcado if forcado >= 0 else mini(bairro.lutas.find(luta), 5)


## A Conexao do protagonista ja chega rachada nesta luta (a virada da historia aconteceu antes dela).
func _rachada_antes_de(campanha: CampanhaDef, luta: LutaDef) -> bool:
	var feitas: PackedStringArray = []
	for bairro: BairroDef in campanha.bairros:
		for anterior: LutaDef in bairro.lutas:
			if anterior.id == luta.id:
				var regras: GDScript = load("res://campanha/Campanha.gd") as GDScript
				return regras.call("conexao_rachada", campanha, feitas) as bool
			feitas.append(anterior.id)
	return false


## Uma linha de medicao: a taxa do jogador nas tres condicoes, contra o mesmo rival e a mesma semente.
func _linha(
	rotulo: String, raca: String, nivel_rival: int, truque: String, rival: Galo, flags: Dictionary, lutas: int, semente: int
) -> void:
	var partes: PackedStringArray = []
	# `--conexao=N`: so uma condicao (medicao mais curta)
	var so: int = _arg_int("conexao", 0)
	for conexao: int in (PackedInt32Array([so]) if so > 0 else CONEXOES):
		var serie: Dictionary = _serie(rival, nivel_rival, truque, flags, conexao, lutas, semente)
		var taxa: float = 100.0 * float(serie["vitorias_a"]) / maxf(float(lutas), 1.0)
		partes.append("C%d %5.1f%% (%d/%d)" % [conexao, taxa, int(serie["vitorias_a"]), lutas])
	var marca: String = " (rachada)" if bool(flags.get("rachada", false)) else ""
	print("CAMP %s%s raca=%s nivel=%d truque=%s | %s" % [rotulo, marca, raca, nivel_rival, truque if truque != "" else "-", " | ".join(partes)])


func _serie(
	rival: Galo, nivel_rival: int, truque: String, flags: Dictionary, conexao: int, lutas: int, semente: int
) -> Dictionary:
	var jogador: Galo = _catalogo_galo(RACA_JOGADOR)
	var grau: int = _arg_int("treino", 0)
	if grau > 0:
		var treino: GDScript = load("res://dados/Treino.gd") as GDScript
		for atributo: String in treino.get("ATRIBUTOS") as PackedStringArray:
			treino.call("definir_grau", jogador, atributo, grau)
	var opcoes: Dictionary = {}
	if conexao > 1:
		opcoes["conexao_a"] = conexao
		opcoes["garra_a"] = not bool(flags.get("rachada", false))
	if bool(flags["dom"]) or bool(flags["canto"]):
		var canto: bool = bool(flags["canto"])
		opcoes["conexao_b"] = 4 if canto else 2
		opcoes["dom_b"] = true
		opcoes["canto_b"] = canto
	if str(flags.get("regra", "")) != "":
		opcoes["regra"] = flags["regra"]
	opcoes["cansaco_a"] = int(flags.get("cansaco", 0))
	for reforco: String in ["fator_forca_b", "fator_velocidade_b", "fator_resistencia_b"]:
		if flags.has(reforco):
			opcoes[reforco] = flags[reforco]
	# `load` em tempo de execucao (como o `mede_racas.gd`): `class_name` compilaria o `Lutador`, que usa o autoload `Global`.
	var simulador: GDScript = load("res://luta/SimuladorLuta.gd") as GDScript
	return simulador.call("serie", jogador, rival, NIVEL_JOGADOR, nivel_rival, lutas, semente, null, truque, opcoes) as Dictionary


func _arg(nome: String, padrao: String) -> String:
	var prefixo: String = "--%s=" % nome
	for bruto: String in OS.get_cmdline_user_args():
		if bruto.begins_with(prefixo):
			return bruto.substr(prefixo.length())
	return padrao


func _arg_int(nome: String, padrao: int) -> int:
	var texto: String = _arg(nome, "")
	return texto.to_int() if texto.is_valid_int() else padrao
