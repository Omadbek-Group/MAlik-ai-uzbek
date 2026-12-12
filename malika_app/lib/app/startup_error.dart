import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Xizmatlar yuklanayotganda ko'rsatiladigan ekran.
class StartupLoadingApp extends StatelessWidget {
  const StartupLoadingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00B8D4),
          brightness: Brightness.dark,
        ),
      ),
      home: const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Malika yuklanmoqda...'),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ilova ishga tusha olmasa, qora ekran o'rniga xatoni ko'rsatadi.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({
    super.key,
    required this.step,
    required this.error,
    required this.stack,
  });

  final String step;
  final Object error;
  final StackTrace stack;

  String get _report => 'Bosqich: $step\nXato: $error\n\n$stack';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Malika',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00B8D4),
          brightness: Brightness.dark,
        ),
      ),
      home: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Malika ishga tushmadi')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text("To'xtagan joy: $step",
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              SelectableText('$error'),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.copy),
                label: const Text('Xatoni nusxalash'),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: _report));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Nusxalandi')),
                  );
                },
              ),
              const SizedBox(height: 16),
              SelectableText('$stack',
                  style: const TextStyle(fontSize: 11, fontFamily: 'monospace')),
            ],
          ),
        ),
      ),
    );
  }
}
