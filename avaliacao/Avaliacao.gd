extends Node

## Autoload `Avaliacao`: ferramenta de playtest. F8/F9 (ou o chip no toque) tira um print da tela, pausa o jogo e abre
## a janela "Avaliacao"; o que o jogador salva vira um PNG + JSON (nativo: `user://avaliacoes/`; web: POST para o
## `scripts/servidor-avaliacao.mjs`, com download do JSON como reserva). Ligada em build de debug ou com o parametro
## `avaliar`; desligada, nao cria no nem processa input.

const PARAMETRO: String = "avaliar"
const CAMADA: int = 120
const ETIQUETAS: Array[String] = ["Arte", "HUD", "Menu", "Texto", "Controle", "Dificuldade", "Diversão", "Bug"]
## Area de toque do chip; o desenho (18x18) fica dentro dela.
const CHIP_ALVO: float = 34.0
const CHIP_LADO: float = 18.0
## Altura do topo do chip no quadro de 270: abaixo da placa e da Garra, acima do stick.
const CHIP_Y: float = 92.0
const PAINEL: Vector2 = Vector2(460.0, 246.0)
const MINIATURA: Rect2 = Rect2(10.0, 24.0, 200.0, 150.0)
const RAIO_MARCA: float = 5.0

## Leitores do ambiente, injetaveis por teste antes de entrar na arvore.
var leitor_debug: Callable = Callable()
var leitor_arg: Callable = Callable()
var leitor_tela: Callable = Callable()
## Pasta da gravacao nativa (o teste troca).
var pasta: String = "user://avaliacoes"

var _ligada: bool = false
var _capturando: bool = false
var _pausa_anterior: bool = false
var _imagem: Image = null
var _marca: Variant = null
var _contexto: Dictionary = {}

var _camada: CanvasLayer = null
var _chip: Control = null
var _janela: Control = null
var _painel: Panel = null
var _miniatura: TextureRect = null
var _ponto: Control = null
var _campo: TextEdit = null
var _estado: Label = null
var _salvar: Button = null
var _cancelar: Button = null
var _botoes_etiqueta: Array[Button] = []

# Callbacks do JavaScript: guardados em membro para nao serem coletados
var _cb_texto: JavaScriptObject = null
var _cb_envio: JavaScriptObject = null
var _envio_json: String = ""
var _envio_nome: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var arg: Variant = leitor_arg.call() if leitor_arg.is_valid() else _ler_parametro()
	var debug: bool = leitor_debug.call() if leitor_debug.is_valid() else OS.is_debug_build()
	var tem_tela: bool = leitor_tela.call() if leitor_tela.is_valid() else DisplayServer.get_name() != "headless"
	_ligada = ligada_por(debug, arg) and tem_tela
	set_process_input(_ligada)
	if not _ligada:
		return
	_camada = CanvasLayer.new()
	_camada.name = "Camada"
	_camada.layer = CAMADA
	add_child(_camada)
	if arg != null or ControlesToque.dispositivo_de_toque():
		_montar_chip()
	get_tree().root.size_changed.connect(_posicionar)
	GameState.safe_area_mudou.connect(_ao_mudar_safe_area)
	_posicionar()


## Debug liga sempre; release so com o parametro (qualquer valor). `0` desliga mesmo em debug.
static func ligada_por(is_debug: bool, arg: Variant) -> bool:
	if arg is String and str(arg) == "0":
		return false
	return is_debug or arg != null


## `AAAAMMDD-HHMMSS` a partir do dicionario de `Time.get_datetime_dict_from_system()`.
static func nome_do_arquivo(datetime: Dictionary) -> String:
	return "%04d%02d%02d-%02d%02d%02d" % [
		int(datetime.get("year", 0)), int(datetime.get("month", 0)), int(datetime.get("day", 0)),
		int(datetime.get("hour", 0)), int(datetime.get("minute", 0)), int(datetime.get("second", 0)),
	]


## Registro salvo: o `contexto` (quando, cena, estado...) mais o que o jogador escreveu. `marca` e Vector2 ou null.
static func monta_registro(
	texto: String, etiquetas: Array[String], marca: Variant, contexto: Dictionary, arquivo_png: String
) -> Dictionary:
	var registro: Dictionary = contexto.duplicate(true)
	registro["texto"] = texto
	registro["etiquetas"] = etiquetas.duplicate()
	registro["marca"] = null
	if marca is Vector2:
		var ponto: Vector2 = marca
		registro["marca"] = {"x": snappedf(ponto.x, 0.0001), "y": snappedf(ponto.y, 0.0001)}
	registro["arquivo_png"] = arquivo_png
	return registro


## `ponto` em 0..1 dentro de `area`; null fora dela.
static func marca_normalizada(ponto: Vector2, area: Rect2) -> Variant:
	if area.size.x <= 0.0 or area.size.y <= 0.0:
		return null
	var relativo: Vector2 = (ponto - area.position) / area.size
	if relativo.x < 0.0 or relativo.y < 0.0 or relativo.x > 1.0 or relativo.y > 1.0:
		return null
	return relativo


## Canto superior esquerdo da area de toque do chip: borda esquerda (o centro do topo e do relogio na luta).
static func posicao_do_chip(visivel: Rect2, insets: Dictionary) -> Vector2:
	var topo: float = float(insets.get("topo", 0))
	return Vector2(visivel.position.x + float(insets.get("esq", 0)), visivel.position.y + topo + CHIP_Y)


## Grava `<pasta>/<nome>.png` e `.json`; devolve o caminho do JSON, ou "" se falhar.
static func gravar_nativo(destino: String, nome: String, registro: Dictionary, imagem: Image) -> String:
	if DirAccess.make_dir_recursive_absolute(destino) != OK:
		return ""
	var base: String = nome
	var n: int = 1
	while FileAccess.file_exists(destino.path_join(base + ".json")):
		n += 1
		base = "%s-%d" % [nome, n]
	var dados: Dictionary = registro.duplicate()
	dados["arquivo_png"] = base + ".png"
	if imagem.save_png(destino.path_join(base + ".png")) != OK:
		return ""
	var caminho: String = destino.path_join(base + ".json")
	var arquivo: FileAccess = FileAccess.open(caminho, FileAccess.WRITE)
	if arquivo == null:
		return ""
	arquivo.store_string(JSON.stringify(dados, "\t"))
	arquivo.close()
	return caminho


func esta_aberta() -> bool:
	return _janela != null


func _input(evento: InputEvent) -> void:
	if not evento is InputEventKey:
		return
	var tecla: InputEventKey = evento
	if not tecla.pressed or tecla.echo:
		return
	if tecla.keycode == KEY_F8 or tecla.keycode == KEY_F9:
		get_viewport().set_input_as_handled()
		capturar()
	elif esta_aberta() and tecla.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		fechar()
	elif esta_aberta() and tecla.ctrl_pressed and (tecla.keycode == KEY_ENTER or tecla.keycode == KEY_KP_ENTER):
		get_viewport().set_input_as_handled()
		salvar()


## Tira o print (sem o chip) e abre a janela. Ignorado com a janela aberta ou captura em curso.
func capturar() -> void:
	if not _ligada or _capturando or esta_aberta():
		return
	_capturando = true
	if _chip != null:
		_chip.visible = false
	await RenderingServer.frame_post_draw
	var imagem: Image = get_tree().root.get_texture().get_image()
	_capturando = false
	abrir(imagem)


## Abre a janela sobre o print `imagem` e pausa o jogo, lembrando se ele ja estava pausado.
func abrir(imagem: Image) -> void:
	if _camada == null or esta_aberta() or imagem == null:
		return
	_imagem = imagem
	_marca = null
	_contexto = _ler_contexto()
	_pausa_anterior = get_tree().paused
	get_tree().paused = true
	if _chip != null:
		_chip.visible = false
	_montar_janela()
	_posicionar()


## Fecha a janela e devolve a pausa ao que era.
func fechar() -> void:
	if not esta_aberta():
		return
	_fechar_campo_web()
	_janela.queue_free()
	_janela = null
	_painel = null
	_miniatura = null
	_ponto = null
	_campo = null
	_estado = null
	_salvar = null
	_cancelar = null
	_botoes_etiqueta.clear()
	_imagem = null
	get_tree().paused = _pausa_anterior
	if _chip != null:
		_chip.visible = true


func salvar() -> void:
	if not esta_aberta() or _salvar.disabled:
		return
	var etiquetas: Array[String] = []
	for botao: Button in _botoes_etiqueta:
		if botao.button_pressed:
			etiquetas.append(botao.text)
	var nome: String = nome_do_arquivo(Time.get_datetime_dict_from_system())
	var registro: Dictionary = monta_registro(_campo.text, etiquetas, _marca, _contexto, nome + ".png")
	_salvar.disabled = true
	if OS.has_feature("web"):
		_enviar_web(nome, registro)
		return
	var caminho: String = gravar_nativo(pasta, nome, registro, _imagem)
	if caminho == "":
		_salvar.disabled = false
		_avisar("Não consegui gravar o arquivo")
		return
	_concluir("Salvo em " + ProjectSettings.globalize_path(caminho))


func _ler_parametro() -> Variant:
	if OS.has_feature("web"):
		return JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('%s')" % PARAMETRO, true)
	return DebugArgs.find(OS.get_cmdline_user_args(), PARAMETRO)


func _ler_contexto() -> Dictionary:
	var cena: Node = get_tree().current_scene
	# Na luta o ringue vai para o SubViewport do mundo: a cena corrente fica sem arquivo
	if (cena == null or cena.scene_file_path == "") and is_instance_valid(GameState.ringue) and GameState.ringue.is_inside_tree():
		cena = GameState.ringue
	var janela: Vector2i = get_tree().root.size
	var logico: Vector2 = get_tree().root.get_visible_rect().size
	return {
		"quando": Time.get_datetime_string_from_system(),
		"cena": "" if cena == null else cena.scene_file_path,
		"estado": GameState.ultimo_estado.duplicate(true),
		"fase": GameState.fase,
		"janela": {"w": janela.x, "h": janela.y},
		"viewport": {"w": logico.x, "h": logico.y},
		"plataforma": OS.get_name(),
		"debug": OS.is_debug_build(),
		"toque": ControlesToque.dispositivo_de_toque(),
		"motor": str(Engine.get_version_info().get("string", "")),
	}


func _ao_mudar_safe_area(_insets: Dictionary) -> void:
	_posicionar()


func _posicionar() -> void:
	var visivel: Rect2 = Quadro.area_visivel()
	if _chip != null:
		var insets: Dictionary = GameState.safe_insets.get("hud", GameState.safe_insets)
		_chip.position = posicao_do_chip(visivel, insets)
	if _janela != null:
		_janela.position = visivel.position
		_janela.size = visivel.size
		_painel.position = ((visivel.size - PAINEL) / 2.0).floor()


func _montar_chip() -> void:
	_chip = Control.new()
	_chip.name = "Chip"
	_chip.size = Vector2(CHIP_ALVO, CHIP_ALVO)
	_chip.modulate = Color(1.0, 1.0, 1.0, 0.45)
	_chip.mouse_filter = Control.MOUSE_FILTER_STOP
	_chip.draw.connect(_desenhar_chip)
	_chip.gui_input.connect(_ao_tocar_chip)
	_camada.add_child(_chip)


func _desenhar_chip() -> void:
	var origem: Vector2 = Vector2(2.0, (CHIP_ALVO - CHIP_LADO) / 2.0)
	_chip.draw_style_box(_caixa(PecasUI.COR_CONTORNO, PecasUI.COR_TEXTO), Rect2(origem, Vector2(CHIP_LADO, CHIP_LADO)))
	# Lapis: corpo amarelo na diagonal e ponta clara embaixo a esquerda
	_chip.draw_line(origem + Vector2(7.0, 11.0), origem + Vector2(14.0, 4.0), PecasUI.COR_DESTAQUE, 4.0)
	_chip.draw_colored_polygon(
		PackedVector2Array([origem + Vector2(4.0, 14.0), origem + Vector2(5.5, 9.5), origem + Vector2(8.5, 12.5)]),
		PecasUI.COR_TEXTO
	)


# Toque (e o toque emulado do clique): responde tambem ao segundo dedo, com o stick segurado
func _ao_tocar_chip(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch and (evento as InputEventScreenTouch).pressed:
		_chip.accept_event()
		capturar()


static func _caixa(fundo: Color, borda: Color) -> StyleBoxFlat:
	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	estilo.bg_color = fundo
	estilo.border_color = borda
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(3)
	estilo.set_content_margin_all(4.0)
	return estilo


func _montar_janela() -> void:
	_janela = Control.new()
	_janela.name = "Janela"
	_janela.mouse_filter = Control.MOUSE_FILTER_STOP
	_camada.add_child(_janela)
	var veu: ColorRect = ColorRect.new()
	veu.color = Color(0.0, 0.0, 0.0, 0.72)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_janela.add_child(veu)
	veu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_painel = PecasUI.placa(_janela, Rect2(Vector2.ZERO, PAINEL))
	_painel.name = "Painel"
	PecasUI.rotulo_placa(_painel, "Avaliação", Rect2(12.0, 6.0, 200.0, 14.0))
	_montar_miniatura()
	_montar_etiquetas()
	_montar_campo()
	_estado = PecasUI.rotulo_placa(_painel, "", Rect2(10.0, 196.0, 200.0, 44.0), true)
	_estado.name = "Estado"
	_estado.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_estado.clip_text = true
	_cancelar = PecasUI.botao(_painel, "Cancelar", Rect2(216.0, 204.0, 114.0, 36.0))
	_cancelar.pressed.connect(fechar)
	_salvar = PecasUI.botao(_painel, "Salvar", Rect2(336.0, 204.0, 114.0, 36.0), true)
	PecasUI.texto_escuro(_salvar)
	_salvar.pressed.connect(salvar)


func _montar_miniatura() -> void:
	var tamanho: Vector2 = Vector2(_imagem.get_size())
	var escala: float = minf(MINIATURA.size.x / tamanho.x, MINIATURA.size.y / tamanho.y)
	var ajustado: Vector2 = (tamanho * escala).floor()
	_miniatura = PecasUI.imagem(_painel, ImageTexture.create_from_image(_imagem), MINIATURA.position, ajustado)
	_miniatura.name = "Miniatura"
	_miniatura.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_miniatura.mouse_filter = Control.MOUSE_FILTER_STOP
	_miniatura.gui_input.connect(_ao_tocar_miniatura)
	_ponto = Control.new()
	_ponto.name = "Ponto"
	_ponto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ponto.draw.connect(_desenhar_marca)
	_miniatura.add_child(_ponto)
	PecasUI.rotulo_placa(
		_painel, "Toque na imagem para marcar", Rect2(10.0, MINIATURA.position.y + ajustado.y + 4.0, 200.0, 14.0)
	)


func _ao_tocar_miniatura(evento: InputEvent) -> void:
	if not evento is InputEventMouseButton:
		return
	var clique: InputEventMouseButton = evento
	if not clique.pressed or clique.button_index != MOUSE_BUTTON_LEFT:
		return
	var nova: Variant = marca_normalizada(clique.position, Rect2(Vector2.ZERO, _miniatura.size))
	if nova == null:
		return
	_marca = nova
	_ponto.queue_redraw()


func _desenhar_marca() -> void:
	if _marca is Vector2:
		var centro: Vector2 = (_marca as Vector2) * _miniatura.size
		_ponto.draw_arc(centro, RAIO_MARCA, 0.0, TAU, 24, Color.WHITE, 3.5)
		_ponto.draw_arc(centro, RAIO_MARCA, 0.0, TAU, 24, Color.RED, 2.0)


func _montar_etiquetas() -> void:
	var normal: StyleBoxFlat = _caixa(PecasUI.COR_FUNDO, PecasUI.COR_CONTORNO)
	var marcada: StyleBoxFlat = _caixa(PecasUI.COR_DESTAQUE, PecasUI.COR_CONTORNO)
	marcada.set_border_width_all(2)
	# Margem lateral minima: "Dificuldade" tem de caber nos 57 px sem encostar no vizinho
	for estilo: StyleBoxFlat in [normal, marcada]:
		estilo.content_margin_left = 1.0
		estilo.content_margin_right = 1.0
	for i: int in ETIQUETAS.size():
		var coluna: int = i % 4
		var linha: int = floori(float(i) / 4.0)
		var area: Rect2 = Rect2(216.0 + 59.0 * float(coluna), 24.0 + 37.0 * float(linha), 57.0, 34.0)
		var botao: Button = PecasUI.botao(_painel, ETIQUETAS[i], area)
		botao.toggle_mode = true
		botao.add_theme_stylebox_override("normal", normal)
		botao.add_theme_stylebox_override("hover", normal)
		botao.add_theme_stylebox_override("pressed", marcada)
		botao.add_theme_stylebox_override("hover_pressed", marcada)
		botao.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		for cor: String in ["font_pressed_color", "font_hover_pressed_color"]:
			botao.add_theme_color_override(cor, PecasUI.COR_CONTORNO)
		botao.toggled.connect(_ao_marcar_etiqueta.bind(botao))
		botao.size = area.size
		_botoes_etiqueta.append(botao)


# Texto escuro sobre o amarelo, sem o contorno escuro que o borraria
func _ao_marcar_etiqueta(marcada: bool, botao: Button) -> void:
	botao.add_theme_constant_override("outline_size", 0 if marcada else 1)


func _montar_campo() -> void:
	_campo = TextEdit.new()
	_campo.name = "Campo"
	_campo.position = Vector2(216.0, 99.0)
	_campo.size = Vector2(234.0, 100.0)
	_campo.placeholder_text = "Escreva sua avaliação"
	_campo.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	var moldura: StyleBoxFlat = _caixa(PecasUI.COR_TEXTO, PecasUI.COR_CONTORNO)
	for estado: String in ["normal", "focus", "read_only"]:
		_campo.add_theme_stylebox_override(estado, moldura)
	for cor: String in ["font_color", "font_readonly_color", "caret_color"]:
		_campo.add_theme_color_override(cor, PecasUI.COR_CONTORNO)
	_campo.add_theme_color_override("font_placeholder_color", Color(PecasUI.COR_CONTORNO, 0.55))
	_painel.add_child(_campo)
	if _usa_campo_web():
		# O teclado do celular nao abre de forma confiavel no TextEdit do export web: o toque abre um `<textarea>`
		_campo.editable = false
		_campo.virtual_keyboard_enabled = false
		_campo.selecting_enabled = false
		_campo.gui_input.connect(_ao_tocar_campo)
	else:
		_campo.grab_focus.call_deferred()


func _usa_campo_web() -> bool:
	return OS.has_feature("web") and ControlesToque.dispositivo_de_toque()


# Abre na soltura do toque: o navegador ainda considera o gesto do jogador para o foco
func _ao_tocar_campo(evento: InputEvent) -> void:
	if not evento is InputEventMouseButton:
		return
	var clique: InputEventMouseButton = evento
	if clique.pressed or clique.button_index != MOUSE_BUTTON_LEFT:
		return
	_abrir_campo_web()


func _abrir_campo_web() -> void:
	_instalar_js()
	_cb_texto = JavaScriptBridge.create_callback(_ao_texto_web)
	var navegador: JavaScriptObject = JavaScriptBridge.get_interface("window")
	navegador.__avaliacaoAbreTexto(_campo.text, _cb_texto)


func _ao_texto_web(args: Array) -> void:
	if _campo != null and not args.is_empty():
		_campo.text = str(args[0])


func _fechar_campo_web() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("var e = document.getElementById('avaliacao-texto'); if (e) e.remove();", true)


func _enviar_web(nome: String, registro: Dictionary) -> void:
	_instalar_js()
	var corpo: Dictionary = registro.duplicate()
	corpo["png_base64"] = Marshalls.raw_to_base64(_imagem.save_png_to_buffer())
	_envio_json = JSON.stringify(corpo)
	_envio_nome = nome
	_avisar("Enviando...")
	_cb_envio = JavaScriptBridge.create_callback(_ao_enviar_web)
	var navegador: JavaScriptObject = JavaScriptBridge.get_interface("window")
	navegador.__avaliacaoEnvia(_envio_json, _cb_envio)


func _ao_enviar_web(args: Array) -> void:
	var resposta: String = str(args[0]) if not args.is_empty() else "sem resposta"
	if resposta == "ok":
		_concluir("Enviado")
		return
	push_warning("Avaliacao: envio falhou (%s)" % resposta)
	JavaScriptBridge.download_buffer(
		_envio_json.to_utf8_buffer(), "avaliacao-%s.json" % _envio_nome, "application/json"
	)
	_concluir("Sem servidor: baixei o arquivo")


func _avisar(mensagem: String) -> void:
	if _estado != null:
		_estado.text = mensagem


func _concluir(mensagem: String) -> void:
	_avisar(mensagem)
	if _cancelar != null:
		_cancelar.text = "Fechar"


func _instalar_js() -> void:
	JavaScriptBridge.eval(JS, true)


const JS: String = """
window.__avaliacaoAbreTexto = function (inicial, devolve) {
	if (document.fullscreenElement && document.exitFullscreen) document.exitFullscreen().catch(function () {});
	var velho = document.getElementById('avaliacao-texto');
	if (velho) velho.remove();
	var caixa = document.createElement('div');
	caixa.id = 'avaliacao-texto';
	caixa.style.cssText = 'position:fixed;left:0;right:0;top:0;height:50%;z-index:10;display:flex;gap:8px;padding:8px;box-sizing:border-box;background:#3c2214;';
	var area = document.createElement('textarea');
	area.value = inicial;
	area.placeholder = 'Escreva sua avaliação';
	area.style.cssText = 'flex:1;font:16px sans-serif;padding:6px;resize:none;';
	var ok = document.createElement('button');
	ok.type = 'button';
	ok.textContent = 'OK';
	ok.style.cssText = 'width:72px;font:bold 18px sans-serif;background:#f2b632;color:#26100c;border:0;border-radius:4px;';
	ok.addEventListener('click', function () {
		var valor = area.value;
		caixa.remove();
		devolve(valor);
	});
	caixa.appendChild(area);
	caixa.appendChild(ok);
	document.body.appendChild(caixa);
	area.focus();
};
window.__avaliacaoEnvia = function (corpo, devolve) {
	fetch('avaliacao' + window.location.search, {
		method: 'POST',
		headers: { 'Content-Type': 'application/json' },
		body: corpo,
		signal: AbortSignal.timeout(20000)
	}).then(function (r) {
		devolve(r.ok ? 'ok' : 'HTTP ' + r.status);
	}).catch(function (e) {
		devolve(String(e));
	});
};
"""
