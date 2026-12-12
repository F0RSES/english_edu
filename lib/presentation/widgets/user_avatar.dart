import 'dart:io';

import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/presentation/widgets/avatar_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Максимум слов никнейма, из которых берутся инициалы.
const _maxInitialsWords = 2;

/// Доля размера аватара для fallback-иконки.
const _iconSizeFactor = 0.6;

/// Доля размера аватара для шрифта инициалов.
const _initialsFontSizeFactor = 0.4;

/// Аватар пользователя в пузырях чата (Phase 42).
///
/// Файл из профиля (ADR-044); если файла нет — инициалы никнейма,
/// если никнейма нет — иконка. Данные — из `settingsProvider`.
class UserAvatar extends ConsumerStatefulWidget {
  /// Создаёт аватар диаметром [size] логических пикселей.
  const UserAvatar({required this.size, this.showFrame = true, super.key});

  /// Диаметр аватара.
  final double size;

  /// Рисовать ли экипированную рамку: превью магазина (60a) рисует свою,
  /// и вторая рамка поверх неё не нужна.
  final bool showFrame;

  @override
  ConsumerState<UserAvatar> createState() => _UserAvatarState();
}

class _UserAvatarState extends ConsumerState<UserAvatar> {
  /// Кэш загрузки файла: новый Future на каждый build сбрасывал
  /// FutureBuilder в waiting и мигал fallback'ом при смене рамки (62a).
  Future<File?>? _avatarFuture;
  String? _avatarPath;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final settings = ref.watch(settingsProvider).value;
    final initials = _initialsOf(settings?.nickname);
    final fallback = CircleAvatar(
      radius: widget.size / 2,
      backgroundColor: scheme.secondaryContainer,
      child: initials == null
          ? Icon(
              Icons.person,
              size: widget.size * _iconSizeFactor,
              color: scheme.onSecondaryContainer,
            )
          : Text(
              initials,
              style: TextStyle(
                color: scheme.onSecondaryContainer,
                fontSize: widget.size * _initialsFontSizeFactor,
                fontWeight: FontWeight.bold,
              ),
            ),
    );
    final avatarPath = settings?.avatarPath;
    if (avatarPath != _avatarPath) {
      _avatarPath = avatarPath;
      _avatarFuture = avatarPath == null
          ? null
          : ref.read(avatarStorageProvider).getAvatarFile(avatarPath);
    }
    // Структура одинакова при любом showFrame: AvatarFrame сам гасит рамку,
    // поддерево не пересоздаётся и аватар не мерцает (63a).
    final Widget content;
    if (avatarPath == null) {
      content = fallback;
    } else {
      // Отсутствующий файл (например, после импорта снимка) даёт fallback,
      // а не ошибку загрузки изображения — паттерн ProfileScreen.
      content = FutureBuilder<File?>(
        future: _avatarFuture,
        builder: (context, snapshot) {
          final file = snapshot.data;
          if (file == null) {
            return fallback;
          }
          return _AvatarImage(file: file, size: widget.size);
        },
      );
    }
    return AvatarFrame(enabled: widget.showFrame, child: content);
  }

  /// Первые буквы до двух слов никнейма; null — никнейма нет.
  String? _initialsOf(String? nickname) {
    final trimmed = nickname?.trim() ?? '';
    if (trimmed.isEmpty) {
      return null;
    }
    final words = trimmed.split(RegExp(r'\s+'));
    return words
        .take(_maxInitialsWords)
        .map((word) => word.substring(0, 1))
        .join()
        .toUpperCase();
  }
}

/// Файловый аватар: отдельный виджет, не зависящий от рамки (63a).
///
/// gaplessPlayback держит старый кадр до загрузки нового — смена декораций
/// вокруг не мигает.
class _AvatarImage extends StatelessWidget {
  const _AvatarImage({required this.file, required this.size});

  final File file;
  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(
    child: Image.file(
      file,
      width: size,
      height: size,
      fit: BoxFit.cover,
      gaplessPlayback: true,
    ),
  );
}
