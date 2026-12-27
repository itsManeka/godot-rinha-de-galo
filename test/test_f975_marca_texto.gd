extends GutTest

# A marca "VOCÊ" cede a vez ao texto do golpe: os dois nunca aparecem um sobre o outro. Os retângulos vêm dos nós de
# verdade (placa, seta e Label com o contorno), não das constantes da produção.

const PORTES: Array[float] = [0.65, 1.0, 1.3, 1.5, 1.6]
const PORTES_CURTOS: Array[float] = [0.65, 1.0, 1.6]
## Raio do corpo do galo de porte 1 (`Jogador.tscn` e `Inimigo.tscn`): o contato é a soma dos dois.
const RAIO_DO_CORPO: float = 7.0
const CONTORNO: float = 3.0
const PASSO: float = 1.0 / 60.0
const AMOSTRAS: int = 66

var _sem_visual: bool = false
var _cruzamentos: Array[String] = []
var _visiveis: int = 0
var _escondidas: int = 0


func before_each() -> void:
	_sem_visual = Lutador.sem_visual
	_cruzamentos = []
	_visiveis = 0
	_escondidas = 0


func after_each() -> void:
	Lutador.sem_visual = _sem_visual


func _lutador() -> Lutador:
	Lutador.sem_visual = true
	var l: Lutador = Lutador.new()
	l.configurar(GaloManager.catalogo[0], Controlador.new())
	l.fisica_manual = true
	l.centro_do_ringue = Vector2.ZERO
	add_child_autofree(l)
	l.set_process(false)
	l.set_physics_process(false)
	Lutador.sem_visual = false
	return l


func _leitura(j: Lutador, a: Lutador) -> LeituraLuta:
	var leitura: LeituraLuta = add_child_autofree(LeituraLuta.new()) as LeituraLuta
	leitura.set_process(false)
	leitura.ligar(j, a)
	return leitura


func _marca(j: Lutador) -> MarcaJogador:
	var marca: MarcaJogador = add_child_autofree(MarcaJogador.new()) as MarcaJogador
	marca.set_process(false)
	marca.ligar(j)
	return marca


func _colar(j: Lutador, a: Lutador, porte_j: float, porte_a: float, direcao: int) -> void:
	j.tamanho = porte_j
	a.tamanho = porte_a
	j.global_position = Vector2.ZERO
	a.global_position = Vector2.RIGHT.rotated(TAU * direcao / 8.0) * RAIO_DO_CORPO * (porte_j + porte_a)


func _area_da_marca(marca: MarcaJogador) -> Rect2:
	var area: Rect2 = Rect2()
	var pecas: int = 0
	for filho: Node in marca.get_children():
		var parte: Rect2 = Rect2()
		if filho is Control:
			parte = (filho as Control).get_global_rect()
		elif filho is Sprite2D:
			parte = (filho as Sprite2D).get_global_transform() * (filho as Sprite2D).get_rect()
		else:
			continue
		area = parte if pecas == 0 else area.merge(parte)
		pecas += 1
	assert(pecas >= 2, "placa e seta")
	return area


func _area_do_texto(rotulo: Label) -> Rect2:
	return rotulo.get_global_rect().grow(CONTORNO)


func _cruzam(marca: MarcaJogador, rotulo: Label) -> bool:
	return marca.visible and _area_da_marca(marca).intersects(_area_do_texto(rotulo))


# Vida inteira do texto na ordem do jogo: a marca decide no `_process`, o tween sobe o texto depois
func _acompanhar(marca: MarcaJogador, rotulo: Label, caso: String) -> void:
	var tween: Tween = get_tree().get_processed_tweens().back()
	marca.mostrar()
	var nascimento: float = rotulo.position.y
	for i: int in AMOSTRAS:
		marca.passar(PASSO)
		if i > 0:
			tween.custom_step(PASSO)
		if marca.visible:
			_visiveis += 1
		else:
			_escondidas += 1
		if _cruzam(marca, rotulo):
			_cruzamentos.append("%s amostra %d" % [caso, i])
			break
	if _cruzamentos.is_empty():
		assert(nascimento - rotulo.position.y > LeituraLuta.TEXTO_SUBIDA - 1.0, "o tween subiu o texto")
	rotulo.free()


func _conferir_propriedade() -> void:
	assert_eq(_cruzamentos.size(), 0, "marca sobre o texto: %s" % str(_cruzamentos.slice(0, 5)))
	assert_gt(_visiveis, 0, "a marca apareceu em algum caso")
	assert_gt(_escondidas, 0, "a matriz tem caso em que o texto pega o lugar da marca")


func test_matriz_de_porte_e_contato_nunca_cruza_marca_e_texto() -> void:
	var j: Lutador = _lutador()
	var a: Lutador = _lutador()
	var leitura: LeituraLuta = _leitura(j, a)
	var marca: MarcaJogador = _marca(j)
	for porte_j: float in PORTES:
		for porte_a: float in PORTES:
			for alvo: Lutador in [j, a]:
				for direcao: int in 8:
					_colar(j, a, porte_j, porte_a, direcao)
					var rotulo: Label = leitura.soltar_texto("+12%", alvo, LeituraLuta.COR_ACERTO)
					var caso: String = "j=%.2f a=%.2f apanha=%s dir=%d" % [porte_j, porte_a, "j" if alvo == j else "a", direcao]
					_acompanhar(marca, rotulo, caso)
	_conferir_propriedade()


func test_todos_os_textos_inclusive_o_forte_pelo_golpe_nao_cruzam_a_marca() -> void:
	var j: Lutador = _lutador()
	var a: Lutador = _lutador()
	var leitura: LeituraLuta = _leitura(j, a)
	var marca: MarcaJogador = _marca(j)
	var textos: Array[String] = [
		"+12%", LeituraLuta.TEXTO_FORTE, LeituraLuta.TEXTO_PEGOU, LeituraLuta.TEXTO_ESQUIVA, LeituraLuta.TEXTO_SEM_FOLEGO
	]
	var fortes: int = 0
	for texto: String in textos:
		for porte_j: float in PORTES_CURTOS:
			for porte_a: float in PORTES_CURTOS:
				for alvo: Lutador in [j, a]:
					for direcao: int in 8:
						_colar(j, a, porte_j, porte_a, direcao)
						var rotulo: Label = null
						if texto == LeituraLuta.TEXTO_FORTE:
							var quem_bate: Lutador = a if alvo == j else j
							quem_bate.golpe_acertou.emit(alvo, true, 10.0)
							rotulo = leitura.get_child(leitura.get_child_count() - 1) as Label
							if rotulo.get_theme_font_size("font_size") == LeituraLuta.TAMANHO_FONTE_FORTE:
								fortes += 1
						else:
							rotulo = leitura.soltar_texto(texto, alvo, LeituraLuta.COR_ACERTO)
						var caso: String = "%s j=%.2f a=%.2f dir=%d" % [texto, porte_j, porte_a, direcao]
						_acompanhar(marca, rotulo, caso)
	assert_eq(fortes, 144, "todo golpe pesado saiu com a fonte maior")
	_conferir_propriedade()


# Texto parado ao lado do galo do jogador, longe o bastante para a marca aparecer
func _cena_com_texto_ao_lado() -> Array:
	var j: Lutador = _lutador()
	var a: Lutador = _lutador()
	var leitura: LeituraLuta = _leitura(j, a)
	var marca: MarcaJogador = _marca(j)
	j.global_position = Vector2.ZERO
	a.global_position = Vector2(100.0, 0.0)
	var rotulo: Label = leitura.soltar_texto("+12%", a, LeituraLuta.COR_ACERTO)
	return [j, a, marca, rotulo]


# Põe o texto em cima da marca do galo parado
func _cobrir(marca: MarcaJogador, rotulo: Label) -> void:
	rotulo.global_position = _area_da_marca(marca).get_center() - rotulo.size / 2.0


func test_galo_que_anda_para_dentro_do_texto_perde_a_marca_no_mesmo_passo() -> void:
	var cena: Array = _cena_com_texto_ao_lado()
	var j: Lutador = cena[0]
	var a: Lutador = cena[1]
	var marca: MarcaJogador = cena[2]
	marca.passar(PASSO)
	assert_true(marca.visible, "longe do texto")
	j.global_position = a.global_position
	j.tamanho = 1.0
	var rotulo: Label = cena[3]
	var onde_o_texto_nasceria: Vector2 = GeometriaRingue.plano_para_tela(a.global_position)
	rotulo.global_position = onde_o_texto_nasceria - Vector2(rotulo.size.x / 2.0, 50.0 + rotulo.size.y)
	marca.passar(PASSO)
	assert_false(marca.visible, "some no mesmo passo em que chega")
	j.global_position = Vector2.ZERO
	marca.passar(PASSO)
	assert_true(marca.visible, "volta quando o galo sai")


func test_saida_do_atordoamento_com_texto_na_frente_espera_o_texto_sair() -> void:
	var cena: Array = _cena_com_texto_ao_lado()
	var j: Lutador = cena[0]
	var marca: MarcaJogador = cena[2]
	var rotulo: Label = cena[3]
	marca.passar(PASSO)
	_cobrir(marca, rotulo)
	j.estado = Lutador.Estado.ATORDOADO
	marca.passar(PASSO)
	j.estado = Lutador.Estado.LIVRE
	marca.mostrar()
	assert_false(marca.visible, "mostrar não põe a marca sobre o texto")
	marca.passar(PASSO)
	assert_false(marca.visible)
	rotulo.free()
	marca.passar(PASSO)
	assert_true(marca.visible, "aparece quando o texto libera o lugar")
	assert_gt(marca.resta, 0.0)


func test_tempo_coberta_conta_na_duracao_da_marca() -> void:
	var cena: Array = _cena_com_texto_ao_lado()
	var marca: MarcaJogador = cena[2]
	var rotulo: Label = cena[3]
	_cobrir(marca, rotulo)
	for i: int in 3:
		marca.passar(MarcaJogador.DURACAO / 2.0)
		assert_false(marca.visible)
	rotulo.free()
	marca.passar(PASSO)
	assert_false(marca.visible, "o prazo acabou enquanto ela estava coberta")


func test_marca_fica_visivel_sem_texto_e_com_texto_longe() -> void:
	var j: Lutador = _lutador()
	var a: Lutador = _lutador()
	var leitura: LeituraLuta = _leitura(j, a)
	var marca: MarcaJogador = _marca(j)
	marca.passar(PASSO)
	assert_true(marca.visible, "começo da luta, sem texto")
	var rotulo: Label = leitura.soltar_texto("+12%", a, LeituraLuta.COR_ACERTO)
	var area: Rect2 = _area_da_marca(marca)
	# 5 px de folga à esquerda, na mesma altura
	rotulo.global_position = Vector2(area.position.x - rotulo.size.x - 5.0, area.position.y)
	marca.passar(PASSO)
	assert_true(marca.visible, "texto perto, mas sem tocar")


func test_quadros_reais_do_golpe_ate_o_texto_sumir() -> void:
	var j: Lutador = _lutador()
	var a: Lutador = _lutador()
	_colar(j, a, 1.0, 1.0, 6)
	var leitura: LeituraLuta = _leitura(j, a)
	var marca: MarcaJogador = _marca(j)
	marca.set_process(true)
	await wait_process_frames(2)
	assert_true(marca.visible)
	a.golpe_acertou.emit(j, false, 10.0)
	var rotulo: Label = leitura.get_child(leitura.get_child_count() - 1) as Label
	var nascimento: float = rotulo.position.y
	var fim: Array[float] = []
	rotulo.tree_exiting.connect(func() -> void: fim.append(rotulo.position.y))
	var escondidas: int = 0
	var cruzou: int = 0
	var limite: int = Time.get_ticks_msec() + 20000
	while fim.is_empty() and Time.get_ticks_msec() < limite:
		await get_tree().process_frame
		if not fim.is_empty():
			break
		if not marca.visible:
			escondidas += 1
		if _cruzam(marca, rotulo):
			cruzou += 1
	assert_eq(cruzou, 0, "nenhum quadro com a marca sobre o texto")
	assert_gt(escondidas, 0, "o texto pegou o lugar da marca")
	assert_eq(fim.size(), 1, "o texto sumiu")
	if fim.size() == 1:
		assert_almost_eq(fim[0], nascimento - LeituraLuta.TEXTO_SUBIDA, 0.01)
	await wait_process_frames(2)
	assert_true(marca.visible, "volta depois que o texto sai")
