"""Regression tests for the Android Python engine.

Run from the repo root: python -m unittest discover -s python_tests
"""

import importlib.util
import json
import pathlib
import tempfile
import unittest

ENGINE_PATH = (
    pathlib.Path(__file__).resolve().parent.parent
    / 'android'
    / 'app'
    / 'src'
    / 'main'
    / 'python'
    / 'talos_engine.py'
)


def _load_engine():
    spec = importlib.util.spec_from_file_location(
        'talos_engine_regressions', ENGINE_PATH
    )
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


engine = _load_engine()


class KeepPartialPlaylistTests(unittest.TestCase):
    def test_non_playlist_runs_are_untouched(self):
        with tempfile.TemporaryDirectory() as tmp:
            done = pathlib.Path(tmp) / 'a.mp4'
            done.write_bytes(b'x')
            state = {'files': [str(done)]}
            self.assertFalse(
                engine._keep_partial_playlist(['-f', 'best', 'url'], state)
            )
            self.assertEqual(state['files'], [str(done)])
            self.assertTrue(done.exists())

    def test_finished_playlist_items_are_kept(self):
        with tempfile.TemporaryDirectory() as tmp:
            first = pathlib.Path(tmp) / 'one.mp4'
            second = pathlib.Path(tmp) / 'two.mp4'
            first.write_bytes(b'x')
            second.write_bytes(b'y')
            missing = pathlib.Path(tmp) / 'gone.mp4'
            state = {'files': [str(first), str(second), str(missing)]}
            self.assertTrue(
                engine._keep_partial_playlist(['--yes-playlist', 'url'], state)
            )
            self.assertEqual(
                sorted(state['files']), sorted([str(first), str(second)])
            )

    def test_lone_stream_pairs_are_removed(self):
        with tempfile.TemporaryDirectory() as tmp:
            video = pathlib.Path(tmp) / 'clip.f137.mp4'
            audio = pathlib.Path(tmp) / 'clip.f140.m4a'
            lone = pathlib.Path(tmp) / 'other.f136.mp4'
            for path in (video, audio, lone):
                path.write_bytes(b'x')
            state = {'files': [str(video), str(audio), str(lone)]}
            self.assertTrue(
                engine._keep_partial_playlist(['--yes-playlist', 'url'], state)
            )
            self.assertIn(str(video), state['files'])
            self.assertIn(str(audio), state['files'])
            self.assertNotIn(str(lone), state['files'])
            self.assertFalse(lone.exists())

    def test_nothing_on_disk_reports_failure(self):
        with tempfile.TemporaryDirectory() as tmp:
            state = {'files': [str(pathlib.Path(tmp) / 'missing.mp4')]}
            self.assertFalse(
                engine._keep_partial_playlist(['--yes-playlist', 'url'], state)
            )
            self.assertEqual(state['files'], [])


class RunErrorMessageTests(unittest.TestCase):
    def test_original_error_wins_over_exit_code(self):
        def fake_run(argv, on_line, is_cancelled, on_destination,
                     lock_timeout=None, working_dir=None):
            on_line('ERROR: Video unavailable')
            raise SystemExit(1)

        original = engine._run
        engine._run = fake_run
        try:
            engine.init('err1')
            status = json.loads(
                engine.run(
                    'err1',
                    json.dumps(['-f', 'best', 'https://example.com/x']),
                )
            )
        finally:
            engine._run = original
            engine.cleanup('err1')
        self.assertEqual(status['status'], 'error')
        self.assertIn('Video unavailable', status['message'])
        self.assertNotIn('exited with code', status['message'])


class CustomArgsTests(unittest.TestCase):
    def test_args_pass_through_without_shell_reinterpretation(self):
        # shlex would turn --ex\ec into --exec; the tokenized list must
        # survive exactly as Dart produced it.
        raw = json.dumps(['--ex\\ec', 'id', 'https://example.com/x'])
        self.assertEqual(
            engine._parse_custom_args(raw),
            ['--ex\\ec', 'id', 'https://example.com/x'],
        )

    def test_invalid_payloads_are_rejected(self):
        self.assertIsNone(engine._parse_custom_args('not json'))
        self.assertIsNone(engine._parse_custom_args('{"a": 1}'))
        self.assertEqual(engine._parse_custom_args('[]'), [])


if __name__ == '__main__':
    unittest.main()
