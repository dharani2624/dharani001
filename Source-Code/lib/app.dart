import 'package:flutter/material.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'providers/urbania_controller.dart';
import 'screens/onboarding_screen.dart';
import 'screens/shell_screen.dart';

class UrbaniaApp extends StatelessWidget {
  final UrbaniaController controller;

  const UrbaniaApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: controller.themeMode,
          builder: (context, child) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                textScaler: TextScaler.linear(controller.textScale),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: controller.isLoading
              ? const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                )
              : controller.loadError != null
                  ? Scaffold(
                      body: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.error_outline, size: 48),
                              const SizedBox(height: 12),
                              Text(
                                controller.loadError!,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              FilledButton(
                                onPressed: controller.initialize,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : controller.onboardingComplete
                      ? ShellScreen(controller: controller)
                      : OnboardingScreen(controller: controller),
        );
      },
    );
  }
}
