class TrabalhoEstadoFiltro {
  static bool corresponde(String? filtro, String estado) {
    if (filtro == null || filtro.isEmpty) return true;

    final normalized = estado.trim().toLowerCase();
    switch (filtro) {
      case 'active':
        return !_isCompleted(normalized) && !normalized.contains('cancel');
      case 'pending':
        return normalized.contains('pendente') ||
            normalized.contains('avalia') ||
            normalized.contains('aceitar');
      case 'production':
        return normalized.contains('process') ||
            normalized.contains('progres') ||
            normalized.contains('prova');
      case 'processing':
        return normalized.contains('process') || normalized.contains('progres');
      case 'to-start':
        return normalized.contains('por iniciar') || normalized == 'pendente';
      case 'waiting':
        return normalized.contains('espera') || normalized.contains('standby');
      case 'completed':
        return _isCompleted(normalized);
      default:
        return true;
    }
  }

  static String? label(String? filtro) {
    switch (filtro) {
      case 'active':
        return 'Pedidos ativos';
      case 'pending':
        return 'Por aceitar';
      case 'production':
        return 'Em produção';
      case 'processing':
        return 'Em execução';
      case 'to-start':
        return 'Por iniciar';
      case 'waiting':
        return 'Em espera';
      case 'completed':
        return 'Concluídos';
      default:
        return null;
    }
  }

  static bool _isCompleted(String normalized) =>
      normalized.contains('conclu') || normalized.contains('entreg');
}
