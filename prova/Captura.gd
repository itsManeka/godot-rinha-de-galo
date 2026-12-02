extends Node

## Captura local (com janela, nunca `--headless`) de UM quadro da cena da prova: grava `galo_real.png` (o quadro de
## 640x360 ampliado 2x, 1280x720, como aparece na tela) e `galo_4x.png` (o mesmo quadro ampliado 4x, so para
## inspecao), `rotacao_real.png`/`rotacao_4x.png` (rotacao 360, ver `Montagem.gd`) e `composta.png` (close 3/4 | camera do jogo | sprite 2D atual, ver `Composicao.gd`), `comparacao.png` (camera do jogo | sprite 2D atual, mesma altura) e `andar_*`/`golpe_*` (real e 4x, dois lados). Uso: `<godot> --path . res://prova/Captura.tscn -- --saida=<pasta>`. A pasta fica fora do repo.

const PROVA: PackedScene = preload("res://prova/Prova.tscn")
const DIORAMA: PackedScene = preload("res://prova/Diorama.tscn")
const JANELA_DIORAMA: Vector2i = Vector2i(1280, 720)
const COMPOSICAO: GDScript = preload("res://prova/Composicao.gd")
const MONTAGEM: GDScript = preload("res://prova/Montagem.gd")
const PROVA_SCRIPT: GDScript = preload("res://prova/Prova.gd")
const SUFIXO_REAL: String = "_real.png"
const SUFIXO_AMPLIADO: String = "_4x.png"
const ESPACO_VARIANTES: float = 2.7
const CLOSE_FOV_VARIANTES: float = 45.0
const CLOSE_DISTANCIA_VARIANTES: float = 7.0
const CLOSE_ELEVACAO_VARIANTES: float = 0.6
## So na captura do close das variantes: o piso da prova (60x60) ganha esta escala para o horizonte e a borda dele
## ficarem fora do quadro.
const CLOSE_ESCALA_PISO: float = 10.0
const ARQUIVO_COMPOSTA: String = "composta.png"
const ARQUIVO_COMPARACAO: String = "comparacao.png"
const CODIGO_SEM_SAIDA: int = 2
const FATOR_REAL: int = 2
const FATOR_AMPLIADO: int = 4
const QUADROS_ESPERA: int = 8
const ARGUMENTO_SAIDA: String = "--saida="


func _ready() -> void:
	var pasta: String = argumento_saida(OS.get_cmdline_user_args())
	if pasta == "":
		push_error("uso: Captura.tscn -- --saida=<pasta>")
		get_tree().quit(CODIGO_SEM_SAIDA)
		return
	var codigo: int = await _capturar(pasta)
	get_tree().quit(codigo)


## Valor de `--saida=<pasta>` nos argumentos de usuario; vazio se ausente.
static func argumento_saida(argumentos: PackedStringArray) -> String:
	for argumento: String in argumentos:
		if argumento.begins_with(ARGUMENTO_SAIDA):
			return argumento.trim_prefix(ARGUMENTO_SAIDA)
	return ""


## Copia da imagem ampliada `fator` vezes com filtro linear (a original nao muda).
static func ampliar(imagem: Image, fator: int) -> Image:
	var copia: Image = imagem.duplicate() as Image
	copia.resize(imagem.get_width() * fator, imagem.get_height() * fator, Image.INTERPOLATE_BILINEAR)
	return copia


func _capturar(pasta: String) -> int:
	var prova: Node = PROVA.instantiate()
	add_child(prova)
	for _quadro: int in QUADROS_ESPERA:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var quadro: Image = prova.call("imagem_mundo") as Image
	if quadro == null or quadro.is_empty():
		push_error("quadro vazio: sem GPU/janela?")
		return 1
	var erro_pasta: Error = DirAccess.make_dir_recursive_absolute(pasta)
	if erro_pasta != OK:
		push_error("nao criou a pasta %s (erro %d)" % [pasta, erro_pasta])
		return 1
	var destinos: Dictionary = {"galo_real.png": FATOR_REAL, "galo_4x.png": FATOR_AMPLIADO}
	for arquivo: String in destinos:
		var erro: Error = ampliar(quadro, destinos[arquivo] as int).save_png(pasta.path_join(arquivo))
		if erro != OK:
			push_error("nao gravou %s (erro %d)" % [arquivo, erro])
			return 1
	var codigo_rotacao: int = await _capturar_rotacao(prova, pasta)
	if codigo_rotacao != 0:
		return codigo_rotacao
	var codigo_composta: int = await _capturar_composta(prova, quadro, pasta)
	if codigo_composta != 0:
		return codigo_composta
	var codigo_comparacao: int = _capturar_comparacao(quadro, pasta)
	if codigo_comparacao != 0:
		return codigo_comparacao
	var codigo_animacoes: int = await _capturar_animacoes(prova, pasta)
	if codigo_animacoes != 0:
		return codigo_animacoes
	var codigo_variantes: int = await _capturar_variantes(prova, pasta)
	if codigo_variantes != 0:
		return codigo_variantes
	return await _capturar_diorama(prova, pasta)


## Diorama (T7): troca a cena da prova pelo `Diorama.tscn`, com a janela em 1280x720 (o 640x360 do mundo 3D ampliado 2x,
## painel 2D incluso) e grava `diorama_real.png` (a janela como aparece) e `diorama_4x.png` (o dobro dela).
func _capturar_diorama(prova: Node, pasta: String) -> int:
	prova.queue_free()
	get_window().size = JANELA_DIORAMA
	var diorama: Node = DIORAMA.instantiate()
	add_child(diorama)
	for _quadro: int in QUADROS_ESPERA:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var quadro: Image = get_viewport().get_texture().get_image()
	if quadro == null or quadro.is_empty():
		push_error("quadro do diorama vazio")
		return 1
	if quadro.get_size() != JANELA_DIORAMA:
		quadro.resize(JANELA_DIORAMA.x, JANELA_DIORAMA.y, Image.INTERPOLATE_BILINEAR)
	var destinos: Dictionary = {"diorama_real.png": quadro, "diorama_4x.png": ampliar(quadro, 2)}
	for arquivo: String in destinos:
		var erro: Error = (destinos[arquivo] as Image).save_png(pasta.path_join(arquivo))
		if erro != OK:
			push_error("nao gravou %s (erro %d)" % [arquivo, erro])
			return 1
	return 0


## Variantes de raca (T6): comum, alto e pesado lado a lado na camera do jogo e numa camera 3/4 de perto, todos na
## mesma escala (a do galo comum da prova), e a silhueta dos tres na camera do jogo. Grava `variantes_cor_*`,
## `variantes_close_*` e `variantes_silhueta_*` (real e 4x) e imprime area e proporcao da silhueta de cada uma.
func _capturar_variantes(prova: Node, pasta: String) -> int:
	var comum: Node3D = prova.galo
	var ponto: Node3D = prova.get_node("Mundo/PontoGalo") as Node3D
	var camera: Camera3D = prova.get_node("Mundo/Camera") as Camera3D
	var escala: Vector3 = comum.scale
	var posicao_original: Vector3 = ponto.position
	_centrar_no_quadro(prova, ponto, 0.0)
	var chao: float = _caixa(comum).position.y
	comum.visible = false
	var galos: Dictionary = {}
	for nome: String in Silhueta.CAMINHOS:
		var cena: PackedScene = load(Silhueta.CAMINHOS[nome] as String) as PackedScene
		if cena == null:
			push_error("variante %s nao carregou" % nome)
			return 1
		var galo: Node3D = cena.instantiate() as Node3D
		galo.rotation_degrees = Vector3(0.0, PROVA_SCRIPT.GIRO_GALO_GRAUS, 0.0)
		galo.scale = escala
		ponto.add_child(galo)
		for malha: MeshInstance3D in galo.find_children("*", "MeshInstance3D", true, false):
			for s: int in malha.mesh.get_surface_count():
				malha.set_surface_override_material(s, PROVA_SCRIPT.criar_material(malha.get_active_material(s)))
		var caixa: AABB = _caixa(galo)
		var centro: Vector3 = caixa.position + caixa.size / 2.0
		var x: float = ESPACO_VARIANTES * float(Silhueta.ORDEM_PROPORCAO.find(nome) - 1)
		galo.position += Vector3(ponto.global_position.x + x - centro.x, chao - caixa.position.y, ponto.global_position.z - centro.z)
		galos[nome] = galo
	camera.make_current()
	var quadro_jogo: Image = await _capturar_quadro(prova)
	var silhueta: Image = _silhuetas(galos, camera)
	var close: Camera3D = Camera3D.new()
	prova.get_node("Mundo").add_child(close)
	close.fov = CLOSE_FOV_VARIANTES
	var meio: Vector3 = _caixa(galos["comum"] as Node3D).get_center()
	close.look_at_from_position(meio + Vector3(sin(deg_to_rad(25.0)), CLOSE_ELEVACAO_VARIANTES, cos(deg_to_rad(25.0))) * CLOSE_DISTANCIA_VARIANTES, meio)
	close.make_current()
	var piso: Node3D = prova.get_node("Mundo/Piso") as Node3D
	var escala_piso: Vector3 = piso.scale
	piso.scale = Vector3(CLOSE_ESCALA_PISO, 1.0, CLOSE_ESCALA_PISO)
	var quadro_close: Image = await _capturar_quadro(prova)
	piso.scale = escala_piso
	camera.make_current()
	close.queue_free()
	ponto.position = posicao_original
	for nome: String in galos:
		(galos[nome] as Node3D).queue_free()
	comum.visible = true
	if quadro_jogo == null or quadro_close == null:
		return 1
	var destinos: Dictionary = {"variantes_cor": quadro_jogo, "variantes_close": quadro_close, "variantes_silhueta": silhueta}
	for prefixo: String in destinos:
		for fator: Array in [[SUFIXO_REAL, FATOR_REAL], [SUFIXO_AMPLIADO, FATOR_AMPLIADO]]:
			var erro: Error = ampliar(destinos[prefixo] as Image, fator[1] as int).save_png(pasta.path_join(prefixo + (fator[0] as String)))
			if erro != OK:
				push_error("nao gravou %s (erro %d)" % [prefixo, erro])
				return 1
	return 0


## Quadro do mundo depois de `QUADROS_ESPERA` quadros (null se vazio).
func _capturar_quadro(prova: Node) -> Image:
	for _quadro_espera: int in QUADROS_ESPERA:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var imagem: Image = prova.call("imagem_mundo") as Image
	if imagem == null or imagem.is_empty():
		push_error("quadro das variantes vazio")
		return null
	return imagem


## Caixa global das malhas de `no`.
static func _caixa(no: Node3D) -> AABB:
	var caixa: AABB = AABB()
	var primeira: bool = true
	for malha: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		var parte: AABB = malha.global_transform * malha.get_aabb()
		caixa = parte if primeira else caixa.merge(parte)
		primeira = false
	return caixa


## Silhueta (branco sobre preto, 640x360) dos galos vistos pela `camera`; imprime area e proporcao de cada um.
func _silhuetas(galos: Dictionary, camera: Camera3D) -> Image:
	var todos_pontos: PackedVector2Array = PackedVector2Array()
	var todos_indices: PackedInt32Array = PackedInt32Array()
	for nome: String in galos:
		var pontos: PackedVector2Array = PackedVector2Array()
		var indices: PackedInt32Array = PackedInt32Array()
		for malha: MeshInstance3D in (galos[nome] as Node3D).find_children("*", "MeshInstance3D", true, false):
			for s: int in malha.mesh.get_surface_count():
				var arrays: Array = malha.mesh.surface_get_arrays(s)
				var base: int = pontos.size()
				for v: Vector3 in (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array):
					pontos.append(camera.unproject_position(malha.global_transform * v))
				for i: int in (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array):
					indices.append(base + i)
		var so_este: Dictionary = Silhueta.medir(Silhueta.rasterizar(pontos, indices, Vector2i(640, 360)))
		print("variante %s na camera do jogo: area %d px, %dx%d px, altura/largura %.3f" % [nome, so_este["area"], so_este["largura"], so_este["altura"], so_este["proporcao"]])
		var deslocamento: int = todos_pontos.size()
		todos_pontos.append_array(pontos)
		for i: int in indices:
			todos_indices.append(deslocamento + i)
	return Silhueta.rasterizar(todos_pontos, todos_indices, Vector2i(640, 360))


## Andar e golpe (T5): cada clip e amostrado em `QUADROS_ANIMACAO` instantes do `AnimationPlayer` (camera do jogo e
## material da prova intactos) com o galo no lado direito (clip como esta) e no esquerdo (o mesmo clip, no espelhado
## em X); grava `<clip>_real.png` e `<clip>_4x.png` com os quadros do direito e depois os do esquerdo.
func _capturar_animacoes(prova: Node, pasta: String) -> int:
	var reprodutor: AnimationPlayer = prova.call("reprodutor") as AnimationPlayer
	if reprodutor == null:
		push_error("galo sem AnimationPlayer: o .glb perdeu as animacoes?")
		return 1
	var camera: Camera3D = prova.get_node("Mundo/Camera") as Camera3D
	camera.make_current()
	var ponto: Node3D = prova.get_node("Mundo/PontoGalo") as Node3D
	var posicao_original: Vector3 = ponto.position
	_centrar_no_quadro(prova, ponto)
	for clip: String in MONTAGEM.CLIPS:
		if not reprodutor.has_animation(clip):
			push_error("clip %s ausente do .glb" % clip)
			return 1
		var duracao: float = reprodutor.get_animation(clip).length
		var quadros: Array[Image] = []
		for lado: String in MONTAGEM.LADOS:
			ponto.scale = MONTAGEM.escala_do_lado(lado)
			reprodutor.play(MONTAGEM.clip_do_lado(clip, lado))
			for instante: float in MONTAGEM.tempos(duracao, MONTAGEM.QUADROS_ANIMACAO):
				reprodutor.seek(instante, true)
				reprodutor.pause()
				for _quadro: int in QUADROS_ESPERA:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var imagem: Image = prova.call("imagem_mundo") as Image
				if imagem == null or imagem.is_empty():
					push_error("quadro vazio (%s, %s, %s s)" % [clip, lado, instante])
					return 1
				quadros.append(imagem)
		var erro: Error = gravar_animacao(clip, quadros, pasta)
		if erro != OK:
			push_error("nao gravou a montagem de %s (erro %d)" % [clip, erro])
			return 1
	ponto.scale = Vector3.ONE
	ponto.position = posicao_original
	reprodutor.stop()
	return 0


## So para a captura: move `ponto` em x/z para que o raio central da camera do jogo cruze o plano horizontal na altura
## do meio do galo (pes + metade da altura dele): o corpo fica no meio do quadro, nao no alto. A altura (y) do ponto
## nao muda. Quem chama guarda e restaura `ponto.position`.
func _centrar_no_quadro(prova: Node, ponto: Node3D, fracao_altura: float = 0.5) -> void:
	var camera: Camera3D = prova.get_node("Mundo/Camera") as Camera3D
	var mundo: SubViewport = prova.get_node("Mundo") as SubViewport
	var centro: Vector2 = Vector2(mundo.size) / 2.0
	var origem: Vector3 = camera.project_ray_origin(centro)
	var direcao: Vector3 = camera.project_ray_normal(centro)
	var meia_altura: float = _caixa(prova.galo as Node3D).size.y * fracao_altura
	var alvo: Vector3 = MONTAGEM.ponto_no_plano(origem, direcao, ponto.global_position.y + meia_altura)
	ponto.global_position = Vector3(alvo.x, ponto.global_position.y, alvo.z)


## Grava as montagens do clip em `pasta` (fora do repo: nunca em `res://`): `<clip>_real.png` (quadros 640x360 como
## renderizados) e `<clip>_4x.png` (cada quadro 4x maior), em grade de `MONTAGEM.COLUNAS` colunas.
static func gravar_animacao(clip: String, quadros: Array[Image], pasta: String) -> Error:
	if pasta.begins_with("res://"):
		return ERR_UNAUTHORIZED
	var erro_pasta: Error = DirAccess.make_dir_recursive_absolute(pasta)
	if erro_pasta != OK:
		return erro_pasta
	var real: Image = MONTAGEM.montar_ampliada(quadros, MONTAGEM.COLUNAS, MONTAGEM.FATOR_REAL) as Image
	var erro: Error = real.save_png(pasta.path_join(clip + MONTAGEM.SUFIXO_REAL))
	if erro != OK:
		return erro
	var grande: Image = MONTAGEM.montar_ampliada(quadros, MONTAGEM.COLUNAS, MONTAGEM.FATOR_AMPLIADO) as Image
	return grande.save_png(pasta.path_join(clip + MONTAGEM.SUFIXO_AMPLIADO))


## Gira o galo (via `PontoGalo`, camera do jogo e material da prova intactos) um angulo por quadro e grava as duas
## montagens da rotacao 360 (`rotacao_real.png` e `rotacao_4x.png`). Devolve o galo ao angulo 0 no fim.
func _capturar_rotacao(prova: Node, pasta: String) -> int:
	var ponto: Node3D = prova.get_node("Mundo/PontoGalo") as Node3D
	var posicao_original: Vector3 = ponto.position
	_centrar_no_quadro(prova, ponto)
	var quadros: Array[Image] = []
	for angulo: float in MONTAGEM.angulos(MONTAGEM.QUADROS):
		ponto.rotation_degrees.y = angulo
		for _quadro: int in QUADROS_ESPERA:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var imagem: Image = prova.call("imagem_mundo") as Image
		if imagem == null or imagem.is_empty():
			push_error("quadro da rotacao vazio (angulo %s)" % angulo)
			return 1
		quadros.append(imagem)
	ponto.rotation_degrees.y = 0.0
	ponto.position = posicao_original
	var erro: Error = gravar_rotacao(quadros, pasta)
	if erro != OK:
		push_error("nao gravou a rotacao (erro %d)" % erro)
		return 1
	return 0


## Grava as montagens da rotacao em `pasta` (fora do repo: nunca em `res://`): tamanho real (quadros 640x360 como
## renderizados) e 4x (cada quadro 4x maior; a grade cresce na mesma proporcao).
static func gravar_rotacao(quadros: Array[Image], pasta: String) -> Error:
	if pasta.begins_with("res://"):
		return ERR_UNAUTHORIZED
	var erro_pasta: Error = DirAccess.make_dir_recursive_absolute(pasta)
	if erro_pasta != OK:
		return erro_pasta
	var real: Image = MONTAGEM.montar_ampliada(quadros, MONTAGEM.COLUNAS, MONTAGEM.FATOR_REAL) as Image
	var erro: Error = real.save_png(pasta.path_join(MONTAGEM.ARQUIVO_REAL))
	if erro != OK:
		return erro
	var grande: Image = MONTAGEM.montar_ampliada(quadros, MONTAGEM.COLUNAS, MONTAGEM.FATOR_AMPLIADO) as Image
	return grande.save_png(pasta.path_join(MONTAGEM.ARQUIVO_AMPLIADO))


## Troca para a camera close, espera o render e grava `composta.png` (close | jogo | sprite 2D atual).
func _capturar_composta(prova: Node, quadro_jogo: Image, pasta: String) -> int:
	var close: Camera3D = prova.get_node("Mundo/CameraClose") as Camera3D
	close.make_current()
	for _quadro: int in QUADROS_ESPERA:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var quadro_close: Image = prova.call("imagem_mundo") as Image
	var folha: Image = folha_sprite()
	if quadro_close == null or quadro_close.is_empty() or folha == null:
		push_error("close ou sprite 2D indisponivel")
		return 1
	var erro: Error = gravar_composta(quadro_close, quadro_jogo, folha, pasta)
	if erro != OK:
		push_error("nao gravou composta.png (erro %d)" % erro)
		return 1
	return 0


## Grava `composta.png` em `pasta` (fora do repo: nunca em `res://`, os sprites 2D so sao lidos).
static func gravar_composta(close_mundo: Image, jogo_mundo: Image, folha: Image, pasta: String) -> Error:
	if pasta.begins_with("res://"):
		return ERR_UNAUTHORIZED
	var erro_pasta: Error = DirAccess.make_dir_recursive_absolute(pasta)
	if erro_pasta != OK:
		return erro_pasta
	var composta: Image = COMPOSICAO.compor_gate(close_mundo, jogo_mundo, folha) as Image
	return composta.save_png(pasta.path_join(ARQUIVO_COMPOSTA))


## Folha do sprite 2D atual (so lida de `assets/`); null se nao carregar.
static func folha_sprite() -> Image:
	var textura: Texture2D = load(COMPOSICAO.CAMINHO_SPRITE) as Texture2D
	if textura == null:
		return null
	var folha: Image = textura.get_image()
	if folha.is_compressed():
		folha.decompress()
	return folha


## Comparacao (T8): grava `comparacao.png` com o quadro 3D da camera do jogo ao lado do sprite 2D atual, na mesma altura.
func _capturar_comparacao(quadro_jogo: Image, pasta: String) -> int:
	var folha: Image = folha_sprite()
	if folha == null:
		push_error("sprite 2D indisponivel para a comparacao")
		return 1
	var erro: Error = gravar_comparacao(quadro_jogo, folha, pasta)
	if erro != OK:
		push_error("nao gravou comparacao.png (erro %d)" % erro)
		return 1
	return 0


## Grava `comparacao.png` em `pasta` (fora do repo: nunca em `res://`, os sprites 2D so sao lidos).
static func gravar_comparacao(quadro_jogo: Image, folha: Image, pasta: String) -> Error:
	if pasta.begins_with("res://"):
		return ERR_UNAUTHORIZED
	var erro_pasta: Error = DirAccess.make_dir_recursive_absolute(pasta)
	if erro_pasta != OK:
		return erro_pasta
	var comparada: Image = COMPOSICAO.comparar(quadro_jogo, folha) as Image
	return comparada.save_png(pasta.path_join(ARQUIVO_COMPARACAO))
