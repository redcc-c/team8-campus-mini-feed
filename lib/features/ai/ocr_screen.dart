import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../widgets/campus_style.dart';
import 'benchmark.dart';
import 'text_recognizer.dart';

typedef OcrPhoto = ({String path, Uint8List bytes});
typedef PickOcrPhoto = Future<OcrPhoto?> Function(ImageSource source);

Future<OcrPhoto?> _pickWithPlugin(ImageSource source) async {
  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: 2048,
    maxHeight: 2048,
    imageQuality: 95,
    requestFullMetadata: false,
  );
  if (file == null) return null;
  return (path: file.path, bytes: await file.readAsBytes());
}

/// Reads text from a photo on the device and returns the reviewed text.
class OcrScreen extends StatefulWidget {
  const OcrScreen({
    required this.recognizer,
    required this.maxLength,
    this.pickPhoto = _pickWithPlugin,
    super.key,
  });

  final TextRecognizer recognizer;

  /// How many more characters the post can hold.
  final int maxLength;
  final PickOcrPhoto pickPhoto;

  @override
  State<OcrScreen> createState() => _OcrScreenState();
}

class _OcrScreenState extends State<OcrScreen> {
  static const _repeats = 10;

  final _text = TextEditingController();
  OcrPhoto? _photo;
  OcrResult? _result;
  LatencyStats? _stats;
  String? _error;
  bool _busy = false;
  bool _measuring = false;
  int _measured = 0;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final photo = await widget.pickPhoto(source);
      if (!mounted || photo == null) return;
      setState(() {
        _photo = photo;
        _result = null;
        _stats = null;
        _text.clear();
      });
      final result = await widget.recognizer.recognize(photo.path);
      if (!mounted) return;
      setState(() {
        _result = result;
        _text.text = result.text.trim();
      });
    } on OcrException catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } catch (_) {
      if (mounted) {
        setState(() => _error = '사진을 불러오지 못했어요. 권한을 확인하거나 다른 사진을 골라 주세요.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Repeats the same photo after the first run, which also loads the model.
  Future<void> _measure() async {
    final path = _photo!.path;
    setState(() {
      _busy = true;
      _measuring = true;
      _error = null;
      _stats = null;
      _measured = 0;
    });
    try {
      final times = <int>[];
      while (times.length < _repeats) {
        final result = await widget.recognizer.recognize(path);
        if (!mounted) return;
        times.add(result.inferenceMs.round());
        setState(() => _measured = times.length);
      }
      setState(() => _stats = LatencyStats.of(times));
    } on OcrException catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _measuring = false;
        });
      }
    }
  }

  String _message(OcrException error) => switch (error.code) {
    'MISSING' => '이 기기에서는 글자 인식을 사용할 수 없어요. 직접 입력해 주세요.',
    'BAD_IMAGE' => '사진 파일을 읽지 못했어요. 다른 사진을 골라 주세요.',
    _ => '글자를 인식하지 못했어요. 다시 시도해 주세요.',
  };

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    final result = _result;
    final stats = _stats;
    final length = _text.text.trim().runes.length;
    final tooLong = length > widget.maxLength;
    const small = TextStyle(fontSize: 13, color: CampusColors.secondaryInk);
    return Scaffold(
      appBar: AppBar(
        title: const Text('사진에서 글자 가져오기'),
        leading: const CampusBackButton(),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              '사진은 기기 안에서만 분석하고 서버로 보내지 않아요. 인터넷이 없어도 쓸 수 있어요.',
              style: small,
            ),
            const SizedBox(height: 12),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey('ocr-camera'),
                    onPressed: _busy ? null : () => _pick(ImageSource.camera),
                    child: const Text('카메라로 촬영'),
                  ),
                ),
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey('ocr-gallery'),
                    onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                    child: const Text('사진 고르기'),
                  ),
                ),
              ],
            ),
            if (photo != null) ...[
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ColoredBox(
                  color: CampusColors.muted,
                  child: SizedBox(
                    height: 200,
                    child: Image.memory(
                      photo.bytes,
                      fit: BoxFit.contain,
                      semanticLabel: '선택한 사진',
                      errorBuilder: (_, _, _) =>
                          const Center(child: Text('미리보기를 표시할 수 없어요.')),
                    ),
                  ),
                ),
              ),
            ],
            if (_busy) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
            ],
            if (_error case final message?) ...[
              const SizedBox(height: 16),
              Text(
                message,
                key: const ValueKey('ocr-error'),
                style: const TextStyle(color: CampusColors.error),
              ),
            ],
            if (result != null) ...[
              const SizedBox(height: 16),
              Text(
                '추론 시간 ${result.inferenceMs.toStringAsFixed(0)} ms · '
                '${result.lines}줄 · ${result.width}×${result.height}px',
                key: const ValueKey('ocr-metrics'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: CampusColors.onPrimarySoft,
                ),
              ),
              const SizedBox(height: 8),
              if (result.text.trim().isEmpty)
                const Text(
                  '사진에서 글자를 찾지 못했어요. 글자가 크고 또렷한 사진으로 다시 시도해 주세요.',
                  key: ValueKey('ocr-empty'),
                )
              else ...[
                TextField(
                  key: const ValueKey('ocr-text'),
                  controller: _text,
                  minLines: 4,
                  maxLines: 12,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                Text(
                  tooLong
                      ? '본문에 넣을 수 있는 글자 수를 넘었어요. 줄여 주세요. ($length / ${widget.maxLength})'
                      : '잘못 읽은 글자는 고친 뒤 넣어 주세요. ($length / ${widget.maxLength})',
                  style: tooLong
                      ? small.copyWith(color: CampusColors.error)
                      : small,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  key: const ValueKey('ocr-insert'),
                  onPressed: _busy || tooLong || length == 0
                      ? null
                      : () => Navigator.of(context).pop(_text.text.trim()),
                  child: const Text('본문에 넣기'),
                ),
              ],
              if (!kReleaseMode) ...[
                const SizedBox(height: 8),
                TextButton(
                  key: const ValueKey('ocr-measure'),
                  onPressed: _busy ? null : _measure,
                  child: Text(
                    _measuring
                        ? '측정 중 $_measured/$_repeats'
                        : '추론 시간 $_repeats회 측정',
                  ),
                ),
              ],
            ],
            if (stats != null)
              Text(
                '${stats.count}회 측정: 평균 ${stats.mean.toStringAsFixed(1)} ms · '
                '중앙값 ${stats.median} ms · 95백분위수 ${stats.p95} ms',
                key: const ValueKey('ocr-stats'),
              ),
          ],
        ),
      ),
    );
  }
}
