import 'dart:async';

import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await AlchemistConfig.runWithConfig(
    config: AlchemistConfig(
      platformGoldensConfig: const PlatformGoldensConfig(
        enabled: true,
        // A sombra borrada não é desenhada de forma idêntica em toda arquitetura
        // (arm64 x x86_64) e o alchemist avisa que o desenho da sombra não é
        // estável. Desenhada como bloco sólido, a variante de plataforma compara
        // só o que é estável e passa nas duas arquiteturas. `lib/` não muda: o
        // flag global é ligado só durante o golden test e restaurado no `finally`.
        renderShadows: false,
      ),
      theme: ThemeData.light(),
      ciGoldensConfig: const CiGoldensConfig(
        enabled: true,
      ),
    ),
    run: testMain,
  );
}
