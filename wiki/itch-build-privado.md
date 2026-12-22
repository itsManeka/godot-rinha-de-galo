# Publicar o build web privado no itch.io

Passos manuais para gerar o build web de release do Super Galo Fighter Alpha Zero, conferir o zip e enviá-lo à página privada
`itsmaneka/super-galo-fighter-alpha-zero` no itch.io (https://itsmaneka.itch.io/super-galo-fighter-alpha-zero).

## Pre-requisitos

- Conta no itch.io com acesso à página `itsmaneka/super-galo-fighter-alpha-zero`. A página já existe; não crie outra.
- [Godot 4.7.2](https://godotengine.org/) com os export templates da mesma versão instalados. O comando `godot` deve
  estar no PATH, ou o caminho do executável deve ser informado em `GODOT_PATH`.
- [Node.js](https://nodejs.org/) 22 (a mesma versão usada na CI).
- [butler](https://itch.io/docs/butler/installing.html), a ferramenta de linha de comando oficial do itch.io. Confira a
  instalação com `butler -V`.
- Credencial do butler. O caminho padrão é rodar `butler login` uma vez: o butler abre o navegador, você autoriza e
  ele guarda a credencial no perfil do usuário (`~/.config/itch/butler_creds`), fora do repo. Como alternativa (CI ou
  máquina sem navegador), gere uma chave em https://itch.io/user/settings/api-keys e defina a variável de ambiente
  `BUTLER_API_KEY` na sessão; se ela existir, o butler a usa no lugar da credencial salva. Nunca grave a chave no repo
  ou em script.

Todos os comandos abaixo rodam na raiz do repo.

## Passos

1. Gere o build de release, valide a pasta e crie o zip, sem enviar nada:

   ```
   node scripts/itch-push.mjs --so-zip
   ```

   O script exporta o preset `Web` em `export/web/index.html`, confere os arquivos e cria `export/rinha-web.zip`. Para
   reaproveitar uma exportação já feita, use `--sem-export` junto com `--so-zip`.

2. Se o Godot não estiver no PATH, informe o executável antes do comando. No PowerShell:

   ```
   $env:GODOT_PATH = "<caminho do Godot.exe>"
   ```

3. Confira o envio sem publicar. Sem `--publicar`, o butler roda com `--dry-run` e nada é enviado:

   ```
   $env:ITCH_DESTINO = "itsmaneka/super-galo-fighter-alpha-zero"
   node scripts/itch-push.mjs
   ```

   O destino também pode ser passado como argumento, no lugar de `ITCH_DESTINO`:
   `node scripts/itch-push.mjs itsmaneka/super-galo-fighter-alpha-zero`. O destino segue o formato `usuario/jogo`. O
   canal é sempre `html5`.

4. Envie de fato somente quando decidir publicar. Com `--publicar`, o script envia o zip ao canal `html5` da página,
   usando a credencial do `butler login` (ou a `BUTLER_API_KEY`, se estiver definida):

   ```
   $env:ITCH_DESTINO = "itsmaneka/super-galo-fighter-alpha-zero"
   node scripts/itch-push.mjs --publicar
   ```

5. Configure a página no painel do itch.io:
   - Em **Kind of project**, escolha **HTML** (a doc oficial chama de *HTML Game*).
   - No upload do zip (canal `html5`), mantenha marcada a caixa **This file will be played in the browser**.
   - Em **Embed in page**, use **dimensions of the viewport** de **960x540** (escala inteira 2x de 480x270) e marque
     **Mobile Friendly** e **Fullscreen Button**. Para o celular, escolha o modo de lançamento **Click to launch in
     fullscreen**.
   - Visibilidade: **Draft** (recomendado): acessível só por quem edita o projeto e por quem tem o link secreto. Como
     alternativa, **Restricted**: só pessoas aprovadas, com senha.

O preset `Web` do projeto já traz a configuração de navegador: `viewport-fit=cover` no `meta viewport` do HTML,
`canvas_resize_policy=2` (o canvas acompanha a janela) e `thread_support=false` (o export não usa threads, então o itch
não precisa de cabeçalhos de isolamento de origem). Não é preciso alterar nada no painel por causa disso.

## Verificacao

- `node scripts/itch-push.mjs --so-zip` termina com código 0 e imprime `zip valido: export/rinha-web.zip`.
- O comando sem `--publicar` termina com código 0 e imprime `dry-run concluido (use --publicar para enviar)`.
- Depois de publicar, o link privado da página abre, o jogo inicia no navegador e o botão de tela cheia funciona.
- No celular, o jogo deve abrir em tela cheia pelo modo de lançamento **Click to launch in fullscreen**. Essa checagem
  exige um aparelho real e fica com quem publica.

## Troubleshooting

- **`butler nao encontrado no PATH`**: o butler não está instalado ou não está no PATH. Instale pela
  [documentação oficial](https://itch.io/docs/butler/installing.html) e confira com `butler -V`.
- **`export do godot falhou`**: o Godot não foi encontrado ou o export terminou com erro. Confira `GODOT_PATH`, a versão
  4.7.2 e os export templates instalados. Mensagens de erro do Godot aparecem logo abaixo da linha de falha.
- **`--publicar exige destino`**: o destino (`ITCH_DESTINO` ou o argumento `usuario/jogo`) não foi definido. Nada é
  executado nesse caso.
- **`destino invalido`**: o destino não está no formato `usuario/jogo` (só letras, números, `.`, `_` e `-`, sem começar
  por `-` e sem `.` ou `..` como usuário ou jogo). Nada é executado nesse caso.
- **`pasta export/web invalida`**: a pasta exportada não passou na validação. Rode o comando sem `--sem-export` para
  exportar de novo.
- **`zip invalido`**: o zip não tem `index.html` na raiz. Gere o build de novo e confirme o conteúdo de `export/web`.
- **`butler saiu com codigo N`**: o butler recusou o envio. Confira se a credencial (`butler login` ou
  `BUTLER_API_KEY`) é válida e se ela tem acesso à página `itsmaneka/super-galo-fighter-alpha-zero`. Para trocar a
  conta salva, rode `butler logout` e depois `butler login`.
- **`opcao desconhecida`**: use uma das opções listadas por `node scripts/itch-push.mjs --ajuda`.
