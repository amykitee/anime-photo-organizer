import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_album_offline/app.dart';

void main() {
  testWidgets('home shell renders the new showcase navigation', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: SmartAlbumApp()));

    await tester.pump();

    expect(find.text('格式'), findsOneWidget);
    expect(find.text('内容'), findsOneWidget);
    expect(find.text('星级'), findsOneWidget);
    expect(find.text('全部'), findsOneWidget);
  });
}
