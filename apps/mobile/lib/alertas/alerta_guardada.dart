class AlertaGuardada {
  const AlertaGuardada({
    required this.id,
    required this.uid,
    required this.termino,
    required this.objetivoCentavos,
    required this.activa,
    required this.creado,
  });

  final String id;
  final String uid;
  final String termino;
  final int objetivoCentavos;
  final bool activa;
  final String creado;

  Map<String, Object?> aMapa() => {
        'uid': uid,
        'termino': termino,
        'objetivo_centavos': objetivoCentavos,
        'activa': activa,
        'creado': creado,
      };

  factory AlertaGuardada.desdeMapa(String id, Map<String, Object?> mapa) {
    return AlertaGuardada(
      id: id,
      uid: mapa['uid'] as String? ?? '',
      termino: mapa['termino'] as String? ?? '',
      objetivoCentavos: (mapa['objetivo_centavos'] as num?)?.toInt() ?? 0,
      activa: mapa['activa'] as bool? ?? true,
      creado: mapa['creado'] as String? ?? '',
    );
  }

  AlertaGuardada copiarCon({
    String? termino,
    int? objetivoCentavos,
    bool? activa,
  }) {
    return AlertaGuardada(
      id: id,
      uid: uid,
      termino: termino ?? this.termino,
      objetivoCentavos: objetivoCentavos ?? this.objetivoCentavos,
      activa: activa ?? this.activa,
      creado: creado,
    );
  }
}
