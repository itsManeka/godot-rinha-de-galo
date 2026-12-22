extends GutTest

# Correções do playtest de dezembro: o movimento próprio não tira o galo do ringue, a luta mostra o efeito de cada
# ação, os botões de toque dizem o que vale agora, "Voltar" volta para a tela de onde o jogador veio e a revanche
# repete o adversário.

var _sem_visual: bool = false
var _origem: String = ""
var _galo_inimigo: Galo = null
var _tipo: Variant = null


func before_each() -> void:
	_sem_visual = Lutador.sem_visual
	Lutador.sem_visual = true
	_origem = Global.origem
	_galo_inimigo = Global.get_galo_inimigo()
	_tipo = Global.get_tipo_luta_iniciado()


func after_each() -> void:
	Lutador.sem_visual = _sem_visual
	Global.origem = _origem
	Global.set_galo_inimigo(_galo_inimigo)
	Global.set_tipo_luta_iniciado(_tipo)


func _lutador(posicao: Vector2 = Vector2.ZERO) -> Lutador:
	var l: Lutador = autofree(Lutador.new()) as Lutador
	l.configurar(GaloManager.catalogo[0], Controlador.new())
	l.fisica_manual = true
	l.centro_do_ringue = Vector2.ZERO
	l.position = posicao
	return l


func _comando(direcao: Vector2 = Vector2.ZERO, esquivar: bool = false, atacar: bool = false) -> Comando:
	var cmd: Comando = Comando.new()
	cmd.direcao = direcao
	cmd.esquivar = esquivar
	cmd.atacar = atacar
	return cmd


# --- Borda do ringue ---

func test_esquiva_para_fora_para_na_borda() -> void:
	var raio: float = GeometriaRingue.raio_colisao()
	var l: Lutador = _lutador(Vector2(raio - 10.0, 0.0))
	l.passo(_comando(Vector2.RIGHT, true), 1.0 / 60.0)
	assert_eq(l.estado, Lutador.Estado.ESQUIVANDO, "a esquiva começou")
	for i: int in 40:
		l.passo(_comando(Vector2.RIGHT), 1.0 / 60.0)
	assert_almost_eq(l.position.length(), raio - Lutador.FOLGA_DA_BORDA, 0.01, "a esquiva para na borda, dentro do ringue")


func test_andar_para_fora_para_na_borda() -> void:
	var raio: float = GeometriaRingue.raio_colisao()
	var l: Lutador = _lutador(Vector2(0.0, raio - 20.0))
	for i: int in 120:
		l.passo(_comando(Vector2.DOWN), 1.0 / 60.0)
	assert_lte(l.position.length(), raio - Lutador.FOLGA_DA_BORDA + 0.01, "andando ninguém sai do ringue")


func test_empurrao_de_golpe_passa_da_borda() -> void:
	var raio: float = GeometriaRingue.raio_colisao()
	var alvo: Lutador = _lutador(Vector2(raio - 6.0, 0.0))
	var atacante: Lutador = _lutador(Vector2(raio - 30.0, 0.0))
	alvo.tontura = 150.0
	assert_true(alvo.receber_golpe(atacante, 2.0, 20.0), "o golpe entra")
	for i: int in 60:
		alvo.passo(_comando(), 1.0 / 60.0)
	assert_gt(alvo.position.length(), raio, "o empurrão do golpe tira do ringue")


func test_quem_foi_empurrado_alem_da_borda_nao_e_puxado_de_volta() -> void:
	var raio: float = GeometriaRingue.raio_colisao()
	var l: Lutador = _lutador(Vector2(raio + 2.0, 0.0))
	l.passo(_comando(Vector2.RIGHT), 1.0 / 60.0)
	assert_almost_eq(l.position.x, raio + 2.0, 0.01, "não se afasta mais, nem volta de um salto")
	for i: int in 30:
		l.passo(_comando(Vector2.LEFT), 1.0 / 60.0)
	assert_lt(l.position.x, raio + 2.0, "pode andar de volta para dentro")


# --- Leitura da luta ---

func test_texto_do_acerto_mostra_a_tontura_somada() -> void:
	assert_eq(LeituraLuta.texto_do_acerto(12.4, false), "+12%")
	assert_eq(LeituraLuta.texto_do_acerto(30.0, true), "FORTE! +30%")
	assert_eq(LeituraLuta.texto_do_acerto(0.2, false), "+1%", "acerto nunca mostra zero")


func test_carga_cheia_pisca_e_carga_parcial_nao() -> void:
	assert_eq(LeituraLuta.cor_da_carga(0.5, 0.0), LeituraLuta.COR_CARGA)
	assert_eq(LeituraLuta.cor_da_carga(0.5, 0.1), LeituraLuta.COR_CARGA)
	var a: Color = LeituraLuta.cor_da_carga(1.0, 0.0)
	var b: Color = LeituraLuta.cor_da_carga(1.0, 1.0 / LeituraLuta.PISCA_RITMO)
	assert_ne(a, b, "cheia alterna entre duas cores")


func test_acerto_esquiva_e_falta_de_folego_soltam_texto() -> void:
	var j: Lutador = _lutador(Vector2(-10.0, 0.0))
	var a: Lutador = _lutador(Vector2(10.0, 0.0))
	var leitura: LeituraLuta = add_child_autofree(LeituraLuta.new()) as LeituraLuta
	leitura.set_process(false)
	leitura.ligar(j, a)
	Lutador.sem_visual = false
	a.tontura = 12.0
	j.golpe_acertou.emit(a, false, 50.0)
	a.esquivou_de_golpe.emit()
	j.faltou_folego.emit()
	j.faltou_folego.emit()
	var textos: Array[String] = []
	for filho: Node in leitura.get_children():
		textos.append((filho as Label).text)
	assert_eq(textos, ["+12%", LeituraLuta.TEXTO_ESQUIVA, LeituraLuta.TEXTO_SEM_FOLEGO], "um texto por evento; o aviso de fôlego não repete em seguida")


# --- Botões de toque ---

func test_esquiva_disponivel_so_livre_e_com_folego() -> void:
	assert_true(ControlesToque.esquiva_disponivel(Lutador.Estado.LIVRE, 24.0, 24.0))
	assert_false(ControlesToque.esquiva_disponivel(Lutador.Estado.LIVRE, 23.0, 24.0), "sem fôlego")
	assert_false(ControlesToque.esquiva_disponivel(Lutador.Estado.ATORDOADO, 100.0, 24.0), "atordoado")
	assert_false(ControlesToque.esquiva_disponivel(Lutador.Estado.RECUPERANDO, 100.0, 24.0), "no meio do golpe")


func test_tinta_do_ataque_apaga_sem_folego_e_acende_com_a_carga() -> void:
	assert_eq(ControlesToque.tinta_do_ataque(100.0, 14.0, 0.0), ControlesToque.TINTA_NORMAL)
	assert_eq(ControlesToque.tinta_do_ataque(5.0, 14.0, 0.0), ControlesToque.TINTA_APAGADA)
	assert_eq(ControlesToque.tinta_do_ataque(5.0, 14.0, 1.0), ControlesToque.TINTA_CARGA_CHEIA)


# --- Navegação ---

func test_voltar_leva_para_a_tela_de_onde_o_jogador_veio() -> void:
	Global.origem = ""
	assert_eq(Global.cena_de_volta(), Global.cena_base(), "sem origem marcada, a base")
	Global.sair_de(Global.CENA_MENU)
	assert_eq(Global.cena_de_volta(), Global.CENA_MENU, "veio do menu, volta ao menu (mesmo com a granja aberta)")
	Global.sair_de(Global.CENA_GRANJA)
	assert_eq(Global.cena_de_volta(), Global.CENA_GRANJA)


func test_luta_de_rua_sorteia_o_rival_uma_vez_e_a_revanche_repete() -> void:
	Global.prepara_luta_de_rua()
	var rival: Galo = Global.get_galo_inimigo()
	assert_not_null(rival, "o rival é sorteado ao preparar a luta")
	var inimigo: Inimigo = autofree(Inimigo.new()) as Inimigo
	assert_eq(inimigo._galo_da_luta(), rival, "o ringue usa o rival preparado")
	assert_eq(inimigo._galo_da_luta(), rival, "na revanche (sem preparar de novo) é o mesmo galo")


# --- Protagonista e introdução ---

func test_protagonista_vai_e_volta_do_save_e_invalido_cai_no_vazio() -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	var d: Dictionary = Campanha.progresso_para_dicionario(PackedStringArray(), 0, false, "f")
	assert_eq(Campanha.progresso_de_dicionario(d, campanha)["protagonista"], "f")
	assert_eq(Campanha.progresso_de_dicionario({"protagonista": "x"}, campanha)["protagonista"], "", "valor desconhecido")
	assert_eq(Campanha.progresso_de_dicionario({}, campanha)["protagonista"], "", "save antigo, sem o campo")


func test_retrato_de_voce_segue_a_escolha() -> void:
	assert_eq(Retratos.arquivo("VOCÊ", "f"), "protagonista_f")
	assert_eq(Retratos.arquivo("VOCÊ", "m"), "protagonista")
	assert_eq(Retratos.arquivo("VOCÊ", ""), "protagonista", "sem escolha, o retrato de sempre")
	assert_eq(Retratos.arquivo("DONA NEIDE", "f"), "dona_neide", "os outros não mudam")
	assert_true(ResourceLoader.exists(Retratos.PASTA + "protagonista_f.png"), "a folha da protagonista existe")


func test_todo_fundo_do_prologo_existe() -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	for fala: Dictionary in load("res://campanha/Dialogo.gd").separar_falas(campanha.prologo, campanha.fundo_prologo):
		var caminho: String = load("res://campanha/Dialogo.gd").caminho_do_fundo(str(fala["fundo"]))
		assert_true(ResourceLoader.exists(caminho), "fundo %s" % fala["fundo"])


func test_abertura_passa_pela_escolha_so_sem_protagonista() -> void:
	var antes: String = Dados.protagonista
	var marcar: bool = Global.marcar_prologo_ao_concluir
	var falas: PackedStringArray = Global.falas_pendentes
	Dados.protagonista = ""
	assert_eq(Global.cena_da_abertura(Global.CENA_CAMPANHA), Global.CENA_PROTAGONISTA, "sem escolha: escolhe antes")
	assert_true(Global.marcar_prologo_ao_concluir, "o prólogo só é marcado quando termina")
	assert_false(Global.falas_pendentes.is_empty(), "as falas ficam esperando a escolha")
	Dados.protagonista = "f"
	assert_eq(Global.cena_da_abertura(Global.CENA_MENU, false), Global.CENA_DIALOGO, "com escolha: direto às falas")
	assert_false(Global.marcar_prologo_ao_concluir, "rever a introdução não marca nada")
	Dados.protagonista = antes
	Global.marcar_prologo_ao_concluir = marcar
	Global.falas_pendentes = falas
