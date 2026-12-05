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
                var header = string_split(string_delete(line, 1, 1), ":");
                if (array_length(header) != 2) return false;
                var key = string_trim(header[0]);
                var value = string_trim(header[1]);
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
            var beats = string_split(fields[0], ":");
            var first = real(beats[0]);
            var last = array_length(beats) > 1 ? real(beats[1]) : first;
            var increment = array_length(beats) > 2 ? real(beats[2]) : 1;
            if (!(increment > 0 && first >= -10000 && last <= 25000 && last >= first && first + increment > first)) return false;
            expanded += 1 + floor((last - first) / increment);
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
            var parts = string_split(string_copy(line, 2, string_length(line) - 1), ":");
            var key = string_trim(parts[0]);
            var value = string_trim(parts[1]);
            variable_struct_set(modsDefinition.data, key, value);
            if (key=="obj"){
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
            var beatParts = string_split(parts[0], ":");
            var beatStart = real(beatParts[0]);
            var beatEnd = beatStart;
            var beatInc = 1;
            
            if (array_length(beatParts) > 1)
                beatEnd = real(beatParts[1]);
            
            if (array_length(beatParts) > 2)
                beatInc = real(beatParts[2]);
            
            if (from == "_")
                from = "573613";
            
            if (to == "_")
                to = "573613";
            
            for (var i = beatStart; i <= beatEnd; i += beatInc)
            {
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
