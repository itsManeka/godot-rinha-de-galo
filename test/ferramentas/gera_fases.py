# -*- coding: utf-8 -*-
import sys, os
R = sys.argv[1]
erros = []
def q(s): return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'
def confere(falas, onde):
    for f in falas:
        if f.startswith('@fundo:') or f.startswith('@ficha:'): continue
        c = f.find(': ')
        if 0 < c <= 24 and f[:c] == f[:c].upper():
            texto = f[c+2:]
        else:
            texto = f
            if c > 24 and f[:c] == f[:c].upper(): erros.append('%s: nome longo: %s' % (onde, f))
        if len(texto) > 80: erros.append('%s: %d caracteres: %s' % (onde, len(texto), f))
def psa(falas): return 'PackedStringArray(' + ', '.join(q(f) for f in falas) + ')'

def luta(i, d):
    confere(d.get('antes', []), d['id']); confere(d.get('depois', []), d['id'])
    if len(d.get('dica', '')) > 100: erros.append('dica longa ' + d['id'])
    l = ['[sub_resource type="Resource" id="luta_%d"]' % i, 'script = ExtResource("2_luta")',
         'id = ' + q(d['id']), 'adversario = ' + q(d['adv']), 'raca = ' + q(d['raca']), 'nivel_ia = %d' % d['ia'],
         'cache = %.1f' % d['cache'], 'fama = %d' % d['fama'], 'chefe = %s' % ('true' if d.get('chefe') else 'false')]
    if d.get('tutorial'): l.append('tutorial = true')
    if d.get('curto'): l.append('nome_curto = ' + q(d['curto']))
    l.append('premio_raca = ""')
    l.append('dica = ' + q(d.get('dica', '')))
    for k in ('segue_na_derrota', 'criatura', 'rival_com_dom', 'rival_com_canto'):
        if d.get(k): l.append('%s = true' % k)
    for k in ('truque', 'galo_obrigatorio', 'premio_ovo'):
        if d.get(k): l.append('%s = %s' % (k, q(d[k])))
    if d.get('finta'): l.append('finta_a_cada = %.1f' % d['finta'])
    l.append('falas_antes = ' + psa(d.get('antes', [])))
    l.append('falas_depois = ' + psa(d.get('depois', [])))
    if d.get('prorrogacao'):
        confere(d['prorrogacao'], d['id'])
        l.append('falas_prorrogacao = ' + psa(d['prorrogacao']))
    return '\n'.join(l) + '\n'

def fase(arq, d):
    for k in ('introducao', 'enc_vitoria', 'enc_derrota', 'apos_oferta', 'apos_creditos'): confere(d.get(k, []), d['id'] + '.' + k)
    s = '[gd_resource type="Resource" script_class="BairroDef" load_steps=%d format=3]\n\n' % (len(d['lutas']) + 3)
    s += '[ext_resource type="Script" path="res://dados/campanha/BairroDef.gd" id="1_bairro"]\n'
    s += '[ext_resource type="Script" path="res://dados/campanha/LutaDef.gd" id="2_luta"]\n\n'
    for i, l in enumerate(d['lutas']): s += luta(i, l) + '\n'
    s += '[resource]\nscript = ExtResource("1_bairro")\n'
    s += 'id = %s\nnome = %s\ndescricao = %s\nfundo = %s\n' % (q(d['id']), q(d['nome']), q(d['descricao']), q(d['fundo']))
    s += 'lutas = Array[ExtResource("2_luta")]([%s])\n' % ', '.join('SubResource("luta_%d")' % i for i in range(len(d['lutas'])))
    s += 'introducao = %s\n' % psa(d.get('introducao', []))
    s += 'encerramento_vitoria = %s\n' % psa(d.get('enc_vitoria', []))
    s += 'encerramento_derrota = %s\n' % psa(d.get('enc_derrota', []))
    if d.get('fundo_encerramento'): s += 'fundo_encerramento = %s\n' % q(d['fundo_encerramento'])
    if d.get('em_sequencia'): s += 'em_sequencia = true\n'
    if d.get('em_producao'): s += 'em_producao = true\n'
    if d.get('ringue'): s += 'ringue = %s\n' % q(d['ringue'])
    if d.get('regra'): s += 'regra_ringue = %s\n' % q(d['regra'])
    if d.get('abre'): s += 'abre = %s\n' % psa(d['abre'])
    if d.get('oferta'): s += 'oferta_tigrinho = %s\n' % psa(d['oferta'])
    if d.get('apos_oferta'): s += 'falas_apos_oferta = %s\n' % psa(d['apos_oferta'])
    if d.get('unico_botao'): s += 'unico_botao = %s\n' % q(d['unico_botao'])
    if d.get('creditos'): s += 'creditos = true\n'
    if d.get('apos_creditos'): s += 'falas_apos_creditos = %s\n' % psa(d['apos_creditos'])
    open(os.path.join(R, 'dados/campanha/bairros', arq), 'w', encoding='utf-8', newline='\n').write(s)

GALDINO = 'FISCAL GALDINO'
fase('beco.tres', dict(id='beco', nome='Beco do Papelão', fundo='beco', em_sequencia=True, ringue='giz',
    descricao='O seu canto do beco. Tem dono, e o dono tem Galo também.',
    lutas=[dict(id='beco_tiao', adv='Tião Marmita', raca='Rhode Island Red', ia=1, cache=10, fama=1, tutorial=True,
        dica='Chegue perto e bata: sair do risco perde. Rival tonto voa mais longe.',
        antes=['TIÃO MARMITA: Esta é a Quentinha. Galinha, sim. E nunca perdeu um almoço.'],
        depois=['TIÃO MARMITA: Perdi. Mas perdi alimentado, que é outra coisa.',
                'TIÃO MARMITA: Tem torneio aqui no beco. A Copa Papelão. É de graça e paga em dinheiro.',
                'TIÃO MARMITA: Eu fico no seu canto. Todo campeão tem alguém que segura a marmita.'])],
    enc_vitoria=['@fundo:abertura_titulo', 'Um Galo, três moedas e uma cidade inteira para reconquistar.']))

fase('sarjeta.tres', dict(id='sarjeta', nome='A Sarjeta', fundo='beco', em_sequencia=True, ringue='giz',
    descricao='A Copa Papelão: cinco lutas no risco de giz e, no fim, o Rei.',
    introducao=['TIÃO MARMITA: São cinco lutas. Quem passar pelas cinco enfrenta o Rei.',
                'TIÃO MARMITA: Rei mesmo. Tem coroa. É de papelão, mas ninguém aqui tem melhor.',
                GALDINO + ': Inscrição gratuita. Nome do Galo e número da ficha. Não tem ficha? Faço uma.'],
    lutas=[
      dict(id='sarjeta_latinha', adv='Zé Latinha', raca='Plymouth Rock', ia=2, cache=10, fama=1,
        dica='Bicada e distância: bata e saia do alcance antes do troco.',
        antes=['ZÉ LATINHA: Sou do ramo do alumínio. Meu Galo amassa igual.'],
        depois=['ZÉ LATINHA: Amassou o meu. Vou reciclar a estratégia.']),
      dict(id='sarjeta_jornal', adv='Professor Jornal', raca='Leghorn', ia=2, cache=12, fama=1,
        dica='Segure o ataque e solte perto: o golpe carregado empurra muito. Errar deixa aberto.',
        antes=['PROFESSOR JORNAL: Li no jornal que você perde. É de ontem, mas vale.'],
        depois=['PROFESSOR JORNAL: Aguardo a edição de amanhã para comentar.']),
      dict(id='sarjeta_sombrinha', adv='Madame Sombrinha', raca='Polonesa', ia=2, cache=14, fama=1,
        dica='Esquive quando ela armar o golpe e revide. Tudo gasta fôlego: não aperte à toa.',
        antes=['MADAME SOMBRINHA: Só vendo guarda-chuva em dia de sol. Chama-se visão.'],
        depois=['MADAME SOMBRINHA: Hoje choveu. No meu Galo.']),
      dict(id='sarjeta_flanelinha', adv='Flanelinha Supremo', raca='Brahma', ia=2, cache=16, fama=2,
        dica='Galo pesado não voa com bicada. Deixe ele tonto e leve até a borda no golpe carregado.',
        antes=['FLANELINHA SUPREMO: Essa vaga é minha. O ringue também. São dez reais.'],
        depois=['FLANELINHA SUPREMO: Pode deixar que eu olho o seu Galo. De longe.']),
      dict(id='sarjeta_estatua', adv='Estátua Viva', raca='Asil', ia=3, cache=18, fama=2,
        dica='Ele espera você errar. Guarde o fôlego e só ataque quando o golpe dele passar.',
        antes=['Ele não se mexe. O Galo dele também não. Faz doze minutos.'],
        depois=['ESTÁTUA VIVA: Eu pisquei. Foi isso. Eu pisquei.']),
      dict(id='sarjeta_rei', adv='Rei dos Mendigos', raca='Galo Esquisito', ia=2, cache=40, fama=4, chefe=True,
        truque='fantasia', premio_ovo='chefe:Galo Esquisito',
        dica='Chefe. Ele corre em volta. Guarde o golpe carregado: é ele que arranca a fantasia.',
        antes=['TIÃO MARMITA: Todos de pé para Sua Majestade Papelão Primeiro!',
               'Ninguém estava sentado. Todos fazem que se levantam assim mesmo.',
               'REI DOS MENDIGOS: Súdito novo. Vejo que traz um Galo. Eu trago a realeza.',
               'REI DOS MENDIGOS: Apresento Sir Bigodes. Galo de linhagem. Não repare no rabo.',
               GALDINO + ': Tem bico? De papelão. Tem crista? De luva. Tem ficha? Tem. É Galo.',
               'GALO: CÓ?!'],
        depois=['A fantasia cai. Sir Bigodes é um rato. Todo mundo já sabia.',
                'REI DOS MENDIGOS: Um rei sabe perder. Eu, por exemplo, perdi tudo. Com elegância.',
                'REI DOS MENDIGOS: O prêmio é seu. E um decreto: o beco é sua casa, não o seu lugar.',
                'REI DOS MENDIGOS: Vá. É uma ordem real. Só volte para visitar.',
                'REI DOS MENDIGOS: E leve este ovo de Sir Bigodes. Sim, é uma batata pintada. Choca.']),
    ],
    enc_vitoria=['DONA LENORA: Você. O do Galo que bica canela.',
                 'DONA LENORA: Tenho uma granja. Raposa e gambá levam meus ovos toda noite.',
                 'DONA LENORA: Procuro um lutador que tome conta. Você serve. Mal, mas serve.',
                 'DONA LENORA: Engraçado. Esse Galo olha para você como quem já te conhece.',
                 'O Galo não sai do beco sem o caixote. Você carrega.']))

FINAL = ['O Galo põe o caixote no meio do terreiro. Sobe. Canta.', 'Pela primeira vez em muito tempo, você tem endereço.']
fase('granja_lenora.tres', dict(id='granja_lenora', nome='A Granja da Dona Lenora', fundo='granja_noite',
    em_sequencia=True, ringue='terreiro', regra='mato', abre=['granja', 'mapa', 'chocadeira'],
    descricao='A Noite dos Ladrões: cinco bichos do mato, uma surpresa, e a granja de prêmio.',
    introducao=['Você chega numa granja vazia. O mato está mais alto que o Galo.',
                'DONA LENORA: Já foi a melhor granja de Canto Alto. Hoje é a mais assaltada.',
                'DONA LENORA: Aguenta a noite. São cinco ladrões e uma surpresa.',
                'DONA LENORA: Quem aguentar fica com a granja. Eu já não tenho joelho para isso.',
                'A moita se abre. Sai um homem de prancheta.',
                GALDINO + ': Luta é luta. Vou precisar registrar os ladrões.'],
    lutas=[
      dict(id='granja_catinga', adv='Gambá Catinga', raca='Gambá', ia=2, cache=12, fama=2, criatura=True,
        dica='Ele aguenta muito. Não gaste o fôlego: bata, respire e use o mato da borda.',
        antes=[GALDINO + ": Tem bico? Tem focinho. Anoto 'bico comprido'."],
        depois=['Ele vai embora. O cheiro fica.']),
      dict(id='granja_ligeira', adv='Raposa Ligeira', raca='Raposa', ia=2, cache=14, fama=2, criatura=True,
        dica='Ela foge. Não corra atrás: feche o caminho e empurre para o mato.',
        antes=[GALDINO + ': Crista não tem. Tem orelha em pé. Serve.'],
        depois=['Ela larga o ovo. Leva um pé de milho por despeito.']),
      dict(id='granja_fingido', adv='Gambá Fingido', raca='Gambá', ia=3, cache=16, fama=2, criatura=True, finta=4.0,
        dica='Ele finge que está tonto. Olhe a porcentagem, não a cara dele.',
        antes=[GALDINO + ": Morreu? Fingiu. Anoto 'ator'."],
        depois=['Ele levanta, agradece a plateia e sai.']),
      dict(id='granja_matreira', adv='Raposa Matreira', raca='Raposa', ia=2, cache=18, fama=3, criatura=True,
        dica='Ela arma o golpe forte e espera. Esquive só quando ela soltar.',
        antes=[GALDINO + ': Esta assinou a ficha. Com a pata. Letra bonita.'],
        depois=['Ela devolve a caneta do Fiscal. Estava com ela.']),
      dict(id='granja_raposao', adv='Raposão', raca='Raposa', ia=2, cache=20, fama=3, criatura=True,
        dica='O chefe do bando. Tudo junto: esquive, puna e termine no golpe carregado.',
        antes=[GALDINO + ': Este veio com advogado. É outro gambá.'],
        depois=['O bando recua. Por hoje.']),
      dict(id='granja_lenora', adv='Dona Lenora', raca='Fantasma Prateado', ia=3, cache=50, fama=6, chefe=True,
        truque='fantasma', premio_ovo='misterioso', segue_na_derrota=True,
        dica='Chefe. O Prata só é sólido quando brilha para atacar. Esquive e bata nessa hora.',
        antes=['DONA LENORA: Bicho ladrão você espanta. Quero ver espantar o que não se espanta.',
               'DONA LENORA: Este é o Prata. Foi campeão antes de você nascer. E depois de ele morrer.',
               GALDINO + ': Tem bico? Minha mão atravessou. Tem ficha? De 1974. É Galo.',
               'DONA LENORA: Eu fui a primeira Rainha dos Galos. Ele nunca voltou ao ovo. Ficou.',
               'DONA LENORA: O seu aprende rápido demais para um Galo de primeira viagem.',
               'DONA LENORA: É isso que eu quero ver se você tem. Vem.']),
    ],
    enc_vitoria=['DONA LENORA: Você é um grande lutador. Não vou repetir.',
                 'DONA LENORA: Todo mundo merece uma segunda chance. A granja velha é sua, para recomeçar.',
                 'DONA LENORA: Tem tesouro enterrado nesse mato. Galo de faro bom acha.',
                 'DONA LENORA: E leve este ovo. Não sei o que tem dentro. Ele também não.'] + FINAL,
    enc_derrota=['DONA LENORA: Você ainda precisa treinar muito.',
                 'DONA LENORA: Mas olhou o Galo antes de olhar o placar. Isso não se ensina.',
                 'DONA LENORA: Todo mundo merece uma segunda chance. A granja velha é sua, para recomeçar.',
                 'DONA LENORA: Tem tesouro enterrado nesse mato. Galo de faro bom acha.',
                 'DONA LENORA: O ovo misterioso fica comigo. Venha buscar quando ganhar do Prata.'] + FINAL))

fase('vila_pintinho.tres', dict(id='vila_pintinho', nome='Vila Pintinho', fundo='vila',
    descricao='Quintais, boteco, feira e fliperama. A Liga de Bairro do Sindicato começa aqui.',
    introducao=['DONA NEIDE: Então você é o do beco. Aqui a fofoca chega antes da pessoa.',
                'DONA NEIDE: Quer lutar na Vila? Tem que ter ficha no Sindicato. Sem ficha, é só briga.',
                'O bueiro se abre. Sai um homem de prancheta.',
                GALDINO + ': Classe Delta. Número 13. Estava vago. Faz pouco tempo. Não pergunte.',
                '@ficha:delta',
                'GALO: ...',
                'Na porta do fliperama, alguém de jaqueta nova bate um recorde sem olhar a tela.',
                'RUAN BICUDO: Um Zero com ficha. Que bonitinho.',
                'RUAN BICUDO: Eu sou Ruan Bicudo. Este é o Xogum. Decora, porque vai cair na prova.',
                'RUAN BICUDO: Não, eu não luto com você. Lutar com Zero dá azar.'],
    lutas=[
      dict(id='vila_seu_ze', adv='Seu Zé do Boteco', raca='Plymouth Rock', ia=2, cache=30, fama=2,
        dica='Aquecimento no ringue oficial, com placar. Saiu do risco, perdeu.',
        antes=['SEU ZÉ: Meu Galo nunca saiu desse risco. Nem para ciscar.'],
        depois=['SEU ZÉ: Vou botar na sua conta. Quer dizer, na minha.']),
      dict(id='vila_tonhao', adv='Tonhão do Gás', raca='Brahma', ia=2, cache=35, fama=3,
        dica='Galo pesado: segure o ataque e solte perto. O golpe carregado empurra muito.',
        antes=['TONHÃO: Ele é igual botijão: pesado e ninguém tira do lugar.'],
        depois=['TONHÃO: Tá. Mas o gás você continua comprando comigo.']),
      dict(id='vila_zuleide', adv='Vó Zuleide do Crochê', curto='Vó Zuleide', raca='Silkie', ia=2, cache=40, fama=3,
        dica='Fofo engana: resistente e paciente. O primeiro golpe quase não conta. Insista.',
        antes=['VÓ ZULEIDE: Fiz um casaquinho para ele. Luta melhor agasalhado.'],
        depois=['VÓ ZULEIDE: Vou fazer um para o seu. Qual é o número da canela?']),
      dict(id='vila_juninho', adv='Juninho do Lava-Rápido', curto='Juninho', raca='Frizzle', ia=2, cache=45, fama=3,
        dica='Ele não para. Não corra atrás: espere chegar perto, esquive e bata.',
        antes=['JUNINHO: Meu Galo sai daqui brilhando. O seu sai voando.'],
        depois=['JUNINHO: Deu perda total. O seguro não cobre Galo.']),
      dict(id='vila_kelly', adv='Kelly da Feira', raca='American Game', ia=3, cache=50, fama=4,
        dica='Ela contra-ataca: bata e saia. Não aperte à toa. É a mais forte da Vila.',
        antes=['KELLY: Pisca que ele já te deu três.'],
        depois=['KELLY: Ele é rápido. Você foi mais. Odiei.']),
      dict(id='vila_wendel', adv='Wendel', raca='Galo 16 Bits', ia=5, cache=50, fama=6, chefe=True,
        truque='continue', premio_ovo='chefe:Galo 16 Bits',
        dica='Ele repete: avança, bica, bica, recua, carrega. E volta uma vez: vença duas.',
        antes=['WENDEL: Vinte anos de fliperama. Nunca perdi uma ficha.',
               'WENDEL: Regra da casa: eu tenho um continue. Você não. A vida é assim.',
               'WENDEL: Insert coin, novato.'],
        depois=['WENDEL: GAME OVER... para mim?',
                'WENDEL: Vem cá. O meu Galo saiu de dentro de uma máquina. Voltou assim, em 16 cores.',
                'WENDEL: Não foi desta aqui. Foi de uma pior. Não espalha.',
                'WENDEL: Toma. Um ovo dele. Não me pergunte como um Galo de cartucho bota ovo.']),
    ],
    enc_vitoria=[GALDINO + ': Vitória registrada. Classe Gama. O Centrão já pode saber o seu nome.',
                 'Seu celular velho vibra. Você nem sabia que ele ainda ligava.'],
    oferta=['PARABÉNS PELA VITÓRIA, CAMPEÃO! QUE TAL DOBRAR ESSE PRÊMIO?', 'O Galo dá uma bicada na tela. A oferta some.']))

# Fase 4. Fundo `centrao` e ringue `praca`; sem o arquivo, o jogo cai nos provisórios (`Campanha.FUNDO_PROVISORIO` e
# `ArteRingue`). Níveis de IA medidos com `mede_campanha.gd`.
FECHO = ['@fundo:granja_noite',
         'Na granja, o Galo dorme em cima do caixote. De costas para você.',
         'DONA LENORA: Conexão não se conserta com desculpa. Se refaz.',
         'DONA LENORA: Pegue a Estrada Velha. Procure o coveiro. Ele guarda o que os outros esquecem.',
         'TIGRINHO: SENTIMOS SUA FALTA! SEU ANTIGO GALO TAMBÉM.',
         'Dessa vez o Galo não bica o celular. Só vira a cara.']
fase('centrao.tres', dict(id='centrao', nome='Centrão', fundo='centrao', ringue='praca', regra='torcida',
    descricao='Camelódromo, praça e telão. A torcida pesa, e tudo é filmado por alguém.',
    introducao=['TIÃO MARMITA: Olha o tamanho da plateia. Tem mais celular que gente.',
                'DONA NEIDE: Cuidado com o Centrão. Aqui todo mundo é patrocinado. Adivinha por quem.',
                'Da praça se vê a Torre da Fortuna, dourada. O Galo não tira o olho dela.',
                'RUAN BICUDO: Zero! Chegou na Gama. Olha a minha jaqueta nova. Lê a marca.',
                'A jaqueta tem um tigrinho bordado.',
                'RUAN BICUDO: Eles pagam tudo. Eu só preciso continuar ganhando. Moleza.'],
    lutas=[
      dict(id='centrao_camelo', adv='Camelô Legítimo', raca='Modern Game', ia=1, cache=60, fama=4,
        rival_com_canto=True,
        dica='Ganhe a torcida com golpe forte: quem ela apoia recupera o fôlego mais rápido.',
        antes=['CAMELÔ LEGÍTIMO: Galo original, importado. A etiqueta é que veio torta.'],
        depois=['CAMELÔ LEGÍTIMO: Tem garantia de sete dias. Venceu ontem.']),
      dict(id='centrao_mototaxi', adv='Mototáxi Jato', raca='Leghorn', ia=2, cache=65, fama=4,
        rival_com_canto=True,
        dica='Ele corre pela borda. Segure o centro e espere ele vir.',
        antes=['MOTOTÁXI JATO: Te levo até a derrota em cinco minutos. Capacete?'],
        depois=['MOTOTÁXI JATO: Vou ter que cobrar a corrida de volta.']),
      dict(id='centrao_coach', adv='Coach Vencedor', raca='Serama', ia=3, cache=70, fama=4,
        rival_com_canto=True,
        dica='Galo minúsculo e confiante: alvo pequeno. Não subestime.',
        antes=['COACH VENCEDOR: Tamanho é mentalidade. Meu Galo se sente enorme.'],
        depois=['COACH VENCEDOR: Eu não perdi. Eu aprendi em público.']),
      dict(id='centrao_pasteleiro', adv='Pasteleiro Vento', raca='Cochin', ia=2, cache=80, fama=5,
        rival_com_canto=True,
        dica='Galo enorme que é só pena: empurra fácil, mas bate forte.',
        antes=['PASTELEIRO VENTO: Olha o tamanho! É grande assim por dentro também.'],
        depois=['PASTELEIRO VENTO: Era pastel de vento. Sempre foi.']),
      dict(id='centrao_cosplayer', adv='Cosplayer Mirela', curto='Mirela', raca='Sultan', ia=2, cache=90, fama=5,
        rival_com_canto=True,
        dica='Ela muda de estilo no meio da luta. Observe antes de atacar.',
        antes=['COSPLAYER MIRELA: Ele não é um Galo. Ele está de Galo. É diferente.'],
        depois=['COSPLAYER MIRELA: Vou ter que refazer a fantasia inteira.']),
      dict(id='centrao_viniboy', adv='Viniboy', raca='e-Galo', ia=3, cache=100, fama=8, chefe=True,
        truque='lag', premio_ovo='chefe:e-Galo', galo_obrigatorio='Índio Combatente', rival_com_canto=True,
        dica='Chefe. A torcida é dele: cada golpe forte seu vira um pedaço. O chiado avisa o lag.',
        antes=['VINIBOY: Fala, galera! Hoje tem react de surra! Deixa o like!',
               'VINIBOY: Este é o e-Galo. Ele não mora num poleiro. Mora na nuvem.',
               'VINIBOY: Oferecimento: tigrinho. Aposta que... não, eles mandaram eu não falar isso.',
               GALDINO + ': Tem bico? Tem, mas carrega devagar. Tem ficha? Em PDF. É Galo.'],
        depois=['VINIBOY: Perdi ao vivo. Chat, não corta. Não corta!',
                'O telão pisca. A transmissão não é mais dele.',
                'TIGRINHO: OLÁ, CANTO ALTO! VOCÊS CONHECEM O NOVO CAMPEÃO?',
                'TIGRINHO: NÓS CONHECEMOS! CLIENTE ANTIGO. SALDO ZERO. UM GALO PENHORADO.',
                'A praça inteira fica quieta.',
                'O Galo olha o telão. Depois olha você.',
                'RUAN BICUDO: Então é isso. Você já teve um parceiro. E apostou ele.',
                'RUAN BICUDO: Eu não lutava com você porque dava azar. Agora eu faço questão.']),
      dict(id='centrao_ruan', adv='Ruan Bicudo', raca='Shamo', ia=4, cache=100, fama=6,
        galo_obrigatorio='Índio Combatente', rival_com_dom=True, rival_com_canto=True, segue_na_derrota=True,
        dica='O Galo não responde ao Canto: a Conexão está rachada. A história segue nos dois casos.',
        antes=['RUAN BICUDO: Vem, Zero. Xogum, mostra para ele o que é parceiro.'],
        depois=['RUAN BICUDO: Ganhou. E daí? Ele continua sem olhar para você.']),
    ],
    enc_vitoria=list(FECHO),
    enc_derrota=['RUAN BICUDO: Eu avisei que Zero dava azar. Não sabia que era para o Galo.'] + FECHO))

# Fase 5. Regra `escuro`: só o lampião ilumina o meio do ringue. Wilk repara a Conexão rachada (`Campanha`).
fase('estrada_velha.tres', dict(id='estrada_velha', nome='Estrada Velha', fundo='estrada', ringue='encruzilhada',
    regra='escuro', fundo_encerramento='cemiterio',
    descricao='Estrada de terra, encruzilhada e cemitério. Só o lampião ilumina o ringue.',
    introducao=['Você, o Galo e o caixote. O Galo vai na frente. Não olha para trás.',
                'TIÃO MARMITA: Eu vou junto. Alguém tem que falar, já que vocês dois não se falam.',
                'A porteira range sozinha. Sai um homem de prancheta de trás dela.',
                GALDINO + ': Mesmo de noite, mesmo no mato: um minuto, ou até sair do risco.'],
    lutas=[
      dict(id='estrada_caminhoneiro', adv='Caminhoneiro Insone', curto='Caminhoneiro', raca='Gigante Negro de Jersey',
        ia=1, cache=120, fama=6, rival_com_canto=True, rival_com_dom=True,
        dica='No escuro a tontura só aparece na luz. Conte os golpes que você acertou.',
        antes=['CAMINHONEIRO INSONE: Três dias sem dormir. Meu Galo dorme por mim.'],
        depois=['CAMINHONEIRO INSONE: Agora eu durmo. Obrigado. Boa noite.']),
      dict(id='estrada_zica', adv='Benzedeira Dona Zica', curto='Dona Zica', raca='Barbuda',
        ia=2, cache=130, fama=6, rival_com_canto=True, rival_com_dom=True,
        dica='Fôlego curto perde a luta: cada bicada e cada esquiva custam. Respire antes de atacar.',
        antes=['DONA ZICA: Benzo Galo, mau-olhado e boleto. Boleto é mais caro.'],
        depois=['DONA ZICA: Seu Galo não tem mau-olhado. Tem mágoa. É pior.']),
      dict(id='estrada_violeiro', adv='Violeiro do Pacto', curto='Violeiro', raca='Sumatra',
        ia=2, cache=145, fama=7, rival_com_canto=True, rival_com_dom=True,
        dica='Golpe carregado no escuro: a barra amarela embaixo dele avisa. Esquive quando encher.',
        antes=['VIOLEIRO DO PACTO: Fiz um pacto na encruzilhada para tocar assim.'],
        depois=['VIOLEIRO DO PACTO: Mentira. Foi aula de sábado. Não conta para ninguém.']),
      dict(id='estrada_noiva', adv='Noiva da Curva', raca='Onagadori',
        ia=2, cache=160, fama=7, rival_com_canto=True, rival_com_dom=True,
        dica='A cauda alcança longe e quem leva escorrega. Entre, bata e não fique parado na frente.',
        antes=['NOIVA DA CURVA: Faz trinta anos que eu espero aqui nesta curva.'],
        depois=['NOIVA DA CURVA: O ônibus. Eu espero o ônibus. Ele não passa.']),
      dict(id='estrada_vigia', adv='Vigia Noturno', raca='Ayam Cemani',
        ia=2, cache=175, fama=8, rival_com_canto=True, rival_com_dom=True,
        dica='Ele some depois de esquivar. Não gaste o golpe no vazio: espere ele aparecer.',
        antes=['VIGIA NOTURNO: Meu Galo é todo preto. Nem eu sei onde ele está.'],
        depois=['VIGIA NOTURNO: Achou? Então me mostra. Faz uma semana que procuro.']),
      dict(id='estrada_wilk', adv='Wilk', raca='Galo-sem-cabeça', ia=2, cache=200, fama=12, chefe=True,
        truque='sem_cabeca', premio_ovo='chefe:Galo-sem-cabeça', galo_obrigatorio='Índio Combatente',
        rival_com_canto=True, rival_com_dom=True,
        dica='Chefe. Sem cabeça não há tontura para ler: leia o empurrão e a distância da borda.',
        antes=['@fundo:cemiterio',
               'WILK: Boa noite. Eu sou o Wilk. Cuido do que os outros esquecem.',
               'WILK: Esse aí do lado... não sei se é meu. Apareceu. Não reclama. Ficou.',
               'WILK: Dizem que o mestre dele perdeu a cabeça no jogo. O Galo levou ao pé da letra.',
               GALDINO + ': Tem bico? Não tem. Tem crista? Não tem. Tem ficha? Tem. É Galo. Infelizmente.',
               'WILK: Quer saber para onde vai um Galo penhorado? Primeiro me mostra que merece saber.']),
    ],
    enc_vitoria=['WILK: Merece. Senta aí. Em cima do túmulo não, que tem gente.',
                 'WILK: Galo não morre nem fica abandonado. Cortou a Conexão, volta ao ovo. Esquece.',
                 'WILK: Os ovos de quem deve ao tigrinho vão para a Torre. Um caminhão passa toda noite.',
                 'WILK: Os que caem do caminhão eu guardo aqui. Meu ninhal.',
                 'WILK: O do seu antigo Galo tinha que estar aqui. Ou lá. Procurei nos dois. Não está.',
                 'WILK: Engraçado, né?',
                 'Você tira do bolso as três moedas e o botão. Põe no chão, na frente do Galo.',
                 'É tudo o que você tem. Ele sabe.',
                 'O Galo olha as moedas. Olha o botão. Olha você.',
                 'Ele dá uma bicada na sua canela. De leve.',
                 'Pela primeira vez, não dói.',
                 '@ficha:vinculo',
                 'TIÃO MARMITA: Eu não estou chorando. É o tempero.',
                 GALDINO + ': Classe Beta. Na granja agora cabe puxadinho no terceiro nível.',
                 '@ficha:beta',
                 'WILK: O ninhal fica aberto. Escolha um ovo sem dono. Eu cobro a palha.']))

# Fase 6. Regra `amplificadores`: o som dá um tranco que empurra os dois para fora; o Maneka usa o truque `notas`.
# Os cinco da banda são os uniformes do American Game (`04-galos.md`).
RACAS_DA_BAIXADA = {
    'fa': 'Sweater', 'roadie': 'Hatch', 'baterista': 'Kelso', 'baixista': 'Albany', 'vocalista': 'Roundhead',
    'maneka': 'HellGalo',
}
MANEKA = 'MANEKA'
fase('baixada_metal.tres', dict(id='baixada_metal', nome='Baixada do Metal', fundo='baixada', ringue='palco',
    regra='amplificadores', fundo_encerramento='estudio',
    descricao='Garagens, bar de rock e estúdio de ensaio. O Festival Crista de Ferro.',
    introducao=['TIÃO MARMITA: Aqui o silêncio é proibido por lei municipal.',
                'RUAN BICUDO: Zero. Eu soube que o Galo te perdoou. Parabéns. Sério.',
                'RUAN BICUDO: Eu estou ótimo. Só preciso ganhar o Desafio. Eles adiantaram umas parcelas.',
                'A jaqueta dele está mais nova. A olheira, também.'],
    lutas=[
      dict(id='baixada_fa', adv='Fã da Primeira Fila', curto='Fã', raca=RACAS_DA_BAIXADA['fa'],
        ia=2, cache=150, fama=7, rival_com_canto=True, rival_com_dom=True,
        dica='O chão avisa o tranco. Saia da borda antes dele: perto do risco, o som te joga fora.',
        antes=['FÃ DA PRIMEIRA FILA: Eu vi todos os shows. Ensaio também conta.'],
        depois=['FÃ DA PRIMEIRA FILA: Isso foi melhor que o show. Não conta para eles.']),
      dict(id='baixada_roadie', adv='Roadie Carregador', curto='Roadie', raca=RACAS_DA_BAIXADA['roadie'],
        ia=2, cache=160, fama=7, rival_com_canto=True, rival_com_dom=True,
        dica='Galo pesado: deixe ele perto do risco e espere o tranco fazer o resto.',
        antes=['ROADIE CARREGADOR: Eu carrego o amplificador sozinho. O Galo ajuda.'],
        depois=['ROADIE CARREGADOR: Carregar derrota é novidade. Pesa mais.']),
      dict(id='baixada_baterista', adv='Baterista Duzentos', curto='Baterista', raca=RACAS_DA_BAIXADA['baterista'],
        ia=4, cache=170, fama=8, rival_com_canto=True, rival_com_dom=True,
        dica='Sequência rápida: esquive para quebrar o ritmo e revide quando ele parar.',
        antes=['BATERISTA DUZENTOS: Duzentas batidas por minuto. O Galo acompanha.'],
        depois=['BATERISTA DUZENTOS: Perdi o tempo. Pela primeira vez na vida.']),
      dict(id='baixada_baixista', adv='O Baixista', raca=RACAS_DA_BAIXADA['baixista'],
        ia=3, cache=185, fama=8, rival_com_canto=True, rival_com_dom=True,
        dica='Ele some depois de esquivar. Fique no meio e espere ele reaparecer para bater.',
        antes=['O BAIXISTA: Oi. Eu sou o baixista. Não, da banda. Desta banda.'],
        depois=['O BAIXISTA: Tudo bem. Ninguém viu mesmo.']),
      dict(id='baixada_vocalista', adv='Vocalista Gritão', curto='Vocalista', raca=RACAS_DA_BAIXADA['vocalista'],
        ia=5, cache=200, fama=9, rival_com_canto=True, rival_com_dom=True,
        dica='Galo alto, de alcance. Esquive para o lado, entre e bata de perto.',
        antes=['VOCALISTA GRITÃO: EU SÓ FALO ASSIM. É A MINHA VOZ NORMAL.'],
        depois=['VOCALISTA GRITÃO: perdi.']),
      dict(id='baixada_maneka', adv='Maneka', raca=RACAS_DA_BAIXADA['maneka'], ia=5, cache=200, fama=14, chefe=True,
        truque='notas', premio_ovo='chefe:HellGalo', rival_com_canto=True, rival_com_dom=True,
        dica='Chefe. As notas de atualização mudam a regra por uns segundos. Leia a faixa e adapte.',
        antes=['@fundo:estudio',
               MANEKA + ': Você chegou. Eu ia arrumar o estúdio, mas deu um erro. Em mim.',
               MANEKA + ': Este é o HellGalo. Era para ser "Hello Galo". O texto não coube.',
               MANEKA + ': A luta está em desenvolvimento. Pode mudar sem aviso. Com aviso, quer dizer.',
               GALDINO + ': Tem bico? Tem. Tem crista? Em chamas. Tem ficha? Versão beta. É Galo.'],
        depois=[]),
    ],
    enc_vitoria=[MANEKA + ': Perdi. Isso não é bug. Isso está funcionando como deveria.',
                 'Ele puxa o capuz para trás. Você conhece esse capuz.',
                 MANEKA + ': Fui eu que te dei o ovo.',
                 MANEKA + ': Eu programei o tigrinho. Era um freela. Pagaram em exposição.',
                 MANEKA + ': Assinei um contrato. Não posso desligar aquilo. Não posso nem falar mal.',
                 MANEKA + ': Mas o Cofre dos Ovos tem uma falha. A de número 13. Nunca corrigi. Nem vou.',
                 MANEKA + ': Às vezes sai um ovo por ela. Eu levo para alguém que merece outra chance.',
                 MANEKA + ': Eles querem a granja da Lenora. E o Prata: o único Galo que nunca penhoraram.',
                 MANEKA + ': O tigrinho tem ficha no Sindicato. Número 22. Registrado como Galo. Não ria.',
                 MANEKA + ': Quem tem ficha pode ser desafiado. Mas só um Alpha desafia outro registro Alpha.',
                 MANEKA + ': Ganhe o Desafio Alpha Zero. Depois a gente derruba a casa pelas regras dela.',
                 'GALO: CÓ.',
                 MANEKA + ': Ele concorda. Ou está com fome. Nunca programei a diferença.'],
    oferta=['ÚLTIMA CHANCE DE BÔNUS! SEU LIMITE FOI AUMENTADO SEM VOCÊ PEDIR!',
            'O Galo bica o celular com tanta força que a tela racha.']))

# Fase 7. Regra `torneio`: o cansaço passa de uma luta para a outra (`Cansaco`) e a plataforma acende uma lâmpada por
# vitória. Truques: `manjado` (Tião), `fantasia` (Rei 2.0), `mascarado`, `turbo` (Ruan) e `quina` (Laerte, melhor de três).
LAERTE = 'LAERTE'
fase('arena_alpha_zero.tres', dict(id='arena_alpha_zero', nome='Arena Alpha Zero', fundo='arena', ringue='arena',
    regra='torneio', fundo_encerramento='arena',
    descricao='O Desafio Alpha Zero: cinco lutas e a final. O cansaço passa de uma luta para a outra.',
    introducao=['@fundo:arena',
                GALDINO + ': Desafio Alpha Zero! Em cinquenta anos, nenhum Zero chegou ao fim!',
                GALDINO + ': Estatística, não desânimo.',
                'TIÃO MARMITA: Eu me inscrevi. A Quentinha insistiu. A gente se vê na primeira luta.',
                'TIÃO MARMITA: Pega leve? Não. Pega pesado. Eu quero perder para o campeão.',
                'O Galo põe o caixote no canto do ringue. Agora é o banquinho oficial.'],
    lutas=[
      dict(id='arena_tiao', adv='Tião Marmita', raca='Rhode Island Red', ia=3, cache=210, fama=9, truque='manjado',
        rival_com_canto=True, rival_com_dom=True,
        dica='Ele manja o golpe que você mais usa: alterne bicada e golpe carregado.',
        antes=['TIÃO MARMITA: Eu sei tudo o que você faz. Eu segurava a marmita.'],
        depois=['TIÃO MARMITA: Perdi alimentado e orgulhoso. Vai lá, campeão.']),
      dict(id='arena_rei', adv='Rei dos Mendigos', raca='Galo Esquisito', ia=3, cache=225, fama=9, truque='fantasia',
        rival_com_canto=True, rival_com_dom=True,
        dica='Fantasia tripla, mesmo truque: o golpe carregado arranca. Depois ele fica rápido e leve.',
        antes=['REI DOS MENDIGOS: Voltei com patrocínio. Papelão ondulado. Triplo.'],
        depois=['REI DOS MENDIGOS: A coroa continua sendo minha. O resto é seu.']),
      dict(id='arena_neide', adv='Dona Neide', raca='Orpington', ia=3, cache=240, fama=10,
        rival_com_canto=True, rival_com_dom=True,
        dica='Galo de feira: paciente e difícil de entontecer no começo. Guarde fôlego para o fim.',
        antes=['DONA NEIDE: Eu sei de tudo nesta cidade. Inclusive de você.'],
        depois=['DONA NEIDE: Agora vou espalhar que perdi para o campeão.']),
      dict(id='arena_mascarado', adv='Mascarado Prateado', curto='Mascarado', raca='Fantasma Prateado', ia=2,
        cache=260, fama=10, truque='mascarado', rival_com_canto=True, rival_com_dom=True,
        dica='Só é sólido quando brilha para atacar, e por menos tempo que o Prata. Bata logo.',
        antes=['MASCARADO PRATEADO: Eu não sou a Dona Lenora. Sou um mascarado. De prata.'],
        depois=['MASCARADO PRATEADO: Não vou repetir o elogio. Você sabe qual é.']),
      dict(id='arena_ruan', adv='Ruan Bicudo', raca='Shamo', ia=4, cache=280, fama=11, truque='turbo',
        rival_com_canto=True, rival_com_dom=True,
        dica='Turbo: nada empurra o Xogum. Não bata: esquive e fique longe da borda até ele estourar.',
        antes=['RUAN BICUDO: Eu preciso ganhar. Você só quer. É diferente.',
               'O tigrinho deu um brinde. Ruan aperta o botão escrito TURBO.',
               'O Xogum incha até tapar o telão. Ele não escuta mais ninguém.'],
        depois=['O Xogum sai do risco sozinho. Não olha para o Ruan.',
                GALDINO + ': Saiu do risco. Perdeu. Eu... sinto muito, rapaz.',
                'TIGRINHO: RUAN BICUDO! PARCELAS VENCIDAS. CLÁUSULA 22 ATIVADA. OBRIGADO POR JOGAR!',
                'O Xogum encolhe. Brilha. Onde havia um Galo, há um ovo.',
                'Um funcionário de colete põe o ovo numa caixa. Tem um caminhão na porta.',
                'A arena inteira fica quieta. Ninguém faz piada.',
                'RUAN BICUDO: Eu ia pagar. Eu só precisava ganhar mais uma.',
                'O seu Galo empurra o caixote com o bico até o Ruan. Para ele sentar.']),
      dict(id='arena_laerte', adv='Laerte', raca='Galo 3D', ia=3, cache=350, fama=20, chefe=True, truque='quina',
        premio_ovo='chefe:Galo 3D', rival_com_canto=True, rival_com_dom=True,
        dica='Final em melhor de três. A cada round ele vira a quina: veloz, pesado, contra-atacador.',
        antes=['@fundo:camarote',
               LAERTE + ': Um Zero na final. Eu torci por você. Daqui de cima, mas torci.',
               LAERTE + ': Este é o Galo 3D. Voltou de onde nada volta. Voltou com quinas.',
               LAERTE + ': Eu já estive aí embaixo. A diferença é que eu aceitei a proposta deles.',
               GALDINO + ': Tem bico? Triangular. Tem crista? Em baixa resolução. Tem ficha? Tem. É Galo.'],
        depois=['@fundo:camarote',
                LAERTE + ': O cinturão é seu. Alpha Zero. O primeiro.',
                LAERTE + ': O meu Galo saiu do Cofre dos Ovos. Todos os Reis têm um que voltou errado.',
                LAERTE + ': Eles devolvem. Em troca, a gente sorri na propaganda e não pergunta do resto.',
                LAERTE + ': Tem uma prateleira lá com o seu número. Vazia. Achei que você devia saber.']),
    ],
    enc_vitoria=[GALDINO + ': Pela primeira vez na história: ALPHA ZERO!',
                 GALDINO + ': Classe Alpha. Na granja as estruturas agora vão até o nível 5.',
                 'O telão acende sozinho.'],
    oferta=['PARABÉNS, ALPHA ZERO! OFERTA EXCLUSIVA: DOBRE O SEU CINTURÃO!', 'O Galo vira as costas para a tela.'],
    apos_oferta=['TIGRINHO: RECUSA REGISTRADA. QUE PENA.',
                 'TIGRINHO: CONSTA UMA DÍVIDA ANTIGA NO SEU CADASTRO. CLÁUSULA 22. O GALO É NOSSO.',
                 'O caminhão encosta na porta da arena.',
                 'O placar se abre. Sai um homem de prancheta.',
                 GALDINO + ': Parágrafo único: Galo sob desafio formal não pode ser penhorado.',
                 GALDINO + ': Alpha Zero. Você tem um desafio a registrar?',
                 GALDINO + ': Contra quem? Leia o número da ficha. Bem alto.',
                 'Ficha 22.',
                 GALDINO + ': Desafio do Alpha Zero contra a Ficha 22: protocolado.']))

# Fase 8: cinco andares de Galos de aluguel (quem os segura e um aliado) e o chefe final. O Tiao abre cada andar.
def andar(primeiro, segundo, antes, extra=()):
    return [primeiro + ': Deixa esse comigo! Vai na frente!', 'Um segundo depois.',
            segundo + ': Perdi! Vai você mesmo!', antes] + list(extra)

fase('torre_tigrinho.tres', dict(id='torre_tigrinho', nome='A Torre da Fortuna', fundo='torre', ringue='torre',
    regra='torre', fundo_encerramento='cofre',
    descricao='A casa mexe: o círculo encolhe e cada andar trapaceia. No alto, o Cofre dos Ovos.',
    introducao=['@fundo:torre',
                'Na porta da Torre: a Lenora, a Neide, o Tião, o Rei, os Reis e o Ruan.',
                'DONA LENORA: A gente segura os andares. Você sobe.',
                'MANEKA: Eu abro as portas. A senha é "senha". Eu avisei que era freela.',
                'RUAN BICUDO: Zero. Quer dizer, Alpha. Traz o Xogum de volta. Por favor.'],
    lutas=[
      dict(id='torre_suporte', adv='Suporte Nível 1', raca='Leghorn', ia=5, cache=360, fama=12, truque='relogio',
        dica='O relógio começa em 45: pressione cedo. O círculo encolhe: fique no meio.',
        antes=andar('TIÃO MARMITA', 'TIÃO MARMITA',
                    'SUPORTE NÍVEL 1: Seu protocolo é 000000000013. Aguarde na linha.'),
        depois=['SUPORTE NÍVEL 1: Transferindo para o setor responsável. Tum-tum.']),
      dict(id='torre_afiliado', adv='Afiliado Top', raca='New Hampshire', ia=5, cache=370, fama=12, truque='cupom',
        dica='Ele recupera fôlego em dobro: não espere ele cansar, empurre quando estiver tonto.',
        antes=andar('REI DOS MENDIGOS', 'REI DOS MENDIGOS',
                    'AFILIADO TOP: Usa o meu cupom! Eu ganho quando você perde.'),
        depois=['AFILIADO TOP: Eu ganho quando você perde. E quando eu perco?']),
      dict(id='torre_gerente', adv='Gerente de Bônus', raca='Australorp', ia=5, cache=380, fama=13, truque='bonus',
        dica='Você começa 30% tonto: segure o centro e só ataque depois de recuperar.',
        antes=andar('WENDEL', 'VINIBOY', 'GERENTE DE BÔNUS: Ganhe 30% de bônus! Liberado após oitenta lutas.'),
        depois=['GERENTE DE BÔNUS: O bônus era meu. Sempre foi meu.']),
      dict(id='torre_clausula', adv='Doutor Cláusula', curto='Dr. Cláusula', raca='Wyandotte', ia=5, cache=390,
        fama=13, truque='clausula',
        dica='O círculo encolhe em dobro. A Wyandotte dele para na borda uma vez: empurre duas.',
        antes=andar('WILK', 'LAERTE', 'DOUTOR CLÁUSULA: Conforme o item 22.4, o senhor já perdeu.'),
        depois=['DOUTOR CLÁUSULA: Vou recorrer. Para quem, eu não sei.']),
      dict(id='torre_algoritmo', adv='O Algoritmo', raca='Marans', ia=4, cache=400, fama=14, truque='previsao',
        dica='Ele prevê o golpe que você mais usa e sai da frente. Alterne bicada e carregado.',
        antes=andar('MANEKA', 'MANEKA', 'O ALGORITMO: PREVISÃO: SUA DERROTA. CONFIANÇA: 97%.'),
        depois=['O ALGORITMO: RECALCULANDO. RECALCULANDO. RECAL']),
      dict(id='torre_tigrinho_chefe', adv='O Tigrinho', raca='Gato da Sorte', ia=4, cache=500, fama=30,
        chefe=True, criatura=True, truque='tigrinho', galo_obrigatorio='Índio Combatente',
        rival_com_canto=True,
        dica='Ele usa as cinco trapaças, uma por vez. Aguente o minuto: a casa vai prorrogar.',
        antes=['@fundo:cofre',
               'O Cofre dos Ovos. Prateleiras até onde a vista alcança. Milhares. Todos mornos.',
               'No meio, num pedestal, um gato da sorte dourado. A patinha sobe e desce.',
               'Tem listras pintadas. A tinta está descascando.',
               'TIGRINHO: BEM-VINDO DE VOLTA, CAMPEÃO! SENTIU SAUDADE?',
               'O chão se abre. Sai um homem de prancheta. Ele também não esperava estar ali.',
               GALDINO + ': Tem bico? Tem um adesivo. Tem crista? Pintada. Tem ficha? Tem. Número 22.',
               GALDINO + ': É Galo. Que vergonha. Um minuto, ou até sair do risco.',
               'TIGRINHO: A CASA SEMPRE GANHA.'],
        prorrogacao=['@fundo:cofre',
               'TIGRINHO: PRORROGAÇÃO! A CASA DECIDE QUANDO ACABA!',
               GALDINO + ': Isso não está no regulamento! Eu vou... eu vou anotar!',
               'O ringue encolhe. O caixote, no canto, fica para fora. O Galo vê.',
               'O Galo para. Olha uma prateleira. Número 13. Vazia.',
               'Ele olha a prateleira. Olha você.',
               'Ele lembra.',
               'Do saldo zero. Do caminhão. De você não ter ido atrás.',
               'O Galo vem andando até você. Devagar.',
               'Dá uma bicada na sua canela. Com toda a força. Você mereceu.',
               'E depois fica do seu lado.',
               'DONA LENORA: É isso. Era isso que eu queria ver.',
               'A Conexão chega ao 5. O Galo brilha.',
               'Os ovos brilham junto: a sorte muda de lado.'],
        depois=['TIGRINHO: ERRO. ERRO. A CASA SEMPRE... A CASA...',
                'TIÃO MARMITA: AGORA!',
                '@fundo:chafariz',
                'O gato da sorte sai do risco. Sai da sala. Sai pela janela.',
                'Cai no chafariz da praça. A patinha ainda balança. Para.',
                GALDINO + ': Saiu do risco. Perdeu.',
                GALDINO + ': Ficha 22: cancelada. Motivo: nunca foi Galo. Eu devia ter olhado melhor.']),
    ],
    enc_vitoria=['@fundo:cofre',
                 'As prateleiras se abrem. Milhares de ovos racham ao mesmo tempo.',
                 '@fundo:amanhecer',
                 'Amanhece em Canto Alto. A cidade inteira acorda com o mesmo barulho.',
                 'O Ruan está sentado no caixote, com um ovo no colo. O ovo racha.',
                 'RUAN BICUDO: Oi. Eu sou o Ruan. Você não lembra de mim. Eu vou merecer.',
                 'O Laerte tira o adesivo do tigrinho da jaqueta. Fica a marca.',
                 'O Rei dos Mendigos é nomeado Fiscal Honorário. Recusa. Rei não é funcionário.',
                 'A Dona Lenora volta para a granja. O Prata segue assombrando o milharal. Gosta.',
                 'O Maneka corrige a falha 13. Depois desfaz. "Vai que precisa."',
                 'A Dona Neide espalha a história inteira antes do almoço. Aumenta um pouco.'],
    oferta=['A tela do celular. O ícone do tigrinho.'], unico_botao='Desinstalar',
    apos_oferta=['@fundo:amanhecer',
                 'Aplicativo removido.',
                 'O Galo sobe no caixote, no meio da granja. Canta.',
                 '@fundo:beco',
                 'Tempos depois. Beco do Papelão. Alguém dorme num papelão bom.',
                 'Você para na frente. Tira um ovo do bolso do casaco.',
                 'Você não fala. Nunca falou. Só entrega.',
                 'GALO: CÓ.',
                 '@fundo:abertura_titulo',
                 'SUPER GALO FIGHTER ALPHA ZERO'],
    creditos=True,
    apos_creditos=['@fundo:granja_noite',
                   GALDINO + ': Alpha Zero. Agora que você é Classe Alpha, eu posso explicar o "Galáctico".',
                   'Uma luz desce do céu em cima do ringue da granja.',
                   GALDINO + ': Tem bico? Tem três. Tem ficha? Em outro idioma. É Galo.',
                   'CONTINUA.']))

PROLOGO = ['@fundo:abertura_celular', 'TIGRINHO: SÓ MAIS UMA RODADA, CAMPEÃO! AGORA VAI!', 'Saldo: R$ 0,00.',
 'TIGRINHO: SALDO INSUFICIENTE. CLÁUSULA 22 ATIVADA. OBRIGADO POR JOGAR!',
 'Primeiro foi o dinheiro. Depois a fama. Depois o seu Galo.', '@fundo:beco',
 'Hoje você mora no Beco do Papelão. Dizem que o seu papelão é o melhor do beco.',
 'No bolso: três moedas e um botão. O botão é o que vale mais.', 'ESTRANHO: Ei. Você. O do papelão bom.',
 'ESTRANHO: Toma. Segura com as duas mãos.', '@fundo:abertura_ovo', 'Um ovo. Morno. Pesado demais para um ovo.',
 'ESTRANHO: Cuida dele direito. Dessa vez.',
 'ESTRANHO: Quem cuida do parceiro ganha uma segunda chance. Li isso num código.',
 'Quando você levanta os olhos, só tem um capuz dobrando a esquina.', '@fundo:abertura_nascimento',
 'Três noites depois, o ovo racha.', 'GALO: CÓ.', 'Ele olha o beco. Olha você. Dá uma bicada na sua canela.',
 'Depois sai andando na frente. Acerta todas as esquinas do beco.', '@fundo:abertura_treino',
 'Você divide a marmita. Ele fica com a parte maior.',
 'Ele acha um caixote de feira. Agora o caixote é dele. Você carrega.',
 'Você corre atrás dele. Ele corre atrás de você. Chamam isso de treino.',
 'Um dia a bicada na canela dói de verdade. Ele está pronto.', '@fundo:beco',
 'TIÃO MARMITA: Ô do Galo! Esse canto do beco tem dono. E o dono tem Galo também.',
 'A lixeira se abre. Sai um homem de prancheta.',
 GALDINO + ': Sindicato Galáctico, boa noite. Um minuto, ou até um sair do risco.',
 GALDINO + ': Ninguém se machuca. Quem sai fica tonto e vê estrelinha. Assinem aqui.']
confere(PROLOGO, 'prologo')
# A historia inteira esta na campanha: nada mais "chega numa atualizacao"
FIM = []
ids = ['beco', 'sarjeta', 'granja_lenora', 'vila_pintinho', 'centrao', 'estrada_velha', 'baixada_metal', 'arena_alpha_zero',
       'torre_tigrinho']
em_producao = []
s = '[gd_resource type="Resource" script_class="CampanhaDef" load_steps=%d format=3]\n\n' % (len(ids + em_producao) + 3)
s += '[ext_resource type="Script" path="res://dados/campanha/CampanhaDef.gd" id="1_campanha"]\n'
s += '[ext_resource type="Script" path="res://dados/campanha/BairroDef.gd" id="2_bairro"]\n'
for b in ids + em_producao: s += '[ext_resource type="Resource" path="res://dados/campanha/bairros/%s.tres" id="b_%s"]\n' % (b, b)
s += '\n[resource]\nscript = ExtResource("1_campanha")\n'
s += 'prologo = %s\nfim_por_enquanto = %s\n' % (psa(PROLOGO), psa(FIM))
s += 'bairros = Array[ExtResource("2_bairro")]([%s])\n' % ', '.join('ExtResource("b_%s")' % b for b in ids)
s += 'bairros_em_producao = Array[ExtResource("2_bairro")]([%s])\n' % ', '.join('ExtResource("b_%s")' % b for b in em_producao)
s += 'fundo_prologo = "abertura_celular"\nfundo_granja = "quintal"\n'
s += 'mapa_nomes = PackedStringArray("A Sarjeta", "Granja da Lenora", "Vila Pintinho", "Centrão", "Estrada Velha", "Baixada do Metal", "Arena Alpha Zero", "Torre da Fortuna")\n'
s += 'mapa_pontos = PackedVector2Array(24, 122, 452, 196, 55, 190, 145, 140, 240, 202, 335, 157, 428, 143, 195, 118)\n'
s += 'mapa_ids = PackedStringArray("sarjeta", "granja_lenora", "vila_pintinho", "centrao", "estrada_velha", "baixada_metal", "arena_alpha_zero", "torre_tigrinho")\n'
s += 'fases_novas_v2 = PackedStringArray("beco", "sarjeta", "granja_lenora")\n'
open(os.path.join(R, 'dados/campanha/campanha.tres'), 'w', encoding='utf-8', newline='\n').write(s)
print('ERROS:', erros)
