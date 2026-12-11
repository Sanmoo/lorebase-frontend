#!/usr/bin/env node
// Prova de que este Ambiente serve para Evidência visual: abre o Chromium headless shell que a imagem serve e grava um PNG.
//
//   make e2e-browser-smoke                 # grava /tmp/browser-smoke.png
//   make e2e-browser-smoke OUT=<caminho>   # grava no caminho pedido (a fábrica coleta /artifacts/evidence/)
//
// O navegador vem da imagem, na revisão do Playwright travada em package-lock.json; nada é baixado aqui. Este script não entra no
// `make check`: o gate continua unit/widget/golden e não depende de navegador. Ele importa `playwright-core` de e2e/node_modules,
// então rode `cd e2e && npm ci` uma vez antes — e não `make e2e-install`, que também baixa o Chromium completo.
import { mkdir } from 'node:fs/promises';
import { homedir, arch, platform } from 'node:os';
import { dirname, join, resolve } from 'node:path';

const outputPath = resolve(process.argv[2] ?? '/tmp/browser-smoke.png');

// O Playwright acha o navegador pelo diretório que deriva de $HOME, sem variável de ambiente (a fábrica roda cada comando com um
// ambiente quase vazio). Quando o navegador não abre, é este caminho que interessa saber.
const defaultBrowsersPath = join(homedir(), '.cache', 'ms-playwright');

function fail(summary, detail) {
  console.error(`\n❌ ${summary}`);
  if (detail) console.error(`   ${detail}`);
  console.error(`   Caminho de saída pedido: ${outputPath}`);
  process.exit(1);
}

let chromium;
try {
  ({ chromium } = await import('playwright-core'));
} catch (error) {
  fail(
    'playwright-core não está instalado em e2e/node_modules.',
    `Rode \`cd e2e && npm ci\` na raiz do repositório e tente de novo. (${error.message})`,
  );
}

let browser;
try {
  browser = await chromium.launch();
} catch (error) {
  fail(
    `o Chromium headless shell não abriu (Playwright procurou em ${defaultBrowsersPath}).`,
    `Isso é falha de Ambiente, não do app: a imagem precisa trazer o navegador. Em máquina de desenvolvimento, ` +
      `\`npx playwright install --only-shell chromium\`. (${error.message.split('\n')[0]})`,
  );
}

try {
  const version = browser.version();
  const page = await browser.newPage({ viewport: { width: 880, height: 260 }, deviceScaleFactor: 2 });
  await page.setContent(`<!doctype html>
<html lang="pt-BR">
  <head><meta charset="utf-8"><title>Ambiente da fábrica</title></head>
  <body style="margin:0;font-family:system-ui,sans-serif;background:#101418;color:#f2f5f8;display:grid;place-items:center;height:260px">
    <main style="text-align:center">
      <h1 style="margin:0 0 8px;font-size:26px">Ambiente da fábrica</h1>
      <p style="margin:0;font-size:18px">Chromium headless shell ${version}</p>
      <p style="margin:6px 0 0;font-size:14px;opacity:.75">${platform()}/${arch()} — ${new Date().toISOString()}</p>
    </main>
  </body>
</html>`);
  await mkdir(dirname(outputPath), { recursive: true });
  await page.screenshot({ path: outputPath });
  console.log(`✅ Chromium headless shell ${version} abriu e gravou ${outputPath}`);
} catch (error) {
  fail('o navegador abriu, mas a captura falhou.', error.message);
} finally {
  await browser.close();
}
