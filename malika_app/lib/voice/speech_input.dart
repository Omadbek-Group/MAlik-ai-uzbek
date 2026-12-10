import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:record/record.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

class Transcript {
  const Transcript(this.text, {required this.isFinal});
  final String text;
  final bool isFinal;
}

abstract class SpeechInput {
  Future<bool> isReady();
  Stream<Transcript> listen();
  Future<void> stop();
}

/// PCM16 (little-endian) baytlarini -1..1 oralig'idagi namunalarga aylantiradi.
Float32List pcm16ToFloat32(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final out = Float32List(bytes.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    final v = data.getInt16(i * 2, Endian.little);
    out[i] = v < 0 ? v / 32768.0 : v / 32767.0;
  }
  return out;
}

/// Internetsiz o'zbekcha eshitish: sherpa-onnx oqimli transducer (`vosk-uz`).
class SherpaSpeechInput implements SpeechInput {
  SherpaSpeechInput(this._modelDir);

  /// `vosk-uz` model papkasi (yuklanmagan bo'lsa `null`).
  final Future<Directory?> Function() _modelDir;
  final _recorder = AudioRecorder();
  sherpa.OnlineRecognizer? _recognizer;
  StreamSubscription<Uint8List>? _mic;
  StreamController<Transcript>? _out;
  sherpa.OnlineStream? _stream;

  static const _rate = 16000;

  @override
  Future<bool> isReady() async => await _modelDir() != null;

  Future<sherpa.OnlineRecognizer> _load(Directory d) async {
    if (_recognizer != null) return _recognizer!;
    sherpa.initBindings();
    final model = sherpa.OnlineModelConfig(
      transducer: sherpa.OnlineTransducerModelConfig(
        encoder: '${d.path}/am-onnx/encoder.onnx',
        decoder: '${d.path}/am-onnx/decoder.onnx',
        joiner: '${d.path}/am-onnx/joiner.onnx',
      ),
      tokens: '${d.path}/lang/tokens.txt',
      numThreads: 2,
      debug: false,
    );
    return _recognizer = sherpa.OnlineRecognizer(sherpa.OnlineRecognizerConfig(model: model));
  }

  @override
  Stream<Transcript> listen() {
    final out = _out = StreamController<Transcript>();
    () async {
      final dir = await _modelDir();
      if (dir == null || !await _recorder.hasPermission()) {
        await out.close();
        return;
      }
      final rec = await _load(dir);
      final stream = _stream = rec.createStream();
      final audio = await _recorder.startStream(const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: _rate,
        numChannels: 1,
      ));
      var last = '';
      _mic = audio.listen((bytes) {
        stream.acceptWaveform(samples: pcm16ToFloat32(bytes), sampleRate: _rate);
        while (rec.isReady(stream)) {
          rec.decode(stream);
        }
        final text = rec.getResult(stream).text.trim();
        if (rec.isEndpoint(stream)) {
          if (text.isNotEmpty) out.add(Transcript(text, isFinal: true));
          rec.reset(stream);
          last = '';
        } else if (text != last) {
          last = text;
          out.add(Transcript(text, isFinal: false));
        }
      }, onDone: () {
        _freeStream();
        out.close();
      });
    }();
    return out.stream;
  }

  void _freeStream() {
    _stream?.free();
    _stream = null;
  }

  @override
  Future<void> stop() async {
    await _mic?.cancel();
    _mic = null;
    _freeStream();
    await _recorder.stop();
    await _out?.close();
  }
}
