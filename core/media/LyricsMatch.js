.pragma library

function _norm(value) {
    return String(value ?? "").trim().toLowerCase()
}

function trackMatches(media, lyricsTrack) {
    if (!media || !media.hasPlayer || media.title === "")
        return false
    if (!lyricsTrack || !lyricsTrack.title)
        return false
    if (_norm(lyricsTrack.title) !== _norm(media.title))
        return false

    const lyricArtist = _norm(lyricsTrack.artist)
    if (lyricArtist !== "" && media.artist && lyricArtist !== _norm(media.artist))
        return false

    const lyricAlbum = _norm(lyricsTrack.album)
    if (lyricAlbum !== "" && media.album && lyricAlbum !== _norm(media.album))
        return false

    const lyricLength = Number(lyricsTrack.length ?? 0)
    const mediaLength = Number(media.length ?? 0)
    if (lyricLength > 0 && mediaLength > 0 && Math.abs(lyricLength - mediaLength) > 3)
        return false

    return true
}

function hasValidLyrics(media, lyricsCtrl) {
    if (!media || !media.hasPlayer || !media.title)
        return false
    if (!lyricsCtrl || !lyricsCtrl.available || lyricsCtrl.pending)
        return false
    if (lyricsCtrl.state !== "ready")
        return false
    if (!trackMatches(media, lyricsCtrl.track))
        return false

    const hasSynced = Boolean(lyricsCtrl.synced && lyricsCtrl.lines && lyricsCtrl.lines.length > 0)
    const hasPlain = Boolean(!lyricsCtrl.synced && lyricsCtrl.plainLines && lyricsCtrl.plainLines.length > 0)
    return hasSynced || hasPlain
}
