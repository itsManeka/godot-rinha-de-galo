# Rinha de Galo

Luta sumo de galos vista de cima: empurre o adversário para fora do ringue. Ganhe dinheiro nas rinhas de galo com
apostas e derrote os 5 campeões para se tornar o Rei dos Galos.

Jogo feito para a [#JamSecreto](https://itch.io/jam/1jam-secreto/rate/867089) da [@Jamtastic](https://twitter.com/jamtasticgd).
A versão final será publicada na web (itch.io) e no Android.

## Como jogar

- As setas movem o galo.
- Espaço ataca.
- No celular, um stick virtual à esquerda move o galo e o botão no canto inferior direito ataca. Os controles aparecem
  só depois de um toque na tela.
- Empurre o adversário para fora do ringue para vencer. Se o tempo acabar, a luta termina em empate.

### Locais do jogo

- **Rinha:** aposte em uma luta comum e ganhe uma parte do pote de apostas se o seu galo vencer.
- **Rei dos Galos:** enfrente os 5 campeões em sequência. Vencer o último campeão, o Laerte, leva à tela do Rei dos Galos.
- **Aviário:** veja e gerencie os seus galos. Use ração especial para fortalecer um galo.
- **Loja:** compre galos e ração com o dinheiro que você ganhou nas rinhas.

## Como rodar

Requisito: [Godot 4.7.2](https://godotengine.org/).

Os comandos abaixo assumem o executável do Godot no PATH, com o nome `godot`. Se ele estiver em outro lugar, use o
caminho dele no lugar de `godot`.

Para abrir o jogo:

```
godot --path .
```

Para rodar a verificação completa do projeto (importação, compilação, testes e execução curta):

```
node .verify.mjs
```

Para gerar a versão web de depuração:

```
godot --headless --path . --export-debug "Web" <pasta de saída>/index.html
```

Para gerar a versão web de release:

```
godot --headless --path . --export-release "Web" <pasta de saída>/index.html
```

Obs.: a luta tem controles de toque; os menus ainda não foram adaptados para celular.

---
Jogo desenvolvido na Godot Engine
