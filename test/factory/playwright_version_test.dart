// A versão do Chromium headless shell que a imagem da fábrica instala vem do Playwright que o `e2e/` usa.
//
// O `.factory/Dockerfile` declara a versão num único lugar (`ARG PLAYWRIGHT_VERSION`) e instala o navegador dessa versão; o
// `e2e/package-lock.json` trava o Playwright do repositório. Quando as duas divergem, a imagem passa a trazer um navegador que o
// `e2e/` não espera, e nada além deste teste percebe: a divergência não quebra nada até alguém rodar um cenário. Este teste roda no
// `flutter test`, portanto no gate, e não precisa de Node nem de navegador.
//
// Ele lê dois arquivos da raiz do repositório, o que nenhum outro teste do projeto fazia. O `flutter test` roda a partir da raiz do
// pacote (`make check` roda na raiz), então os caminhos abaixo são relativos a ela; se o teste falhar dizendo que não achou um dos
// arquivos, o problema é de onde ele foi executado, não das versões.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _dockerfilePath = '.factory/Dockerfile';
const _lockfilePath = 'e2e/package-lock.json';

String _read(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    fail('não achei $path a partir de ${Directory.current.path}: rode o teste na raiz do repositório');
  }
  return file.readAsStringSync();
}

/// A versão do Playwright declarada na imagem: a linha `ARG PLAYWRIGHT_VERSION=<versão>` do `.factory/Dockerfile`.
String _playwrightVersionOfImage(String dockerfile) {
  final match = RegExp(r'^ARG PLAYWRIGHT_VERSION=(\S+)$', multiLine: true).firstMatch(dockerfile);
  if (match == null) {
    fail('não achei a linha "ARG PLAYWRIGHT_VERSION=<versão>" em $_dockerfilePath');
  }
  return match.group(1)!;
}

/// A versão do Playwright travada para o `e2e/`: o pacote `playwright-core`, que é quem baixa o navegador.
String _playwrightVersionOfE2e(String lockfile) {
  final packages = (jsonDecode(lockfile) as Map<String, dynamic>)['packages'] as Map<String, dynamic>;
  final playwrightCore = packages['node_modules/playwright-core'] as Map<String, dynamic>?;
  final version = playwrightCore?['version'];
  if (version is! String) {
    fail('não achei a versão de node_modules/playwright-core em $_lockfilePath');
  }
  return version;
}

/// A linha do Dockerfile que instala o navegador, para conferir que ela usa a versão declarada em vez de repeti-la.
bool _installCommandUsesDeclaredVersion(String dockerfile) => RegExp(
  r'playwright@\$\{PLAYWRIGHT_VERSION\}[^\n]*install[^\n]*--only-shell',
).hasMatch(dockerfile);

void main() {
  test('a versão do Playwright da imagem da fábrica confere com a do e2e/package-lock.json', () {
    final imageVersion = _playwrightVersionOfImage(_read(_dockerfilePath));
    final e2eVersion = _playwrightVersionOfE2e(_read(_lockfilePath));

    expect(
      imageVersion,
      e2eVersion,
      reason:
          'o navegador da imagem ($_dockerfilePath) está na versão $imageVersion e o Playwright do '
          '$_lockfilePath na $e2eVersion; atualize os dois juntos',
    );
  });

  test('o Dockerfile instala o navegador na versão que declara', () {
    expect(
      _installCommandUsesDeclaredVersion(_read(_dockerfilePath)),
      isTrue,
      reason:
          'a instalação do navegador em $_dockerfilePath não usa \${PLAYWRIGHT_VERSION}: uma versão escrita à mão '
          'escapa da comparação com o $_lockfilePath',
    );
  });
}
