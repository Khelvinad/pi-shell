import QtQuick

// Music player logic modules plus the window API forwarding to them
MpState {
    id: core

    MpLibrary { id: library; mp: core }
    MpNav { id: nav; mp: core }
    MpPlayback { id: playback; mp: core }
    MpLyrics { id: lyrics; mp: core }
    MpPlaylists { id: playlistsOps; mp: core }
    MpImport { id: importOps; mp: core }
    MpMenus { id: menus; mp: core }
    MpTagOps { id: tagOps; mp: core }

    function init() { return library.init(); }
    function rescan(force, restore) { return library.rescan(force, restore); }
    function onlineSearch(q) { return library.onlineSearch(q); }
    function dlSet(id, o) { return library.dlSet(id, o); }
    function onlineDownload(it) { return library.onlineDownload(it); }
    function setLibrary(list) { return library.setLibrary(list); }
    function upsertTracks(list) { return library.upsertTracks(list); }
    function dropTracks(paths) { return library.dropTracks(paths); }
    function go(v, arg) { return nav.go(v, arg); }
    function openSearch() { return nav.openSearch(); }
    function back() { return nav.back(); }
    function matches(t, q) { return nav.matches(t, q); }
    function filterTracks(list, q) { return nav.filterTracks(list, q); }
    function sortTracks(list, key, asc) { return nav.sortTracks(list, key, asc); }
    function artsOf(list) { return nav.artsOf(list); }
    function greeting() { return nav.greeting(); }
    function pushRecent(p) { return nav.pushRecent(p); }
    function clickSel(i, mods) { return nav.clickSel(i, mods); }
    function targetsFor(i) { return nav.targetsFor(i); }
    function pushGsPos() { return playback.pushGsPos(); }
    function onBadMedia(msg) { return playback.onBadMedia(msg); }
    function loadIndex(i, autoplay, seek) { return playback.loadIndex(i, autoplay, seek); }
    function setQueue(paths, start, label, forceShuffle) { return playback.setQueue(paths, start, label, forceShuffle); }
    function playNext(paths) { return playback.playNext(paths); }
    function addToQueue(paths) { return playback.addToQueue(paths); }
    function removeFromQueue(indices) { return playback.removeFromQueue(indices); }
    function moveInQueue(from, to) { return playback.moveInQueue(from, to); }
    function clearQueue() { return playback.clearQueue(); }
    function stopAll() { return playback.stopAll(); }
    function togglePlay() { return playback.togglePlay(); }
    function next(auto) { return playback.next(auto); }
    function prev() { return playback.prev(); }
    function onEnded() { return playback.onEnded(); }
    function seekTo(s) { return playback.seekTo(s); }
    function reloadCurrent(seek, play) { return playback.reloadCurrent(seek, play); }
    function toggleShuffle() { return playback.toggleShuffle(); }
    function saveState() { return playback.saveState(); }
    function restoreState(st) { return playback.restoreState(st); }
    function loadCurInfo() { return lyrics.loadCurInfo(); }
    function pickLyrics(d) { return lyrics.pickLyrics(d); }
    function parseLrc(text) { return lyrics.parseLrc(text); }
    function stripLrc(text) { return lyrics.stripLrc(text); }
    function setLyrFull(on) { return lyrics.setLyrFull(on); }
    function fsCavaStart() { return lyrics.fsCavaStart(); }
    function lyrTrReset() { return lyrics.lyrTrReset(); }
    function lyrTrPump() { return lyrics.lyrTrPump(); }
    function lyrTrAt(i) { return lyrics.lyrTrAt(i); }
    function lyrShown(i, orig) { return lyrics.lyrShown(i, orig); }
    function lyrSubAt(i) { return lyrics.lyrSubAt(i); }
    function springStep(x, v, w, dt) { return lyrics.springStep(x, v, w, dt); }
    function mprisPush(full, seeked) { return lyrics.mprisPush(full, seeked); }
    function fmtLrcTime(t) { return lyrics.fmtLrcTime(t); }
    function pushGsLyrics(all) { return lyrics.pushGsLyrics(all); }
    function onMpris(o) { return lyrics.onMpris(o); }
    function takeExternal() { return playlistsOps.takeExternal(); }
    function openExternal(paths) { return playlistsOps.openExternal(paths); }
    function _playLoose(auds) { return playlistsOps._playLoose(auds); }
    function ensureLiked() { return playlistsOps.ensureLiked(); }
    function likePaths(paths) { return playlistsOps.likePaths(paths); }
    function savePlaylists() { return playlistsOps.savePlaylists(); }
    function createPlaylist(name, paths, cb) { return playlistsOps.createPlaylist(name, paths, cb); }
    function addToPlaylist(id, paths) { return playlistsOps.addToPlaylist(id, paths); }
    function removeFromPlaylist(id, indices) { return playlistsOps.removeFromPlaylist(id, indices); }
    function movePlaylistItem(id, from, to) { return playlistsOps.movePlaylistItem(id, from, to); }
    function deletePlaylist(id) { return playlistsOps.deletePlaylist(id); }
    function newPlaylistDlg(paths) { return playlistsOps.newPlaylistDlg(paths); }
    function renamePlaylistDlg(id) { return playlistsOps.renamePlaylistDlg(id); }
    function descPlaylistDlg(id) { return playlistsOps.descPlaylistDlg(id); }
    function coverPlaylist(id) { return playlistsOps.coverPlaylist(id); }
    function exportPlaylist(id) { return playlistsOps.exportPlaylist(id); }
    function importM3u(path, play) { return playlistsOps.importM3u(path, play); }
    function plArts(pl) { return playlistsOps.plArts(pl); }
    function removeFromLibrary(paths, toTrash) { return library.removeFromLibrary(paths, toTrash); }
    function revealInFiles(p) { return library.revealInFiles(p); }
    function addLibDir() { return library.addLibDir(); }
    function setLibDirs(dirs) { return library.setLibDirs(dirs); }
    function impShow() { return importOps.impShow(); }
    function impPick(kind) { return importOps.impPick(kind); }
    function impHandleDrop(drop) { return importOps.impHandleDrop(drop); }
    function impRun(paths, extraBad) { return importOps.impRun(paths, extraBad); }
    function impFinish(kind, msg) { return importOps.impFinish(kind, msg); }
    function askInput(title, text, value, ok, cb, multi) { return importOps.askInput(title, text, value, ok, cb, multi); }
    function askConfirm(title, text, ok, danger, cb) { return importOps.askConfirm(title, text, ok, danger, cb); }
    function acceptDlg(v) { return importOps.acceptDlg(v); }
    function openMenu(items, x, y) { return menus.openMenu(items, x, y); }
    function runMenu(it) { return menus.runMenu(it); }
    function songMenu(i, x, y) { return menus.songMenu(i, x, y); }
    function trackMenu(t, x, y) { return menus.trackMenu(t, x, y); }
    function listMenu(name, paths, x, y) { return menus.listMenu(name, paths, x, y); }
    function albumMenu(a, x, y) { return menus.albumMenu(a, x, y); }
    function artistMenu(a, x, y) { return menus.artistMenu(a, x, y); }
    function playlistMenu(pl, x, y) { return menus.playlistMenu(pl, x, y); }
    function viewLabel() { return nav.viewLabel(); }
    function playFromView(i) { return nav.playFromView(i); }
    function playView(shuf) { return nav.playView(shuf); }
    function deleteKey() { return nav.deleteKey(); }
    function openEditor(paths, mode, tab) { return tagOps.openEditor(paths, mode, tab); }
    function edFill(infos) { return tagOps.edFill(infos); }
    function stampLine(area) { return tagOps.stampLine(area); }
    function edPickCover() { return tagOps.edPickCover(); }
    function edFetchLyrics() { return tagOps.edFetchLyrics(); }
    function edImportLrc() { return tagOps.edImportLrc(); }
    function edSave() { return tagOps.edSave(); }
    function quickFetchLyrics() { return tagOps.quickFetchLyrics(); }
    function openLyricSync(p, text) { return tagOps.openLyricSync(p, text); }
}
