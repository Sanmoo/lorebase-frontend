# 1. O Ambiente da fábrica sem Android SDK, sem Java e com o navegador ancorado no Playwright do `e2e/`

- Status: aceito
- Data: 2026-12-11
- Issue: #27 (e o limite de camada da #18)

## Contexto

O Builder precisa publicar Evidência visual no PR, e o app é Flutter: a captura sai de um build web aberto num navegador headless.
O Ambiente da fábrica não tinha Node nem navegador, então cada Execução baixava os dois — 200 MB de Node e 340 MB de Chromium
headless shell, ou 641 MB do Chromium completo — num disco de 7,8 GB que **é** a imagem da MicroVM, sem segundo volume. Na #15 isso
encheu o disco e o `make codegen` falhou com `No space left on device`.

Apagar arquivos numa camada posterior não devolve espaço: a imagem base não encolhe. E a imagem base (`ghcr.io/cirruslabs/flutter`)
carrega 1,3 GB de Android SDK e Java 21 que o gate não usa: `make check` é `flutter test`, `dart analyze` e `build_runner`, e o build
web não passa por Java.

## Decisão

1. **Multi-stage.** A imagem do Flutter continua sendo a fonte do SDK, porque o Flutter não publica tarball arm64, mas não é mais a
   base da imagem final. O estágio final é uma `ubuntu:24.04` limpa: Android SDK, Java e mise ficam de fora.
2. **Do SDK do Flutter só ficam `bin/` e `packages/`**, sem os artefatos de engine de Android e iOS, `dev/`, `engine/`, `examples/` e
   `docs/`. O corte acontece no estágio de origem, e as três árvores grandes viajam em camadas próprias, tiradas direto da imagem
   base: nenhuma camada escrita chega perto da camada de 1,82 GB que o adapter `lambda` não conseguiu gravar (#18).
3. **Node 24.21.0** do tarball oficial, escolhido por `dpkg --print-architecture` e conferido por SHA-256 na construção.
4. **Chromium headless shell**, não o Chromium completo, na revisão do Playwright travada em `e2e/package-lock.json`. A versão é
   declarada uma vez, em `ARG PLAYWRIGHT_VERSION`, e um teste (`test/factory/playwright_version_test.dart`) reprova o gate quando ela
   diverge do lock.
5. **Nada de variável de ambiente no tempo de execução.** A fábrica roda cada comando com um ambiente quase vazio, então o navegador é
   encontrado pelo diretório padrão do Playwright (`$HOME/.cache/ms-playwright`), que a imagem liga a `/opt/ms-playwright`. `/opt` é
   somente leitura para o Builder, o que também faz `make e2e-install` falhar alto em vez de baixar 641 MB por cima do disco.

## Consequências

- O gate não muda: `make check` continua unit/widget/golden, sem navegador, e o `flutter test` roda em qualquer arquitetura.
- Nenhum fluxo Android roda na fábrica (`flutter build apk`, `sdkmanager`, licenças), e o `AGENTS.md` já registra que a validação em
  dispositivo real não acontece aqui. Quem precisar de build Android usa a máquina de desenvolvimento, com o `mise.toml`.
- O `make e2e-browser-smoke` é a prova de que o Ambiente serve para Evidência visual; ele grava o PNG em `/tmp` por padrão e em
  `/artifacts/evidence/` quando é isso que a fábrica coleta.
- Trocar o Playwright passa a ser um passo duplo e verificado, em vez de uma divergência silenciosa.
- Se uma versão futura do Playwright parar de publicar o headless shell para `linux-arm64`, o build do Ambiente falha na construção,
  com o `npx playwright install` dizendo o que faltou — não é improviso dentro do Dockerfile.

## Alternativas descartadas

- **Trocar a imagem base por outra**: o Flutter não publica tarball Linux arm64 (a entrada `linux-arm64` do `mise.toml` aponta para
  uma URL 404), e o Daytona (amd64) e o lambda (arm64) precisam da mesma imagem.
- **Aceitar menos de 1 GB livre**: o disco é o mesmo da Execução inteira; era o problema, não o sintoma.
- **Apagar o Android SDK numa camada posterior**: não reduz a imagem, porque a camada que apaga não encolhe as anteriores.
- **Pré-instalar as dependências do `e2e/` na imagem**: `npm ci` é do e2e e muda com o lock; a imagem só carrega Node e o navegador.
