# Menus

## Menu inicial

A cena de título tem só dois botões: o principal, que leva à campanha, e Configurações. O botão principal diz o que faz
pelo destino (`destino_da_campanha`): antes do prólogo, "Novo jogo" (leva ao prólogo e à escolha do protagonista); depois,
"Continuar" (leva à granja se ela já abriu, ou à campanha). O texto da linha de descrição muda com o destino
(`texto_campanha`): a campanha, ou a granja como base de onde sai a próxima luta. A ficha de saldo só aparece depois do
prólogo.

Os modos antigos (luta de rua, Rei dos Galos, aviário e loja) saíram do menu: a luta de rua, a loja e o fliperama (Rei dos
Galos) moram na Cidade, no mapa da campanha; o aviário e a banca moram na granja. A fileira de modos continua na cena,
escondida, e seus métodos seguem válidos.

## Ficha do galo

`menus/PainelGalo` mostra os atributos em barras numa escala comum a todos os galos (`ATRIBUTOS`). Na seleção e no
aviário a ficha é resumida: jeito de lutar e 2 linhas da descrição, com `mais` para abrir o texto inteiro. O Rei dos
Galos mostra a descrição completa.

O botão "Vínculo" abre, por cima dos atributos, a caixa da Conexão do Galo:

- Nível atual e os cinco marcos (Estranhos, Parceiros, Sintonia, Um só, Despertar), com a barra até o próximo e o "faltam N".
- Três cartas: Gosto (o que o temperamento gosta), Dom (da raça) e Canto (do temperamento). Dom e Canto travados aparecem
  apagados com cadeado e dizem em que nível destravam.
- No aviário, "Dividir o milho" com o custo em milho; o aviso da caixa diz o motivo de não poder ou o que o Galo comeu.

Na faixa de baixo da caixa: o ovo e o nome da família com o Dom de granja (nome e uma linha). Raça sem família não
mostra a faixa, e o aviso do milho toma o lugar dela.

## Banca da Dona Neide

`menus/Loja` é uma banca: Dona Neide com uma fala curta, a prateleira com os sete ovos de família (preço ou "já tem
todas", conforme `BancaRegras`) e a ração. Família sem raça apresentada some da estante e deixa o vão: os outros itens
não mudam de lugar. Tocar um item à venda abre a ficha (`FichaBanca`: Dom de granja, silhueta do Galo, "???", preço); só
o `Comprar` dela cobra. A compra voa para o estoque ao lado do balcão.

## Fim de luta e revanche

O resultado mostra o que a luta rendeu:

- Ovo: se a fase entregou um ovo nesta vitória, a coluna da esquerda diz "Ganhou: <nome do ovo>" com o desenho dele.
- Gosto e Conexão: uma placa à direita com "Ele gostou" (ou "Ele não gostou") e o feito com o "+N" destacado; a barra da
  Conexão anda de antes para depois, com "Conexão +N" e o nome do nível. Quando sobe de nível, o destaque diz o que foi
  destravado.
- Cachê, fama e gorjeta seguem na coluna do pagamento.

Os dois botões agem ao soltar. No teclado, o `ui_accept` não conta nos primeiros 600 ms (`LutaConcluida.GUARDA_MS`) nem
com a tecla segurada: quem ainda batia com Espaço não pula a tela. Mouse e toque não passam por essa guarda.

`Continuar` segue o destino normal da luta. `Revanche` (`LutaConcluida.info_revanche`):

| Luta | Quando aparece | Efeito |
|---|---|---|
| Luta de rua | sempre; desligada, com o motivo, se o saldo não paga a entrada | cobra a entrada e volta ao ringue com o mesmo galo; o rival é sorteado de novo |
| Campanha | derrota ou empate | repete a mesma luta, sem falas e sem entrada |
| Rei dos Galos | nunca | |

Vitória na campanha que fecha a fase pode levar à oferta do tigrinho (notificação) antes da granja ou da campanha
([`campanha-e-granja.md`](campanha-e-granja.md)).

## Tela Opções

Título "Opções" e uma placa com rótulo à esquerda e valor à direita: Stick (modo do stick), Canhoto e o botão
`Apagar progresso`. Apagar é em dois toques: o 1º troca o rótulo para `Tem certeza? Apaga tudo`, põe o botão em cor de
perigo e mostra `Cancelar`; o 2º chama `Dados.apaga_progresso()`, zera o estado de sessão (`Global`) e mostra
`Progresso apagado`. Cancelar, Voltar e sair da tela desarmam. As opções de toque sobrevivem ao reset.
