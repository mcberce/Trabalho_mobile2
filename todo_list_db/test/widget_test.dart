import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renderiza uma tela basica', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text('Lista de Tarefas'),
          ),
        ),
      ),
    );

    expect(find.text('Lista de Tarefas'), findsOneWidget);
  });
}
