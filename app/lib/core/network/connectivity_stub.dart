import 'dart:async';

/// Cadangan untuk platform tak dikenal: dianggap selalu online.
Future<bool> checkOnline() async => true;

Stream<bool> onlineChanges() => const Stream<bool>.empty();
