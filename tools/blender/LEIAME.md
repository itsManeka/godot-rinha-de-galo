# tools/blender

Scripts bpy que geram os modelos 3D da prova de rota Blender (`prova/LEIAME.md`). A pasta tem `.gdignore`: o Godot nao a importa.

- `galo.py`: fallback sem malha de IA, galo low-poly facetado modelado por script (loft de aneis + pecas soldadas ao
  corpo), cor por regiao numa textura 32x32 provisoria, exporta `.glb`. Sem RNG: rodar duas vezes da o mesmo arquivo (compare o sha256).
- `galo_trellis.py`: o galo aprovado (malha image-to-3D decimada, ver o cabecalho do script) com **esqueleto de 12 ossos,
  pesos por envelope de proximidade e duas animacoes**, `andar` (ciclo de 1 s em laco) e `golpe` (1 s), no mesmo
  `.glb`. Um clip so serve aos dois lados: o jogo espelha o no do galo (escala -1 em X). Sem RNG: duas rodadas dao o
  mesmo sha256 (o `test_prova_modelo.gd` roda o Blender duas vezes quando `BLENDER_PATH` esta definido).
- Variantes de raca (`galo_trellis.py --variante comum|alto|pesado`): `comum` e o galo acima (mesmo sha256); `alto`
  (pernas e pescoco mais longos, corpo estreito) e `pesado` (corpo largo e baixo, pernas e pescoco curtos) mudam a
  proporcao da malha e dos ossos pela mesma funcao e recolorem o atlas por regiao (corpo, cabeca, cauda, asas, pernas)
  trocando matiz e valor, sem perder as penas pintadas. Tudo local: sem rede, sem Kaggle, sem RNG. Mesmo esqueleto e
  mesmos clips. Saidas `prova/modelos/galo_alto.glb` e `galo_pesado.glb`; a tabela `VARIANTES` do script declara os
  fatores e a relacao (proporcao altura/largura do alto > comum > pesado), conferida por `test/test_prova_variantes.gd`.
- `toque_arte.py`: texturas dos controles de toque da luta (ADR 0008): base e ponta do stick, botao de ataque (cada um
  `normal` e `pressed`) e slot do E3, em `toque/arte/` (fora desta pasta, que tem `.gdignore`). Pecas facetadas de
  poucos poligonos (8 lados), cada face numa cor lisa da paleta amostrada do atlas do galo (`prova/modelos/galo.glb`),
  sombreadas flat sob a luz do `render.py`. Cada controle tem forma propria (base = anel com cavidade, ponta = cupula,
  ataque = placa com espora, slot = cavidade vazia); `pressed` fica mais escuro, menor e mais baixo. Cycles em CPU com semente fixa e PNG regravado so com os pixels (o PNG do render leva
  data e tempo de render): duas rodadas dao o mesmo sha256. O alvo no jogo continua 24x24 px logicos: o
  `StyleBoxTexture` estica a imagem ao retangulo do no.
- Insumos de IA versionados em `insumos/` (gerados uma vez, fora deste repo; os scripts so os leem):

  | Arquivo | Origem | sha256 |
  |---|---|---|
  | `concept_galo.png` | concept 2D original gerado com Qwen-Image | `e44ace6078ba2d319cd5331d8603a11820dfc165548119f0b1890be73d1a68d4` |
  | `galo_trellis.glb` | TRELLIS v1 (image-to-3D) sobre o concept, rodado no Kaggle | `04cc65570f37c29aa62d83f77951567d0182695b8304ab54620b61aeeadd8b17` |

  Licenca de cada componente da rota: [ADR 0009](../../docs/adr/0009-rota-de-modelagem-3d-e-licenca.md). A textura de
  `galo_trellis.glb` foi gerada executando nvdiffrast e diff-gaussian-rasterization (licencas nao comerciais): o risco
  esta aceito ate a publicacao com receita, e antes dela a textura e refeita sem esses componentes.
- Licenca: MIT (cabecalho SPDX em cada script). O restante do repo segue a licenca propria dele.

## Gerar o `.glb`

Blender 5.x em batch, sem janela. Caminho do executavel: variavel `BLENDER_PATH` ou, no dev-workspace,
`ecosystems.rinha-de-galo.tools.blender` de `.claude/workspace-config.json`.

```
"$BLENDER_PATH" -b --python-exit-code 1 -P tools/blender/galo.py -- --out prova/modelos/galo.glb
"$BLENDER_PATH" -b --python-exit-code 1 -P tools/blender/galo_trellis.py   # galo aprovado, com animacoes
"$BLENDER_PATH" -b --python-exit-code 1 -P tools/blender/galo_trellis.py -- --variante alto    # galo_alto.glb
"$BLENDER_PATH" -b --python-exit-code 1 -P tools/blender/galo_trellis.py -- --variante pesado  # galo_pesado.glb
"$BLENDER_PATH" -b --factory-startup --python-exit-code 1 -P tools/blender/toque_arte.py   # toque/arte/*.png
"$BLENDER_PATH" -b --factory-startup --python-exit-code 1 -P tools/blender/toque_arte.py -- --review <pasta>   # + imagens de revisao ao lado do galo
```

Depois de gerar as texturas dos controles, rode `godot --headless --path . --import` e versione os `.import`.

Sem `--out`, o destino e `prova/modelos/galo.glb`. Arquivos `.blend` intermediarios nao sao versionados
(`tools/blender/*.blend` no `.gitignore`).

O teste `test/test_prova_modelo.gd` le o `.glb` versionado (1 malha de corpo, 1 componente conectado, 1.000 a
3.000 triangulos facetados, textura de 256 a 512 px, clips `andar` e `golpe`). Depois de gerar um `.glb` novo, rode `godot --headless --path . --import`.
