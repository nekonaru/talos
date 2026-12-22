"""Tests for tool/update_ytdlp_pin.py's pure rewriting helpers."""

import importlib.util
import pathlib
import unittest

TOOL_PATH = (
    pathlib.Path(__file__).resolve().parent.parent
    / 'tool'
    / 'update_ytdlp_pin.py'
)


def _load_tool():
    spec = importlib.util.spec_from_file_location('update_ytdlp_pin', TOOL_PATH)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


tool = _load_tool()

HASH_A = 'a' * 64
HASH_B = 'b' * 64

ENGINE_SOURCE = """class DesktopEngine {
  static const String pinnedEngineVersion = '2026.11.23';
  static const Map<String, String> pinnedEngineSha256 = {
    'yt-dlp.exe':
        '%s',
    'yt-dlp_macos':
        '%s',
  };
}
""" % (HASH_A, HASH_B)

GRADLE_SOURCE = """        pip {
            // Keep this pin aligned.
            install("yt-dlp==2026.11.23")
        }
"""


class ReleaseParsingTests(unittest.TestCase):
    def test_keeps_only_sha256_digests_of_known_assets(self):
        release = {
            'assets': [
                {'name': 'yt-dlp.exe', 'digest': 'sha256:' + HASH_A},
                {'name': 'yt-dlp_macos', 'digest': 'sha256:' + HASH_B},
                {'name': 'other.bin', 'digest': 'sha256:' + HASH_A},
                {'name': 'yt-dlp_linux'},
            ]
        }
        self.assertEqual(
            tool.hashes_from_release(release),
            {'yt-dlp.exe': HASH_A, 'yt-dlp_macos': HASH_B},
        )


class RewriteTests(unittest.TestCase):
    def test_version_and_hashes_are_replaced(self):
        rewritten = tool.rewrite_desktop_engine(
            ENGINE_SOURCE,
            '2027.1.1',
            {'yt-dlp.exe': HASH_B, 'yt-dlp_macos': HASH_A},
        )
        self.assertIn("pinnedEngineVersion = '2027.1.1'", rewritten)
        self.assertIn("'yt-dlp.exe':\n        '%s'" % HASH_B, rewritten)
        self.assertIn("'yt-dlp_macos':\n        '%s'" % HASH_A, rewritten)
        self.assertNotIn(HASH_A + "'", rewritten.split('yt-dlp_macos')[0])

    def test_missing_hash_entry_is_refused(self):
        with self.assertRaises(ValueError):
            tool.rewrite_desktop_engine(
                ENGINE_SOURCE, '2027.1.1', {'yt-dlp_linux': HASH_A}
            )

    def test_gradle_pin_is_replaced(self):
        rewritten = tool.rewrite_gradle(GRADLE_SOURCE, '2027.1.1')
        self.assertIn('install("yt-dlp==2027.1.1")', rewritten)
        self.assertNotIn('2026.11.23', rewritten)

    def test_gradle_without_a_pin_is_refused(self):
        with self.assertRaises(ValueError):
            tool.rewrite_gradle('nothing here', '2027.1.1')


if __name__ == '__main__':
    unittest.main()
