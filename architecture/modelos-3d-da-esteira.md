# Modelos 3D das raças gerados pela esteira

## Contexto

Cada raça tem em `assets/modelos/<raca>/` um `.glb` e um `.materiais.json` gerados pela esteira de sprites do
dev-workspace (`esteira-sprites/`, ferramenta `modelo.py`/`malha.py`) a partir da spec da raça. O jogo só lê esses
arquivos; o build e o CI não dependem da esteira ([ADR 0010](../docs/adr/0010-direcao-visual-toon-pixel-da-esteira.md)).

## Regras

- **Import com `animation/fps = 1000`.** A esteira grava as chaves das animações em milissegundos (ex.: 0,08 s, 0,18 s).
  Com o padrão do Godot (30 fps) o import reamostra o clipe e as chaves caem entre amostras: a pose do osso sai errada
  (ex.: o olho em X do `lose`). Cada `.glb.import` traz `animation/fps=1000`, e o `[importer_defaults]` do
  `project.godot` aplica o mesmo valor a raça nova que ainda não tem `.import`.
- **Voxel do `.glb` = voxel da esteira.** O `malha.py` grava o tamanho do voxel em `asset.extras.voxel` do `.glb`. O
  teste `test/test_modelos_voxel.gd` exige que todo `assets/modelos/*/*.glb` tenha o voxel da constante
  `VOXEL_ESTEIRA`, espelho do `voxel` de `esteira-sprites/jogos/rinha-de-galo/modelo.toml`.

## Integração

- Atualizar um modelo: rodar o `modelo.py` da esteira para a spec da raça e copiar o `.glb` e o `.materiais.json` da
  saída para `assets/modelos/<raca>/` (a esteira não copia sozinha).
- Mudar o voxel na esteira exige, no mesmo commit do jogo, regerar os 12 `.glb` e atualizar `VOXEL_ESTEIRA`; senão o
  teste reprova citando a raça.

## Gotchas

- Apagar um `.glb.import` troca o uid do recurso; para mudar opção de import, edite o `.import` existente.
- `test/test_modelos_fps.gd` compara os tempos de chave do `lose` gravados no `.glb` com os do `Animation` importado;
  ele reprova se o `fps` do import voltar a 30.
