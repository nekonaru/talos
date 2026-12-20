"""Unit tests for the pure helpers in the Android Python engine.

The engine module imports only the standard library at module level, so
these run on any desktop Python from the repo root:

    python -m unittest discover -s python_tests
"""

import importlib.util
import json
import math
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
    spec = importlib.util.spec_from_file_location('talos_engine', ENGINE_PATH)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


engine = _load_engine()


class FiniteTests(unittest.TestCase):
    def test_replaces_non_finite_floats(self):
        self.assertIsNone(engine._finite(math.nan))
        self.assertIsNone(engine._finite(math.inf))
        self.assertIsNone(engine._finite(-math.inf))
        self.assertEqual(engine._finite(3.5), 3.5)

    def test_walks_dicts_and_lists(self):
        cleaned = engine._finite({'a': [1.0, math.nan], 'b': {'c': math.inf}})
        self.assertEqual(cleaned, {'a': [1.0, None], 'b': {'c': None}})
        self.assertEqual(engine._finite('text'), 'text')


class TaskBufferTests(unittest.TestCase):
    def test_init_drain_cancel_cleanup(self):
        self.assertEqual(engine.init('t1'), 'ok')
        self.assertEqual(json.loads(engine.drain('t1')), [])
        self.assertEqual(engine.drain('missing'), '[]')
        engine.cancel('t1')
        engine.cleanup('t1')
        self.assertEqual(engine.drain('t1'), '[]')

    def test_cancel_before_init_is_honored(self):
        engine.cancel('t2')
        engine.init('t2')
        with engine._tasks_lock:
            self.assertTrue(engine._tasks['t2']['cancel'])
        engine.cleanup('t2')


class DedupeTests(unittest.TestCase):
    def test_free_path_passes_through(self):
        with tempfile.TemporaryDirectory() as tmp:
            free = str(pathlib.Path(tmp) / 'video.mp4')
            self.assertEqual(engine._dedupe(free), free)

    def test_existing_path_gets_numbered_sibling(self):
        with tempfile.TemporaryDirectory() as tmp:
            first = pathlib.Path(tmp) / 'video.mp4'
            first.write_bytes(b'x')
            second = engine._dedupe(str(first))
            self.assertEqual(second, str(pathlib.Path(tmp) / 'video(1).mp4'))
            self.assertFalse(pathlib.Path(second).exists())
            pathlib.Path(second).write_bytes(b'y')
            third = engine._dedupe(str(first))
            self.assertEqual(third, str(pathlib.Path(tmp) / 'video(2).mp4'))


if __name__ == '__main__':
    unittest.main()
