"""core/edge_tts_engine.py uchun testlar (internet va karnaysiz ishlaydi).

Ishga tushirish:  .venv\\Scripts\\python.exe -m unittest tests.test_edge_tts_engine -v
"""
import os
import sys
import threading
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from core import edge_tts_engine as eng  # noqa: E402


class OrthographyTest(unittest.TestCase):
    def test_o_and_g_get_turned_comma(self):
        self.assertEqual(eng.to_uzbek_orthography("O'zbek tili go'zal"), "Oʻzbek tili goʻzal")

    def test_other_apostrophes_become_tutuq_belgisi(self):
        self.assertEqual(eng.to_uzbek_orthography("ma'lumot, san'at"), "maʼlumot, sanʼat")

    def test_typographic_quotes_are_handled(self):
        self.assertEqual(eng.to_uzbek_orthography("o‘qish va ta’lim"), "oʻqish va taʼlim")

    def test_quoted_phrase_is_left_alone(self):
        self.assertEqual(eng.to_uzbek_orthography("'Salom' dedi"), "'Salom' dedi")


class SplitTest(unittest.TestCase):
    def test_splits_on_sentence_end(self):
        self.assertEqual(eng.split_sentences("Salom, Ustoz! Qandaysiz? Yaxshi."),
                         ["Salom, Ustoz!", "Qandaysiz?", "Yaxshi."])

    def test_long_sentence_is_cut_at_commas(self):
        long = ", ".join(["soʻz soʻz soʻz soʻz"] * 20) + "."
        parts = eng.split_sentences(long, max_len=80)
        self.assertTrue(all(len(p) <= 80 for p in parts))
        self.assertEqual(" ".join(parts).replace(" ,", ","), long)

    def test_empty_text(self):
        self.assertEqual(eng.split_sentences("   "), [])


class EngineTest(unittest.TestCase):
    def make(self, fail_on=None):
        self.synth = []
        self.played = []
        self.offline = []

        def synthesize(text, voice, rate):
            if fail_on is not None and fail_on in text:
                raise OSError("internet yo'q")
            self.synth.append((text, voice))
            return b"mp3:" + text.encode("utf-8")

        def play(data, stop_event):
            self.played.append(data.decode("utf-8")[4:])

        def offline_speak(text):
            self.offline.append(text)

        return eng.EdgeTTSEngine(
            voice="uz-UZ-MadinaNeural",
            synthesize=synthesize,
            play=play,
            offline_speak=offline_speak,
            worker=eng.AudioWorker(),
        )

    def test_says_every_sentence_in_order_with_uzbek_voice(self):
        e = self.make()
        e.say("Salom, Ustoz! Bugun o'qiymizmi?", run_and_wait=True)
        self.assertEqual(self.played, ["Salom, Ustoz!", "Bugun oʻqiymizmi?"])
        self.assertTrue(all(v == "uz-UZ-MadinaNeural" for _, v in self.synth))
        self.assertEqual(self.offline, [])

    def test_network_error_falls_back_to_offline_voice_for_the_rest(self):
        e = self.make(fail_on="Ikkinchi")
        e.say("Birinchi gap. Ikkinchi gap. Uchinchi gap.", run_and_wait=True)
        self.assertEqual(self.played, ["Birinchi gap."])
        self.assertEqual(self.offline, ["Ikkinchi gap. Uchinchi gap."])

    def test_after_network_error_next_phrase_goes_offline_directly(self):
        e = self.make(fail_on="xato")
        e.say("xato bor.", run_and_wait=True)
        e.say("Keyingi gap.", run_and_wait=True)
        self.assertEqual(self.offline, ["xato bor.", "Keyingi gap."])
        self.assertEqual(self.synth, [])

    def test_async_say_returns_and_worker_becomes_idle(self):
        gate = threading.Event()
        e = self.make()
        original = e._play

        def slow_play(data, stop_event):
            gate.wait(2)
            original(data, stop_event)

        e._play = slow_play
        e.say("Salom.", run_and_wait=False)
        self.assertTrue(e.worker.is_busy())
        gate.set()
        self.assertTrue(e.worker.wait_idle(timeout=5))
        self.assertFalse(e.worker.is_busy())
        self.assertEqual(self.played, ["Salom."])

    def test_stop_drops_queued_speech(self):
        gate = threading.Event()
        e = self.make()
        original = e._play

        def slow_play(data, stop_event):
            gate.wait(2)
            if not stop_event.is_set():
                original(data, stop_event)

        e._play = slow_play
        e.say("Birinchi.", run_and_wait=False)
        e.say("Ikkinchi.", run_and_wait=False)
        e.stop()
        gate.set()
        self.assertTrue(e.worker.wait_idle(timeout=5))
        self.assertEqual(self.played, [])


if __name__ == "__main__":
    unittest.main()
