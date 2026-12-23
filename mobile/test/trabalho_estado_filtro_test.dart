import 'package:flutter_test/flutter_test.dart';

import 'package:ficha7_app/pages/services/trabalho_estado_filtro.dart';

void main() {
  group('TrabalhoEstadoFiltro', () {
    test('matches the production dashboard states', () {
      expect(
        TrabalhoEstadoFiltro.corresponde('production', 'Em Processamento'),
        isTrue,
      );
      expect(
        TrabalhoEstadoFiltro.corresponde('production', 'Em Prova'),
        isTrue,
      );
      expect(
        TrabalhoEstadoFiltro.corresponde('production', 'Por Iniciar'),
        isFalse,
      );
    });

    test('matches active and completed client work consistently', () {
      expect(
        TrabalhoEstadoFiltro.corresponde('active', 'Em Avaliação'),
        isTrue,
      );
      expect(TrabalhoEstadoFiltro.corresponde('active', 'Entregue'), isFalse);
      expect(
        TrabalhoEstadoFiltro.corresponde('completed', 'Concluído'),
        isTrue,
      );
    });
  });
}
