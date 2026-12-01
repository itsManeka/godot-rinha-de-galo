# tools/blender

Scripts bpy que geram os modelos 3D da prova de rota Blender (f679). A pasta tem `.gdignore`: o Godot nao a importa.

- `galo.py`: galo minimo, **uma malha continua** (esqueleto de arestas + Skin + Subdivision), textura 32x32 embutida,
  exporta `.glb`. Sem RNG: rodar duas vezes da o mesmo arquivo (compare o sha256).
- Licenca: MIT (cabecalho SPDX em cada script). O restante do repo segue a licenca propria dele.

## Gerar o `.glb`

Blender 5.x em batch, sem janela. Caminho do executavel: variavel `BLENDER_PATH` ou, no dev-workspace,
`ecosystems.rinha-de-galo.tools.blender` de `.claude/workspace-config.json`.

```
"$BLENDER_PATH" -b --python-exit-code 1 -P tools/blender/galo.py -- --out prova/modelos/galo.glb
```

Sem `--out`, o destino e `prova/modelos/galo.glb`. Arquivos `.blend` intermediarios nao sao versionados
(`tools/blender/*.blend` no `.gitignore`).

O teste `test/test_prova_modelo.gd` le o `.glb` versionado (1 malha de corpo, 1 componente conectado, textura de 32 a
64 px). Depois de gerar um `.glb` novo, rode `godot --headless --path . --import`.
