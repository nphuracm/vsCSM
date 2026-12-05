# CSM Chart Resources

**Reload Custom Songs** on the main menu reads the local library again without restarting the game. It picks up new folders, changed songs, and removed songs. The action rebuilds packs and loads scores for the new song indexes. It does not change either source during gameplay.

## Read the current chart

Use `global.csm_chart_resources.active(chart_id)` during gameplay. The API version is `1`. If the API is absent or returns `undefined`, use the mod's usual handling for non-CSM charts. If the API returns a source, read all chart assets from it. Never fall back to disk for a missing file in that source.

| Method | Result |
| --- | --- |
| `list(dir = "", directories = false)` | Sorted names of immediate children. An empty `dir` lists the root. Use `directories = true` to list only directories. |
| `exists(name)` | True for an existing file, even an empty file. |
| `read_text(name)` | UTF-8 text, or `undefined` for a missing file. |
| `read_buffer(name)` | A buffer that the caller owns, or `-1` for a missing file. |
| `file_size(name)` | The exact byte count, or `-1` for a missing file. Use this count for empty buffers. |
| `sha1(name)` | The file hash, or an empty string for a missing file. |
| `load_sprite(name, frames, removeback, smooth, x, y)` | A sprite that the caller owns, or `-1` if the source cannot load it. |

Pass paths relative to the chart folder. CSM accepts any file extension and keeps the original names in listings. The memory source compares names without case and rejects ambiguous names. A memory source never opens a disk file. The API does not intercept GameMaker file functions.

## Supply a chart source

CSM uses `CsmDiskChartSource(root)` for installed custom charts. A provider can construct `CsmMemoryChartSource(sprite_loader)` for temporary playback. The optional sprite callback receives the buffer, its byte count, and the five sprite parameters. It must not retain or delete the buffer.

Without a callback, the memory source uses the bundled CSM VFS Image decoder on Windows. If the decoder cannot load an image, `load_sprite` returns `-1`. On other platforms, provide a callback to load sprites from memory.

Add each file with `add(name, buffer, size, sha1)`. If the file is empty, pass `-1` as its buffer. If `add` returns true, the source owns the buffer. Call `seal()` before use. Bind the source with `csm_chart_bind_source(chart_id, source)` as part of the gameplay launch. Keep the source through restart. Call `close()` after the last use to release its buffers.

## Chart audio

Installed charts use GameMaker stream IDs for loose Ogg files. On Windows, Reaver lets the Custom engine read these streams. Without a compatible Reaver build, CSM uses GameMaker for installed charts. CSM does not change the player's audio setting.

For a memory source, `csm_custom_audio_ready()` reports whether Reaver accepts a buffer. Read the audio with `source.read_buffer(name)`. Pass the buffer ID and `csm_audio_vfs_version()` to `precise_audio_load_sound`. The call returns the decoded duration in seconds or zero on failure. The caller owns the buffer and can erase it after the call.

Call `csm_audio_release()` when playback ends. It frees the engine's decoded PCM. The next load frees it too, but the menu may not load another chart audio.

## Test

Import `tools/chart_source_probe.gml` as `gml_Object_obj_pre_init_Create_0` in a disposable copy of the game with CSM. Start the copy. Read the `CSM_SOURCE_PROBE` lines in the game log. The probe uses the same reader for a disk folder and a memory source.

Use `tools/reload_probe.gml` in the same event to test library reload. Start with an empty `Custom Songs/` in the disposable copy. Read the `CSM_RELOAD_PROBE` lines in the game log.
