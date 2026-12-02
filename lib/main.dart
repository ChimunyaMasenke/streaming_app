import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/movie_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/download_provider.dart';
import 'screens/profile_selection_screen.dart';
import 'theme.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => MovieProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider(create: (_) => DownloadProvider()),
      ],
      child: const StreamApp(),
    ),
  );
}

class StreamApp extends StatelessWidget {
  const StreamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'COPPER STREAM',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const ProfileSelectionScreen(),
    );
  }
}
