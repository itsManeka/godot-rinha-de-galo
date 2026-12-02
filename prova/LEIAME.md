# Prova 3D (rota Blender)

Prova isolada de um galo 3D low-poly (Blender) no jogo de sumo 2D. Nada aqui entra no jogo: `prova/` fica fora do export
Web (`exclude_filter` do preset `Web` em `export_presets.cfg`, linha `prova/*`) e `tools/blender/` tem `.gdignore`.

## Diorama

Diorama escolhido: **balcao da loja com vendedor** (`prova/Diorama.tscn`, `prova/Diorama.gd`). O galo aprovado
(`prova/modelos/galo.glb`, sem alteracao) fica em cima de um balcao low-poly de caixas simples (sem arte de terceiros),
com o vendedor atras do balcao, num mundo 3D de 640x360 com MSAA e fog. O painel de UI 2D (icone + texto) fica num
`CanvasLayer` fora desse mundo, entao nao recebe Environment, fog nem MSAA. O icone do painel e a `ViewportTexture` de um
`SubViewport` que renderiza o proprio `.glb`; nao ha arquivo de arte 2D em `assets/`.

## Gerar os `.glb` (Blender 5.x em batch, sem janela)

`$BLENDER_PATH` = executavel do Blender (no dev-workspace: `ecosystems.rinha-de-galo.tools.blender` do
`.claude/workspace-config.json`). Rode da raiz do repo. Cada comando grava no destino padrao, sem rede e sem RNG: o
mesmo comando da o mesmo arquivo (mesmo sha256). O insumo `tools/blender/insumos/galo_trellis.glb` e versionado.

```
"$BLENDER_PATH" -b --python-exit-code 1 -P tools/blender/galo_trellis.py -- --variante comum
"$BLENDER_PATH" -b --python-exit-code 1 -P tools/blender/galo_trellis.py -- --variante alto
"$BLENDER_PATH" -b --python-exit-code 1 -P tools/blender/galo_trellis.py -- --variante pesado
```

| Variante | Saida |
|---|---|
| `comum` | `prova/modelos/galo.glb` |
| `alto` | `prova/modelos/galo_alto.glb` |
| `pesado` | `prova/modelos/galo_pesado.glb` |

Para conferir sem tocar o repo, acrescente `--out <pasta fora do repo>/<arquivo>.glb` ao final do comando e compare o
sha256 com o `.glb` versionado (`test/test_prova_isolamento.gd` faz isso quando `BLENDER_PATH` esta definido). Depois de
gerar um `.glb` novo no repo, rode `<godot> --headless --path . --import`.

`tools/blender/galo.py` e o fallback por script (sem a malha de IA) e `tools/blender/render.py` renderiza 4 PNG
(frente, lado, 3/4, de cima) de um `.glb` para revisao; detalhes em `tools/blender/LEIAME.md`.

## Capturar as imagens

Com janela, nunca `--headless` (o renderer dummy nao desenha): `<godot> --path . res://prova/Captura.tscn -- --saida=<pasta>`
(a pasta fica fora do repo; sem `--saida` o programa sai com codigo 2). Grava em `<pasta>`:

- `galo_real.png` (1280x720, o quadro de 640x360 ampliado 2x) e `galo_4x.png` (2560x1440);
- `rotacao_real.png` e `rotacao_4x.png`: montagem da rotacao de 360 graus;
- `composta.png`: close 3/4 | camera do jogo | sprite 2D atual;
- `comparacao.png`: camera do jogo | sprite 2D atual, na mesma altura;
- `andar_real.png`, `andar_4x.png`, `golpe_real.png`, `golpe_4x.png`: quadros dos clips, lado direito e esquerdo;
- `variantes_cor_*`, `variantes_close_*`, `variantes_silhueta_*` (`_real.png` e `_4x.png`): comum, alto e pesado lado a
  lado, e a silhueta dos tres;
- `diorama_real.png` (1280x720) e `diorama_4x.png` (2560x1440): o diorama acima.
