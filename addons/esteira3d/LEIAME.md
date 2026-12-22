# esteira3d: modelo 3D com o estilo do motor de sprites (Godot 4.7)

Pasta copiável para qualquer projeto Godot 4. Carrega o `.glb` e o sidecar `<nome>.materiais.json` gerados por
`esteira-sprites/tools/malha.py`, e desenha o toon, as linhas internas e o contorno externo da spec. Nada de
personagem aqui: tudo vem do sidecar e de parâmetros.

## Instalar no projeto

1. Copie esta pasta para `res://esteira3d/` (com `tom.gdshader`, `ids.gdshader`, `linhas.gdshader`, `Modelo3D.gd`,
   `QuadroLinhas.gd`, `SaidaCompat.gd`, `captura.gd`).
2. Coloque `<nome>.glb` e `<nome>.materiais.json` na pasta do projeto (`res://`), lado a lado.
3. Abra o projeto (importa o `.glb` sozinho) ou rode `--headless --path <projeto> --import` (registra as classes).

## Usar no jogo

```gdscript
var q := QuadroLinhas.new()
add_child(q)
q.montar(Vector2i(96, 96))                 # quadro do sprite (tamanho da spec, `size`)
q.carregar("res://galo.glb", 20.0)         # 20.0 = pixels do quadro por unidade de mundo (1 / camera.scale)
q.girar(90.0)                              # yaw do personagem (graus)
q.tocar("idle", 0.14)                      # clipe e tempo (s): pousa na pose do quadro, com a visibilidade das pecas `when`
q.apontar(Vector3(0, 1.2, 0), 38.0)        # centro e pitch da spec
q.luz_do_estilo()                          # luz `classic` da spec, com sombra
q.sombra_de_contato()                      # elipse de `shadow` da spec
var sprite := Sprite2D.new()
sprite.texture = q.textura()               # quadro final: linhas e contorno ja aplicados
sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
```

`Modelo3D` continua existindo (modelo, tom, elevação, câmera); `QuadroLinhas` é quem monta o quadro final. Para
usar só o tom sem linhas, use `Modelo3D` direto: sai só a faixa do tom codificada (o pós-processo é que pinta a cor),
então não serve sozinho.

- `elevacao_prioridade_px` (export de `Modelo3D`, padrão 1.0): peças com `priority` acima de 1 sobem essa distância
  (em pixels) para desenhar por cima do que está atrás (pupila, sobrancelha).
- `QuadroLinhas.limiar_linha` (0.06) e `limiar_diagonal` (0.25): os limiares de profundidade do motor (pixelize.py).

## Como funciona: a cor sai da paleta

Três SubViewports do tamanho do quadro, na ordem:

1. **cor** (`tom.gdshader`): o modelo, sem casco. **Não grava cor**: a luz escolhe a faixa do tom pela mesma regra de
   `render.py` (shade) e `pixelize.py` (band_of) e grava o **código** da faixa em `DIFFUSE_LIGHT`
   (`codigos[faixa]`). Os códigos são alvos em bytes `80, 112, 144, 176, 208, 240` (`Modelo3D.ALVOS_FAIXA`), na faixa
   que o renderer não deforma. Material emissivo não recebe luz. A sombra de contato (preto com alfa) também sai aqui.
2. **ids** (`ids.gdshader`): cada superfície grava a profundidade (em R e G, base 192 deslocada de 64, na faixa de 6
   unidades em torno da câmera) e o seu id (64 + id, ids 1..191) em B.
3. **pós-processo** (`linhas.gdshader`, um TextureRect com shader de canvas): para cada texel,
   - decodifica a faixa do código do passe de cor pelo alvo mais próximo (uniforme `alvos`);
   - pega a **cor na paleta** `tab_pal` (uma textura, filtro Nearest; linha = material, coluna = faixa), montada pelo
     `QuadroLinhas` a partir do `.materiais.json`: colunas 0..5 = faixas do `ramp`, 6 = `linha_tom`, 7 = `cor_contorno`,
     8 = `ramp[band]` (emissivo);
   - linha interna: o pixel mais distante ganha a cor de linha quando um vizinho de outra peça (8 vizinhos; diagonal
     só com salto de profundidade maior) está mais perto que o limiar; peça sem flag de linha e emissivo não entram;
   - contorno externo: pixel de fundo com vizinho sólido de material com contorno leva a cor de contorno (ou a faixa 0),
     com o corte dos cantos em escada; o fundo sem contorno sai como o passe de cor (sombra de contato).

Tabelas de dados (`QuadroLinhas`): `tab_sup` (malha, material e flag de linha por superfície), `tab_mat` (contorno e
emissivo por material) e `tab_pal` (a paleta). A cor de saída é sempre um texel da paleta, então **não depende da conta
de cor do renderer**: sai exatamente a cor da spec no Forward+, no Compatibility e no WebGL2.

## Renderer

Medido nos dois renderers: Forward+ (padrão) e Compatibility (`gl_compatibility`, web e Android). O oráculo escolhe com
`--renderer forward_plus|gl_compatibility`; o projeto de captura sai no renderer pedido (`project.godot.modelo` é o
Forward+). O Mobile não foi medido (tratado como Forward+ pelo código: `Modelo3D._compat`).

Os dois renderers não codificam os bytes do mesmo jeito. O que o kit usa de cada caminho (sonda de cor: um quad com
valor cru `k/255`, lido de volta com `get_image()`):

| caminho | Forward+ | Compatibility | uso no kit |
|---|---|---|---|
| luz (`light()`, código da faixa) | sai `v` (identidade) | sai `sRGB(v)` com deformação dos bytes escuros | escolha do código: `SaidaCompat.MAPA_LUZ` |
| sem luz (`ALBEDO`, passo de ids) | sai `sRGB(v)` | sai `v` | ids linearizados só no Forward+ (`saida_srgb`) |
| canvas 2D (linhas, contorno, cor da paleta) | identidade | identidade | cor final, direto da paleta |

Consequências:
- **Cor** (passe de cor): o código de faixa é escolhido por `entrada_para` (`SaidaCompat`), de modo que a saída caia no
  alvo da faixa. Como o alvo é decodificado pelo mais próximo, um desvio de 1 ou 2 bytes não troca a faixa.
- **Passo de ids**: Forward+ grava a saída linearizada (`saida_srgb = true`); Compatibility grava o byte direto. Dados em
  64..255 (`64 + dígito`, profundidade em base 192): abaixo de ~64 o Compatibility deforma o byte.
- **Emissivo e linha**: não passam mais por curva nenhuma: a cor vem da paleta.

## Limites

- **Faixas de tom por material: 6** (`Modelo3D.FAIXAS_MAX`). Um `ramp` com mais tons faz `carregar()` falhar com erro. Os
  alvos (`ALVOS_FAIXA`) são espaçados em 32 bytes; mais faixas exigem alvos mais juntos e mais chance de confusão.
- **Superfícies por modelo: 191** (id no canal B, 64 + id). Acima disso o `Modelo3D` acusa erro.
- **Materiais por modelo: 255** (índice do material no `tab_sup`, um byte). A paleta tem 9 colunas e `materiais + 1` linhas.
- **Uma luz direcional por cena**: `light()` atribui (`=`) o código, não soma.
- Custo: 2 modelos instanciados (cor e ids) e 3 viewports de tamanho do quadro por personagem, por quadro. Os meshes e
  materiais são compartilhados pelo cache do `PackedScene`; o custo é o de desenhar o modelo duas vezes e o de um
  pós-processo de ~9 leituras por pixel no quadro. Em 96x96 é desprezível; em muitos personagens animados ao mesmo tempo
  (muitos quadros por segundo) vale cachear a textura por quadro em vez de recompor a cada frame.

## Capturar quadros por linha de comando

Com janela (o render precisa de GPU), fundo transparente, um processo para um lote:

```
Godot_console --path <projeto> -- --lote=<abs.json>
```

`<abs.json>`: `{"modelo": "res://galo.glb", "jobs": [{"clipe": "idle", "tempo": 0.14, "yaw": 90, "pitch": 38,
"centro": [0, 1.2, 0], "px": 20, "tamanho": [96, 96], "saida": "<abs>.png"}]}`. Um quadro só:

```
Godot_console --path <projeto> -- --modelo=res://galo.glb --clipe=idle --tempo=0.14 --yaw=90 --pitch=38
    --centro=0,1.2,0 --px=20 --tamanho=96x96 --saida=<abs>.png
```

Sai com 0 se todos os quadros foram gravados, 1 se algum falhou e 2 se o lote é inválido (chave `modelo`, `jobs`,
`tamanho`, `centro`, `px` ou `saida` ausente ou de tipo errado): o lote é validado inteiro antes do 1º quadro, então
nenhum PNG é gravado, e a mensagem cita a chave e o índice do job.

## Oráculo (compara com o spritekiln na mesma câmera)

`esteira-sprites/tools/modelo.py <spec.yaml> [--renderer forward_plus|gl_compatibility]` (padrão forward_plus; o
Compatibility grava em `<nome>-gl_compatibility/` e no painel `modelo-painel-gl_compatibility.png`) gera o `.glb` e o
projeto Godot, captura os quadros e compara com o atlas (`out/<nome>/`). Mede por par: IoU da silhueta, % de cor fora da
paleta, diferença de cor e **linhas** (% das linhas do sprite a 1 px de uma linha do Godot e o contrário; limite
`--linha-min`, padrão 0,50). Abre o Godot: rode dentro de `verify-wave.mjs --lock`. Caminho do Godot: variável
`GODOT_PATH`. `--so-comparar` recalcula sobre as capturas gravadas, sem malha nem Godot.

Limite conhecido da métrica de linhas: o tom 0 do galo é também a cor da pupila (sombreado), então pixel escuro de
pupila conta nos dois lados.

## Medições

### Rinha, 5 specs, `gl_compatibility` (160 pares cada: idle, walk, attack, heavy, lose; e, se, s, n)

Antes = kit com a cor por curva de correção (`SaidaCompat.MAPA_EMISSAO` e `MAPA_LUZ` aplicados na cor). Depois = cor
pela paleta, código de faixa no passe de cor.

| spec | IoU médio / mín (antes → depois) | fora da paleta, máximo por par (antes → depois) | linha s→g média / mín (antes → depois) | linha g→s média / mín (antes → depois) | passou (antes → depois) |
|---|---|---|---|---|---|
| galo_base | 0,9136 / 0,736 → 0,9136 / 0,736 | 3,50% → 0,00% | 94,2 / 64,3 → 94,6 / 64,3 | 96,1 / 74,1 → 96,1 / 74,1 | sim → sim |
| shamo | 0,9121 / 0,799 → 0,9121 / 0,799 | 6,69% → 0,00% | 94,1 / 67,1 → 94,3 / 67,1 | 94,0 / 76,1 → 94,1 / 76,1 | não → sim |
| brahma | 0,9318 / 0,844 → 0,9318 / 0,844 | 1,87% → 0,00% | 92,5 / 71,7 → 92,8 / 71,7 | 93,4 / 76,6 → 93,5 / 76,6 | sim → sim |
| galo_sem_cabeca | 0,9117 / 0,733 → 0,9117 / 0,733 | 0,33% → 0,00% | 95,7 / 76,2 → 95,7 / 76,2 | 97,0 / 89,3 → 97,0 / 89,3 | sim → sim |
| hell_galo | 0,9276 / 0,815 → 0,9276 / 0,815 | 14,15% → 0,00% | 93,9 / 77,3 → 94,2 / 77,3 | 95,7 / 78,0 → 95,7 / 78,3 | não → sim |

`galo_base` em `forward_plus`: passou, fora da paleta 0,00%, IoU 0,9136 / 0,736 (igual ao Compatibility).

### Kit anterior (correção de cor por tabela): não remedido com o kit novo

Galo topdown (480 pares, IoU/paleta/linha; antes = kit com casco):

| | antes | depois |
|---|---|---|
| IoU médio / mínimo | 0,9126 / 0,708 | 0,9118 / 0,705 |
| pares com IoU < 0,80 | 9 | 8 |
| fora da paleta (média) | 0,285% | 0,005% |
| diferença de cor média | 19,9 | 18,0 |
| linha sprite→Godot, média / mínimo | 83,8% / 44,7% | 93,6% / 57,3% |
| linha Godot→sprite, média / mínimo | 88,3% / 49,4% | 95,2% / 59,8% |

Gecko (48 pares, lateral):

| | antes | depois |
|---|---|---|
| IoU médio / mínimo | 0,8067 / 0,715 | 0,8064 / 0,713 |
| pares com IoU < 0,80 | 17 | 16 |
| fora da paleta | 0,000% | 0,000% |
| linha sprite→Godot, média / mínimo | (não medido) | 49,4% / 35,4% |
| linha Godot→sprite, média / mínimo | (não medido) | 61,1% / 49,5% |

Leitura: no galo topdown a paleta e as linhas melhoraram com a correção por tabela; o IoU ficou 0,001 abaixo, causa não
isolada. No gecko as linhas ficam abaixo do limite (mínimo 35%): não investigado. Esses números são do kit de antes da
troca para a paleta; refazer a medição do topdown e do gecko com o kit novo está pendente.

## Limites conhecidos

- Snap de pixel do sprite (`render.snap`) não é reproduzido: quadros de `lose`/`dodge` deslocam 1–2 px.
- Realces (`highlight`), brilho de fundo (`glow`) e linhas por normal (`crease`, `lines: depth+normal`) não são
  reproduzidos: a regra acima cobre `lines: depth` e `outline: selective`/`dark`/`colored`.
- Oclusão ambiente (AO) não existe no shader: o tom de faixas fica um pouco mais claro nos cantos.
- Sombra: usa o shadow map da Godot, não o raio do motor (a forma muda pouco).
- Linha de pintura (`paint`) com borda marcada não é reproduzida (a regra do motor de `paint.edge`).

## Import do .glb: `animation/fps` = 1000

O import do glTF no Godot reamostra os clipes em 30 fps por padrão, e as chaves do `.glb` (`frame_ms` em ms inteiros,
ex.: 80, 180) saem da grade e o quadro cai numa pose interpolada entre amostras (medido no `lose_ne_1`: 0,05 de erro nas
matrizes de osso; com 1000 o erro é ≤ 2,6e-7). O `project.godot.modelo` já traz `[importer_defaults] scene={"animation/fps": 1000}`.
**O jogo que importa o `.glb` precisa da mesma opção** (nas opções de import da cena ou no `project.godot` do jogo), senão
o clipe toca com as poses da grade de 30 fps.
