import 'package:carnalyzer/services/atualizacao_app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('versions are compared number by number', () {
    expect(compararVersoes('1.10.0', '1.2.0'), greaterThan(0));
    expect(compararVersoes('v1.0.0', '1.0.0'), 0);
    expect(compararVersoes('1.0.1', '1.0.0+5'), greaterThan(0));
    expect(compararVersoes('0.9', '1.0.0'), lessThan(0));
  });
}
