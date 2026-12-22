extends Node

# Autoload fino da ponte de estado do smoke: guarda a fase corrente, monta o dicionario lendo `Dados`/`Global`/`Ringue`
# e entrega a `PonteEstado.publish` (so age em web de debug). O montador puro e os campos publicados estao em
# `PonteEstado.gd`. Cada cena chama `publicar(fase)` uma vez no fim do `_ready`; a luta ainda republica a posicao
# (`atualizar_posicoes`), e so o `Ringue` chama isso quando `PonteEstado.deve_publicar` (custo zero fora da web debug).

signal safe_area_mudou(insets: Dictionary)

var fase: String = ""
var raca_selecionada: String = ""
# Subtela aberta do menu inicial (`PonteEstado.SUBS_MENU`); "" = nenhuma. Publicada so com a fase menu.
var sub_menu: String = ""
var ultimo_estado: Dictionary = {}
var ringue: Ringue = null
# Insets logicos `{esq, topo, dir, base}` (int) da safe area (ADR 0006); 0 em desktop/headless sem override.
var safe_insets: Dictionary = SafeArea.zerados()
# Fonte dos insets; vazia = `SafeAreaFonte.insets_atuais` (os testes injetam um `Callable` sem argumentos)
var fonte_safe_insets: Callable = Callable()
# Fonte dos insets do HUD da luta (medidos da area visivel); vazia = `SafeAreaFonte.insets_hud_atuais`, ou os de
# `fonte_safe_insets` quando so esta foi injetada
var fonte_safe_insets_hud: Callable = Callable()

var _chave_luta: Array[int] = []
# Medicao de FPS: desligada por padrao (a ponte publica `fps = 0` e nao republica por tempo)
var _medindo_fps: bool = false
var _fps_medidor: FpsMedidor = FpsMedidor.new()


func _ready() -> void:
	set_process(false)
	recalcular_safe_area()
	get_tree().root.size_changed.connect(recalcular_safe_area)


# Mede os quadros por segundo e republica 1x por janela de 1 s; so o `_process` quando ligada
func _process(delta: float) -> void:
	if not _medindo_fps:
		return
	if _fps_medidor.registrar(delta) and fase != "":
		_publicar_atual()


# Liga/desliga a medicao de FPS. Reinicia o medidor; desligada, a ponte volta a publicar `fps = 0`.
func medir_fps(ligar: bool) -> void:
	_medindo_fps = ligar
	_fps_medidor.reiniciar()
	set_process(ligar)
	if fase != "":
		_publicar_atual()


# Relê a fonte, guarda os insets novos e avisa os consumidores com o valor novo
func recalcular_safe_area() -> void:
	var novos: Dictionary = SafeArea.zerados()
	var hud: Dictionary = SafeArea.zerados()
	if fonte_safe_insets.is_valid():
		novos = fonte_safe_insets.call()
		# Fonte de controles injetada sem a do HUD: o HUD usa os mesmos insets
		hud = fonte_safe_insets_hud.call() if fonte_safe_insets_hud.is_valid() else novos
	else:
		novos = SafeAreaFonte.insets_atuais()
		hud = fonte_safe_insets_hud.call() if fonte_safe_insets_hud.is_valid() else SafeAreaFonte.insets_hud_atuais()
	# O HUD e os controles de toque ancoram na area visivel (f855 T7b; `area_segura_em` espera inset medido da borda da janela) e
	# usam os insets da chave `hud`, so quando diferem dos do quadro (sem ela, usam o proprio dicionario); os do quadro (folga ja
	# descontada) ficam no nivel de cima, para a ponte de estado
	if hud != novos:
		novos = novos.merged({"hud": hud})
	safe_insets = novos
	safe_area_mudou.emit(safe_insets)
	# Republica (janela redimensionada ou safe area nova); antes da 1a fase nao ha o que publicar
	if fase != "":
		_publicar_atual()


# Publica a fase `fase_nova`. Menu zera a raca da selecao (voltou ao comeco do fluxo).
func publicar(fase_nova: String, sub_menu_novo: String = "") -> void:
	fase = fase_nova
	sub_menu = sub_menu_novo
	if fase == PonteEstado.FASE_MENU:
		raca_selecionada = ""
	_publicar_atual()


# Subtela do menu inicial mudou (Sobre aberto/fechado); "" = sem subtela. Republica so na fase menu.
func publicar_sub_menu(sub_menu_novo: String) -> void:
	sub_menu = sub_menu_novo
	if fase == PonteEstado.FASE_MENU:
		_publicar_atual()


# A selecao de galo mudou (inclusive o galo pre-selecionado no `_ready` de `SelecionarGalo`)
func selecionou_galo(raca_galo: String) -> void:
	raca_selecionada = raca_galo
	if fase == PonteEstado.FASE_SELECAO:
		_publicar_atual()


# Entrada na luta: guarda o ringue (fonte das posicoes) e publica a fase `luta`
func iniciar_luta(ringue_atual: Ringue) -> void:
	ringue = ringue_atual
	fase = PonteEstado.FASE_LUTA
	_chave_luta = _chave_atual()
	_publicar_atual()


# Chamado por frame pelo `Ringue` (so em web de debug). Publica quando o par de posicoes arredondadas ou o contador de
# ataques muda; devolve se publicou.
func atualizar_posicoes() -> bool:
	if fase != PonteEstado.FASE_LUTA or not _ringue_valido():
		return false
	var chave: Array[int] = _chave_atual()
	if chave == _chave_luta:
		return false
	_chave_luta = chave
	_publicar_atual()
	return true


# Monta o estado publicado a partir da fase corrente e dos autoloads
func montar() -> Dictionary:
	var tipo: String = _tipo_luta_texto()
	var com_campeao: bool = (
		tipo == PonteEstado.TIPO_LUTA_REI
		and [PonteEstado.FASE_REI, PonteEstado.FASE_LUTA, PonteEstado.FASE_RESULTADO].has(fase)
	)
	var campeao_atual: int = -1
	var campeao_nome_atual: String = ""
	if com_campeao:
		campeao_atual = Global.get_campeao()
		var nome_campeao: Variant = Global.get_nome_campeao()
		if nome_campeao != null:
			campeao_nome_atual = str(nome_campeao)

	var jogador_x: float = 0.0
	var jogador_y: float = 0.0
	var jogador_ataques: int = 0
	var inimigo_x: float = 0.0
	var inimigo_y: float = 0.0
	if fase == PonteEstado.FASE_LUTA and _ringue_valido():
		var jogador_luta: Jogador = ringue.get_jogador()
		var inimigo_luta: Inimigo = ringue.get_inimigo()
		jogador_x = jogador_luta.global_position.x
		jogador_y = jogador_luta.global_position.y
		jogador_ataques = jogador_luta.ataques_iniciados
		inimigo_x = inimigo_luta.global_position.x
		inimigo_y = inimigo_luta.global_position.y

	var resultado_atual: String = ""
	if fase == PonteEstado.FASE_RESULTADO:
		resultado_atual = _resultado_texto()

	var janela: Vector2i = SafeAreaFonte.tamanho_janela()
	var logico: Vector2i = SafeAreaFonte.tamanho_logico()
	var escala: int = int(SafeAreaFonte.fator_escala(Vector2(janela), Vector2(logico)))
	var fator_efetivo: float = SafeAreaFonte.fator_efetivo_atual()
	# O dpr so serve a ponte de debug: sem publicar, fica no padrao 1,0 e o `JavaScriptBridge` nao e chamado
	var dpr_ponte: float = SafeAreaFonte.dpr_para_ponte(
		OS.has_feature("web"), OS.is_debug_build(), Callable(SafeAreaFonte, "dpr_atual")
	)

	return PonteEstado.build(
		fase,
		Dados.get_dinheiro(),
		campeao_atual,
		campeao_nome_atual,
		_raca_texto(),
		jogador_x,
		jogador_y,
		jogador_ataques,
		inimigo_x,
		inimigo_y,
		resultado_atual,
		tipo,
		janela.x,
		janela.y,
		logico.x,
		logico.y,
		escala,
		int(safe_insets.get("esq", 0)),
		int(safe_insets.get("topo", 0)),
		int(safe_insets.get("dir", 0)),
		int(safe_insets.get("base", 0)),
		_fps_medidor.atual if _medindo_fps else 0,
		_fps_medidor.minimo if _medindo_fps else 0,
		dpr_ponte,
		fator_efetivo,
		sub_menu
	)


func _publicar_atual() -> void:
	ultimo_estado = montar()
	PonteEstado.publish(ultimo_estado)


func _ringue_valido() -> bool:
	return is_instance_valid(ringue) and ringue.is_inside_tree()


func _chave_atual() -> Array[int]:
	var chave: Array[int] = []
	if not _ringue_valido():
		return chave
	var jogador_luta: Jogador = ringue.get_jogador()
	var inimigo_luta: Inimigo = ringue.get_inimigo()
	chave.append(roundi(jogador_luta.global_position.x))
	chave.append(roundi(jogador_luta.global_position.y))
	chave.append(roundi(inimigo_luta.global_position.x))
	chave.append(roundi(inimigo_luta.global_position.y))
	chave.append(jogador_luta.ataques_iniciados)
	return chave


# Raca do galo do jogador: na selecao, o galo clicado na grade; depois, o galo que `Global` guarda; no menu, nenhum
func _raca_texto() -> String:
	if fase == PonteEstado.FASE_MENU or fase == "":
		return ""
	if fase == PonteEstado.FASE_SELECAO:
		return raca_selecionada
	var galo_global: Galo = Global.get_galo_selecionado()
	if galo_global == null:
		return ""
	return galo_global.get_raca()


# Tipo da luta iniciada; o menu ainda nao iniciou nenhuma (o `Global` guarda o da partida anterior)
func _tipo_luta_texto() -> String:
	if fase == PonteEstado.FASE_MENU or fase == "":
		return ""
	var tipo_global: Variant = Global.get_tipo_luta_iniciado()
	match tipo_global:
		Global.tipo_luta.RINHA:
			return PonteEstado.TIPO_LUTA_RINHA
		Global.tipo_luta.REI_DOS_GALOS:
			return PonteEstado.TIPO_LUTA_REI
		Global.tipo_luta.CAMPANHA:
			return PonteEstado.TIPO_LUTA_CAMPANHA
	return ""


func _resultado_texto() -> String:
	var resultado_global: Variant = Global.get_resultado_luta()
	match resultado_global:
		Global.resultado.GANHOU:
			return PonteEstado.RESULTADO_GANHOU
		Global.resultado.PERDEU:
			return PonteEstado.RESULTADO_PERDEU
		Global.resultado.EMPATE:
			return PonteEstado.RESULTADO_EMPATE
		Global.resultado.REI_DOS_GALOS:
			return PonteEstado.RESULTADO_REI
	return ""
