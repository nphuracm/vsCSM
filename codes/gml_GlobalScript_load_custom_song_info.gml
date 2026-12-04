function readCustomSongPackInfo(dir) {
    var packInfo = csm_chart_read_json(new CsmDiskChartSource(dir), "songpack_info.json");
    if (packInfo == undefined) return undefined;
    packInfo.songs = [];
    return packInfo;
}

// 读取封面图片并返回 sprite（找不到文件时的兜底交给调用方用 song_generic 处理）
// path：图片路径
// animated：是否为动图，默认为 false。为 true 时先临时载入图片读取宽高，
// 以「长度/宽度」算出帧数（subimg），再按该帧数正式载入
function loadJacket(path, animated = false) {
    var subimg = 1;
    if (animated) {
        var tempJacket = sprite_add(path, 1, false, false, 0, 0);
        var sheetWidth = sprite_get_width(tempJacket);
        var frameWidth = sprite_get_height(tempJacket);
        sprite_delete(tempJacket);
        if (frameWidth > 0) {
            subimg = floor(sheetWidth / frameWidth);
        }
        if (subimg < 1) {
            subimg = 1;
        }
    }
    return sprite_add(path, subimg, false, false, 0, 0);
}

function readShatterInfo(dir) {
    var songInfo = csm_chart_read_json(new CsmDiskChartSource(dir), "shatterinfo.json");
    if (songInfo == undefined) return undefined;
    songInfo.chart_path = dir;
    songInfo.is_custom = true;
    songInfo.song_id = array_length(global.shatter_list);

    songInfo.audio_id = variable_struct_exists(songInfo, "audio_id")?audio_create_stream(dir + songInfo.audio_id): audio_create_stream(dir + "music.ogg");

    if (! variable_struct_exists(songInfo, "preview_id")) {
        songInfo.preview_id = (file_exists(dir + "preview.ogg"))?audio_create_stream(dir + "preview.ogg"): songInfo.audio_id;
    }
    else {
        songInfo.preview_id = audio_create_stream(dir + songInfo.preview_id);
    }

    var jacketPath = "";
    if (variable_struct_exists(songInfo, "jacket") && file_exists(dir + songInfo.jacket)) {
        jacketPath = dir + songInfo.jacket;
    }
    else {
        var jacketNames = ["jacket.gif", "jacket.jpeg", "jacket.jpg", "jacket.png"];
        for (var i = 0; i < array_length(jacketNames); i++) {
            if (file_exists(dir + jacketNames[i])) {
                jacketPath = dir + jacketNames[i];
                break;
            }
        }
    }
    if (! variable_struct_exists(songInfo, "jacket_animated")) {
        songInfo.jacket_animated = false;
    }
    songInfo.jacket = (jacketPath == "")?song_generic: loadJacket(jacketPath, songInfo.jacket_animated);

    if (! variable_struct_exists(songInfo, "ticket_earns")) {
        songInfo.ticket_earns = [0, 0, 0];
    }

    if (! variable_struct_exists(songInfo, "unlock")) {
        songInfo.unlock = function(){return true; };
    }
    return songInfo;
}

// Cause many place will call create_shatter_list(), so I had to load the whole Custom Songs again
function CustomShatterReader() {
    var folders = csm_chart_disk_folders("Custom Songs/");
    for (var i = 0; i < array_length(folders); i++) {
        var dir = folders[i];
        csm_append_shatter(dir);
        if (!file_exists(dir + "songpack_info.json")) continue;
        var children = csm_chart_disk_folders(dir);
        for (var j = 0; j < array_length(children); j++) csm_append_shatter(children[j]);
    }
}

function csm_append_shatter(dir) {
    var song = readShatterInfo(dir);
    if (song == undefined) return;
    array_push(global.shatter_list, song);
    array_push(global.shatter_order, song.song_id);
}

function readCustomSongInfo(dir) {
    var songInfoSrc = csm_chart_read_json(new CsmDiskChartSource(dir), "info.json");
    if (songInfoSrc == undefined) return undefined;
    var songInfo = getGenericSong(-1);
    structcpy(songInfoSrc, songInfo);

    songInfo.chart_path = dir;
    songInfo.is_custom = true;
    songInfo.song_id = array_length(global.song_list);

    songInfo.unlock.song_id = array_length(global.song_list);
    songInfo.audio_id = variable_struct_exists(songInfoSrc, "audio_id")?audio_create_stream(dir + songInfoSrc.audio_id): audio_create_stream(dir + "music.ogg");

    if (! variable_struct_exists(songInfo, "sort_artists")) {
        songInfo.sort_artists = [songInfo.artist];
    }
    ;
    if (! variable_struct_exists(songInfoSrc, "preview_id")) {
        songInfo.preview_id = (file_exists(dir + "preview.ogg"))?audio_create_stream(dir + "preview.ogg"): songInfo.audio_id;
    }
    else {
        songInfo.preview_id = audio_create_stream(dir + songInfo.preview_id);
    }
    var jacketPath = "";
    if (variable_struct_exists(songInfoSrc, "jacket") && file_exists(dir + songInfo.jacket)) {
        jacketPath = dir + songInfo.jacket;
    }
    else {
        var jacketNames = ["jacket.gif", "jacket.jpeg", "jacket.jpg", "jacket.png"];
        for (var i = 0; i < array_length(jacketNames); i++) {
            if (file_exists(dir + jacketNames[i])) {
                jacketPath = dir + jacketNames[i];
                break;
            }
        }
    }
    if (! variable_struct_exists(songInfoSrc, "jacket_animated")) {
        songInfo.jacket_animated = false;
    }
    songInfo.jacket = (jacketPath == "")?song_generic: loadJacket(jacketPath, songInfo.jacket_animated);
    // enc_data(BACKSTAGE)部分
    if (variable_struct_exists(songInfo, "enc_data")) {
        var encData = songInfo.enc_data;
        if (! variable_struct_exists(encData, "jacket_animated")) {
            encData.jacket_animated = false;
        }

        encData.song_id = array_length(global.song_list);
        encData.audio_id = (variable_struct_exists(encData, "audio_id"))?audio_create_stream(dir + encData.audio_id): songInfo.audio_id;
        encData.preview_id = (variable_struct_exists(encData, "preview_id"))?audio_create_stream(dir + encData.preview_id): encData.audio_id;
        encData.jacket = (variable_struct_exists(songInfo.enc_data, "jacket"))?loadJacket(dir + encData.jacket, encData.jacket_animated): songInfo.jacket;
        encData.jacket_designer = variable_struct_exists(encData, "jacket_designer")?encData.jacket_designer: songInfo.jacket_artist;
        songInfo.enc_data = encData;
    }
    return songInfo;
}

function CustomSongReader() {
    global.custom_song_packs = [];
    var customSongList = [];
    var folders = csm_chart_disk_folders("Custom Songs/");
    for (var i = 0; i < array_length(folders); i++) {
        var song = readCustomSongInfo(folders[i]);
        if (song == undefined) continue;
        array_push(customSongList, song.song_id);
        array_push(global.song_list, song);
    }
    for (var i = 0; i < array_length(folders); i++) {
        var folder = folders[i];
        var packInfo = readCustomSongPackInfo(folder);
        if (packInfo == undefined) continue;
        var children = csm_chart_disk_folders(folder);
        for (var j = 0; j < array_length(children); j++) {
            var song = readCustomSongInfo(children[j]);
            if (song == undefined) continue;
            array_push(packInfo.songs, song.song_id);
            array_push(customSongList, song.song_id);
            array_push(global.song_list, song);
        }
        if (array_length(packInfo.songs) > 0) array_push(global.custom_song_packs, packInfo);
    }
    if (array_length(customSongList) > 0)
        array_push(global.custom_song_packs,
            {name: "All Custom Songs", songs: customSongList, color1: 16777215, color2: 16777215, description: "Custom Songs."});
}