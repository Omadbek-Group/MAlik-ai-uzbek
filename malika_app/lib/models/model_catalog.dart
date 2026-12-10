enum ModelKind { llm, llmVision, stt, tts }

class ModelFile {
  const ModelFile({required this.path, required this.url, required this.bytes, this.sha256});

  /// Model papkasi ichidagi nisbiy yo'l.
  final String path;
  final String url;
  final int bytes;

  /// `null` bo'lsa, fayl faqat hajmi bo'yicha tekshiriladi.
  final String? sha256;
}

class ModelSpec {
  const ModelSpec({
    required this.id,
    required this.title,
    required this.purpose,
    required this.kind,
    required this.files,
    this.gated = false,
  });

  final String id;
  final String title;
  final String purpose;
  final ModelKind kind;
  final List<ModelFile> files;

  /// Hugging Face'da litsenziya qabul qilingan token talab qiladi.
  final bool gated;

  int get bytes => files.fold(0, (s, f) => s + f.bytes);
  bool get available => files.isNotEmpty;
}

const List<ModelSpec> modelCatalog = [
  ModelSpec(
    id: 'gemma-small',
    title: 'Gemma 3 1B (kichik)',
    purpose: "Internetsiz yozma suhbat. Kuchsiz telefonlar uchun ham mos.",
    kind: ModelKind.llm,
    gated: true,
    files: [
      ModelFile(
        path: 'gemma3-1b-it-int4.litertlm',
        url: 'https://huggingface.co/litert-community/Gemma3-1B-IT/resolve/main/gemma3-1b-it-int4.litertlm',
        bytes: 584417280,
        // Yopiq model: HF hash'ni faqat litsenziyani qabul qilgan hisobga ko'rsatadi.
        sha256: null,
      ),
    ],
  ),
  ModelSpec(
    id: 'gemma-3n',
    title: 'Gemma 3n E2B (rasmni tushunadi)',
    purpose: "Internetsiz kuchliroq suhbat va rasmga qarab tushuntirish. 6 GB+ RAM kerak.",
    kind: ModelKind.llmVision,
    gated: true,
    files: [
      ModelFile(
        path: 'gemma-3n-E2B-it-int4.litertlm',
        url: 'https://huggingface.co/google/gemma-3n-E2B-it-litert-lm/resolve/main/gemma-3n-E2B-it-int4.litertlm',
        bytes: 3655827456,
        // Yopiq model: HF hash'ni faqat litsenziyani qabul qilgan hisobga ko'rsatadi.
        sha256: null,
      ),
    ],
  ),
  ModelSpec(
    id: 'vosk-uz',
    title: "O'zbekcha eshitish (Vosk)",
    purpose: "Internetsiz ovozli buyruqlarni matnga aylantirish.",
    kind: ModelKind.stt,
    files: [
      ModelFile(
        path: 'am-onnx/encoder.onnx',
        url: 'https://huggingface.co/alphacep/vosk-model-small-streaming-uz/resolve/main/am-onnx/encoder.onnx',
        bytes: 90994145,
        sha256: '40132a29651c3e1d5f9dc025b98e9b7926ce1eefc426c902e2f0427fb0a57728',
      ),
      ModelFile(
        path: 'am-onnx/decoder.onnx',
        url: 'https://huggingface.co/alphacep/vosk-model-small-streaming-uz/resolve/main/am-onnx/decoder.onnx',
        bytes: 2093080,
        sha256: '69f1c6f02bd496f19b4e1d8ac66c6bb69133e99fbf1b500b5f9aec8d3d8eb976',
      ),
      ModelFile(
        path: 'am-onnx/joiner.onnx',
        url: 'https://huggingface.co/alphacep/vosk-model-small-streaming-uz/resolve/main/am-onnx/joiner.onnx',
        bytes: 1026462,
        sha256: '23f7b72b0817f73bcf401d7280962d1919c82f32318d6dcd7d0cec88e14f8357',
      ),
      ModelFile(
        path: 'lang/tokens.txt',
        url: 'https://huggingface.co/alphacep/vosk-model-small-streaming-uz/resolve/main/lang/tokens.txt',
        bytes: 3957,
        sha256: null,
      ),
    ],
  ),
  ModelSpec(
    id: 'mms-uz',
    title: "O'zbekcha ovoz (MMS)",
    purpose: "Internetsiz o'zbekcha gapirish. Tez orada.",
    kind: ModelKind.tts,
    files: [],
  ),
];
