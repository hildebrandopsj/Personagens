import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds the active app [Locale] (`pt` by default, switchable to `en`).
class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() => const Locale('pt');

  void toggle() {
    state = state.languageCode == 'pt'
        ? const Locale('en')
        : const Locale('pt');
  }

  void setLocale(Locale locale) {
    state = locale;
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);
