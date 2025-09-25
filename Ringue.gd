extends Node2D

class_name Ringue

# Controlador principal das lutas
# Gerencia o tempo, apostas, condições de vitória e interface da luta

# Referências de nós da cena
onready var jogador: Jogador = $Jogador
onready var inimigo: Inimigo = $Inimigo
onready var label_tempo: Label = $Tempo
onready var aposta = $Apostas
onready var timer_aposta: Timer = $TimerAposta
onready var timer_terminou: Timer = $TimerTerminou
onready var label_fim: Label = $Fim
onready var pessoas = $Pessoas
onready var timer_empate: Timer = $Timer

# Configurações de tempo e estado da luta
const TEMPO_LUTA: int = 60
const TEMPO_FINALIZACAO: float = 1.5

var tempo: int = TEMPO_LUTA
var terminou: bool = false
var resultado_luta

# Estatísticas da luta para determinar apostas
var ataques_recebidos_jogador: int = 0
var ataques_recebidos_inimigo: int = 0

# Flag para distinguir tipos de luta
var is_rei_dos_galos: bool = false

# Inicializa o ringue e configura a interface baseada no tipo de luta
func _ready() -> void:
	# Configura interface para luta Rei dos Galos
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.REI_DOS_GALOS:
		is_rei_dos_galos = true
		pessoas.visible = false
		aposta.visible = false
		label_tempo.visible = false
	
	# Inicializa estado da luta
	label_fim.visible = false
	label_tempo.text = ("%02d" % tempo)
	
	# Inicializa jogador e inimigo
	jogador.inicia(self)
	inimigo.inicia(self)

# Callback quando alguém sai dos limites do ringue
# @param area: área que saiu do ringue
func _on_saiu_do_ringue(area: Area2D) -> void:
	var proprietario = area.get_parent()
	
	if proprietario in [jogador, inimigo]:
		finaliza_luta_por_ringue(proprietario)

# Finaliza a luta quando alguém sai do ringue
# @param quem_saiu: referência para quem saiu do ringue
func finaliza_luta_por_ringue(quem_saiu: Node) -> void:
	terminou = true
	para_timers()
	
	# Para o movimento de ambos os lutadores
	inimigo.set_terminou(terminou)
	jogador.set_terminou(terminou)
	
	# Define o resultado baseado em quem saiu
	if quem_saiu == jogador:
		resultado_luta = Global.resultado.PERDEU
	else:
		resultado_luta = Global.resultado.GANHOU
	
	# Mostra resultado e agenda transição
	label_fim.visible = true
	timer_terminou.start(TEMPO_FINALIZACAO)

# Para todos os timers ativos da luta
func para_timers() -> void:
	timer_aposta.stop()
	timer_empate.stop()

# Retorna a referência do inimigo
# @return: instância do inimigo
func get_inimigo() -> Inimigo:
	return inimigo

# Retorna a referência do jogador
# @return: instância do jogador
func get_jogador() -> Jogador:
	return jogador

# Callback quando inimigo sai da área de controle
# @param area: área que saiu da zona de controle
func _on_saiu_limite_ia(area: Area2D) -> void:
	if area.get_parent() == inimigo:
		inimigo.set_dentro_area_controle(false)

# Callback quando inimigo entra na área de controle
# @param area: área que entrou na zona de controle
func _on_entrou_limite_ia(area: Area2D) -> void:
	if area.get_parent() == inimigo:
		inimigo.set_dentro_area_controle(true)

# Callback do timer principal - atualiza tempo da luta
func _on_timeout() -> void:
	if terminou or is_rei_dos_galos:
		return
	
	tempo -= 1
	label_tempo.text = ("%02d" % tempo)
	
	# Verifica se o tempo acabou
	if tempo <= 0:
		finaliza_luta_por_tempo()

# Finaliza a luta por tempo esgotado (empate)
func finaliza_luta_por_tempo() -> void:
	terminou = true
	para_timers()
	
	# Para o movimento de ambos os lutadores
	inimigo.set_terminou(terminou)
	jogador.set_terminou(terminou)
	
	resultado_luta = Global.resultado.EMPATE
	label_fim.visible = true
	timer_terminou.start(TEMPO_FINALIZACAO)

# Callback quando jogador recebe ataque (para estatísticas)
func _on_Jogador_recebeu_ataque() -> void:
	ataques_recebidos_jogador += 1

# Callback quando inimigo recebe ataque (para estatísticas)
func _on_Inimigo_recebeu_ataque() -> void:
	ataques_recebidos_inimigo += 1

# Callback do timer de apostas - simula apostas da plateia
func _on_TimerAposta_timeout() -> void:
	if terminou or is_rei_dos_galos:
		return
	
	# Varia o tempo entre apostas
	timer_aposta.wait_time = rand_range(1.5, 3.5)
	
	# Determina em quem apostar baseado no desempenho
	var valor_aposta: float = rand_range(2, 20)
	
	if ataques_recebidos_jogador > ataques_recebidos_inimigo:
		# Jogador está perdendo, maior chance de apostar no inimigo
		if randi() % 3 > 0:
			aposta.adiciona_aposta_galo(valor_aposta)
		else:
			aposta.adiciona_aposta_adv(valor_aposta)
	else:
		# Inimigo está perdendo, maior chance de apostar no jogador
		if randi() % 3 > 0:
			aposta.adiciona_aposta_adv(valor_aposta)
		else:
			aposta.adiciona_aposta_galo(valor_aposta)

# Callback quando termina o tempo de finalização - vai para tela de resultados
func _on_TimerTerminou_timeout() -> void:
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.RINHA:
		# Luta normal - passa dados das apostas
		Global.set_dados_luta(resultado_luta, aposta.get_total_aposta())
		get_tree().change_scene("res://menus/LutaConcluida.tscn")
	else:
		# Campeonato Rei dos Galos
		processar_resultado_campeonato()

# Processa o resultado no modo Rei dos Galos
func processar_resultado_campeonato() -> void:
	if resultado_luta == Global.resultado.PERDEU:
		# Perdeu - fim do campeonato
		Global.set_dados_luta(resultado_luta, 0)
		get_tree().change_scene("res://menus/LutaConcluida.tscn")
	else:
		# Ganhou - verifica se é o último campeão
		if Global.get_campeao() == Global.TOTAL_CAMPEOES - 1:
			Global.set_dados_luta(Global.resultado.REI_DOS_GALOS, 0)
			get_tree().change_scene("res://menus/LutaConcluida.tscn")
		else:
			# Ainda há campeões para enfrentar
			get_tree().change_scene("res://menus/ReiDosGalos.tscn")
