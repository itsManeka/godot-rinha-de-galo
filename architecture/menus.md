# Menus

## Hierarquia do menu inicial

A campanha é o jogo principal (ADR 0013): um único botão grande em destaque (`Jogar` antes do prólogo, `Continuar`
depois) leva ao prólogo, à tela da campanha ou à granja, se ela já abriu (`destino_da_campanha`). Os demais locais são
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
