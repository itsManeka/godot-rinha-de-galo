class_name FiguraTorcida
extends Sprite2D

## Figura da plateia (torcedor ou mestre): um Sprite2D que troca o `region_rect` pelo quadro do clipe atual da folha
## (JSON da esteira, de mesmo nome que a textura). Clipe em laco, ou uma vez e volta ao `idle`. Com `Lutador.sem_visual`
## o no nao anda (fica no quadro atual): o custo por frame some nos testes headless.

const CLIPE_PARADO: String = "idle"
const MS_POR_SEGUNDO: float = 1000.0
## Defasagem do `idle` por indice: torcedores vizinhos nao batem o passo juntos.
const FASE_MS: float = 137.0

var folha: FolhaAnimada = FolhaAnimada.new()
## Direcao sem espelho (`s`, `se`, `e`, `ne`, `n`); o espelho fica no `flip_h`.
var direcao: String = ""
var clipe: String = ""
var em_laco: bool = true
var _ms: float = 0.0
var _quadros: Array[Dictionary] = []
var _indice: int = -1


## Liga a folha `caminho_json`. `direcao_pedida` vazia = a direcao do quadro que a cena ja mostra (`region_rect`);
## uma direcao espelhada (`w`, `sw`, `nw`) liga o `flip_h`. `fase` (indice da figura) desloca o `idle`.
func configurar(caminho_json: String, direcao_pedida: String, fase: int) -> void:
	folha = FolhaAnimada.carregar(caminho_json)
	var dir: String = direcao_pedida
	if dir == "":
		dir = folha.direcao_do_rect(region_rect)
	elif folha.espelhada(dir):
		flip_h = true
	direcao = folha.direcao_base(dir) if dir != "" else "s"
	set_process(not Lutador.sem_visual)
	tocar(CLIPE_PARADO, true, float(maxi(fase, 0)) * FASE_MS)


## Troca o clipe: `em_laco` repete; senao toca uma vez. `ms_inicial` adianta o relogio (defasagem do `idle`).
func tocar(nome: String, em_laco_novo: bool, ms_inicial: float = 0.0) -> void:
	clipe = nome
	em_laco = em_laco_novo
	_quadros = folha.quadros(nome, direcao)
	_ms = ms_inicial
	_indice = -1
	_mostrar(FolhaAnimada.quadro_em(_quadros, _ms, em_laco))


func _process(delta: float) -> void:
	if Lutador.sem_visual:
		return
	avancar(delta * MS_POR_SEGUNDO)


## Avanca `ms` no clipe atual. Publico para o teste conduzir o tempo.
func avancar(ms: float) -> void:
	_ms += ms
	_mostrar(FolhaAnimada.quadro_em(_quadros, _ms, em_laco))


## Reage a um golpe que acertou: a figura escolhida toca `cheer` uma vez e volta ao `idle`; as outras seguem.
func reagir_golpe(comemora: bool) -> void:
	if comemora:
		tocar(Torcida.CLIPE_COMEMORA, false)


## Fim da luta: o clipe fica em laco ate a troca de cena.
func reagir_fim(nome: String) -> void:
	tocar(nome, true)


func _mostrar(indice: int) -> void:
	if indice < 0:
		# Clipe de uma vez acabou (ou nao existe na folha): volta ao parado, que em laco nunca acaba
		if clipe != CLIPE_PARADO:
			tocar(CLIPE_PARADO, true)
		return
	if indice == _indice:
		return
	_indice = indice
	region_rect = _quadros[indice]["rect"] as Rect2
