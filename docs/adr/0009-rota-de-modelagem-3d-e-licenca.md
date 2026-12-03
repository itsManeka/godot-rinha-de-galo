# 0009 — Rota de modelagem 3D (image-to-3D + Blender batch) e licenca dos insumos de IA

- **Status:** superado por [0010](0010-direcao-visual-toon-pixel-da-esteira.md)
- **Data:** 2026-12-02
- **Decisores:** itsManeka + Claude

## Contexto

O [ADR 0008](0008-direcao-visual-3d-low-poly.md) fez do 3D low-poly pintado a mao o estilo do jogo inteiro. O galo
aprovado (commit `6e63f56`) saiu de uma rota em tres etapas, toda fora do Godot:

1. **Concept 2D** gerado com Qwen-Image-2512 (GGUF Q4_K_S da unsloth, LoRA Lightning de 8 passos, text encoder e VAE
   reempacotados para ComfyUI), rodado no Kaggle.
2. **Malha** gerada pelo TRELLIS (image-to-3D, pesos `TRELLIS-image-large`) sobre o concept, com `to_glb` (decimacao e
   bake da textura), rodado no Kaggle.
3. **Rig, animacao e variantes** em Blender 5.x batch (`bpy`), por `tools/blender/galo_trellis.py`, que le os insumos
   versionados em `tools/blender/insumos/` e exporta `.glb` para o Godot. Sem rede e sem RNG.

Os dois insumos de IA estao versionados com sha256 em [tools/blender/LEIAME.md](../../tools/blender/LEIAME.md). Antes de
publicar qualquer coisa com eles, a licenca de cada componente da rota precisava ser lida.

## Decisao

1. **A rota fica:** concept (Qwen-Image) -> malha (TRELLIS) -> Blender batch -> `.glb` -> Godot. Scripts `bpy` sao a
   fonte do asset; os insumos de IA sao gerados uma vez e versionados com sha256.
2. **Licenca dos scripts:** MIT, cabecalho SPDX em cada script de `tools/blender/`. O `.glb` gerado herda as
   restricoes dos insumos (abaixo); nenhuma licenca propria foi atribuida a ele.
3. **Licenca dos insumos (leitura de 2026-12-02):**

   | Componente | Licenca | Uso comercial | Fonte |
   |---|---|---|---|
   | TRELLIS (codigo) | MIT; o README avisa que diffoctreerast e o FlexiCubes modificado "may have different licenses" | sim | https://github.com/microsoft/TRELLIS |
   | Pesos TRELLIS-image-large | MIT (metadado do Hugging Face) | sim | https://huggingface.co/JeffreyXiang/TRELLIS-image-large |
   | nvdiffrast | NVIDIA Source Code License (1-Way Commercial): "only may be used or intended for use non-commercially" | **nao** | https://github.com/NVlabs/nvdiffrast/blob/main/LICENSE.txt |
   | diff-gaussian-rasterization | Gaussian-Splatting License (Inria/MPII): proibe uso, exploracao e distribuicao comercial sem consentimento | **nao** | https://github.com/autonomousvision/mip-splatting/blob/main/LICENSE.md ; https://github.com/graphdeco-inria/gaussian-splatting/blob/main/LICENSE.md |
   | kaolin 0.16.0 | Apache 2.0 | sim | https://github.com/NVIDIAGameWorks/kaolin |
   | spconv | Apache 2.0 | sim | https://github.com/traveller59/spconv |
   | FlexiCubes (upstream) | Apache 2.0 | sim | https://github.com/nv-tlabs/FlexiCubes |
   | Qwen-Image-2512 | Apache 2.0 (metadado do Hugging Face) | sim | https://huggingface.co/Qwen/Qwen-Image-2512 |
   | GGUF da unsloth | Apache 2.0 (metadado do Hugging Face) | sim | https://huggingface.co/unsloth/Qwen-Image-2512-GGUF |
   | LoRA Lightning | Apache 2.0 (metadado do Hugging Face) | sim | https://huggingface.co/lightx2v/Qwen-Image-2512-Lightning |
   | Text encoder e VAE reempacotados | Apache 2.0 (metadado do Hugging Face) | sim, pelo metadado | https://huggingface.co/Comfy-Org/Qwen-Image_ComfyUI |

   Versao: os pesos e modelos acima sao os dos repositorios citados na data da leitura; o commit do TRELLIS usado no
   Kaggle nao foi registrado.

4. **Achado:** o `to_glb` do TRELLIS executa os dois componentes nao comerciais no bake da textura (nvdiffrast no
   `bake_texture` e diff-gaussian-rasterization no render multivista). A **textura** de `galo_trellis.glb` foi produzida
   executando software de licenca nao comercial. As duas licencas restringem o **uso** do software e nao falam da saida;
   se gerar um asset de um produto comercial conta como uso comercial e questao juridica que esta leitura nao responde.
   A cadeia do concept (Qwen) e toda Apache 2.0.
5. **Decisao do dono: manter o galo como esta e aceitar o risco ate a publicacao monetizada.** Build privado e tunel
   temporario nao sao publicacao comercial (sem receita, acesso restrito; leitura, nao parecer juridico). **Antes de
   qualquer publicacao com receita**, a textura do galo e refeita sem os dois componentes (geometria do TRELLIS mantida,
   textura projetada ou pintada no Blender a partir do concept), ou a rota troca de ferramenta.
6. **Requisitos herdados da prova para a luta 3D:**
   - pecas rigidas por osso: perna, asa, cabeca e cauda movem como pecas (peso 1.0 por osso ou malhas separadas
     presas ao osso), sem esticar a malha;
   - encaixes no modelo base para crista, cauda, barbela e tarso, atlas com regioes por mascara de padrao e angulo do
     corpo como parametro;
   - andar legivel visto de cima (o pe ainda some sob o corpo; passada exagerada, camera mais inclinada ou leitura
     pelas asas);
   - golpe com alvo e impacto (hoje le como investida).

## Consequencias

- **Positivas:** o asset e regeneravel por script a partir de insumos com sha256; a licenca de cada peca esta
  registrada com a fonte; o concept tem cadeia toda permissiva.
- **Negativas / trade-offs:** a textura atual tem de ser refeita antes de monetizar; a geracao depende de GPU no Kaggle,
  fora da maquina local.
- **Riscos aceitos (nao lidos ou nao conclusivos):**
  - licenca do fork do FlexiCubes usado pelo TRELLIS e do diffoctreerast;
  - licenca propria do Qwen2.5-VL (o text encoder so foi lido pelo metadado);
  - se `trellis/pipelines/*` (inferencia antes do `to_glb`) tambem chama nvdiffrast ou diff-gaussian-rasterization, o
    que decide se a **geometria** tambem passou por eles;
  - itens lidos so pelo metadado do Hugging Face, sem o arquivo de licenca;
  - uso comercial de saida gerada por software nao comercial (questao juridica aberta).

## Alternativas consideradas

- **Refazer a textura agora, sem os componentes nao comerciais:** adiada para antes da monetizacao; agora custaria uma
  rodada de arte sobre um galo ja aprovado.
- **Tirar o TRELLIS da rota (modelagem por script ou a mao):** o galo por script foi reprovado visualmente; fica como
  saida se a textura refeita nao servir.
- **Pedir consentimento comercial a NVIDIA e a Inria:** improvavel para projeto solo e fora do controle do projeto.
