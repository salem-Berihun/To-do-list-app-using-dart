import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:to_do_list_app/main.dart';

void main() {
  testWidgets('Todo app loads initial tasks', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: TodoApp()));

    expect(find.text('My Tasks'), findsOneWidget);
    expect(find.text('Add Task'), findsOneWidget);
  });
}