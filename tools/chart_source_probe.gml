// Run instead of obj_pre_init Create in a disposable game copy.
function csm_probe_check(_ok, _label)
{
    show_debug_message("CSM_SOURCE_PROBE " + (_ok ? "ok " : "FAIL ") + _label);
    if (!_ok) game_end();
    return _ok;
}

function csm_probe_text(_text)
{
    var buf = buffer_create(string_byte_length(_text), buffer_fixed, 1);
    buffer_write(buf, buffer_text, _text);
    return buf;
}

var root = "CSMSourceProbe/";
var data = csm_probe_text("0.00,0,1\r\n100.00,0,3\n");
var sidecar = buffer_create(3, buffer_fixed, 1);
buffer_poke(sidecar, 0, buffer_u8, 0);
buffer_poke(sidecar, 1, buffer_u8, 255);
buffer_poke(sidecar, 2, buffer_u8, 42);
directory_create(root);
directory_create(root + "effects/");
buffer_save(data, root + "FINALE.vsc");
buffer_save(sidecar, root + "effects/palette.example");
var diskOnly = csm_probe_text("disk only");
buffer_save(diskOnly, root + "disk-only.txt");
buffer_delete(diskOnly);

var disk = new CsmDiskChartSource(root);
var memory = new CsmMemoryChartSource();
if (!csm_probe_check(memory.add("FINALE.vsc", data, buffer_get_size(data), ""), "chart enters snapshot")) exit;
if (!csm_probe_check(memory.add("effects/palette.example", sidecar, 3, "fixture"), "opaque sidecar enters snapshot")) exit;
if (!csm_probe_check(!memory.add("EFFECTS", -1, 0, ""), "reject file/directory conflict")) exit;
if (!csm_probe_check(!memory.add("effects/PALETTE.example", -1, 0, ""), "reject folded duplicate")) exit;
if (!csm_probe_check(memory.add("empty.example", -1, 0, ""), "empty sidecar")) exit;
if (!csm_probe_check(memory.add("GLOBAL.vsm", -1, 0, ""), "global modifier entry")) exit;
if (!csm_probe_check(!memory.exists("FINALE.vsc"), "unsealed snapshot not readable")) exit;
if (!csm_probe_check(memory.seal() && !memory.add("late.example", -1, 0, ""), "snapshot is frozen")) exit;
if (!csm_probe_check(disk.exists("disk-only.txt") && !memory.exists("disk-only.txt"), "no disk fallback")) exit;
if (!csm_probe_check(disk.file_size("disk-only.txt") == 9, "exact local byte count")) exit;
if (!csm_probe_check(!disk.exists("../CSMSourceProbe/FINALE.vsc") && !memory.exists("../FINALE.vsc"), "relative paths only")) exit;
if (!csm_probe_check(memory.file_size("empty.example") == 0 && memory.read_text("empty.example") == "", "empty readable")) exit;
if (!csm_probe_check(csm_chart_mod_name(memory, "FINALE") == "GLOBAL.vsm", "global modifier fallback")) exit;

var sources = [disk, memory];
for (var i = 0; i < array_length(sources); i++)
{
    csm_chart_bind_source("probe", sources[i]);
    var chart = global.csm_chart_resources.active("probe");
    var files = chart.list("effects");
    if (!csm_probe_check(array_length(files) == 1 && files[0] == "palette.example", "discover unknown file")) exit;
    var bytes = chart.read_buffer("effects/" + files[0]);
    if (!csm_probe_check(buffer_exists(bytes) && buffer_peek(bytes, 1, buffer_u8) == 255, "read unknown file")) exit;
    buffer_delete(bytes);
    var lines = csm_chart_text_lines(chart.read_text("FINALE.vsc"));
    if (!csm_probe_check(lines[0] == "0.00,0,1" && lines[1] == "100.00,0,3", "same chart text")) exit;
    var parsed = load_text_chart("", "FINALE", chart);
    if (!csm_probe_check(array_length(parsed.notes) == 2 && parsed.notes[1].lane == 3, "same parsed chart")) exit;
}
var legacy = csm_probe_text("!label:section: intro\n!section:\n10(:12:1),1,linear,0,1,uialpha,-1\n20(21:0.5),1,linear,0,1,uialpha,-1\n22,1,linear,0,1,uialpha,-1S\n");
buffer_save(legacy, root + "ENCORE.vsm");
var legacyMemory = new CsmMemoryChartSource();
if (!csm_probe_check(legacyMemory.add("Encore.vsm", legacy, buffer_get_size(legacy), "") && legacyMemory.seal(), "mount legacy modifiers")) exit;
var diskMods = load_text_mods("", "ENCORE", disk);
var memoryMods = load_text_mods("", "ENCORE", legacyMemory);
if (!csm_probe_check(is_struct(diskMods) && is_struct(memoryMods) && array_length(memoryMods.mods) == 7
    && memoryMods.mods[2].b == 12 && memoryMods.mods[5].b == 21 && memoryMods.mods[6].p == -1
    && struct_get(memoryMods.data, "label") == "section: intro" && struct_get(memoryMods.data, "section") == ""
    && json_stringify(diskMods.mods) == json_stringify(memoryMods.mods), "same legacy modifier events from disk and memory")) exit;
if (!csm_probe_check(!vs_csm_mods_valid(["10(:12:0),1,linear,0,1,uialpha,-1"])
    && !vs_csm_mods_valid(["0:20000,1,linear,0,1,uialpha,-1"]), "reject unbounded modifier expansions")) exit;
legacyMemory.close();
csm_chart_clear_source();
memory.close();
memory.close();
if (!csm_probe_check(!buffer_exists(data) && !buffer_exists(sidecar) && !memory.exists("FINALE.vsc"), "release snapshot")) exit;
directory_destroy(root);
show_debug_message("CSM_SOURCE_PROBE PASS");
game_end();
