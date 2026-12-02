# tools/blender

Scripts bpy que geram os modelos 3D da prova de rota Blender (f679). A pasta tem `.gdignore`: o Godot nao a importa.

- `galo.py`: galo minimo, **uma malha continua** (esqueleto de arestas + Skin + Subdivision), textura 32x32 embutida,
  exporta `.glb`. Sem RNG: rodar duas vezes da o mesmo arquivo (compare o sha256).
- `galo_trellis.py`: o galo do gate (malha image-to-3D decimada, ver o cabecalho do script) com **esqueleto de 12 ossos,
  pesos por envelope de proximidade e duas animacoes**, `andar` (ciclo de 1 s em laco) e `golpe` (1 s), no mesmo
  `.glb`. Um clip so serve aos dois lados: o jogo espelha o no do galo (escala -1 em X). Sem RNG: duas rodadas dao o
  mesmo sha256 (o `test_prova_modelo.gd` roda o Blender duas vezes quando `BLENDER_PATH` esta definido).
- Licenca: MIT (cabecalho SPDX em cada script). O restante do repo segue a licenca propria dele.

## Gerar o `.glb`

Blender 5.x em batch, sem janela. Caminho do executavel: variavel `BLENDER_PATH` ou, no dev-workspace,
`ecosystems.rinha-de-galo.tools.blender` de `.claude/workspace-config.json`.

```
"$BLENDER_PATH" -b --python-exit-code 1 -P tools/blender/galo.py -- --out prova/modelos/galo.glb
"$BLENDER_PATH" -b --python-exit-code 1 -P tools/blender/galo_trellis.py   # galo do gate, com animacoes
```

Sem `--out`, o destino e `prova/modelos/galo.glb`. Arquivos `.blend` intermediarios nao sao versionados
(`tools/blender/*.blend` no `.gitignore`).

O teste `test/test_prova_modelo.gd` le o `.glb` versionado (1 malha de corpo, 1 componente conectado, textura de 32 a
64 px). Depois de gerar um `.glb` novo, rode `godot --headless --path . --import`.
