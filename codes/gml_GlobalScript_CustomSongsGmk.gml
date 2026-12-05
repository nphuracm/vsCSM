// Text .vsm is untrusted. Reject a file that would expand without bound or
// name an object/proxy the game cannot schedule before this parser runs.
function vs_csm_mods_valid(_lines)
{
    if (!is_array(_lines)) return false;
    var expanded = 0;
    var proxyCount = 0;
    var highestProxy = -1;
    var mpf = false;
    try
    {
        for (var i = 0; i < array_length(_lines); i++)
        {
            var line = string_trim(_lines[i]);
            if (line == "") continue;
            if (line == "mpf") { mpf = true; continue; }
            if (string_starts_with(line, "!"))
            {
                var header = vs_csm_mod_header(line);
                if (header == undefined) return false;
                var key = header.key;
                var value = header.value;
                if (key == "obj")
                {
                    var obj = asset_get_index(value);
                    if (!object_exists(obj) || (obj != obj_base_gimmick && !object_is_ancestor(obj, obj_base_gimmick))) return false;
                }
                if (key == "proxies")
                {
                    proxyCount = real(value);
                    if (!(proxyCount >= 0 && proxyCount <= 256 && proxyCount == floor(proxyCount))) return false;
                }
                continue;
            }
            var fields = string_split(line, ",");
            if (mpf)
            {
                if (array_length(fields) != 3 || fields[2] == "" || real(fields[1]) < real(fields[0])) return false;
                continue;
            }
            if (array_length(fields) != 7) return false;
            var span = vs_csm_mod_beat_range(fields[0]);
            if (span == undefined) return false;
            expanded += 1 + floor((span.last - span.first) / span.step);
            if (expanded > 12000) return false;
            var proxy = real(fields[6]);
            if (proxy < -1 || proxy != floor(proxy) || proxy >= 256) return false;
            highestProxy = max(highestProxy, proxy);
            if (!(real(fields[1]) >= 0)) return false;
        }
    }
    catch (_e) { return false; }
    return highestProxy < proxyCount;
}

function load_text_mods(path, diff, _source = undefined)
{
    var ds_mods = [];
    var ds_mpf = [];
    var modsDefinition = 
    {
        data: 
        {
            proxies: 0,
            obj: "obj_base_gimmick"
        },
        mods: ds_mods,
        perFrame: ds_mpf,
    };
    var source = _source == undefined ? new CsmDiskChartSource(path) : _source;
    var lines = csm_chart_mod_lines(source, diff);
    if (lines == undefined || array_length(lines) == 0) return undefined;
    if (!vs_csm_mods_valid(lines))
    {
        show_debug_message("CSM: invalid text modifier data");
        return undefined;
    }
    var mode = "mods";
    var obj_ins = getModGimmickObj(modsDefinition.data.obj);
    for (var row = 0; row < array_length(lines); row++)
    {
        var line = lines[row];
        line = string_trim(line);
        
        if (line == "")
            continue;

        if (line == "mpf")
        {
            mode = "mpf";
            continue;
        }
        
        if (string_starts_with(line, "!"))
        {
            var header = vs_csm_mod_header(line);
            variable_struct_set(modsDefinition.data, header.key, header.value);
            if (header.key == "obj"){
                if (obj_ins.isNew) instance_destroy(obj_ins.obj);
                obj_ins = getModGimmickObj(modsDefinition.data.obj);
            }
            continue;
        }
        if (mode == "mods")
        {
            var parts = string_split(line, ",");
            var dur = parts[1];
            var ease = parts[2];
            var from = parts[3];
            var to = parts[4];
            var modName = parts[5];
            var proxy = parts[6];
            var span = vs_csm_mod_beat_range(parts[0]);
            
            if (from == "_")
                from = "573613";
            
            if (to == "_")
                to = "573613";
            
            for (var i = span.first; i <= span.last; i += span.step)
            {
                // Enforce the budget during expansion as well as validation.
                if (array_length(modsDefinition.mods) >= 12000 || i + span.step <= i)
                {
                    if (obj_ins.isNew) instance_destroy(obj_ins.obj);
                    show_debug_message("CSM: text modifier expansion exceeds the playback limits");
                    return undefined;
                }
                var ms = 
                {
                    b: i,
                    d: real(dur),
                    v1: real(from),
                    v2: real(to),
                    m: modName,
                    p: real(proxy)
                };
                ms.w = struct_get(global.mod_weight, ms.m);
                ms.e = struct_get(global.eases, ease);
                ms.ig = struct_exists(global.mods, ms.m)
                array_push(modsDefinition.mods, ms);
            }
        }
        else if (mode == "mpf")
        {
            var parts = string_split(line, ",");
            var m = 
            {
                b: real(parts[0]),
                e: real(parts[1])
            };
            m.f = variable_struct_get(obj_ins.obj.funcs, parts[2]);
            array_push(modsDefinition.perFrame, m);
        }
    }

    if (obj_ins.isNew) instance_destroy(obj_ins.obj);
    return modsDefinition;
}

// Only the first colon separates the key from the value. Section labels can
// contain more colons or have an empty value.
function vs_csm_mod_header(_line)
{
    var sep = string_pos(":", _line);
    if (sep < 3) return undefined;
    var key = string_trim(string_copy(_line, 2, sep - 2));
    if (key == "") return undefined;
    return { key: key, value: string_trim(string_delete(_line, 1, sep)) };
}

function vs_csm_mod_beat_range(_text)
{
    var span = string_trim(_text);
    // Accept start:end:step, start(:end:step), and start(end:step).
    var open = string_pos("(", span);
    if (open > 0)
    {
        if (open < 2 || !string_ends_with(span, ")")) return undefined;
        var rest = string_trim(string_copy(span, open + 1, string_length(span) - open - 1));
        if (string_pos("(", rest) > 0 || string_pos(")", rest) > 0) return undefined;
        if (string_starts_with(rest, ":")) rest = string_delete(rest, 1, 1);
        span = string_copy(span, 1, open - 1) + ":" + rest;
    }
    var beats = string_split(span, ":");
    var count = array_length(beats);
    if (count < 1 || count > 3) return undefined;
    for (var i = 0; i < count; ++i)
        if (string_trim(beats[i]) == "") return undefined;
    var first = real(beats[0]);
    var last = count > 1 ? real(beats[1]) : first;
    var step = count > 2 ? real(beats[2]) : 1;
    if (!(step > 0 && !is_infinity(step) && first >= -10000 && last <= 25000 && last >= first && first + step > first)) return undefined;
    return { first: first, last: last, step: step };
}
