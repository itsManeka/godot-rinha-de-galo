# 0010 — Direcao visual: pixel art de traco limpo ("toon pixel"), com tudo saindo da esteira de sprites

- **Status:** aceito
- **Data:** 2026-12-03
- **Decisores:** itsManeka + Claude
- **Substitui:** [ADR 0008](0008-direcao-visual-3d-low-poly.md) e [ADR 0009](0009-rota-de-modelagem-3d-e-licenca.md)

## Contexto

O [ADR 0008](0008-direcao-visual-3d-low-poly.md) levou o jogo inteiro para 3D low-poly pintado a mao, com modelos por
image-to-3D + Blender batch ([ADR 0009](0009-rota-de-modelagem-3d-e-licenca.md)). Em 2026-12-03 o dono avaliou esses
modelos de novo e os descartou: "os assets 3D existentes podem ser ignorados, eles nao atendem a estetica do jogo". Os
sprites antigos de `assets/` tambem nao servem de referencia: "nao tem um padrao".

No mesmo dia a esteira de sprites do dev-workspace (`esteira-sprites/`, a mesma que fez o gecko do Gecko Jump) ganhou
o que faltava para este jogo:

- um galo descrito por **spec** (primitivas 3D + esqueleto + clipes), aprovado pelo dono por imagem;
- uma **familia**: um galo-base com parametros de raca; Shamo, Brahma, Galo-sem-cabeca e HellGalo aprovados pelo dono
  por imagem, desenhados a partir das racas reais;
- duas saidas da mesma spec: **sprite** (PNG + JSON) e **modelo 3D** (`.glb` + `.materiais.json`);
- um kit Godot (`esteira-sprites/godot/esteira3d`) que desenha o modelo como "sprite ao vivo", e um conferidor
  automatico que compara o que o Godot desenha com o sprite da mesma spec.

O dono pediu o modelo 3D na luta ("assim podemos ajeitar a camera no codigo do jogo") e escolheu o acabamento por
imagem entre tres opcoes (liso, toon, toon pixel): **"C: toon pixel"**.

Duas decisoes de 2026-12-02 precisam ser lidas junto com esta:

1. **"Jogo inteiro num estilo so"** (hibrido de pixel art com 3D vetado). **Continua valendo.** O que muda e qual
   estilo: pixel art. O modelo 3D do galo nao aparece como 3D: o kit o renderiza num quadro pequeno, com os mesmos
   tons e o mesmo contorno do sprite, e o resultado entra na cena como um sprite. O conferidor mede que os dois saem
   iguais (nas 5 specs: silhueta 0,91 a 0,93 de sobreposicao, 0% de cor fora da paleta). Na tela nao ha duas
   linguagens.
2. **Rejeicao do "3D pixelado"** (antes da prova do 0008). O dono rejeitou um galo de primitivas montado por codigo
   no Godot e renderizado em baixa resolucao, com a frase "ou 3D estilo PSX ou pixel 2D". O que foi aprovado agora,
   julgado pela imagem, cai no segundo lado dessa frase: na tela o galo da esteira e pixel 2D, igual ao sprite
   aprovado da mesma spec.

## Decisao

### Decidido pelo dono (por imagem, 2026-12-03)

1. **O jogo inteiro e pixel art de traco limpo**: tons em degraus, contorno de 1 px quase preto, tela logica de
   320x180 em escala inteira com filtro Nearest. Vale para luta, menus, HUD, icones, retratos e ilustracoes.
2. **Os galos da luta sao o modelo 3D da spec da esteira**, desenhado ao vivo no acabamento "toon pixel". Direcao do
   galo e angulo da camera sao numeros do codigo do jogo.
3. **As racas seguem as racas reais** (porte, postura, crista, cauda, cor); as especiais sao piada visual que funciona
   em silhueta. As 4 primeiras racas estao aprovadas e sao a referencia das outras 8.
4. **Os modelos de `prova/` e `tools/blender/` e os sprites antigos de `assets/` saem do jogo.** Nao sao medida nem
   estilo de nada novo.

### Derivado (como a decisao entra no jogo)

5. **Toda arte nasce de uma spec na esteira**, com padrao visual unico registrado em
   `esteira-sprites/jogos/rinha-de-galo/PADRAO.md` (medidas, cor, traco) e lista do que falta em `INVENTARIO.md` na
   mesma pasta. Asset sem spec nao entra.
6. **A luta continua uma cena 2D.** Cada galo e um `Sprite2D` cujo conteudo o kit renderiza do modelo; o no nao gira,
   a direcao vira o angulo passado ao kit (continuo, sem 8 passos). A fisica fica no plano do chao e o desenho
   multiplica o eixo vertical pelo seno do angulo da camera: o ringue redondo aparece como elipse. Sobreposicao de
   galos, plateia e objetos e ordem de desenho pelo y.
7. **Porte da raca = resolucao do quadro** em que o kit renderiza, nunca `scale` do no (escala fracionaria com Nearest
   deixa pixel de tamanho desigual).
8. **Menus, HUD e icones sao `Control` 2D** com o kit de interface da esteira (pecas que esticam, icones, fonte).
   Retratos e icones de galo saem da mesma spec do galo.
9. **O kit e os modelos sao versionados neste repo**: o kit como copia inteira em `addons/esteira3d/` (a fonte e a
   esteira; nao se edita aqui) e, por raca, `.glb` + `.materiais.json` gerados pela esteira. O build e o CI nao
   dependem do dev-workspace.
10. **Renderer Compatibility** (web e Android). O kit pinta a cor final por tabela de paleta, entao o resultado nao
    depende do renderer.

### Medido

- Conferidor (Godot Compatibility x sprite), 5 specs, clipes de luta: todas passam.
- Export web de uma luta de demonstracao aberto em Chromium headless: sobe, console sem erro.
- Desktop (GTX 1650): 320 FPS com 2 galos, 83 FPS com 12. **Nao e medida de celular.**

### Nao medido

- **Nenhum celular.** O piso do dono continua: atual >= 30 e minimo >= 20 FPS. A medida em aparelho (o do dono e um
  fraco) e criterio da luta nova, antes do primeiro build; abaixo do piso reabre este ADR.
- **Peso do modelo.** Cada `.glb` tem de 1,2 a 2,4 MB; tres das cinco racas passam de 50 mil triangulos (ate 81 mil). A esteira tem malha mais
  grossa (~35 mil) ainda sem conferencia; decide-se junto com a medida no aparelho.

### Destino das decisoes anteriores

| Item | Destino |
|---|---|
| [ADR 0008](0008-direcao-visual-3d-low-poly.md), decisoes 1 a 3 (3D low-poly pintado a mao, menus e HUD como cena 3D, luta 3D) | **substituido** por este ADR |
| ADR 0008, restricao "um estilo so no jogo inteiro" | **mantida** |
| ADR 0008, piso de FPS (30 atual, 20 minimo) e remedicao em aparelho fraco | **mantidos**, agora para o galo da esteira |
| ADR 0008, adendo dos controles de toque (formas planas semitransparentes por codigo, opacidade 0,45) | **mantido** |
| [ADR 0009](0009-rota-de-modelagem-3d-e-licenca.md) (rota image-to-3D + Blender batch, licenca dos insumos de IA) | **substituido**: nenhum insumo de IA entra na arte; `tools/blender/` e seus insumos saem do repo |
| [ADR 0006](0006-orientacao-e-resolucao-logica.md), decisao 2 (mundo em 320x180 com Nearest) | **volta a valer como escrita**; o adendo de 2026-12-02 (mundo 3D em `SubViewport` proprio, filtro linear) fica sem efeito |
| [ADR 0007](0007-esquema-de-toque-da-luta.md), comportamento | **mantido**; o adendo de aparencia 3D fica sem efeito (vale o adendo dos controles do 0008) |
| Mockups de menus em pixel art (`docs/design/menus-tocaveis/`) | voltam a valer como **composicao e fluxo**; a aparencia final vem do kit de interface da esteira, com portao do dono por imagem |
| Alvo de toque de 24 px logicos | **mantido** (a UI volta a ser montada em 320x180) |

## Nota (2026-12-20): pausa e alvo no quadro 480x270

- A pausa nao e mais a forma plana a 0,45 da tabela: e a pastilha opaca do kit, com o glifo de pausa. Stick e ataque
  seguem como forma plana semitransparente (0,45).
- O alvo de 24 px logicos da tabela vale so para 320x180. No quadro 480x270 o alvo e 48 dp, convertido em runtime com
  teto. Ver o adendo de 2026-12-20 do [ADR 0011](0011-resolucao-logica-480x270-e-mundo-em-subviewport.md).

## Consequencias

- **Positivas:** um padrao so, escrito; raca nova = arquivo de parametros + paleta; camera e direcao ajustaveis no
  codigo sem refazer arte; sem atlas de 8 direcoes por raca; sem risco de licenca de insumo de IA; a luta nao precisa
  migrar para fisica 3D; a UI volta a ser `Control` 2D (mais barata que cena 3D).
- **Negativas / trade-offs:** a prova 3D, os scripts de Blender e o trabalho do ADR 0008/0009 sao descartados; cada
  galo em cena custa 3 passes de render num quadro pequeno; o repo passa a guardar `.glb` gerado; a arte depende da
  esteira do dev-workspace para ser produzida ou alterada.
- **Riscos aceitos:**
  - Celular nao medido (mitigacao: medida antes do primeiro build, com reabertura deste ADR).
  - Faltam 8 racas; Galo 16 Bits e Galo 3D pedem corpo em caixas, que o galo-base ainda nao tem como parametro.
  - Defeito conhecido do modelo nos clipes de pulo e aterrissagem (pecas de 3 a 7 px fora do lugar); a luta nao usa
    esses clipes.

## Alternativas consideradas

- **Manter o 3D low-poly pintado a mao (ADR 0008):** descartada pelo dono; os modelos nao atendem a estetica.
- **Sprite em 8 direcoes por raca (sem modelo no jogo):** medida e descartada. Quadro minimo de 96 px; 10 clipes com
  espelho dao atlas de 4800 px de altura (acima do limite de 4096 de aparelho fraco), por raca; mudar a camera refaz
  toda a arte.
- **Modelo 3D liso ou toon em resolucao cheia:** mostrados ao dono no mesmo comparativo; ele escolheu o toon pixel.
- **Gerar o `.glb` no build a partir da spec:** descartada; o build e o CI dependeriam do dev-workspace e de Python.
