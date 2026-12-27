extends GutTest

## Simulador da Frente A (M2): opcoes desligadas nao mudam a luta; com Conexao 4 dos dois lados a luta roda com Dom,
## Garra e Canto; e a tabela de taxa de vitoria por raca comum (200 lutas por par, nivel 3), com e sem Conexao.
## As tabelas sao medicao: imprimem o resultado e nao ajustam numero nenhum. Cada uma roda numa funcao propria, porque
## leva alguns minutos e o lock derruba a rodada que fica sem linha nova.

## Nivel de todas as lutas da tabela.
const NIVEL_DA_TABELA: int = 3
## Na suíte a tabela só prova que todo par luta até o fim; a medição de verdade é `test/ferramentas/mede_racas.gd`.
const LUTAS_POR_PAR: int = 2
const OPCOES_CONEXAO_4: Dictionary = {"conexao_a": 4, "conexao_b": 4, "dom_b": true, "canto_b": true}


func before_each() -> void:
	Lutador.sem_visual = true


func after_each() -> void:
	Lutador.sem_visual = false
	GeometriaRingue.definir_fator_raio(1.0)


func _galo(raca: String) -> Galo:
	return GaloManager.get_galo_por_raca(raca)


func test_opcoes_vazias_e_luta_padrao_sao_a_mesma_luta() -> void:
	var galo_a: Galo = _galo("Brahma")
	var galo_b: Galo = _galo("Leghorn")
	if galo_a == null or galo_b == null:
		pending("raca fora do catalogo de teste")
		return
	var sem: Dictionary = SimuladorLuta.lutar(galo_a, galo_b, NIVEL_DA_TABELA, NIVEL_DA_TABELA, 4242)
	var vazio: Dictionary = SimuladorLuta.lutar(galo_a, galo_b, NIVEL_DA_TABELA, NIVEL_DA_TABELA, 4242, null, null, "", {})
	assert_eq(vazio["fim"], sem["fim"], "mesmo fim com opcoes vazias")
	assert_eq(vazio["duracao"], sem["duracao"], "mesma duracao: a semente manda, sem Conexao nada muda")
	assert_false(bool(vazio["pela_trena"]), "sem a opcao trena, nao ha trena")
	assert_false(bool(vazio["canto_a"]) or bool(vazio["canto_b"]), "sem Garra, ninguem canta")


func test_conexao_4_dos_dois_lados_roda_com_dom_garra_e_canto() -> void:
	var galo_a: Galo = _galo("Canela-Preta")
	var galo_b: Galo = _galo("Asil")
	if galo_a == null or galo_b == null:
		pending("raca fora do catalogo de teste")
		return
	var r: Dictionary = SimuladorLuta.lutar(galo_a, galo_b, NIVEL_DA_TABELA, NIVEL_DA_TABELA, 77, null, null, "", OPCOES_CONEXAO_4)
	assert_true(r.has("canto_a") and r.has("canto_b") and r.has("pela_trena"), "resultado traz canto e trena")
	assert_gt(float(r["duracao"]), 0.0, "a luta andou")


func test_tabela_sem_conexao_controle() -> void:
	_rodar_tabela({}, "SEM_CONEXAO")
	assert_true(true, "tabela de controle impressa")


func test_tabela_com_conexao_4_dos_dois_lados() -> void:
	_rodar_tabela(OPCOES_CONEXAO_4, "CONEXAO_4")
	assert_true(true, "tabela com Conexao 4 impressa")


## Cada raca comum contra cada outra (par uma vez, `LUTAS_POR_PAR` lutas). Imprime o progresso por par (o lock precisa
## de linha nova) e, no fim, a vitoria de cada raca em todas as lutas em que ela esteve.
func _rodar_tabela(opcoes: Dictionary, rotulo: String) -> void:
	var racas: Array = Dom.TABELA.keys()
	var vitorias: Dictionary = {}
	var lutas: Dictionary = {}
	for raca: String in racas:
		vitorias[raca] = 0
		lutas[raca] = 0
	var inicio: int = Time.get_ticks_msec()
	for i: int in racas.size():
		for j: int in range(i + 1, racas.size()):
			var raca_a: String = racas[i]
			var raca_b: String = racas[j]
			var galo_a: Galo = _galo(raca_a)
			var galo_b: Galo = _galo(raca_b)
			if galo_a == null or galo_b == null:
				print("%s PULADO %s x %s (raca sem galo no catalogo)" % [rotulo, raca_a, raca_b])
				continue
			var serie: Dictionary = SimuladorLuta.serie(
				galo_a, galo_b, NIVEL_DA_TABELA, NIVEL_DA_TABELA, LUTAS_POR_PAR, 1000 + i * 100 + j, null, "", opcoes
			)
			vitorias[raca_a] = int(vitorias[raca_a]) + int(serie["vitorias_a"])
			vitorias[raca_b] = int(vitorias[raca_b]) + int(serie["vitorias_b"])
			lutas[raca_a] = int(lutas[raca_a]) + LUTAS_POR_PAR
			lutas[raca_b] = int(lutas[raca_b]) + LUTAS_POR_PAR
			print("%s par %s x %s: A %d B %d E %d (%d ms)" % [
				rotulo, raca_a, raca_b, int(serie["vitorias_a"]), int(serie["vitorias_b"]), int(serie["empates"]),
				Time.get_ticks_msec() - inicio,
			])
	for raca: String in racas:
		var taxa: float = float(vitorias[raca]) / maxf(float(lutas[raca]), 1.0) * 100.0
		print("%s TAXA %s: %d/%d = %.1f%%" % [rotulo, raca, vitorias[raca], lutas[raca], taxa])
		assert_between(taxa, 0.0, 100.0, "taxa de %s dentro de 0..100" % raca)
