extends GutTest

# Plateia viva (luta/Torcida.gd e luta/FiguraTorcida.gd): escolha de reacao (pura), no que troca o quadro, e o mestre
# do galo rival no Ringue (Rei dos Galos e campanha). Fixtures: assets/luta480/torcedor_chapeu.* e assets/composicao/.

const CENA_RINGUE: String = "res://Ringue.tscn"
const JSON_CHAPEU: String = "res://assets/luta480/torcedor_chapeu.json"
const REGIAO_CHAPEU: Rect2 = Rect2(128, 2048, 128, 128)
const JSON_RETRATO_WENDEL: String = "res://assets/composicao/wendel_retrato/wendel_retrato.json"

var _tipo_anterior: Variant = null
var _campeao_anterior: int = -1
var _campanha_anterior: LutaDef = null
var _sem_visual: bool = false
var _galo_anterior: Galo = null
var _inimigo_anterior: Galo = null


func before_each() -> void:
	_tipo_anterior = Global.get_tipo_luta_iniciado()
	_campeao_anterior = Global.campeao
	_campanha_anterior = Global.luta_campanha
	_galo_anterior = Global.get_galo_selecionado()
	_inimigo_anterior = Global.galo_inimigo
	_sem_visual = Lutador.sem_visual
	Lutador.sem_visual = true
	Global.campeao = 0
	Global.luta_campanha = null
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	Global.set_galo_inimigo(GaloManager.catalogo[1])
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)


func after_each() -> void:
	Global.set_tipo_luta_iniciado(_tipo_anterior)
	Global.campeao = _campeao_anterior
	Global.luta_campanha = _campanha_anterior
	Global.set_galo_selecionado(_galo_anterior)
	Global.set_galo_inimigo(_inimigo_anterior)
	Lutador.sem_visual = _sem_visual


# ---- escolha de reacao (pura) ----

func test_golpe_leve_alterna_quem_comemora() -> void:
	assert_true(Torcida.comemora_no_golpe(0, false, 0), "1o torcedor, 1o golpe")
	assert_false(Torcida.comemora_no_golpe(1, false, 0), "2o torcedor no mesmo golpe fica quieto")
	assert_false(Torcida.comemora_no_golpe(0, false, 1), "no golpe seguinte o outro lado comemora")
	assert_true(Torcida.comemora_no_golpe(1, false, 1))


func test_golpe_pesado_todo_mundo_comemora_e_contador_negativo_nao_quebra() -> void:
	for i: int in 6:
		assert_true(Torcida.comemora_no_golpe(i, true, 3), "pesado: torcedor %d comemora" % i)
	assert_true(Torcida.comemora_no_golpe(0, false, -4), "contador negativo trata como zero")


func test_fim_do_lado_do_vencedor_comemora_e_o_outro_vaia_ou_fica_triste() -> void:
	var jogador: int = Torcida.Lado.JOGADOR
	var rival: int = Torcida.Lado.RIVAL
	assert_eq(Torcida.clipe_do_fim(0, jogador, Torcida.Vencedor.JOGADOR), "cheer")
	assert_eq(Torcida.clipe_do_fim(2, rival, Torcida.Vencedor.RIVAL), "cheer")
	assert_eq(Torcida.clipe_do_fim(0, rival, Torcida.Vencedor.JOGADOR), "boo", "indice par vaia")
	assert_eq(Torcida.clipe_do_fim(1, rival, Torcida.Vencedor.JOGADOR), "sad", "indice impar fica triste")


func test_empate_deixa_a_plateia_parada() -> void:
	assert_eq(Torcida.clipe_do_fim(0, Torcida.Lado.JOGADOR, Torcida.Vencedor.EMPATE), "idle")
	assert_eq(Torcida.clipe_do_mestre_no_fim(Torcida.Vencedor.EMPATE), "idle")


func test_lado_pelo_x_do_torcedor_e_mestre_reage_ao_galo_dele() -> void:
	assert_eq(Torcida.lado_do_torcedor(100.0, 240.0), Torcida.Lado.JOGADOR)
	assert_eq(Torcida.lado_do_torcedor(382.0, 240.0), Torcida.Lado.RIVAL)
	assert_eq(Torcida.clipe_do_mestre_no_golpe(true), "cheer", "o galo dele acertou")
	assert_eq(Torcida.clipe_do_mestre_no_golpe(false), "boo", "o galo dele apanhou")
	assert_eq(Torcida.clipe_do_mestre_no_fim(Torcida.Vencedor.RIVAL), "cheer")
	assert_eq(Torcida.clipe_do_mestre_no_fim(Torcida.Vencedor.JOGADOR), "sad")


func test_slug_e_caminho_do_retrato() -> void:
	assert_eq(Torcida.slug(""), "", "vazio")
	assert_eq(Torcida.slug(" Wendel "), "wendel")
	assert_eq(Torcida.slug("Seu Zé do Boteco"), "seu_zé_do_boteco")
	assert_eq(Torcida.caminho_retrato("Wendel"), JSON_RETRATO_WENDEL, "campeao com folha")
	assert_eq(Torcida.caminho_retrato("Seu Zé do Boteco"), "", "adversario sem folha: nada")
	assert_eq(Torcida.caminho_retrato(""), "", "nome vazio: nada")


# ---- figura (no) ----

func _figura(caminho: String, direcao: String, fase: int) -> FiguraTorcida:
	var figura: FiguraTorcida = add_child_autofree(FiguraTorcida.new()) as FiguraTorcida
	figura.set_process(false)
	figura.region_rect = REGIAO_CHAPEU
	figura.configurar(caminho, direcao, fase)
	return figura


func test_fases_diferentes_comecam_o_idle_em_quadros_diferentes() -> void:
	var a: FiguraTorcida = _figura(JSON_CHAPEU, "", 0)
	var b: FiguraTorcida = _figura(JSON_CHAPEU, "", 2)
	assert_eq(a.clipe, "idle")
	assert_ne(a.region_rect, b.region_rect, "fase 2 ja passou do 1o quadro do idle")
	assert_eq(a.direcao, "se", "a regiao do chapeu (128,2048) e a direcao se da folha")


func test_avancar_repete_o_laco_do_idle_e_o_cheer_volta_ao_idle() -> void:
	var figura: FiguraTorcida = _figura(JSON_CHAPEU, "", 0)
	var inicial: Rect2 = figura.region_rect
	var total: float = 0.0
	for quadro: Dictionary in FolhaAnimada.carregar(JSON_CHAPEU).quadros("idle", "s"):
		total += float(quadro["ms"])
	figura.avancar(total)
	assert_eq(figura.region_rect, inicial, "o laco volta ao mesmo quadro depois de uma volta inteira")
	figura.reagir_golpe(true)
	assert_eq(figura.clipe, "cheer")
	figura.avancar(100000.0)
	assert_eq(figura.clipe, "idle", "cheer de uma vez acaba e volta ao idle")


func test_golpe_sem_comemorar_nao_mexe_e_fim_fica_em_laco() -> void:
	var figura: FiguraTorcida = _figura(JSON_CHAPEU, "", 0)
	figura.reagir_golpe(false)
	assert_eq(figura.clipe, "idle", "quem nao comemora segue no idle")
	figura.reagir_fim("sad")
	figura.avancar(100000.0)
	assert_eq(figura.clipe, "sad", "sad em laco nao volta ao idle")


func test_direcao_espelhada_liga_o_flip_e_clipe_inexistente_nao_quebra() -> void:
	var figura: FiguraTorcida = _figura(JSON_CHAPEU, "w", 0)
	assert_true(figura.flip_h, "w e espelho de e: liga o flip")
	assert_eq(figura.direcao, "e")
	var vazia: FiguraTorcida = _figura("res://nao_existe.json", "", 0)
	var antes: Rect2 = vazia.region_rect
	vazia.tocar("cheer", false)
	vazia.avancar(1000.0)
	assert_eq(vazia.region_rect, antes, "folha vazia: o quadro nao muda, sem erro")


# ---- mestre no Ringue ----

func _ringue() -> Ringue:
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	return ringue


func test_rei_dos_galos_mostra_o_campeao_e_a_plateia() -> void:
	Global.campeao = 0
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	var ringue: Ringue = _ringue()
	assert_not_null(ringue.mestre, "Wendel em pe ao lado do ringue")
	assert_true(ringue.pessoas.visible, "a plateia aparece no Rei dos Galos")
	assert_eq(ringue.figuras_torcida.size(), 6, "os seis torcedores reagem")
	assert_eq(ringue.mestre.clipe, "idle")


func test_rinha_sem_mestre_e_sem_campanha_de_adversario_sem_folha() -> void:
	var ringue: Ringue = _ringue()
	assert_null(ringue.mestre, "rinha de rua: sem mestre")
	Global.set_tipo_luta_iniciado(Global.tipo_luta.CAMPANHA)
	var luta: LutaDef = LutaDef.new()
	luta.adversario = "Seu Zé do Boteco"
	Global.luta_campanha = luta
	var sem_folha: Ringue = _ringue()
	assert_null(sem_folha.mestre, "adversario sem folha: nada")


func test_campanha_com_adversario_que_tem_folha_ganha_o_mestre() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.CAMPANHA)
	var luta: LutaDef = LutaDef.new()
	luta.adversario = "Wendel"
	Global.luta_campanha = luta
	var ringue: Ringue = _ringue()
	assert_not_null(ringue.mestre, "Wendel tem folha: mestre na campanha")


func test_golpe_faz_o_mestre_reagir_e_o_fim_leva_a_plateia_ao_clipe_do_vencedor() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	var ringue: Ringue = _ringue()
	# alvo = jogador: o galo rival (do mestre) acertou
	ringue._ao_acertar_golpe(ringue.jogador, false, 10.0)
	assert_eq(ringue.mestre.clipe, "cheer", "o galo do mestre acertou")
	# alvo = inimigo: o galo do mestre apanhou
	ringue._ao_acertar_golpe(ringue.inimigo, false, 10.0)
	assert_eq(ringue.mestre.clipe, "boo", "o galo do mestre apanhou")
	# O jogador perdeu: o galo do mestre venceu e comemora em laco
	ringue.resultado_luta = Global.resultado.PERDEU
	ringue._reagir_ao_fim()
	assert_eq(ringue.mestre.clipe, "cheer", "o galo do mestre venceu")
	assert_true(ringue.mestre.em_laco, "fim em laco")
	# O jogador ganhou: o galo do mestre perdeu e fica triste em laco
	ringue.resultado_luta = Global.resultado.GANHOU
	ringue._reagir_ao_fim()
	assert_eq(ringue.mestre.clipe, "sad", "o galo do mestre perdeu")
	assert_true(ringue.mestre.em_laco, "fim em laco")
