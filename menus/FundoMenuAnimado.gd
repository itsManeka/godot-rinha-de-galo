class_name FundoMenuAnimado
extends Control

## Fundo vivo do menu inicial: as camadas de `assets/menus_fundo/menu_*.png` (céu, raios do sol, nuvens, passarinho,
## chão e o galo herói) compostas como o `fundo_menu.png` e mexidas aqui. As nuvens rolam, os raios pulsam, o
## passarinho cruza o céu, o galo respira e canta de tempos em tempos. Posições e clipes vêm do `manifesto.json`.

const MANIFESTO: String = "res://assets/menus_fundo/manifesto.json"
const CLIPE_PARADO: String = "heroi_idle"
const CLIPE_CANTO: String = "canto"
## Px por segundo das nuvens (para a esquerda) e do passarinho (para a direita).
const VELOCIDADE_NUVENS: float = 4.0
const VELOCIDADE_PASSARINHO: float = 26.0
## Segundos entre um canto e o próximo; o primeiro vem cedo, para o menu já abrir vivo.
const PRIMEIRO_CANTO: float = 2.5
const INTERVALO_CANTO: float = 11.0
const PULSO_RAIOS_SEGUNDOS: float = 3.2
const RAIOS_ALFA_MIN: float = 0.35
const FAIXA_DO_PASSARINHO: Vector2 = Vector2(36.0, 100.0)
## Largura percorrida pelo passarinho: a arte inteira (720) mais a folga de entrada e saída.
const TRAVESSIA: float = 760.0

var nuvens: Array[TextureRect] = []
var raios: TextureRect = null
var galo: TextureRect = null
var passarinho: TextureRect = null
var clipe: String = CLIPE_PARADO
var quadro: int = 0

var _pecas: Dictionary = {}
var _folha_galo: Texture2D = null
var _folha_passarinho: Texture2D = null
var _resta_quadro: float = 0.0
var _resta_canto: float = PRIMEIRO_CANTO
var _tempo: float = 0.0
var _largura_nuvens: float = 720.0
var _x_passarinho: float = -40.0
var _volta: int = 0


## Monta o fundo logo acima do `Fundo` de `pai`, no lugar do `Cenario` parado.
static func montar(pai: Control) -> FundoMenuAnimado:
	var no: FundoMenuAnimado = FundoMenuAnimado.new()
	no.name = "Cenario"
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(no)
	pai.move_child(no, mini(1, pai.get_child_count() - 1))
	return no


## Quadros e durações (s) de um clipe do galo: [{indice, segundos}]. Vazio para clipe desconhecido.
static func quadros_do_clipe(peca_galo: Dictionary, nome: String) -> Array[Dictionary]:
	var saida: Array[Dictionary] = []
	var clipes: Dictionary = peca_galo.get("clipes", {})
	if not clipes.has(nome):
		return saida
	var dados: Dictionary = clipes[nome]
	var tempos: Array = dados["ms"]
	for i: int in int(dados["quadros"]):
		saida.append({"indice": int(dados["inicio"]) + i, "segundos": float(tempos[i]) / 1000.0})
	return saida


## x das duas cópias das nuvens depois de `tempo` segundos: rolam para a esquerda e emendam sem salto.
static func x_das_nuvens(tempo: float, origem: float, largura: float) -> Array[float]:
	var desvio: float = fposmod(tempo * VELOCIDADE_NUVENS, largura)
	return [roundf(origem - desvio), roundf(origem - desvio + largura)]


func _ready() -> void:
	var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFESTO))
	if typeof(lido) == TYPE_DICTIONARY:
		_pecas = (lido as Dictionary).get("arquivos", {})
	_camada("menu_ceu")
	raios = _camada("menu_raios")
	var origem_nuvens: Vector2 = _posicao("menu_nuvens")
	for i: int in 2:
		var copia: TextureRect = _camada("menu_nuvens")
		if copia != null:
			_largura_nuvens = copia.size.x
			copia.position = origem_nuvens + Vector2(_largura_nuvens * float(i), 0.0)
			nuvens.append(copia)
	_folha_passarinho = _textura("menu_passarinho")
	if _folha_passarinho != null:
		passarinho = PecasUI.imagem(self, null, Vector2.ZERO, _vetor("menu_passarinho", "quadro"))
	_camada("menu_chao")
	_folha_galo = _textura("menu_galo")
	if _folha_galo != null:
		galo = PecasUI.imagem(self, null, _posicao("menu_galo"), _vetor("menu_galo", "quadro"))
		galo.name = "Galo"
	_mostrar_quadro()
	passar(0.0)


func _process(delta: float) -> void:
	passar(delta)


## Avança a animação. Público para o teste.
func passar(delta: float) -> void:
	_tempo += delta
	if nuvens.size() == 2:
		var xs: Array[float] = x_das_nuvens(_tempo, _posicao("menu_nuvens").x, _largura_nuvens)
		nuvens[0].position.x = xs[0]
		nuvens[1].position.x = xs[1]
	if raios != null:
		var onda: float = (sin(_tempo * TAU / PULSO_RAIOS_SEGUNDOS) + 1.0) / 2.0
		raios.modulate.a = lerpf(RAIOS_ALFA_MIN, 1.0, onda)
	_voar(delta)
	_animar_galo(delta)


func cantar() -> void:
	if galo == null or clipe == CLIPE_CANTO:
		return
	clipe = CLIPE_CANTO
	quadro = 0
	_mostrar_quadro()


func _animar_galo(delta: float) -> void:
	if galo == null:
		return
	if clipe == CLIPE_PARADO:
		_resta_canto -= delta
		if _resta_canto <= 0.0:
			_resta_canto = INTERVALO_CANTO
			cantar()
			return
	_resta_quadro -= delta
	if _resta_quadro > 0.0:
		return
	var total: int = quadros_do_clipe(_pecas.get("menu_galo.png", {}), clipe).size()
	quadro += 1
	if quadro >= total:
		quadro = 0
		clipe = CLIPE_PARADO
	_mostrar_quadro()


func _mostrar_quadro() -> void:
	if galo == null:
		return
	var quadros: Array[Dictionary] = quadros_do_clipe(_pecas.get("menu_galo.png", {}), clipe)
	if quadros.is_empty():
		return
	var atual: Dictionary = quadros[mini(quadro, quadros.size() - 1)]
	var lado: Vector2 = _vetor("menu_galo", "quadro")
	galo.texture = RecorteFolha.recorte(_folha_galo, Rect2(lado.x * float(atual["indice"]), 0.0, lado.x, lado.y))
	_resta_quadro = float(atual["segundos"])


func _voar(delta: float) -> void:
	if passarinho == null:
		return
	_x_passarinho += VELOCIDADE_PASSARINHO * delta
	if _x_passarinho > TRAVESSIA - PecasUI.SOBRA_DO_CENARIO:
		_x_passarinho = -PecasUI.SOBRA_DO_CENARIO - 40.0
		_volta += 1
	# Altura por travessia, sem sorteio: o menu abre sempre igual (smoke e print comparam)
	var altura: float = lerpf(FAIXA_DO_PASSARINHO.x, FAIXA_DO_PASSARINHO.y, fposmod(float(_volta) * 0.37, 1.0))
	var lado: Vector2 = _vetor("menu_passarinho", "quadro")
	var bate: int = int(_tempo / 0.18) % 2
	passarinho.texture = RecorteFolha.recorte(_folha_passarinho, Rect2(lado.x * float(bate), 0.0, lado.x, lado.y))
	passarinho.position = Vector2(roundf(_x_passarinho), roundf(altura + sin(_tempo * 3.0) * 2.0))


func _camada(nome: String) -> TextureRect:
	var textura: Texture2D = _textura(nome)
	if textura == null:
		return null
	var no: TextureRect = PecasUI.imagem(self, textura, _posicao(nome))
	no.name = nome.capitalize().replace(" ", "")
	return no


func _textura(nome: String) -> Texture2D:
	var caminho: String = "res://assets/menus_fundo/%s.png" % nome
	if not ResourceLoader.exists(caminho):
		return null
	return load(caminho) as Texture2D


func _posicao(nome: String) -> Vector2:
	return _vetor(nome, "posicao")


func _vetor(nome: String, chave: String) -> Vector2:
	var peca: Dictionary = _pecas.get(nome + ".png", {})
	var par: Variant = peca.get(chave)
	if typeof(par) != TYPE_ARRAY or (par as Array).size() < 2:
		return Vector2.ZERO
	return Vector2(float((par as Array)[0]), float((par as Array)[1]))
