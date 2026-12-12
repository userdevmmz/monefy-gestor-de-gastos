/// Una moneda que el usuario puede elegir.
class Moneda {
  final String codigo; // 'MXN'
  final String nombre; // 'Peso mexicano'
  final String simbolo; // '$'
  final String miles; // separador de miles
  final String decimal; // separador decimal
  final bool simboloAlFinal; // true: "1.200 €"
  final String? _pdfAlterno; // símbolo alterno para el PDF (opcional)

  const Moneda(
    this.codigo,
    this.nombre,
    this.simbolo, {
    String? simboloPdf,
    this.miles = ',',
    this.decimal = '.',
    this.simboloAlFinal = false,
  }) : _pdfAlterno = simboloPdf;

  /// Símbolo para el PDF: la fuente básica del PDF puede no dibujar algunos símbolos.
  String get simboloPdf => _pdfAlterno ?? simbolo;

  static const Moneda porDefecto = Moneda('MXN', 'Peso mexicano', '\$');

  static const List<Moneda> todas = [
    Moneda('MXN', 'Peso mexicano', '\$'),
    Moneda('USD', 'Dólar estadounidense', 'US\$'),
    Moneda('EUR', 'Euro', '€', simboloPdf: 'EUR', miles: '.', decimal: ',', simboloAlFinal: true),
    Moneda('COP', 'Peso colombiano', '\$', miles: '.', decimal: ','),
    Moneda('ARS', 'Peso argentino', '\$', miles: '.', decimal: ','),
    Moneda('CLP', 'Peso chileno', '\$', miles: '.', decimal: ','),
    Moneda('PEN', 'Sol peruano', 'S/'),
    Moneda('BRL', 'Real brasileño', 'R\$', miles: '.', decimal: ','),
    Moneda('UYU', 'Peso uruguayo', '\$U', miles: '.', decimal: ','),
    Moneda('GBP', 'Libra esterlina', '£'),
  ];

  /// La moneda que se está usando ahora en toda la app.
  static Moneda actual = porDefecto;

  static Moneda porCodigo(String? codigo) {
    for (final m in todas) {
      if (m.codigo == codigo) return m;
    }
    return porDefecto;
  }

  /// Da formato a un monto con el símbolo y los separadores de la moneda actual.
  static String formatear(double v, {int decimales = 0, bool pdf = false}) {
    final m = actual;
    final partes = v.abs().toStringAsFixed(decimales).split('.');
    final entero = partes[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => m.miles);
    final numero = partes.length > 1 ? '$entero${m.decimal}${partes[1]}' : entero;
    final simbolo = pdf ? m.simboloPdf : m.simbolo;
    return m.simboloAlFinal ? '$numero $simbolo' : '$simbolo$numero';
  }
}