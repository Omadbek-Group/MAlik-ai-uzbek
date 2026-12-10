"""Malikaning o'zbekcha ovozi: Microsoft Edge neyron ovozi (uz-UZ-MadinaNeural).

* Matn gaplarga bo'linadi; bir gap o'qilayotganda keyingisi tayyorlanadi (kechikish kam).
* Internet bo'lmasa yoki xato bo'lsa, qolgan matn Windows (SAPI) ovozida o'qiladi va
  60 soniya davomida to'g'ridan-to'g'ri oflayn ovoz ishlatiladi (qayta-qayta kutmaslik uchun).
* Ijro Windows'ning o'zidagi MCI (winmm) orqali — qo'shimcha kutubxona shart emas.

main.py quyidagilarni ishlatadi: EdgeTTSEngine(voice).say(text, run_and_wait),
global_is_speaking(), global_speak_full_offline_fallback(text), global_wait_idle(timeout).
"""
from __future__ import annotations

import asyncio
import os
import queue
import re
import tempfile
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from typing import Callable, Optional

DEFAULT_VOICE = "uz-UZ-MadinaNeural"
OFFLINE_COOLDOWN_SEC = 60.0

_APOSTROPHES = "'‘’`ʼ"

# o' / g' → oʻ / gʻ (rasmiy lotin yozuvi: U+02BB). Keyingi harf bo'lsa yoki so'z oxirida (bog').
_TURNED = re.compile(rf"(?<=[oOgG])[{_APOSTROPHES}](?=[^\W\d_])|(?<=[^\W\d_][gG])[{_APOSTROPHES}](?=[\s.,!?;:]|$)")
# Harflar orasidagi boshqa apostroflar → tutuq belgisi ʼ (U+02BC): ma'lumot → maʼlumot.
_TUTUQ = re.compile(rf"(?<=[^\W\d_])['‘’`](?=[^\W\d_])")


def to_uzbek_orthography(text: str) -> str:
    """O'zbek lotin yozuvini neyron ovoz o'qiydigan rasmiy shaklga keltiradi."""
    return _TUTUQ.sub("ʼ", _TURNED.sub("ʻ", text))


def split_sentences(text: str, max_len: int = 220) -> list[str]:
    """Gaplarga bo'ladi; juda uzun gapni vergul, keyin bo'shliq bo'yicha kesadi."""
    text = re.sub(r"\s+", " ", text or "").strip()
    if not text:
        return []
    out: list[str] = []
    for sentence in re.split(r"(?<=[.!?…])\s+", text):
        if len(sentence) <= max_len:
            out.append(sentence)
            continue
        out.extend(_cut(sentence, max_len))
    return [s for s in out if s]


def _cut(sentence: str, max_len: int) -> list[str]:
    pieces = re.split(r"(?<=,)\s+", sentence)
    parts: list[str] = []
    cur = ""
    for p in pieces:
        for w in _words_within(p, max_len):
            cand = f"{cur} {w}" if cur else w
            if len(cand) <= max_len:
                cur = cand
            else:
                parts.append(cur)
                cur = w
    if cur:
        parts.append(cur)
    return parts


def _words_within(piece: str, max_len: int) -> list[str]:
    if len(piece) <= max_len:
        return [piece]
    chunks, cur = [], ""
    for w in piece.split(" "):
        cand = f"{cur} {w}" if cur else w
        if len(cand) <= max_len or not cur:
            cur = cand
        else:
            chunks.append(cur)
            cur = w
    if cur:
        chunks.append(cur)
    return chunks


class AudioWorker:
    """Bitta fon oqimi: ovozlar navbat bilan, ustma-ust chalinmaydi."""

    def __init__(self) -> None:
        self._q: "queue.Queue[tuple[Callable[[threading.Event], None], threading.Event, threading.Event]]" = queue.Queue()
        self._lock = threading.Lock()
        self._pending = 0
        self._idle = threading.Event()
        self._idle.set()
        self._stop = threading.Event()
        threading.Thread(target=self._run, name="MalikaAudioWorker", daemon=True).start()

    def submit(self, job: Callable[[threading.Event], None]) -> threading.Event:
        done = threading.Event()
        with self._lock:
            self._pending += 1
            self._idle.clear()
            stop = self._stop
        self._q.put((job, stop, done))
        return done

    def _finish(self, done: threading.Event) -> None:
        done.set()
        with self._lock:
            self._pending -= 1
            if self._pending == 0:
                self._idle.set()

    def _run(self) -> None:
        while True:
            job, stop, done = self._q.get()
            try:
                if not stop.is_set():
                    job(stop)
            except Exception as e:  # ovoz xatosi ilovani to'xtatmasin
                print(f"[MalikaVoice] {e}")
            finally:
                self._finish(done)

    def stop(self) -> None:
        """Hozirgi ovozni to'xtatadi va navbatni tozalaydi."""
        with self._lock:
            self._stop.set()
            self._stop = threading.Event()

    def is_busy(self) -> bool:
        return not self._idle.is_set()

    def wait_idle(self, timeout: Optional[float] = None) -> bool:
        return self._idle.wait(timeout)


# ─── Haqiqiy sintez, ijro va oflayn ovoz ────────────────────────────────────────

def _edge_synthesize(text: str, voice: str, rate: str) -> bytes:
    import edge_tts

    async def run() -> bytes:
        audio = bytearray()
        async for chunk in edge_tts.Communicate(text, voice, rate=rate).stream():
            if chunk.get("type") == "audio":
                audio.extend(chunk["data"])
        return bytes(audio)

    data = asyncio.run(run())
    if not data:
        raise OSError("EdgeTTS ovoz qaytarmadi")
    return data


_mci_lock = threading.Lock()


def _mci_play(data: bytes, stop_event: threading.Event) -> None:
    """MP3 ni Windows MCI orqali chaladi; stop_event bo'lsa darhol to'xtatadi."""
    import ctypes

    winmm = ctypes.windll.winmm
    fd, path = tempfile.mkstemp(prefix="malika_", suffix=".mp3")
    with os.fdopen(fd, "wb") as f:
        f.write(data)
    alias = f"malika{threading.get_ident()}"

    def cmd(c: str) -> str:
        buf = ctypes.create_unicode_buffer(64)
        winmm.mciSendStringW(c, buf, 64, None)
        return buf.value

    try:
        with _mci_lock:
            cmd(f'open "{path}" type mpegvideo alias {alias}')
            cmd(f"play {alias}")
        while not stop_event.is_set():
            if cmd(f"status {alias} mode") != "playing":
                break
            time.sleep(0.03)
    finally:
        with _mci_lock:
            cmd(f"stop {alias}")
            cmd(f"close {alias}")
        try:
            os.remove(path)
        except OSError:
            pass


_sapi_voice_id: Optional[str] = None


def _sapi_speak(text: str) -> None:
    """Internetsiz zaxira: Windows SAPI (o'zbekcha yoki ayol ovozi bo'lsa — o'sha)."""
    global _sapi_voice_id
    import pythoncom
    import win32com.client

    pythoncom.CoInitialize()
    try:
        sp = win32com.client.Dispatch("SAPI.SpVoice")
        if _sapi_voice_id is None:
            best = None
            for v in sp.GetVoices():
                d = v.GetDescription().lower()
                if "uzbek" in d or "o'zbek" in d:
                    best = v
                    break
                if best is None and any(n in d for n in ("female", "zira", "irina", "hazel", "susan")):
                    best = v
            _sapi_voice_id = best.Id if best is not None else ""
        if _sapi_voice_id:
            for v in sp.GetVoices():
                if v.Id == _sapi_voice_id:
                    sp.Voice = v
                    break
        sp.Rate = 0
        sp.Volume = 100
        sp.Speak(text)
    finally:
        pythoncom.CoUninitialize()


# ─── Dvigatel ───────────────────────────────────────────────────────────────────

_global_worker: Optional[AudioWorker] = None
_global_lock = threading.Lock()


def _worker() -> AudioWorker:
    global _global_worker
    with _global_lock:
        if _global_worker is None:
            _global_worker = AudioWorker()
        return _global_worker


class EdgeTTSEngine:
    def __init__(
        self,
        voice: str = DEFAULT_VOICE,
        rate: str = "+0%",
        synthesize: Optional[Callable[[str, str, str], bytes]] = None,
        play: Optional[Callable[[bytes, threading.Event], None]] = None,
        offline_speak: Optional[Callable[[str], None]] = None,
        worker: Optional[AudioWorker] = None,
    ) -> None:
        if synthesize is None:
            import edge_tts  # noqa: F401  — o'rnatilmagan bo'lsa main.py SAPI'ga o'tadi
        self.voice = voice
        self.rate = rate
        self._synthesize = synthesize or _edge_synthesize
        self._play = play or _mci_play
        self._offline_speak = offline_speak or _sapi_speak
        self.worker = worker or _worker()
        self._offline_until = 0.0
        self._prefetch = ThreadPoolExecutor(max_workers=1, thread_name_prefix="MalikaTTS")

    def say(self, text: str, run_and_wait: bool = True) -> None:
        sentences = split_sentences(to_uzbek_orthography(text or ""))
        if not sentences:
            return
        done = self.worker.submit(lambda stop: self._speak(sentences, stop))
        if run_and_wait:
            done.wait()

    def _speak(self, sentences: list[str], stop: threading.Event) -> None:
        if time.monotonic() < self._offline_until:
            self._offline_speak(" ".join(sentences))
            return
        nxt = self._prefetch.submit(self._synthesize, sentences[0], self.voice, self.rate)
        for i in range(len(sentences)):
            try:
                data = nxt.result()
            except Exception as e:
                print(f"[MalikaVoice] Onlayn ovoz ishlamadi ({e}) - oflayn ovozga o'tildi")
                self._offline_until = time.monotonic() + OFFLINE_COOLDOWN_SEC
                if not stop.is_set():
                    self._offline_speak(" ".join(sentences[i:]))
                return
            if i + 1 < len(sentences):
                nxt = self._prefetch.submit(self._synthesize, sentences[i + 1], self.voice, self.rate)
            if stop.is_set():
                return
            self._play(data, stop)

    def stop(self) -> None:
        self.worker.stop()


# ─── main.py uchun global yordamchilar ──────────────────────────────────────────

def global_is_speaking() -> bool:
    return _global_worker is not None and _global_worker.is_busy()


def global_speak_full_offline_fallback(text: str) -> None:
    if text and text.strip():
        _worker().submit(lambda stop: _sapi_speak(text))


def global_wait_idle(timeout: Optional[float] = None) -> bool:
    return _worker().wait_idle(timeout)


def global_stop() -> None:
    if _global_worker is not None:
        _global_worker.stop()
