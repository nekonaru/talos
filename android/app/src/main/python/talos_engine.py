"""Talos download engine entry points for the embedded Python runtime.

This module runs inside the Android app. It executes yt-dlp in-process and
buffers raw CLI lines per task. The host polls `drain(task_id)` to fetch
pending events and decides on cancellation through `cancel(task_id)`, so
no Java object is ever used from Python except inside the merge step.
The Dart side parses the lines with the same parser used on desktop.
"""

import io
import math
import os
import re
import sys
import json
import threading
import traceback


class DownloadCancelled(Exception):
    pass


_tasks = {}
_cancel_requested = set()
_tasks_lock = threading.Lock()

_DEST_RE = re.compile(r'^\[download\]\s+Destination:\s*(.+)$', re.IGNORECASE)
# A yt-dlp stream part is ".f<format id>.<ext>", where the id practically
# always contains a digit. Requiring one keeps ordinary names such as
# "Track.final.mp4" from being treated as a mergeable part and deleted.
_F_PART = re.compile(r'^(.*?)\.f(?:[A-Za-z0-9_-]*\d[A-Za-z0-9_-]*)\.([A-Za-z0-9]+)$')


def init(task_id):
    """Create the event buffer for a task, honoring a pending cancel."""
    with _tasks_lock:
        cancel = task_id in _cancel_requested
        _cancel_requested.discard(task_id)
        _tasks[task_id] = {'pending': [], 'cancel': cancel, 'files': []}
    return 'ok'


def drain(task_id):
    """Return the buffered events as a JSON array and clear the buffer."""
    with _tasks_lock:
        state = _tasks.get(task_id)
        if state is None:
            return '[]'
        items = state['pending']
        state['pending'] = []
    return json.dumps(items)


def cancel(task_id):
    """Request cancellation. Safe to call before init or after run."""
    with _tasks_lock:
        state = _tasks.get(task_id)
        if state is not None:
            state['cancel'] = True
        else:
            _cancel_requested.add(task_id)
    return 'ok'


def cleanup(task_id):
    """Drop the task buffer to keep the map bounded."""
    with _tasks_lock:
        _tasks.pop(task_id, None)
        _cancel_requested.discard(task_id)
    return 'ok'


# yt-dlp progress lines end with a bare carriage return, and a line that never
# ends must not grow the buffer without bound.
_MAX_LINE_BUFFER = 64 * 1024


class _LineWriter(io.TextIOBase):
    def __init__(self, on_line, is_cancelled, on_destination=None):
        super().__init__()
        self._on_line = on_line
        self._is_cancelled = is_cancelled
        self._on_destination = on_destination
        self._buf = ''
        # yt-dlp fragment workers write from several threads.
        self._lock = threading.Lock()

    def writable(self):
        return True

    def write(self, s):
        with self._lock:
            self._buf += s
            while True:
                newline = self._buf.find('\n')
                carriage = self._buf.find('\r')
                if newline < 0 and carriage < 0:
                    break
                if newline < 0 or (0 <= carriage < newline):
                    line, self._buf = self._buf.split('\r', 1)
                else:
                    line, self._buf = self._buf.split('\n', 1)
                self._emit(line)
            if len(self._buf) > _MAX_LINE_BUFFER:
                self._emit(self._buf)
                self._buf = ''
        return len(s)

    def flush(self):
        with self._lock:
            if self._buf:
                self._emit(self._buf)
                self._buf = ''

    def _emit(self, line):
        line = line.rstrip('\r').rstrip('\n')
        if self._is_cancelled():
            raise DownloadCancelled()
        if self._on_destination:
            match = _DEST_RE.match(line)
            if match:
                self._on_destination(match.group(1).strip())
        self._on_line(line)


# stdout/stderr are process-global. Serialize every entry point that swaps
# them so a probe cannot run during a download and steal its progress lines.
_OUTPUT_LOCK = threading.Lock()

# FFmpegKit runs synchronously on the Python thread, so a cancel flag cannot
# interrupt it. Keep per-task state so a cancel for one download can never kill
# another task's merge, plus a running flag for the window where
# executeWithArguments has not returned yet.
_merge_lock = threading.Lock()
_merge_states = {}  # task_id -> {'running': bool, 'session': object}


def cancel_merge(task_id=None):
    with _merge_lock:
        if task_id is None:
            states = list(_merge_states.values())
        else:
            state = _merge_states.get(task_id)
            states = [state] if state is not None else []
        running = any(item.get('running') for item in states)
        session = next(
            (item.get('session') for item in states if item.get('session') is not None),
            None,
        )
    if not running and session is None:
        return
    try:
        from com.arthenica.ffmpegkit import FFmpegKit
        if session is not None:
            FFmpegKit.cancel(session.getSessionId())
        else:
            # The synchronous call has not returned, so there is no session
            # object to name: cancel every running FFmpeg session.
            FFmpegKit.cancel()
    except Exception:
        pass


def _run(argv, on_line, is_cancelled, on_destination=None, stderr_sink=None, lock_timeout=None, working_dir=None):
    import yt_dlp

    # A hung command holds the stdout swap forever. A bounded wait turns that
    # into a clear error instead of an endless queue.
    if lock_timeout is None:
        acquired = _OUTPUT_LOCK.acquire()
    else:
        acquired = _OUTPUT_LOCK.acquire(timeout=lock_timeout)
    if not acquired:
        raise RuntimeError('The engine is busy with another command')
    old_cwd = None
    try:
        # The user may have cancelled while we waited for the lock.
        if is_cancelled and is_cancelled():
            raise DownloadCancelled()
        # Safe to change the process cwd here: every other entry point that
        # relies on relative paths holds the same lock.
        if working_dir:
            old_cwd = os.getcwd()
            os.chdir(working_dir)
        writer = _LineWriter(on_line, is_cancelled, on_destination)
        # stderr carries yt-dlp's ERROR diagnostics. The desktop engine keeps
        # them in the same log, so Android does too unless a caller opts out.
        err_writer = _LineWriter(stderr_sink or on_line, is_cancelled)
        old_out, old_err = sys.stdout, sys.stderr
        sys.stdout, sys.stderr = writer, err_writer
        try:
            yt_dlp.main(list(argv))
            return 0
        finally:
            # yt-dlp always ends with SystemExit, so flushing after main()
            # would never run and the last partial line would be lost. Nested
            # finallys keep both flushes and the stream restore guaranteed.
            try:
                writer.flush()
            finally:
                try:
                    err_writer.flush()
                finally:
                    sys.stdout, sys.stderr = old_out, old_err
    finally:
        if old_cwd is not None:
            try:
                os.chdir(old_cwd)
            except OSError:
                pass
        _OUTPUT_LOCK.release()


def version():
    try:
        import yt_dlp
        inner = getattr(yt_dlp, 'version', None)
        return str(getattr(yt_dlp, '__version__', getattr(inner, '__version__', 'unknown')))
    except Exception:
        return 'unknown'


class _SilentStream(io.TextIOBase):
    """Discards writes: a probe must never emit to a shared stream."""

    def write(self, s):
        return len(s)

    def flush(self):
        pass

    def isatty(self):
        return False


class _QuietLogger:
    """Swallows yt-dlp output: a probe must never write to the shared stdout,
    which a running download has swapped for its own line writer."""

    def debug(self, msg):
        pass

    def info(self, msg):
        pass

    def warning(self, msg):
        pass

    def error(self, msg):
        pass


def _finite(value):
    """Replace NaN and infinity: Dart's jsonDecode rejects them."""
    if isinstance(value, float) and not math.isfinite(value):
        return None
    if isinstance(value, dict):
        return {key: _finite(item) for key, item in value.items()}
    if isinstance(value, list):
        return [_finite(item) for item in value]
    return value


def probe(url, proxy, cookies_path='', user_agent='', custom_headers='', force_ipv4=False):
    """Read media metadata through the yt-dlp Python API.

    The CLI path needs the process-wide stdout swap (and its lock), so it
    would wait behind a running download. The API with a no-op logger writes
    nothing globally and can run while a download is in progress. The
    transport values mirror a download, so a login-gated site can be
    inspected before anything is queued.
    """
    import yt_dlp

    params = {
        'quiet': True,
        'no_warnings': True,
        'skip_download': True,
        'extract_flat': True,
        'noprogress': True,
        'logger': _QuietLogger(),
    }
    if proxy:
        params['proxy'] = proxy
    if cookies_path:
        params['cookiefile'] = cookies_path
    if user_agent:
        params['user_agent'] = user_agent
    headers = {}
    for line in custom_headers.splitlines():
        name, sep, value = line.partition(':')
        if sep and name.strip():
            headers[name.strip()] = value.strip()
    if headers:
        params['http_headers'] = headers
    if force_ipv4:
        # What yt-dlp's --force-ipv4 sets.
        params['source_address'] = '0.0.0.0'
    with yt_dlp.YoutubeDL(params) as ydl:
        # YoutubeDL caches sys.stdout/stderr when it is constructed. If a
        # download has swapped them, the probe would write into the download's
        # line buffer. Point its streams at a silent sink instead.
        silent = _SilentStream()
        for name in ('out', 'error', 'screen'):
            try:
                if hasattr(ydl._out_files, name):
                    setattr(ydl._out_files, name, silent)
            except Exception:
                # Private yt-dlp detail; the quiet logger covers most writes.
                pass
        try:
            ydl._out_files.console = None
        except Exception:
            pass
        info = ydl.extract_info(url, download=False)
        if info is None:
            raise RuntimeError('Could not read media information')
        try:
            return json.dumps(_finite(ydl.sanitize_info(info)))
        except (TypeError, ValueError) as exc:
            raise RuntimeError('Could not encode media information: %s' % exc)


_custom_lock = threading.Lock()
_custom_generation = 0
# Cancelled generations, so a cancel for the old command cannot stop the next
# one that started meanwhile.
_custom_cancelled = set()


def list_subtitle_tracks(path):
    """Subtitle streams embedded in a local media file, as JSON.

    Uses FFprobeKit's MediaInformation (FFmpegKit itself has no such call),
    so the Dart side gets one format on both platforms. Returns '[]' on any
    failure: the player simply offers no embedded tracks, exactly like a
    file without subtitles.
    """
    try:
        from com.arthenica.ffmpegkit import FFprobeKit
        session = FFprobeKit.getMediaInformation(str(path))
        info = session.getMediaInformation() if session is not None else None
        if info is None:
            return '[]'
        streams = info.getStreams()
        if streams is None:
            return '[]'
        out = []
        for i in range(streams.size()):
            try:
                stream = streams.get(i)
                if str(stream.getType()).lower() != 'subtitle':
                    continue
                language = ''
                title = ''
                tags = stream.getTags()
                if tags is not None:
                    language = str(tags.optString('language', ''))
                    title = str(tags.optString('title', ''))
                out.append({
                    'index': int(stream.getIndex()),
                    'language': language,
                    'codec': str(stream.getCodec() or ''),
                    'title': title,
                })
            except Exception:
                continue
        return json.dumps(out)
    except Exception:
        return '[]'


def extract_subtitle(path, stream_index, output_path):
    """Extracts one embedded subtitle stream to an .srt sidecar file.

    Returns 'ok' or an error string; never raises, so the Dart side can
    treat every failure as "no captions from this track".
    """
    try:
        from com.arthenica.ffmpegkit import FFmpegKit, ReturnCode
        parent = os.path.dirname(str(output_path))
        if parent:
            os.makedirs(parent, exist_ok=True)
        args = [
            '-y', '-v', 'error',
            '-i', str(path),
            '-map', '0:%s' % int(stream_index),
            '-c:s', 'srt',
            str(output_path),
        ]
        session = FFmpegKit.executeWithArguments(args)
        return_code = session.getReturnCode()
        if ReturnCode.isSuccess(return_code) and os.path.isfile(str(output_path)) and os.path.getsize(str(output_path)) > 0:
            return 'ok'
        try:
            os.remove(str(output_path))
        except OSError:
            pass
        return 'extract failed'
    except Exception:
        return 'extract failed'


def cancel_custom():
    """Ask the running custom command to stop at its next output line."""
    with _custom_lock:
        if _custom_generation > 0:
            _custom_cancelled.add(_custom_generation)
    return 'ok'


def _parse_custom_args(args_json):
    """The argv list exactly as Dart tokenized it, or None when invalid.

    No shell parsing happens here: Dart is the single tokenizer (it also
    feeds the risky-command filter), so Python must run exactly the tokens
    that were inspected.
    """
    try:
        parts = json.loads(args_json)
    except (TypeError, ValueError):
        return None
    if not isinstance(parts, list):
        return None
    return [str(part) for part in parts]


def custom(args_json, working_dir=None):
    global _custom_generation
    with _custom_lock:
        _custom_generation += 1
        generation = _custom_generation

    def is_cancelled():
        with _custom_lock:
            return generation in _custom_cancelled

    parts = _parse_custom_args(args_json)
    if parts is None:
        return 'Invalid command arguments.'
    buffer = io.StringIO()
    if not parts:
        return 'The command template is empty.'
    try:
        # Never wait behind a running download: the UI gives up after 120 s
        # and the command would run invisibly.
        _run(parts, lambda line: buffer.write(line + '\n'), is_cancelled, lock_timeout=2, working_dir=working_dir)
    except DownloadCancelled:
        buffer.write('Cancelled\n')
    except SystemExit as exc:
        if exc.code not in (0, None):
            buffer.write('yt-dlp exited with code %s\n' % exc.code)
    except RuntimeError as exc:
        buffer.write('%s\n' % exc)
    finally:
        with _custom_lock:
            _custom_cancelled.discard(generation)
    return buffer.getvalue()


_MP4_EXTENSIONS = ('.mp4', '.m4a', '.mov', '.3gp', '.3g2')


def _dedupe(path):
    """If [path] exists, return a sibling path with "(N)" suffix that does not.

    Used so merged output never overwrites a pre-existing file when the
    output filename would collide.
    """
    if not os.path.exists(path):
        return path
    dir_name = os.path.dirname(path)
    base, ext = os.path.splitext(os.path.basename(path))
    for i in range(1, 10000):
        candidate = os.path.join(dir_name, '%s(%d)%s' % (base, i, ext))
        if not os.path.exists(candidate):
            return candidate
    return path


def _safe_merge(parts, on_line, is_cancelled=None, task_id=None):
    """Merge separate video and audio files with the bundled FFmpeg.

    Returns ``(output_path, error)``. Exactly one of the two is non-None.
    """
    if len(parts) != 2:
        return None, None

    parsed = [_F_PART.match(p) for p in parts]
    if not all(parsed):
        return None, None
    if parsed[0].group(1) != parsed[1].group(1):
        return None, None
    if is_cancelled and is_cancelled():
        raise DownloadCancelled()

    base, ext = parsed[0].group(1), parsed[0].group(2).lower()
    # yt-dlp may list the audio part first. Put the larger file first so
    # FFmpeg's default stream selection picks the video stream.
    def size(path):
        try:
            return os.path.getsize(path)
        except OSError:
            return 0

    parts = sorted(parts, key=size, reverse=True)
    exts = [parsed[0].group(2).lower(), parsed[1].group(2).lower()]
    mp4_out = all(e in ('mp4', 'm4a', 'mov', '3gp', '3g2') for e in exts)
    out_ext = 'mp4' if mp4_out else 'mkv'
    out_path = _dedupe('%s.%s' % (base, out_ext))

    on_line('[Merger] Merging formats into "%s"' % out_path)
    try:
        from com.arthenica.ffmpegkit import FFmpegKit, ReturnCode

        args = ['-y', '-i', parts[0], '-i', parts[1], '-c', 'copy']
        if out_ext == 'mp4':
            args += ['-movflags', '+faststart']
        args.append(out_path)
        # Close the window where a cancel arrives just before the flag is set.
        if is_cancelled and is_cancelled():
            raise DownloadCancelled()
        state = None
        if task_id is not None:
            with _merge_lock:
                state = _merge_states.setdefault(
                    task_id, {'running': False, 'session': None})
                state['running'] = True
        try:
            session = FFmpegKit.executeWithArguments(args)
            if state is not None:
                with _merge_lock:
                    state['session'] = session
            if is_cancelled and is_cancelled():
                # The cancel stopped FFmpeg; never keep its partial output.
                try:
                    os.remove(out_path)
                except OSError:
                    pass
                raise DownloadCancelled()
            return_code = session.getReturnCode()
            try:
                was_cancelled = ReturnCode.isCancel(return_code)
            except Exception:
                was_cancelled = False
            if was_cancelled:
                # cancel_merge stopped FFmpeg before the Python cancel flag
                # arrived; treat it as a cancel, not as a merge error.
                raise DownloadCancelled()
            if not ReturnCode.isSuccess(return_code):
                message = session.getAllLogsAsString() or 'unknown FFmpeg error'
                on_line('[Merger] Merge failed (exit / logs below):\n%s' % message)
                try:
                    os.remove(out_path)
                except OSError:
                    pass
                return None, 'Merge failed for %s: %s' % (base, message)
        finally:
            if state is not None:
                with _merge_lock:
                    state['running'] = False
                    state['session'] = None
                    _merge_states.pop(task_id, None)
    except DownloadCancelled:
        raise
    except Exception:
        on_line('[Merger] Merge failed (exception below):\n%s' % traceback.format_exc(limit=3))
        try:
            os.remove(out_path)
        except OSError:
            pass
        return None, 'Merge failed for %s' % base

    if is_cancelled and is_cancelled():
        try:
            os.remove(out_path)
        except OSError:
            pass
        raise DownloadCancelled()

    for p in parts:
        try:
            os.remove(p)
        except OSError:
            on_line('[Merger] Could not delete part file %s' % p)
    return out_path, None


def _keep_partial_playlist(argv, state):
    """After a non-zero exit of a playlist run, keep only complete files.

    Destination lines are recorded before a file is written, so each path is
    checked on disk. A lone ".f<id>" stream whose partner never arrived is an
    incomplete pair and is removed.
    """
    if '--yes-playlist' not in argv:
        return False
    existing = [p for p in state.get('files', []) if os.path.isfile(p)]
    complete = []
    for path in existing:
        match = _F_PART.match(path)
        if match:
            siblings = [
                q for q in existing
                if _F_PART.match(q) and _F_PART.match(q).group(1) == match.group(1)
            ]
            if len(siblings) < 2:
                try:
                    os.remove(path)
                except OSError:
                    pass
                continue
        complete.append(path)
    state['files'] = complete
    return bool(complete)


def run(task_id, argv_json, merge=False):
    """Execute yt-dlp CLI, buffering output for the host to poll.

    The host must call `init(task_id)` before this and `drain(task_id)`
    after it returns (as well as periodically) to receive `(['line', s],)`
    events. Returns a JSON status object:
      {"status": "done"[, "outputs": [...]]} | {"status": "cancelled"} |
      {"status": "error", "message": "..."}
    """
    with _tasks_lock:
        state = _tasks.get(task_id)
        if state is None:
            state = {'pending': [], 'cancel': False, 'files': []}
            _tasks[task_id] = state

    def is_cancelled():
        return state['cancel']

    # The last yt-dlp ERROR line, so a non-zero exit reports the real cause
    # (a private video, a bad URL) instead of a bare exit code.
    last_error = ['']

    def on_line(line):
        if state['cancel']:
            raise DownloadCancelled()
        if line.startswith('ERROR:'):
            last_error[0] = line[len('ERROR:'):].strip()
        with _tasks_lock:
            state['pending'].append(['line', line])

    def on_destination(path):
        with _tasks_lock:
            if path not in state['files']:
                state['files'].append(path)

    try:
        argv = json.loads(argv_json)
        if not isinstance(argv, list):
            raise ValueError('argv must be a list')
    except Exception:
        return json.dumps({'status': 'error', 'message': 'Invalid engine arguments'})

    def drop_files(paths):
        for path in paths or []:
            try:
                os.remove(path)
            except OSError:
                pass

    try:
        # Bounded wait: a stuck command must not hang the queue forever.
        # Destinations are recorded for every download, not only merges: a
        # cancelled audio download must be able to clean its file too.
        _run(argv, on_line, is_cancelled, on_destination, lock_timeout=600)
    except DownloadCancelled:
        # No history row is written for a cancelled task, so its files would
        # be orphaned in private storage.
        drop_files(state.get('files'))
        return json.dumps({'status': 'cancelled'})
    except SystemExit as exc:
        if exc.code in (0, None):
            pass
        elif _keep_partial_playlist(argv, state):
            # yt-dlp continues past a failed playlist entry and exits with 1
            # at the end. The entries that finished are real downloads: keep
            # them instead of deleting the whole batch. Appended directly
            # because on_line would raise DownloadCancelled inside this
            # handler and escape run().
            with _tasks_lock:
                state['pending'].append(
                    ['line', '[Talos] Some playlist items failed; keeping the finished ones']
                )
        else:
            drop_files(state.get('files'))
            message = last_error[0] or 'yt-dlp exited with code %s' % exc.code
            return json.dumps({'status': 'error', 'message': message})
    except RuntimeError as exc:
        # For example "engine busy": a clean message beats a traceback.
        drop_files(state.get('files'))
        return json.dumps({'status': 'error', 'message': str(exc)})
    except Exception:
        drop_files(state.get('files'))
        return json.dumps({'status': 'error', 'message': traceback.format_exc(limit=3)})

    parts = state.get('files') or []
    if merge and len(parts) >= 2:
      try:
        # A playlist produces multiple video/audio pairs. Group parts by their
        # base name and merge each pair, otherwise only one raw stream leaks
        # through as the "finished" file and the rest are orphaned.
        groups = {}
        for part in parts:
            match = _F_PART.match(part)
            if match:
                groups.setdefault(match.group(1), []).append(part)
        outputs = []
        for group in groups.values():
            if is_cancelled():
                drop_files(outputs)
                drop_files(state.get('files'))
                return json.dumps({'status': 'cancelled'})
            merged, error = _safe_merge(group, on_line, is_cancelled, task_id)
            if error:
                # A failed merge writes no history row: its parts and any
                # earlier merged file would be orphaned in private storage.
                drop_files(outputs)
                drop_files(state.get('files'))
                return json.dumps({'status': 'error', 'message': error})
            if merged is not None:
                outputs.append(merged)
            else:
                outputs.extend(group)
        # Files outside any merge group (a pre-muxed playlist entry, a
        # subtitle) must still be reported or they are never saved.
        for part in parts:
            if not _F_PART.match(part):
                outputs.append(part)
        if outputs:
            return json.dumps({'status': 'done', 'outputs': outputs})
      except DownloadCancelled:
        drop_files(outputs)
        drop_files(state.get('files'))
        return json.dumps({'status': 'cancelled'})

    return json.dumps({'status': 'done', 'outputs': parts})
