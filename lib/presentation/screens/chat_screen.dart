import 'dart:async';
import 'dart:io';

import 'package:english_edu/core/chat_images/image_data_url.dart';
import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/core/localization/strings.dart';
import 'package:english_edu/core/stt/speech_input_port.dart';
import 'package:english_edu/core/tts/tts_service.dart';
import 'package:english_edu/domain/entities/chat_message.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/chat_role.dart';
import 'package:english_edu/presentation/achievement_events.dart';
import 'package:english_edu/presentation/widgets/ai_avatar.dart';
import 'package:english_edu/presentation/widgets/assistant_markdown.dart';
import 'package:english_edu/presentation/widgets/chat_history_drawer.dart';
import 'package:english_edu/presentation/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Значение пункта меню «Очистить историю».
const _clearAction = 'clear';

/// Доля ширины экрана, которую занимает пузырь сообщения.
const _maxBubbleWidthFactor = 0.8;

/// Размер аватарки у пузыря сообщения (Phase 41).
const _bubbleAvatarSize = 32.0;

/// Размер миниатюры изображения в пузыре пользователя (Phase 76a).
const _bubbleImageSize = 160.0;

/// Размер иконки «Прослушать» в пузыре ассистента (Phase 76b).
const _bubbleTtsIconSize = 20.0;

/// Диаметр кнопки push-to-talk в голосовом режиме (Phase 76c).
const _voiceButtonSize = 96.0;

/// Размер крупного аватара Маффина в шапке голосового режима (Phase 76c).
const _voiceAvatarSize = 96.0;

/// Фиксированный слот partial-текста над PTT-кнопкой (Phase 77c):
/// место занято всегда — кнопка не сдвигается при появлении текста.
const _voicePartialSlotHeight = 24.0;

/// Фиксированный слот под PTT-кнопкой (Phase 77c): подсказка/«Стоп» TTS.
const _voiceActionSlotHeight = 48.0;

/// Лимит сессии голосового захвата (Phase 76c): страховка от «зажал навсегда».
const _voiceListenFor = Duration(seconds: 30);

/// Автостоп по паузе в голосовом режиме (Phase 76c).
const _voicePauseFor = Duration(seconds: 2);

/// Период пульсации точек индикатора «печатает» (Phase 64b).
const _typingPulseDuration = Duration(milliseconds: 1200);

/// Шаг печати ответа посимвольно (Phase 64b).
const _typewriterTick = Duration(milliseconds: 20);

/// Максимум шагов печати: длинные ответы печатаются группами символов,
/// чтобы анимация не длилась дольше ~2 секунд (Phase 64b).
const _typewriterMaxTicks = 100;

/// Чат с AI-помощником (Phase 25a, ADR-041).
///
/// История хранится локально; сеть используется только по явной отправке
/// сообщения. Приветствие — заглушка UI, в БД не сохраняется.
class ChatScreen extends ConsumerStatefulWidget {
  /// Создаёт экран чата; [initialContext] предзаполняет поле ввода.
  const ChatScreen({this.initialContext, super.key});

  /// Начальный запрос от карточки слова (Phase 39d): пользователь сразу
  /// отправляет его или редактирует. null — пустое поле ввода.
  final String? initialContext;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<ChatMessage> _messages = [];
  bool _isSending = false;

  /// Голосовой ввод (Phase 75a): идёт распознавание / ошибка для tooltip.
  bool _isListening = false;
  String? _micError;

  /// Голосовой режим (Phase 76c): из настроек; initialContext форсирует
  /// текстовый режим на это открытие (вопрос про слово нужно редактировать).
  bool _voiceMode = false;

  /// Распознанный текст голосового захвата: partial во время слушания,
  /// последний полученный — для автоотправки на onDone.
  String _voiceText = '';

  /// Кнопка отпущена во время prepare(): сессию не начинаем.
  bool _pttReleased = false;

  /// «Стоп» во время слушания: автоотправку отменяем (явное прерывание).
  bool _cancelVoiceSend = false;

  /// Один onDone на сессию (77b): платформа шлёт notListening и done,
  /// повторный onDone не должен отправлять повторно или показывать SnackBar.
  bool _voiceFinalHandled = false;

  /// Длительность удержания PTT (77b): короткий тап не даёт SnackBar.
  final Stopwatch _voiceHoldWatch = Stopwatch();

  /// Минимальное удержание для SnackBar о пустом результате (77b).
  static const Duration _voiceMinHold = Duration(milliseconds: 500);

  /// Throttle голосовых SnackBar (77b): не чаще одного раза в 3 с.
  static const Duration _voiceSnackBarThrottle = Duration(seconds: 3);

  /// Момент последнего голосового SnackBar (throttle, 77b).
  DateTime? _lastVoiceSnackBarAt;

  /// Сообщение о недоступности STT уже показано (один раз за жизнь экрана).
  bool _voiceSttUnavailableShown = false;

  /// Точка нажатия PTT (77c): от неё считается дельта свайпа.
  Offset? _pttDownPosition;

  /// Свайп-отмена взведена (77c): порог превышен, отпускание отменяет.
  bool _pttCancelArmed = false;

  /// Порог свайп-отмены (77c): влево/вверх на столько px и больше.
  static const double _pttSwipeCancelThreshold = 80;

  /// Текст поля до диктовки: распознавание дописывает, а не затирает.
  String _dictationBase = '';

  /// Локальная копия прикреплённого изображения (Phase 76a); null — нет.
  String? _pendingImagePath;

  /// Кэш порта для dispose: ref в dispose небезопасен (Riverpod 3).
  SpeechInputPort? _stt;

  /// Сообщение, которое озвучивается (Phase 76b); null — тишина. Состояние
  /// на экране, а не в пузыре: ListView перерабатывает пузыри при скролле.
  int? _speakingMessageId;

  /// Кэш сервиса TTS для dispose: ref в dispose небезопасен (Riverpod 3).
  TtsService? _tts;

  /// dispose уже начался: колбэки распознавания не должны звать setState
  /// (mounted во время dispose ещё true, но элемент уже defunct).
  bool _disposed = false;

  /// Сообщение, которое печатается в UI посимвольно (64b): только свежий
  /// ответ, история показывается сразу. В БД ответ уже сохранён целиком.
  int? _animatingMessageId;

  /// Активная сессия (ADR-046); null — новый пустой чат, сессия создастся
  /// при первой отправке.
  int? _activeSessionId;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialContext;
    if (initial != null && initial.isNotEmpty) {
      _controller.text = initial;
    }
    unawaited(_restoreSession());
    unawaited(_loadVoiceMode());
  }

  /// Голосовой режим из настроек (76c); initialContext форсирует текстовый
  /// режим на это открытие, сохранённая настройка не меняется.
  Future<void> _loadVoiceMode() async {
    final initial = widget.initialContext;
    if (initial != null && initial.isNotEmpty) {
      return;
    }
    final settings = await ref.read(settingsRepositoryProvider).get();
    if (!mounted) {
      return;
    }
    setState(() => _voiceMode = settings.voiceMode);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stt = ref.read(speechInputProvider);
    _tts = ref.read(ttsProvider);
  }

  @override
  void dispose() {
    _disposed = true;
    // Вне сессии stop — no-op; listening-сессия не переживает экран.
    unawaited(_stt?.stop());
    // Уход с экрана останавливает озвучку, но не уничтожает движок
    // (Phase 74): idle-dispose 60 с / disposeNow в фоне решают сами.
    unawaited(_tts?.stop());
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Открывает последний активный диалог (DeepSeek-style, ADR-046).
  /// initialContext от карточки слова начинает новый чат: вопрос про
  /// конкретное слово не должен продолжать старый диалог.
  Future<void> _restoreSession() async {
    final initial = widget.initialContext;
    if (initial != null && initial.isNotEmpty) {
      return;
    }
    try {
      final recent = await ref
          .read(chatSessionRepositoryProvider)
          .getMostRecent();
      if (!mounted || recent == null) {
        return;
      }
      setState(() => _activeSessionId = recent.id);
      await _loadHistory();
    } on Object catch (_) {
      if (!mounted) {
        return;
      }
      final lang = ref.read(languageProvider).value ?? AppLanguage.ru;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(S.chatHistoryLoadFailed(lang))));
    }
  }

  Future<void> _loadHistory() async {
    final sessionId = _activeSessionId;
    if (sessionId == null) {
      setState(() => _messages = []);
      return;
    }
    try {
      final messages = await ref.read(chatHistoryProvider(sessionId).future);
      if (!mounted) {
        return;
      }
      setState(() => _messages = messages);
      _scrollToBottom();
    } on Object catch (_) {
      if (!mounted) {
        return;
      }
      final lang = ref.read(languageProvider).value ?? AppLanguage.ru;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(S.chatHistoryLoadFailed(lang))));
    }
  }

  /// Выбор из drawer: закрывает панель и загружает диалог (null — новый чат).
  void _onSessionSelected(int? sessionId) {
    Navigator.of(context).pop();
    setState(() {
      _activeSessionId = sessionId;
      _messages = [];
      _animatingMessageId = null;
    });
    unawaited(_loadHistory());
  }

  /// Микрофон (Phase 75a): idle → listening → idle; ошибки — SnackBar.
  Future<void> _toggleMic() async {
    final stt = ref.read(speechInputProvider);
    final lang = ref.read(languageProvider).value ?? AppLanguage.ru;
    if (_isListening) {
      await stt.stop();
      return;
    }
    final ready = await stt.prepare();
    if (!mounted) {
      return;
    }
    if (!ready) {
      final permitted = await stt.hasPermission();
      if (!mounted) {
        return;
      }
      final message = permitted
          ? S.sttUnavailable(lang)
          : S.sttPermission(lang);
      setState(() => _micError = message);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    _dictationBase = _controller.text.trim();
    setState(() {
      _isListening = true;
      _micError = null;
    });
    await stt.start(
      onResult: (result) {
        if (_disposed || !mounted) {
          return;
        }
        final text = _dictationBase.isEmpty
            ? result.text
            : '$_dictationBase ${result.text}';
        _controller.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      },
      onDone: () {
        if (!_disposed && mounted) {
          setState(() => _isListening = false);
        }
      },
      onError: (message) {
        if (_disposed || !mounted) {
          return;
        }
        setState(() {
          _isListening = false;
          _micError = message;
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(S.sttFailed(lang, message))));
      },
    );
  }

  /// Переключатель голосового режима (76c): персист в настройки; выключение
  /// во время слушания/озвучки останавливает STT и TTS.
  Future<void> _toggleVoiceMode() async {
    final next = !_voiceMode;
    if (!next) {
      if (_isListening) {
        // Выключение режима отменяет автоотправку: onDone увидит флаг.
        _cancelVoiceSend = true;
        unawaited(_stt?.stop());
      }
      if (_speakingMessageId != null) {
        unawaited(_tts?.stop());
      }
      setState(() {
        _isListening = false;
        _speakingMessageId = null;
        _voiceText = '';
      });
    }
    setState(() => _voiceMode = next);
    try {
      final repository = ref.read(settingsRepositoryProvider);
      final settings = await repository.get();
      await repository.save(settings.copyWith(voiceMode: next));
      ref.invalidate(settingsProvider);
    } on Object catch (error, stack) {
      ref.read(loggerProvider).warn('Voice mode save failed', error, stack);
      if (mounted) {
        final lang = ref.read(languageProvider).value ?? AppLanguage.ru;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(S.saveFailed(lang))));
      }
    }
  }

  /// Нажатие push-to-talk (76c): прерывает озвучку и начинает захват речи.
  Future<void> _startVoiceCapture() async {
    if (_isSending || _isListening) {
      return;
    }
    final lang = ref.read(languageProvider).value ?? AppLanguage.ru;
    if (_speakingMessageId != null) {
      // Нажатие во время озвучки прерывает ответ — как у голосовых ассистентов.
      unawaited(_tts?.stop());
      setState(() => _speakingMessageId = null);
    }
    _pttReleased = false;
    _cancelVoiceSend = false;
    _voiceFinalHandled = false;
    setState(() => _voiceText = '');
    final stt = ref.read(speechInputProvider);
    final ready = await stt.prepare();
    if (_disposed || !mounted) {
      return;
    }
    if (!ready) {
      // prepare не различает «нет разрешения» и «нет сервиса»: одно
      // сообщение на оба случая, один раз за жизнь экрана (77b).
      if (!_voiceSttUnavailableShown) {
        _voiceSttUnavailableShown = true;
        _showVoiceSnackBar(S.chatVoiceSttUnavailable(lang));
      }
      return;
    }
    if (_pttReleased) {
      // Отпустили во время prepare: сессию не начинаем.
      return;
    }
    _voiceHoldWatch
      ..reset()
      ..start();
    setState(() {
      _isListening = true;
      _micError = null;
    });
    await stt.start(
      listenFor: _voiceListenFor,
      pauseFor: _voicePauseFor,
      onResult: (result) {
        if (_disposed || !mounted) {
          return;
        }
        setState(() => _voiceText = result.text);
      },
      onDone: () {
        if (_disposed || !mounted || _voiceFinalHandled) {
          return;
        }
        _voiceFinalHandled = true;
        final held = _voiceHoldWatch.elapsed;
        final cancelled = _cancelVoiceSend;
        _cancelVoiceSend = false;
        final text = _voiceText.trim();
        setState(() {
          _isListening = false;
          _voiceText = '';
          _pttCancelArmed = false;
        });
        // Выключение режима или «Стоп» отменяют автоотправку.
        if (!_voiceMode || cancelled) {
          return;
        }
        if (text.isNotEmpty) {
          unawaited(_sendText(text));
          return;
        }
        // Короткий тап — не ошибка: SnackBar нет (77b).
        if (held >= _voiceMinHold) {
          _showVoiceSnackBar(S.chatVoiceEmpty(lang));
        }
      },
      onError: (message) {
        if (_disposed || !mounted) {
          return;
        }
        _voiceFinalHandled = true;
        setState(() {
          _isListening = false;
          _voiceText = '';
          _micError = message;
        });
        _showVoiceSnackBar(S.sttFailed(lang, message));
      },
    );
  }

  /// Отпускание push-to-talk (76c): stop → финальный текст → автоотправка
  /// в onDone. Если prepare ещё идёт — флаг не даст начать сессию.
  void _releaseVoiceCapture() {
    _pttReleased = true;
    if (mounted) {
      setState(() => _pttCancelArmed = false);
    }
    if (_isListening) {
      unawaited(ref.read(speechInputProvider).stop());
    }
  }

  /// Нажатие PTT (77c): запоминаем точку для дельты свайпа и начинаем захват.
  void _onPttDown(Offset position) {
    _pttDownPosition = position;
    if (mounted) {
      setState(() => _pttCancelArmed = false);
    }
    unawaited(_startVoiceCapture());
  }

  /// Движение пальца (77c): свайп влево/вверх за порог взводит отмену;
  /// возврат в порог снимает её (поведение Telegram).
  void _onPttMove(Offset position) {
    final down = _pttDownPosition;
    if (down == null) {
      return;
    }
    final delta = position - down;
    final armed =
        delta.dx <= -_pttSwipeCancelThreshold ||
        delta.dy <= -_pttSwipeCancelThreshold;
    if (armed != _pttCancelArmed && mounted) {
      setState(() => _pttCancelArmed = armed);
    }
  }

  /// Отпускание PTT (77c): взведённая отмена — без отправки,
  /// иначе автоотправка.
  void _onPttEnd({required bool cancel}) {
    _pttDownPosition = null;
    if (cancel) {
      _cancelVoiceCapture();
    } else {
      _releaseVoiceCapture();
    }
  }

  /// Свайп-отмена (77c): STT остановлен, partial сброшен, статус «Ваш ход»,
  /// ничего не отправляется и TTS не запускается (onDone видит отмену).
  void _cancelVoiceCapture() {
    _cancelVoiceSend = true;
    _pttReleased = true;
    if (mounted) {
      setState(() {
        _pttCancelArmed = false;
        _voiceText = '';
      });
    }
    if (_isListening) {
      unawaited(ref.read(speechInputProvider).stop());
    }
  }

  /// «Стоп» голосового режима (76c): прерывает и озвучку, и слушание;
  /// автоотправка при прерванном слушании не выполняется.
  void _stopVoice() {
    if (_isListening) {
      _cancelVoiceSend = true;
      unawaited(ref.read(speechInputProvider).stop());
    }
    if (_speakingMessageId != null) {
      unawaited(ref.read(ttsProvider).stop());
      setState(() => _speakingMessageId = null);
    }
  }

  /// Голосовой SnackBar (77b): очистка очереди + throttle — не чаще одного
  /// раза в [_voiceSnackBarThrottle], без спама при повторных событиях.
  void _showVoiceSnackBar(String message) {
    final now = DateTime.now();
    final last = _lastVoiceSnackBarAt;
    if (last != null && now.difference(last) < _voiceSnackBarThrottle) {
      return;
    }
    _lastVoiceSnackBarAt = now;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Статус голосового режима (76c): слушание → запрос → озвучка → idle.
  String _voiceStatus(AppLanguage lang) {
    if (_isListening) {
      return S.chatStatusListening(lang);
    }
    if (_isSending) {
      return S.chatStatusThinking(lang);
    }
    if (_speakingMessageId != null) {
      return S.chatStatusSpeaking(lang);
    }
    return S.chatStatusYourTurn(lang);
  }

  /// Скрепка (Phase 76a): sheet «Камера»/«Галерея» → превью над полем.
  Future<void> _attach() async {
    final lang = ref.read(languageProvider).value ?? AppLanguage.ru;
    final fromCamera = await showModalBottomSheet<bool>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                S.chatAttachSheetTitle(lang),
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            ListTile(
              key: const Key('chat-pick-camera'),
              leading: const Icon(Icons.photo_camera),
              title: Text(S.chatAttachCamera(lang)),
              onTap: () => Navigator.of(sheetContext).pop(true),
            ),
            ListTile(
              key: const Key('chat-pick-gallery'),
              leading: const Icon(Icons.photo_library),
              title: Text(S.chatAttachGallery(lang)),
              onTap: () => Navigator.of(sheetContext).pop(false),
            ),
          ],
        ),
      ),
    );
    if (fromCamera == null || !mounted) {
      return;
    }
    try {
      final picked = await ref
          .read(chatImagePickerProvider)
          .pick(fromCamera: fromCamera);
      if (picked == null || !mounted) {
        return;
      }
      final saved = await ref
          .read(chatImageStorageProvider)
          .saveImage(File(picked));
      if (!mounted) {
        return;
      }
      setState(() => _pendingImagePath = saved);
      if (_controller.text.trim().isEmpty) {
        _controller.text = S.chatImageDefaultCaption(lang);
      }
    } on Object catch (error, stack) {
      ref.read(loggerProvider).warn('Chat image pick failed', error, stack);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(S.chatImagePickFailed(lang))));
      }
    }
  }

  /// Крестик превью: убирает изображение и удаляет локальную копию.
  void _removeImage() {
    final path = _pendingImagePath;
    if (path == null) {
      return;
    }
    setState(() => _pendingImagePath = null);
    unawaited(ref.read(chatImageStorageProvider).deleteImage(path));
  }

  /// «Прослушать» у пузыря ассистента (Phase 76b): повторный тап останавливает
  /// озвучку, первый — запускает [_speakMessage].
  Future<void> _toggleMessageTts(ChatMessage message) async {
    if (_speakingMessageId == message.id) {
      await ref.read(ttsProvider).stop();
      if (mounted) {
        setState(() => _speakingMessageId = null);
      }
      return;
    }
    await _speakMessage(message);
  }

  /// Озвучка ответа (76b/76c): экипированный голос, скорость из настроек.
  ///
  /// Очистка Markdown — внутри speakText (единая точка для 76b/76c),
  /// сюда передаётся content как есть. Ошибка движка не ломает чат.
  /// Общая для кнопки пузыря и автоозвучки голосового режима.
  Future<void> _speakMessage(ChatMessage message) async {
    final lang = ref.read(languageProvider).value ?? AppLanguage.ru;
    setState(() => _speakingMessageId = message.id);
    try {
      final voice = await ref.read(equippedVoiceProvider.future);
      final settings = await ref.read(settingsRepositoryProvider).get();
      await ref
          .read(ttsProvider)
          .speakText(message.content, voiceId: voice, speed: settings.ttsSpeed);
    } on Object catch (error, stack) {
      ref.read(loggerProvider).warn('Chat TTS failed', error, stack);
      if (mounted) {
        final text = S.ttsErrorDetail(error, lang, fallback: S.ttsFailed(lang));
        // В голосовом режиме — через throttle/clearSnackBars (77b).
        if (_voiceMode) {
          _showVoiceSnackBar(text);
        } else {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(text)));
        }
      }
    } finally {
      // Более новый тап уже переключил состояние — не затираем его.
      if (mounted && _speakingMessageId == message.id) {
        setState(() => _speakingMessageId = null);
      }
    }
  }

  Future<void> _send() async {
    final lang = ref.read(languageProvider).value ?? AppLanguage.ru;
    final imagePath = _pendingImagePath;
    var text = _controller.text.trim();
    if (imagePath != null && text.isEmpty) {
      // Подпись по умолчанию на языке приложения (Phase 76a).
      text = S.chatImageDefaultCaption(lang);
    }
    await _sendText(text, imagePath: imagePath);
  }

  /// Ядро отправки (76c): общее для кнопки «Отправить» и автоотправки
  /// голосового режима. В голосовом режиме после успеха озвучивает ответ.
  Future<void> _sendText(String text, {String? imagePath}) async {
    final lang = ref.read(languageProvider).value ?? AppLanguage.ru;
    if (_isSending || text.isEmpty) {
      return;
    }
    if (_isListening) {
      // Отправка во время диктовки: останавливаем распознавание.
      unawaited(_stt?.stop());
      setState(() => _isListening = false);
    }
    setState(() => _isSending = true);
    var succeeded = false;
    // До usecase сообщение не сохраняется: при ошибке кодирования/лимита
    // копия изображения — сирота и удаляется (77a).
    var enteredUsecase = false;
    try {
      // base64 в изоляте: 2–5 МБ не фризит UI (Phase 76a).
      final imageBase64 = imagePath == null
          ? null
          : await encodeImageAsDataUrl(imagePath);
      enteredUsecase = true;
      final reply = await ref.read(sendChatMessageProvider)(
        text,
        sessionId: _activeSessionId,
        imagePath: imagePath,
        imageBase64: imageBase64,
      );
      succeeded = true;
      _controller.clear();
      if (mounted) {
        setState(() {
          _activeSessionId = reply.sessionId;
          _pendingImagePath = null;
        });
      }
      // Сообщение отправлено: сессия для «Чемпиона», проверка «Маффин-фаната».
      unawaited(recordGameSession(ref, gameType: 'chat'));
      if (mounted) {
        unawaited(checkAndShowAchievements(context, ref));
      }
    } on ImageTooLargeException catch (_) {
      // encodeImageAsDataUrl или гард AiClient: больше лимита vision (77a).
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(S.chatImageTooLarge(lang))));
      }
    } on ImageEncodingException catch (_) {
      // Сбой чтения/кодирования в изоляте (77a): понятный текст вместо
      // сырой ошибки, состояние сброшено в finally.
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(S.chatImageEncodeFailed(lang))));
      }
    } on Object catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(S.chatReplyFailed(lang))));
      }
    } finally {
      // Скрепка разблокируется при любом исходе, до любых await (77a):
      // перезагрузка истории не должна держать ввод заблокированным.
      if (mounted) {
        setState(() {
          _isSending = false;
          _pendingImagePath = null;
        });
      } else {
        _isSending = false;
        _pendingImagePath = null;
      }
      // Файл-сирота: сообщение не сохранено (ошибка до usecase) — копия
      // не нужна. Файл сохранённого сообщения не удаляем: на него
      // ссылается миниатюра в истории.
      if (mounted && imagePath != null && !enteredUsecase) {
        unawaited(ref.read(chatImageStorageProvider).deleteImage(imagePath));
      }
      if (mounted) {
        // При ошибке AI новая сессия уже создана и сообщение пользователя
        // сохранено: подхватываем её, чтобы следующая отправка не создала
        // дубль диалога.
        if (_activeSessionId == null) {
          final recent = await ref
              .read(chatSessionRepositoryProvider)
              .getMostRecent();
          if (mounted && recent != null) {
            setState(() => _activeSessionId = recent.id);
          }
        }
        final sessionId = _activeSessionId;
        // Перезагружаем и при ошибке: сообщение пользователя уже сохранено.
        if (sessionId != null) {
          ref.invalidate(chatHistoryProvider(sessionId));
        }
        ref.invalidate(chatSessionsProvider);
        await _loadHistory();
        setState(() {
          // Свежий ответ печатается в UI; в БД он уже сохранён (64b).
          if (succeeded &&
              _messages.isNotEmpty &&
              _messages.last.role == ChatRole.assistant) {
            _animatingMessageId = _messages.last.id;
          }
        });
        _scrollToBottom();
        // Автоозвучка голосового режима (76c): тот же speakText, что и
        // кнопка 76b — очистка Markdown и скорость не дублируются.
        if (succeeded &&
            _voiceMode &&
            _messages.isNotEmpty &&
            _messages.last.role == ChatRole.assistant) {
          unawaited(_speakMessage(_messages.last));
        }
      }
    }
  }

  Future<void> _clearHistory() async {
    final lang = ref.read(languageProvider).value ?? AppLanguage.ru;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.chatClearTitle(lang)),
        content: Text(S.chatClearBody(lang)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(S.cancel(lang)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(S.chatClear(lang)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    final sessionId = _activeSessionId;
    if (sessionId == null) {
      return;
    }
    await ref.read(chatRepositoryProvider).clear(sessionId);
    ref.invalidate(chatHistoryProvider(sessionId));
    await _loadHistory();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) {
        return;
      }
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lang = ref.watch(languageProvider).value ?? AppLanguage.ru;
    final showGreeting = _messages.isEmpty;
    final greetingOffset = showGreeting ? 1 : 0;
    final itemCount = _messages.length + greetingOffset + (_isSending ? 1 : 0);

    return Scaffold(
      drawer: ChatHistoryDrawer(
        activeSessionId: _activeSessionId,
        onSelected: _onSessionSelected,
      ),
      appBar: AppBar(
        // Phase 44: только заголовок «Маффин»; аватар убран из AppBar,
        // маскот остаётся в пузырях сообщений и приветствии.
        title: Text(S.assistant(lang)),
        actions: [
          IconButton(
            key: const Key('chat-voice-mode-toggle'),
            tooltip: _voiceMode
                ? S.chatVoiceModeOffTooltip(lang)
                : S.chatVoiceModeOnTooltip(lang),
            icon: Icon(_voiceMode ? Icons.keyboard : Icons.record_voice_over),
            onPressed: () => unawaited(_toggleVoiceMode()),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == _clearAction) {
                unawaited(_clearHistory());
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _clearAction,
                child: Text(S.chatClearHistory(lang)),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (_voiceMode)
            _VoiceHeader(
              status: _voiceStatus(lang),
              busy: _isSending || _speakingMessageId != null,
            ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: itemCount,
              itemBuilder: (context, index) {
                if (showGreeting && index == 0) {
                  return _GreetingBubble(lang: lang);
                }
                final messageIndex = index - greetingOffset;
                if (messageIndex >= _messages.length) {
                  return const _TypingIndicator();
                }
                final message = _messages[messageIndex];
                return _MessageBubble(
                  key: ValueKey(message.id),
                  message: message,
                  lang: lang,
                  animate: message.id == _animatingMessageId,
                  speaking: message.id == _speakingMessageId,
                  onTtsTap: () => unawaited(_toggleMessageTts(message)),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: _voiceMode
                  ? _VoicePanel(
                      lang: lang,
                      listening: _isListening,
                      speaking: _speakingMessageId != null,
                      cancelArmed: _pttCancelArmed,
                      partial: _voiceText,
                      onHoldStart: _onPttDown,
                      onHoldMove: _onPttMove,
                      onHoldEnd: _onPttEnd,
                      onStop: _stopVoice,
                    )
                  : _buildTextPanel(scheme, lang),
            ),
          ),
        ],
      ),
    );
  }

  /// Панель текстового режима (75a/76a): превью, поле, скрепка, микрофон,
  /// отправка. В голосовом режиме скрыта целиком — без дублей микрофонов.
  Widget _buildTextPanel(ColorScheme scheme, AppLanguage lang) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (_pendingImagePath != null) ...[
        _ImagePreview(
          key: const Key('chat-image-preview'),
          path: _pendingImagePath!,
          removeTooltip: S.chatImageRemoveTooltip(lang),
          onRemove: _isSending ? null : _removeImage,
        ),
        const SizedBox(height: 8),
      ],
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              minLines: 1,
              maxLines: 4,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                hintText: S.chatHint(lang),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            key: const Key('chat-attach-button'),
            tooltip: S.chatAttachTooltip(lang),
            icon: const Icon(Icons.attach_file),
            color: scheme.primary,
            onPressed: _isSending ? null : _attach,
          ),
          const SizedBox(width: 8),
          IconButton(
            key: const Key('chat-mic-button'),
            tooltip: _isListening
                ? S.sttStopTooltip(lang)
                : (_micError ?? S.sttMicTooltip(lang)),
            icon: Icon(
              _isListening
                  ? Icons.stop
                  : (_micError != null ? Icons.mic_off : Icons.mic),
            ),
            color: _isListening ? scheme.error : scheme.primary,
            onPressed: _isSending ? null : _toggleMic,
          ),
          const SizedBox(width: 8),
          IconButton(
            key: const Key('chat-send-button'),
            icon: const Icon(Icons.send),
            color: scheme.primary,
            onPressed: _isSending ? null : _send,
          ),
        ],
      ),
    ],
  );
}

/// Пузырь одного сообщения: user справа, assistant слева.
class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.lang,
    this.animate = false,
    this.speaking = false,
    this.onTtsTap,
    super.key,
  });

  final ChatMessage message;

  /// Язык интерфейса для tooltip кнопки озвучки (Phase 76b).
  final AppLanguage lang;

  /// Печатать ли ответ посимвольно (64b): только свежий ответ API.
  final bool animate;

  /// Озвучивается ли это сообщение (Phase 76b): иконка stop вместо play.
  final bool speaking;

  /// Тап по кнопке «Прослушать» (Phase 76b).
  final VoidCallback? onTtsTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isUser = message.role == ChatRole.user;
    final bubble = Container(
      padding: const EdgeInsets.all(16),
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * _maxBubbleWidthFactor,
      ),
      decoration: BoxDecoration(
        color: isUser ? scheme.primary : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: isUser
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (message.imagePath != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(message.imagePath!),
                      width: _bubbleImageSize,
                      height: _bubbleImageSize,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox(
                        width: _bubbleImageSize,
                        height: _bubbleImageSize,
                        child: Icon(Icons.broken_image),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  message.content,
                  style: TextStyle(color: scheme.onPrimary),
                ),
              ],
            )
          // Ответы модели — Markdown (Phase 45, ADR-047); свежий ответ
          // печатается посимвольно (64b), история показывается сразу.
          // «Прослушать» (76b) — только у ассистента с непустым текстом.
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (animate)
                  _TypewriterMarkdown(data: message.content)
                else
                  AssistantMarkdown(data: message.content),
                if (message.content.trim().isNotEmpty)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        key: Key('message-tts-button-${message.id}'),
                        tooltip: speaking
                            ? S.chatTtsStopTooltip(lang)
                            : S.chatTtsListenTooltip(lang),
                        icon: Icon(speaking ? Icons.stop : Icons.volume_up),
                        iconSize: _bubbleTtsIconSize,
                        visualDensity: VisualDensity.compact,
                        color: scheme.onSurfaceVariant,
                        onPressed: onTtsTap,
                      ),
                    ],
                  ),
              ],
            ),
    );
    // Аватарки как в мессенджере (Phase 41): ассистент слева, пользователь
    // справа. Аватарки пузырей статичны (animated: false) — без тикера
    // на каждое сообщение.
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            const AiAvatar(size: _bubbleAvatarSize, animated: false),
            const SizedBox(width: 8),
          ],
          Flexible(child: bubble),
          if (isUser) ...[
            const SizedBox(width: 8),
            // Реальный аватар профиля (Phase 42): файл, инициалы или иконка.
            const UserAvatar(size: _bubbleAvatarSize),
          ],
        ],
      ),
    );
  }
}

/// Превью прикреплённого изображения над полем ввода (Phase 76a).
class _ImagePreview extends StatelessWidget {
  const _ImagePreview({
    required this.path,
    required this.removeTooltip,
    required this.onRemove,
    super.key,
  });

  final String path;
  final String removeTooltip;
  final VoidCallback? onRemove;

  static const double _size = 60;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: _size,
      height: _size,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              File(path),
              width: _size,
              height: _size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.broken_image, size: _size),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              key: const Key('chat-image-remove'),
              tooltip: removeTooltip,
              iconSize: 14,
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(
                backgroundColor: scheme.surfaceContainerHighest,
              ),
              onPressed: onRemove,
              icon: const Icon(Icons.close),
            ),
          ),
        ],
      ),
    );
  }
}

/// Приветствие-заглушка: только UI, в БД не сохраняется.
class _GreetingBubble extends StatelessWidget {
  const _GreetingBubble({required this.lang});

  final AppLanguage lang;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const AiAvatar(size: _bubbleAvatarSize, animated: false),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(16),
              constraints: BoxConstraints(
                maxWidth:
                    MediaQuery.sizeOf(context).width * _maxBubbleWidthFactor,
              ),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                S.chatGreeting(lang),
                style: TextStyle(color: scheme.onSurface),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Индикатор «помощник печатает»: три пульсирующие точки (Phase 64b).
///
/// Пульсация уважает системный запрет анимаций (accessibility): при запрете
/// точки статичны, а pumpAndSettle в тестах завершается. Индикатор
/// транзиентный — удаляется вместе с ответом, тикер не переживает его.
class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _typingPulseDuration,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Треугольная волна 0→1→0 со сдвигом фазы для каждой точки.
  double _pulse(int index) {
    final t = (_controller.value - index * 0.2) % 1.0;
    return t < 0.5 ? t * 2 : (1 - t) * 2;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final animated = !MediaQuery.disableAnimationsOf(context);
    return Align(
      key: const Key('chat-typing-indicator'),
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Opacity(
                  opacity: animated ? 0.25 + 0.75 * _pulse(i) : 1,
                  child: Transform.scale(
                    scale: animated ? 0.8 + 0.4 * _pulse(i) : 1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: scheme.onSurfaceVariant,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Печать ответа посимвольно (Phase 64b): только UI, в БД ответ уже
/// сохранён целиком. При запрете анимаций текст показывается сразу.
///
/// Шаг адаптивный: короткие ответы печатаются по символу за 20 мс,
/// длинные — группами, чтобы анимация укладывалась в ~2 секунды.
class _TypewriterMarkdown extends StatefulWidget {
  const _TypewriterMarkdown({required this.data});

  final String data;

  @override
  State<_TypewriterMarkdown> createState() => _TypewriterMarkdownState();
}

class _TypewriterMarkdownState extends State<_TypewriterMarkdown> {
  int _revealed = 0;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_TypewriterMarkdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) {
      _timer?.cancel();
      _timer = null;
      _revealed = 0;
      _sync();
    }
  }

  void _sync() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _timer?.cancel();
      _timer = null;
      if (_revealed != widget.data.length) {
        setState(() => _revealed = widget.data.length);
      }
      return;
    }
    if (_timer != null || _revealed >= widget.data.length) {
      return;
    }
    final step = _stepFor(widget.data.length);
    _timer = Timer.periodic(_typewriterTick, (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        final next = _revealed + step;
        _revealed = next >= widget.data.length ? widget.data.length : next;
      });
      if (_revealed >= widget.data.length) {
        _timer?.cancel();
        _timer = null;
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      AssistantMarkdown(data: widget.data.substring(0, _revealed));
}

/// Шаг печати: не больше [_typewriterMaxTicks] шагов на весь ответ.
int _stepFor(int length) {
  final step = (length / _typewriterMaxTicks).ceil();
  return step < 1 ? 1 : step;
}

/// Шапка голосового режима (Phase 76c): крупный Маффин + статус.
///
/// [busy] — «Думаю…»/«Отвечаю…»: аватар в talking-режиме. Partial-текст
/// перенесён в панель над кнопкой (77c) — шапка не меняет высоту.
class _VoiceHeader extends StatelessWidget {
  const _VoiceHeader({required this.status, required this.busy});

  final String status;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AiAvatar(size: _voiceAvatarSize, isTalking: busy),
          const SizedBox(height: 4),
          Text(
            status,
            key: const Key('chat-voice-status'),
            style: theme.textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}

/// Панель голосового режима (Phase 76c; 77c — Telegram-паттерн).
///
/// Стабильный layout: слот partial над кнопкой и слот подсказки/«Стоп» под
/// ней заняты всегда — кнопка не двигается при смене состояния. Во время
/// слушания «Стоп» нет (отмена — свайпом влево/вверх за порог); «Стоп»
/// остаётся только для прерывания озвучки TTS.
///
/// Жесты через Listener (сырые pointer-события): нажатие — запись,
/// движение — отслеживание свайпа, отпускание — отправка или отмена.
class _VoicePanel extends StatelessWidget {
  const _VoicePanel({
    required this.lang,
    required this.listening,
    required this.speaking,
    required this.cancelArmed,
    required this.partial,
    required this.onHoldStart,
    required this.onHoldMove,
    required this.onHoldEnd,
    required this.onStop,
  });

  final AppLanguage lang;
  final bool listening;
  final bool speaking;
  final bool cancelArmed;
  final String partial;
  final void Function(Offset position) onHoldStart;
  final void Function(Offset position) onHoldMove;
  final void Function({required bool cancel}) onHoldEnd;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final String hint;
    if (speaking) {
      hint = '';
    } else if (listening) {
      hint = cancelArmed
          ? S.chatVoiceCancelArmed(lang)
          : S.chatVoiceReleaseHint(lang);
    } else {
      hint = S.chatVoiceHoldHint(lang);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Фиксированный слот partial: кнопка не сдвигается при появлении
        // распознанного текста (77c).
        SizedBox(
          height: _voicePartialSlotHeight,
          child: partial.isEmpty
              ? null
              : Center(
                  child: Text(
                    partial,
                    key: const Key('chat-voice-partial'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 8),
        Listener(
          key: const Key('chat-voice-ptt-button'),
          onPointerDown: (event) => onHoldStart(event.position),
          onPointerMove: (event) => onHoldMove(event.position),
          onPointerUp: (_) => onHoldEnd(cancel: cancelArmed),
          onPointerCancel: (_) => onHoldEnd(cancel: true),
          child: Container(
            width: _voiceButtonSize,
            height: _voiceButtonSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: listening ? scheme.error : scheme.primary,
            ),
            child: Icon(
              cancelArmed
                  ? Icons.close
                  : (listening ? Icons.mic : Icons.mic_none),
              size: 40,
              color: listening ? scheme.onError : scheme.onPrimary,
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Фиксированный слот: подсказка при записи/idle, «Стоп» только при
        // озвучке TTS (77c). Во время слушания других кнопок нет.
        SizedBox(
          height: _voiceActionSlotHeight,
          child: Center(
            child: speaking
                ? OutlinedButton.icon(
                    key: const Key('chat-voice-stop'),
                    onPressed: onStop,
                    icon: const Icon(Icons.stop, size: 18),
                    label: Text(S.chatVoiceStop(lang)),
                  )
                : Text(
                    hint,
                    key: const Key('chat-voice-hint'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: listening && cancelArmed
                          ? scheme.error
                          : scheme.onSurfaceVariant,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
