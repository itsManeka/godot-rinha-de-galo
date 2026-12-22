# Menus

## Hierarquia do menu inicial

A campanha é o jogo principal (ADR 0013): um único botão grande em destaque leva ao prólogo, à tela da campanha ou à granja,
se ela já abriu (`destino_da_campanha`). O rótulo segue o mesmo destino (`rotulo_campanha`): `Jogar` antes do prólogo,
`Minha granja` quando o destino é a granja e `Continuar história` com a granja ainda fechada. Com a granja como destino, a
linha de descrição do modo diz que a base é de onde sai a próxima luta da história (`texto_campanha`). Os demais locais são
botões menores com ícone numa fileira centrada: Luta de rua, Rei dos Galos, Aviário e Loja. A Granja só entra na
fileira depois de aberta. O saldo fica no topo e uma linha embaixo descreve o botão em foco. Com inset inferior, o botão
principal, a fileira e a descrição sobem juntos.

## Ficha do galo

`menus/PainelGalo` mostra os atributos em barras numa escala comum a todos os galos (`ATRIBUTOS`). Na seleção e no
aviário a ficha é resumida: jeito de lutar e 2 linhas da descrição, com `mais` para abrir o texto inteiro. O Rei dos
Galos mostra a descrição completa.

## Fim de luta e revanche

`Continuar` segue o destino normal da luta. `Revanche` (`LutaConcluida.info_revanche`):

| Luta | Quando aparece | Efeito |
|---|---|---|
| Luta de rua | sempre; desligada, com o motivo, se o saldo não paga a entrada | cobra a entrada e volta ao ringue com o mesmo galo; o rival é sorteado de novo |
| Campanha | derrota ou empate | repete a mesma luta, sem falas e sem entrada |
| Rei dos Galos | nunca | |

## Tela Opções

Título "Opções" e uma placa com rótulo à esquerda e valor à direita: Stick (modo do stick), Canhoto e o botão
`Apagar progresso`. Apagar é em dois toques: o 1º troca o rótulo para `Tem certeza? Apaga tudo`, põe o botão em cor de
perigo e mostra `Cancelar`; o 2º chama `Dados.apaga_progresso()`, zera o estado de sessão (`Global`) e mostra
`Progresso apagado`. Cancelar, Voltar e sair da tela desarmam. As opções de toque sobrevivem ao reset.
