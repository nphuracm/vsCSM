// Run instead of obj_pre_init Create in a disposable, patched copy of the game.
function csm_reload_probe_check(_ok, _label)
{
    show_debug_message("CSM_RELOAD_PROBE " + (_ok ? "ok " : "FAIL ") + _label);
    if (!_ok) game_end();
    return _ok;
}

function csm_reload_probe_write(_path, _text)
{
    var file = file_text_open_write(_path);
    file_text_write_string(file, _text);
    file_text_close(file);
}

global.song_list = [];
global.shatter_list = [];
global.profile_file = "CSMReloadProbe-profile.ini";
global.highscore_file = "CSMReloadProbe-scores.ini";
global.unlocked_event_nodes = array_create(1024, 0);
global.op_access_unlockallsongs = false;
global.op_flowchart_unlocks = false;
global.story_progress = 0;
global.alpha_story_progress = 0;
global.favourite_songs = [];
if (!csm_reload_probe_check(csm_reload_library(), "read initial library")) exit;
var count = array_length(global.song_list);
var dir = "Custom Songs/CSMReloadProbe/";
directory_create("Custom Songs/");
directory_create(dir);
csm_reload_probe_write(dir + "FINALE.vsc", "0.00,0,1");
csm_reload_probe_write(dir + "info.json", "{\"chart_id\":\"CSMReloadProbe\",\"name\":\"Before edit\"}");
if (!csm_reload_probe_check(csm_reload_library(), "read new folder")) exit;
if (!csm_reload_probe_check(array_length(global.song_list) == count + 1, "add one chart")) exit;
if (!csm_reload_probe_check(global.song_list[count].name == "Before edit", "read new metadata")) exit;
global.favourite_songs = [count];
csm_reload_probe_write(dir + "info.json", "{\"chart_id\":\"CSMReloadProbe\",\"name\":\"After edit\"}");
if (!csm_reload_probe_check(csm_reload_library(), "read edited folder")) exit;
if (!csm_reload_probe_check(array_length(global.song_list) == count + 1 && global.song_list[count].name == "After edit", "replace old row")) exit;
var earlier = "Custom Songs/AAA-CSMReloadProbe/";
directory_create(earlier);
csm_reload_probe_write(earlier + "info.json", "{\"chart_id\":\"AAA-CSMReloadProbe\"}");
if (!csm_reload_probe_check(csm_reload_library() && array_contains(global.favourite_songs, count + 1), "remap favourite after row moves")) exit;
ini_open(global.profile_file);
var saved = ini_read_string("profile", "favourite_songs", "");
ini_close();
if (!csm_reload_probe_check(saved == string(count + 1), "persist remapped favourite")) exit;
directory_destroy(earlier);
directory_destroy(dir);
if (!csm_reload_probe_check(csm_reload_library() && array_length(global.song_list) == count, "remove stale row")) exit;
if (!csm_reload_probe_check(array_length(global.favourite_songs) == 0, "remove stale favourite index")) exit;
show_debug_message("CSM_RELOAD_PROBE PASS");
game_end();
