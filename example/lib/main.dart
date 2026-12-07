import 'package:brick/brick.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const BrickExampleApp());
}

class BrickExampleApp extends StatelessWidget {
  const BrickExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    final count = Rx<int>(0);
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Brick example')),
        body: Obx(() => Center(child: Text('Count: ${count.value}'))),
        floatingActionButton: FloatingActionButton(
          onPressed: () => count.value++,
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}
