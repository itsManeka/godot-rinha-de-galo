extends GutTest

# Catalogo de racas (GaloManager + dados/galos/*.tres). A tabela abaixo e copia literal do antigo GaloManager.tscn
# (git show 485b693:dados/GaloManager.tscn), independente dos .tres que sao o SUT.

const PASTA_GALOS := "res://dados/galos/"
const SORTEIOS := 500

const RACAS: Dictionary = {
	"Rhode Island Red": {
		"sprite": "res://assets/galos/galo_rhode_island_red.png", "tamanho": 0.8, "velocidade": 80, "forca": 90, "resistencia": 20,
		"especial": false,
		"descricao": "Embora geralmente dóceis, os galos Rhode Island Red podem ser bastante agressivos ou ariscos. A maioria dos galos também irá atacar estranhos (humanos ou animais) se se sentir ameaçado ou não reconhecer o intruso.",
	},
	"Índio Gigante": {
		"sprite": "res://assets/galos/galo_indio.png", "tamanho": 1.3, "velocidade": 72, "forca": 148, "resistencia": 35,
		"especial": false,
		"descricao": "Galo Índio Gigante, também conhecido como Índio Gigante, é uma raça de galináceos domésticos desenvolvida no Brasil. Dentro do gênero Gallus, este galináceo é o de maior tamanho e está entre os de maior peso que existem no mundo.",
	},
	"Shamo": {
		"sprite": "res://assets/galos/galo_shamo.png", "tamanho": 1.1, "velocidade": 75, "forca": 69, "resistencia": 25,
		"especial": false,
		"descricao": "Shamo ou Ko-Shamo é uma raça de galinha do Japão que se originou na Tailândia. São muito musculosos com plumagem pegajosa e curta, e olhar agressivo e cruel.",
	},
	"Brahma": {
		"sprite": "res://assets/galos/galo_brahma.png", "tamanho": 0.9, "velocidade": 80, "forca": 100, "resistencia": 44,
		"especial": false,
		"descricao": "Brahma é uma raça de galinha asiática[1], que tem origem na região de Bramaputra na Índia. O tamanho e a força do Brahma, sugerem que a raça tem algum parentesco com a ave selvagem 'asiatic elusive'.",
	},
	"Asil": {
		"sprite": "res://assets/galos/galo_asyl.png", "tamanho": 1.0, "velocidade": 80, "forca": 94, "resistencia": 25,
		"especial": false,
		"descricao": "Asil é uma raça de galinhas originária da Índia, descendente do malaio. É uma das raças capacitadas para formar galos de combate.",
	},
	"Plymouth Rock": {
		"sprite": "res://assets/galos/galo_plymouth_rock.png", "tamanho": 0.7, "velocidade": 85, "forca": 118, "resistencia": 33,
		"especial": false,
		"descricao": "A Plymouth Rock é uma raça de galinha originária dos Estados Unidos. A Plymouth Rock é uma ave de duplo propósito, resistente ao frio, sendo assim ideal para o pequeno proprietário de exploração avícola ou para o criador de quintal.",
	},
	"American Game": {
		"sprite": "res://assets/galos/galo_american_game.png", "tamanho": 0.8, "velocidade": 84, "forca": 111, "resistencia": 26,
		"especial": false,
		"descricao": "The American Game é uma raça americana de aves de caça, galinhas criadas especificamente para brigas de galos.",
	},
	"HellGalo": {
		"sprite": "res://assets/galos/hell_galo.png", "tamanho": 1.6, "velocidade": 60, "forca": 150, "resistencia": 40,
		"especial": true,
		"descricao": "Nascido nas profundezas do Inferno, HellGalo é um enorme ser de aspecto diabólico, filho de um demônio com uma galinha.\nHellGalo possui uma manopla acoplada a sua mão, feita do que aparenta ser pedra sólida. Seu mais sinistro propósito é o de servir como chave para libertar o Ogdru Cocó, os Sete Galos do Caos.",
	},
	"e-Galo": {
		"sprite": "res://assets/galos/e_galo.png", "tamanho": 0.8, "velocidade": 80, "forca": 120, "resistencia": 30,
		"especial": true,
		"descricao": "Os e-Galos são comumente conhecidos pelo seu visual chamativo, com cores fortes e escuras, seja nas roupas ou nos acessórios. Geralmente, essas aves possuem cabelos coloridos, muitas vezes pintados em duas cores ou mais, com degradês.\nCostuma-se lucrar muito com esse tipo de ave através do pack do galinho.",
	},
	"Galo-sem-cabeça": {
		"sprite": "res://assets/galos/galo_sem_cabeca.png", "tamanho": 1.3, "velocidade": 80, "forca": 130, "resistencia": 45,
		"especial": true,
		"descricao": "Assombração do folclore tipico das rinhas de galo. Um galo que perdeu injustamente a luta volta como um Galo-sem-cabeça.\nExtremente difícil de ser domado, normalmente um rinheiro fracassa diversas vezes até conseguir.",
	},
	"Galo 16 Bits": {
		"sprite": "res://assets/galos/galo_16bits.png", "tamanho": 0.8, "velocidade": 64, "forca": 96, "resistencia": 32,
		"especial": true,
		"descricao": "Um bug em uma ROM do NES transportou esse galo de maneira improvável para esse jogo. Não se sabe muito sobre ele.",
	},
	"Galo 3D": {
		"sprite": "res://assets/galos/galo_3d.png", "tamanho": 1.0, "velocidade": 85, "forca": 160, "resistencia": 45,
		"especial": true,
		"descricao": "Um galo digno dos grandes modeladores 3D.\nExtremamente forte por ultrapassar as dimensões desse jogo.\nNão se sabe muita informação sobre esse galo.",
	},
	# Racas novas do roteiro (M1). Sem "sprite": o galo nao tem sprite 2D legado (`_confere_raca` exige sprite nulo).
	"Índio Combatente": {
		"tamanho": 1.0, "velocidade": 82, "forca": 100, "resistencia": 28, "especial": false,
		"descricao": "O galo índio de terreiro: raça, improviso e uma teimosia que não cabe no ovo. Bica canela de quem gosta.",
	},
	"Canela-Preta": {
		"tamanho": 0.9, "velocidade": 74, "forca": 60, "resistencia": 28, "especial": false,
		"descricao": "Caipira do Piauí, de canela e dedo pretos. Rústica, ligeira e acostumada com sol de rachar.",
	},
	"Leghorn": {
		"tamanho": 0.8, "velocidade": 95, "forca": 70, "resistencia": 15, "especial": false,
		"descricao": "Branca, elétrica e de crista caída. Trabalha em linha de produção e luta do mesmo jeito: sem parar.",
	},
	"Polonesa": {
		"tamanho": 0.85, "velocidade": 88, "forca": 76, "resistencia": 18, "especial": false,
		"descricao": "O topete cobre os olhos. Ela não vê para onde vai, e o rival também não.",
	},
	"Silkie": {
		"tamanho": 0.75, "velocidade": 83, "forca": 108, "resistencia": 36, "especial": false,
		"descricao": "Pelúcia por fora, pele preta por baixo. Apanha como quem recebe cafuné.",
	},
	"Frizzle": {
		"tamanho": 0.85, "velocidade": 78, "forca": 79, "resistencia": 22, "especial": false,
		"descricao": "Pena enrolada para fora. Ninguém sabe para que lado ele vai, nem ele.",
	},
	"Peloco": {
		"tamanho": 0.95, "velocidade": 74, "forca": 77, "resistencia": 22, "especial": false,
		"descricao": "Baiano invocado, de pena rala e arrepiada. Cada pancada só piora o humor.",
	},
	"Modern Game": {
		"tamanho": 1.0, "velocidade": 82, "forca": 60, "resistencia": 17, "especial": false,
		"descricao": "Perna e pescoço de pernilongo. Desfila antes de brigar, e o alcance impressiona mais que o peso.",
	},
	"Serama": {
		"tamanho": 0.65, "velocidade": 86, "forca": 90, "resistencia": 22, "especial": false,
		"descricao": "Cabe numa mão e se acha do tamanho de um boi. Peito estufado desde o ovo.",
	},
	"Cochin": {
		"tamanho": 1.1, "velocidade": 70, "forca": 112, "resistencia": 31, "especial": false,
		"descricao": "Uma bola de pena do tamanho de um pufe. Por dentro, quase só vento e muita pontaria.",
	},
	"Sultan": {
		"tamanho": 0.85, "velocidade": 80, "forca": 114, "resistencia": 42, "especial": false,
		"descricao": "Topete, barba e pé de pluma, tudo branco. Edição limitada, segundo ele mesmo.",
	},
	"Sussex": {
		"tamanho": 1.05, "velocidade": 78, "forca": 98, "resistencia": 29, "especial": false,
		"descricao": "Branco de colar preto, observa tudo da cerca. Só se anima quando a festa vai mal.",
	},
	"Old English Game": {
		"tamanho": 0.8, "velocidade": 88, "forca": 79, "resistencia": 20, "especial": false,
		"descricao": "Fidalgo de pavio curto e cauda larga. Cumprimenta com a bicada.",
	},
	"Galo Esquisito": {
		"tamanho": 0.7, "velocidade": 90, "forca": 85, "resistencia": 30, "especial": true,
		"descricao": "Sir Bigodes. Bico de papelão, crista de luva e ficha no Sindicato. Não repare no rabo.",
	},
	"Fantasma Prateado": {
		"tamanho": 1.0, "velocidade": 80, "forca": 120, "resistencia": 35, "especial": true,
		"descricao": "O Prata. Campeão antes de você nascer e depois de ele morrer. Nunca voltou ao ovo: ficou.",
	},
	"Raposa": {
		"tamanho": 0.9, "velocidade": 92, "forca": 85, "resistencia": 20, "especial": true,
		"descricao": "Ladra de ovo. Não tem crista, tem orelha em pé. O Fiscal disse que serve.",
	},
	"Gambá": {
		"tamanho": 0.9, "velocidade": 70, "forca": 90, "resistencia": 40, "especial": true,
		"descricao": "Ladrão de ovo. Aguenta pancada, finge desmaio e deixa o cheiro de lembrança.",
	},
	# Adversario raro da luta de rua (fora do plantel).
	"O Ganso": {
		"tamanho": 1.2, "velocidade": 76, "forca": 118, "resistencia": 42, "especial": true,
		"descricao": "Sebastopol de cachos brancos e crista de papelão. Jura que é Galo, e ninguém teve coragem de contar.",
	},
	# Racas da Estrada Velha (M4), sem sprite 2D legado.
	"Gigante Negro de Jersey": {
		"tamanho": 1.25, "velocidade": 72, "forca": 136, "resistencia": 40, "especial": false,
		"descricao": "Um bloco preto que anda. Quem encosta nele descobre que também ficou mais lento.",
	},
	"Barbuda": {
		"tamanho": 0.95, "velocidade": 80, "forca": 103, "resistencia": 28, "especial": false,
		"descricao": "Baiana de barba farta. Olha, coça o queixo e já sabe que golpe vem.",
	},
	"Sumatra": {
		"tamanho": 0.9, "velocidade": 85, "forca": 68, "resistencia": 18, "especial": false,
		"descricao": "Preto esverdeado e de cauda comprida. Salta e fica no ar um pouco a mais.",
	},
	"Onagadori": {
		"tamanho": 0.85, "velocidade": 83, "forca": 100, "resistencia": 30, "especial": false,
		"descricao": "A cauda mede metros. Quem pisa nela escorrega, e ele faz questão.",
	},
	"Ayam Cemani": {
		"tamanho": 0.9, "velocidade": 81, "forca": 72, "resistencia": 20, "especial": false,
		"descricao": "Pena, crista, bico e perna: tudo preto. De noite, só se vê o que ele deixa.",
	},
	# Racas da Baixada do Metal (M5), sem sprite 2D legado.
	"Sweater": {
		"tamanho": 0.85, "velocidade": 86, "forca": 80, "resistencia": 22, "especial": false,
		"descricao": "Uniforme de suéter vermelho do American Game. Pressiona sem parar e jura que é a camisa que dá sorte.",
	},
	"Hatch": {
		"tamanho": 1.0, "velocidade": 74, "forca": 113, "resistencia": 35, "especial": false,
		"descricao": "Verde de perna grossa. Carrega o amplificador e depois carrega o golpe.",
	},
	"Kelso": {
		"tamanho": 0.9, "velocidade": 88, "forca": 96, "resistencia": 25, "especial": false,
		"descricao": "Dourado de faixa na cabeça. Lê o jogo inteiro antes de decidir, e decide rápido.",
	},
	"Albany": {
		"tamanho": 0.85, "velocidade": 83, "forca": 74, "resistencia": 20, "especial": false,
		"descricao": "Penas de colcha de retalhos. Nem ele sabe que parente apareceu hoje.",
	},
	"Roundhead": {
		"tamanho": 1.0, "velocidade": 78, "forca": 76, "resistencia": 22, "especial": false,
		"descricao": "Cabeça redonda enorme. Dura, também: apanha, pisca e já voltou.",
	},
	"Malaio": {
		"tamanho": 1.2, "velocidade": 75, "forca": 88, "resistencia": 26, "especial": false,
		"descricao": "Altíssimo, de pescoço comprido. Come na mesa sem precisar de cadeira.",
	},
	"Orpington": {
		"tamanho": 1.15, "velocidade": 72, "forca": 96, "resistencia": 30, "especial": false,
		"descricao": "Redondo, dourado e sem pressa nenhuma. Galo de feira da Dona Neide: já ouviu de tudo e nada o abala.",
	},
	"New Hampshire": {
		"tamanho": 0.9, "velocidade": 90, "forca": 80, "resistencia": 20, "especial": false,
		"descricao": "Laranja-dourado com cara de filhote. Cresce depressa e faz a plateia assinar qualquer coisa por ele.",
	},
	"Australorp": {
		"tamanho": 1.15, "velocidade": 84, "forca": 108, "resistencia": 38, "especial": false,
		"descricao": "Preto de brilho verde e fôlego de sobra. Botou 364 ovos em 365 dias e pede o dia que faltou.",
	},
	"Wyandotte": {
		"tamanho": 1.0, "velocidade": 80, "forca": 94, "resistencia": 28, "especial": false,
		"descricao": "Pena rendada e crista rosa. Quando parece que acabou, ela ainda não acabou.",
	},
	"Marans": {
		"tamanho": 1.15, "velocidade": 86, "forca": 110, "resistencia": 40, "especial": false,
		"descricao": "Escuro salpicado, calmo e pesado. O ovo sai cor de chocolate e o humor, de quem acabou de comer um.",
	},
	# Racas do cofre (ninhal do pos-jogo), sem sprite 2D legado.
	"Caneludo do Catolé": {
		"tamanho": 1.1, "velocidade": 78, "forca": 100, "resistencia": 30, "especial": false,
		"descricao": "Pernas de pau, vermelho e preto, vindo do Catolé. Atravessa o ringue em três passadas e ainda reclama da distância.",
	},
	"Cornish": {
		"tamanho": 1.15, "velocidade": 74, "forca": 83, "resistencia": 25, "especial": false,
		"descricao": "Peito largo e perna curta. Fez teste para frango de padaria, passou em tudo e escolheu o ringue.",
	},
	"Bankiva": {
		"tamanho": 0.75, "velocidade": 92, "forca": 76, "resistencia": 18, "especial": false,
		"descricao": "Vermelho-dourado, de cauda verde. O avô selvagem de todas as galinhas, e não deixa ninguém esquecer.",
	},
	"Phoenix": {
		"tamanho": 0.85, "velocidade": 80, "forca": 56, "resistencia": 15, "especial": false,
		"descricao": "Cauda longa cor de fogo. Já renasceu das cinzas, da panela e de uma rifa.",
	},
	"Sebright": {
		"tamanho": 0.65, "velocidade": 88, "forca": 84, "resistencia": 22, "especial": false,
		"descricao": "Miniatura de pena rendada. Foi citado por Darwin e não fala de outra coisa.",
	},
	"Araucana": {
		"tamanho": 0.9, "velocidade": 82, "forca": 92, "resistencia": 28, "especial": false,
		"descricao": "Tufos nas orelhas, sem cauda e ovo azul. Cada luta começa com uma surpresa, inclusive para ela.",
	},
	"Ameraucana": {
		"tamanho": 1.0, "velocidade": 80, "forca": 80, "resistencia": 23, "especial": false,
		"descricao": "Barba, cauda e ovo azul. Prima marrenta da Araucana: igual em tudo, só que melhor, segundo ela.",
	},
}

var _galos_dados: Array[Galo] = []


func before_each() -> void:
	_galos_dados = Dados.galos.duplicate()


func after_each() -> void:
	Dados.galos.clear()
	Dados.galos.append_array(_galos_dados)


func _confere_raca(nome_raca: String) -> void:
	var esperado: Dictionary = RACAS[nome_raca]
	var galo: Galo = GaloManager.get_galo_por_raca(nome_raca)
	assert_not_null(galo, "%s existe no catalogo" % nome_raca)
	if galo == null:
		return
	assert_eq(galo.get_raca(), nome_raca, "%s: raca" % nome_raca)
	assert_eq(galo.get_tamanho(), esperado["tamanho"], "%s: tamanho" % nome_raca)
	assert_eq(galo.get_velocidade_maxima(), esperado["velocidade"], "%s: velocidade" % nome_raca)
	assert_eq(galo.get_forca(), esperado["forca"], "%s: forca" % nome_raca)
	assert_eq(galo.get_resistencia(), esperado["resistencia"], "%s: resistencia" % nome_raca)
	assert_eq(galo.is_especial(), esperado["especial"], "%s: especial" % nome_raca)
	assert_eq(galo.get_descricao(), esperado["descricao"], "%s: descricao" % nome_raca)
	if esperado.has("sprite"):
		assert_not_null(galo.get_sprite(), "%s: sprite carregado" % nome_raca)
		if galo.get_sprite() != null:
			assert_eq(galo.get_sprite().resource_path, esperado["sprite"], "%s: caminho do sprite" % nome_raca)
	else:
		assert_null(galo.get_sprite(), "%s: sem sprite 2D legado (raca nova do M1)" % nome_raca)


func _contagem_por_raca(sortear: Callable) -> Dictionary:
	var vistas: Dictionary = {}
	for i: int in SORTEIOS:
		var galo: Galo = sortear.call() as Galo
		if galo == null:
			vistas["<null>"] = int(vistas.get("<null>", 0)) + 1
			continue
		vistas[galo.get_raca()] = int(vistas.get(galo.get_raca(), 0)) + 1
	return vistas


func test_C47_rhode_island_red() -> void:
	_confere_raca("Rhode Island Red")


func test_C48_indio_gigante() -> void:
	_confere_raca("Índio Gigante")


func test_C49_shamo() -> void:
	_confere_raca("Shamo")


func test_C50_brahma() -> void:
	_confere_raca("Brahma")


func test_C51_asil() -> void:
	_confere_raca("Asil")


func test_C52_plymouth_rock() -> void:
	_confere_raca("Plymouth Rock")


func test_C53_american_game() -> void:
	_confere_raca("American Game")


func test_C54_hell_galo() -> void:
	_confere_raca("HellGalo")


func test_C55_e_galo() -> void:
	_confere_raca("e-Galo")


func test_C56_galo_sem_cabeca() -> void:
	_confere_raca("Galo-sem-cabeça")


func test_C57_galo_16_bits() -> void:
	_confere_raca("Galo 16 Bits")


func test_C58_galo_3d() -> void:
	_confere_raca("Galo 3D")


func test_C59_contagem_dos_tres_do_disco_igual_ao_catalogo_com_11_normais_e_9_especiais() -> void:
	var arquivos: PackedStringArray = DirAccess.get_files_at(PASTA_GALOS)
	var tres: Array[String] = []
	for arquivo: String in arquivos:
		if arquivo.ends_with(".tres"):
			tres.append(PASTA_GALOS + arquivo)
	assert_eq(tres.size(), 54, "54 .tres em dados/galos/")
	assert_eq(GaloManager.catalogo.size(), 54, "catalogo tem 54 entradas")
	var no_catalogo: Array[String] = []
	var normais: int = 0
	var especiais: int = 0
	for modelo: Galo in GaloManager.catalogo:
		no_catalogo.append(modelo.resource_path)
		if modelo.is_especial():
			especiais += 1
		else:
			normais += 1
	for caminho: String in tres:
		assert_true(no_catalogo.has(caminho), "%s esta no array de preload" % caminho)
	assert_eq(normais, 43, "43 normais")
	assert_eq(especiais, 11, "11 especiais (5 fora do plantel: Raposa, Gambá, Fantasma Prateado, Gato da Sorte, O Ganso)")


func test_C60_sorteio_normal_nunca_devolve_especial_e_cobre_as_11_normais() -> void:
	var vistas: Dictionary = _contagem_por_raca(GaloManager.get_galo_aleatorio_normal)
	assert_false(vistas.has("<null>"), "sorteio normal nunca devolve null")
	var normais: int = 0
	for nome_raca: String in vistas.keys():
		var esperado: Dictionary = RACAS.get(nome_raca, {"especial": true})
		assert_false(esperado["especial"], "sorteio normal nao devolveu especial: %s" % nome_raca)
		normais += 1
	assert_eq(normais, 36, "as 36 racas normais de antes do final aparecem (as 7 do ninhal ficam fora da rua)")


func test_C60b_depois_do_final_as_racas_do_ninhal_entram_no_sorteio() -> void:
	var antes: Dictionary = Dados.posjogo.duplicate()
	Dados.posjogo = {PosJogo.HISTORIA: true}
	var vistas: Dictionary = {}
	for i: int in SORTEIOS * 2:
		vistas[GaloManager.get_galo_aleatorio_normal().get_raca()] = true
	Dados.posjogo = antes
	assert_eq(vistas.size(), 43)


func test_C61_sorteio_especial_nunca_devolve_normal_e_cobre_as_6_sorteaveis() -> void:
	var vistas: Dictionary = _contagem_por_raca(GaloManager.get_galo_aleatorio_especial)
	assert_false(vistas.has("<null>"), "sorteio especial nunca devolve null")
	var especiais: int = 0
	for nome_raca: String in vistas.keys():
		var esperado: Dictionary = RACAS.get(nome_raca, {"especial": false})
		assert_true(esperado["especial"], "sorteio especial nao devolveu normal: %s" % nome_raca)
		assert_false(nome_raca in ["Raposa", "Gambá", "Fantasma Prateado"], "fora do plantel nunca e sorteada: %s" % nome_raca)
		especiais += 1
	assert_eq(especiais, 6, "as 6 racas especiais sorteaveis aparecem")


func test_C62_sortear_lista_vazia_devolve_null_e_um_elemento_devolve_ele() -> void:
	var vazia: Array[Galo] = []
	assert_null(GaloManager._sortear(vazia), "lista vazia devolve null")
	var unico: Galo = Galo.new()
	unico.raca = "Unico"
	var lista: Array[Galo] = [unico]
	var sorteado: Galo = GaloManager._sortear(lista)
	assert_not_null(sorteado, "lista de 1 devolve galo")
	if sorteado != null:
		assert_eq(sorteado.get_raca(), "Unico", "devolve o unico elemento (copia)")


func test_C63_raca_inexistente_ou_vazia_devolve_null() -> void:
	assert_null(GaloManager.get_galo_por_raca("Raca Que Nao Existe"), "raca inexistente")
	assert_null(GaloManager.get_galo_por_raca(""), "raca vazia")


func test_C64_racao_em_copia_nao_altera_o_catalogo_nem_outra_copia() -> void:
	var copia: Galo = GaloManager.get_galo_por_raca("Rhode Island Red")
	var outra: Galo = GaloManager.get_galo_por_raca("Rhode Island Red")
	copia.aplica_racao()
	assert_eq(copia.get_forca(), 99, "copia: forca 90 -> 99")
	assert_eq(copia.get_velocidade_maxima(), 88, "copia: velocidade 80 -> 88")
	assert_eq(copia.get_resistencia(), 22, "copia: resistencia 20 -> 22")
	var nova: Galo = GaloManager.get_galo_por_raca("Rhode Island Red")
	assert_eq(nova.get_forca(), 90, "catalogo: forca intacta")
	assert_eq(nova.get_velocidade_maxima(), 80, "catalogo: velocidade intacta")
	assert_eq(nova.get_resistencia(), 20, "catalogo: resistencia intacta")
	assert_eq(outra.get_forca(), 90, "outra copia: forca intacta")
	assert_eq(outra.get_velocidade_maxima(), 80, "outra copia: velocidade intacta")
	assert_eq(outra.get_resistencia(), 20, "outra copia: resistencia intacta")


func test_C65_racao_no_galo_de_dados_nao_altera_o_catalogo() -> void:
	var galos: Array[Galo] = Dados.get_galos()
	assert_gt(galos.size(), 0, "Dados tem galo")
	var galo: Galo = galos[0]
	var nome_raca: String = galo.get_raca()
	var forca_antes: int = galo.get_forca()
	galo.aplica_racao()
	assert_gt(galo.get_forca(), forca_antes, "galo do jogador recebeu a racao")
	var modelo: Galo = GaloManager.get_galo_por_raca(nome_raca)
	var esperado: Dictionary = RACAS[nome_raca]
	assert_eq(modelo.get_forca(), esperado["forca"], "catalogo: forca original")
	assert_eq(modelo.get_velocidade_maxima(), esperado["velocidade"], "catalogo: velocidade original")
	assert_eq(modelo.get_resistencia(), esperado["resistencia"], "catalogo: resistencia original")


func test_C66_cada_chamada_devolve_instancia_distinta() -> void:
	var a: Galo = GaloManager.get_galo_por_raca("Shamo")
	var b: Galo = GaloManager.get_galo_por_raca("Shamo")
	assert_ne(a, b, "get_galo_por_raca devolve instancias distintas")
	for modelo: Galo in GaloManager.catalogo:
		assert_ne(a, modelo, "copia nao e o modelo do catalogo")
	var n1: Galo = GaloManager.get_galo_aleatorio_normal()
	var n2: Galo = GaloManager.get_galo_aleatorio_normal()
	assert_ne(n1, n2, "sorteios seguidos devolvem instancias distintas")
	for modelo: Galo in GaloManager.catalogo:
		assert_ne(n1, modelo, "sorteio nao devolve o modelo do catalogo")


func test_C67_sorteios_e_duplicacoes_nao_vazam_nos_orfaos() -> void:
	var antes: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	for i: int in 1000:
		var galo: Galo = GaloManager.get_galo_aleatorio()
		galo.duplicate()
		GaloManager.get_galo_aleatorio_normal()
		GaloManager.get_galo_aleatorio_especial()
	var depois: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	assert_eq(depois, antes, "contagem de nos orfaos igual antes e depois")
