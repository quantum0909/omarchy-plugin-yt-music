import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui

Panel {
  id: root
  moduleName: "ydoucare.yt-music"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  property int page: 0
  property int pageBeforeSettings: 0
  property bool settingsOpen: false
  property bool confirmLogout: false
  property bool waveOptionsOpen: false
  property bool playerActionsOpen: false
  property bool lyricsOpen: false
  property bool lyricsAutoScroll: true
  property var lyricsData: ({ trackId: "", loading: false, available: false,
    synced: false, format: "", writers: [], lines: [], error: "" })
  property bool trackInfoOpen: false
  property var trackInfoData: ({ trackId: "", loading: false, available: false,
    credits: [], error: "" })
  property bool coverExpanded: false
  property bool coverTransitioning: false
  property int coverStablePanelHeight: 0
  readonly property int coverTransitionDuration: 280
  property string copiedAuthCode: ""
  readonly property string cli: Quickshell.env("HOME") + "/.local/bin/omarchy-yt-music"
  property string uiMode: "ytmusic"
  function setUiMode(mode) {
    uiMode = "ytmusic"
  }
  property int ytTab: 0
  property string ytSearchQuery: ""
  property var ytSearchResults: []
  property bool ytSearchLoading: false
  property string ytSearchError: ""
  property string ytToastMessage: ""
  property bool treeNowPlayingOpen: true
  property bool treeQueueOpen: false
  property bool treeSearchOpen: false
  property bool treeLyricsOpen: false
  property bool treeSettingsOpen: false
  property bool treePlaybackOpen: false
  property bool treeBarOpen: false
  property bool treeAppOpen: false
  property bool treeShortcutsOpen: false
  property string treeFilterText: ""
  property string treeCategoryFilter: "all"

  function filterMatch(title, tags) {
    if (!treeFilterText || treeFilterText === "") return true
    var term = treeFilterText.toLowerCase()
    if (String(title || "").toLowerCase().indexOf(term) >= 0) return true
    if (tags && String(tags).toLowerCase().indexOf(term) >= 0) return true
    return false
  }

  readonly property bool branchNowPlayingMatches: treeFilterText === ""
    ? (treeCategoryFilter === "all" || treeCategoryFilter === "player")
    : (filterMatch("Now Playing Artwork Title Artist", "song name cover thumb app " + String(root.data.title || "") + " " + String(root.data.artist || ""))
       || filterMatch("Seek progress bar scrubber position duration time", "timeline")
       || filterMatch("Play pause next previous controls volume slider sound audio", "transport mute")
       || filterMatch("Switch to real desktop app", "focus")
       || filterMatch("Like favorite track", "thumb"))

  readonly property bool branchQueueMatches: treeFilterText === ""
    ? (treeCategoryFilter === "all" || treeCategoryFilter === "player")
    : (filterMatch("Up Next Queue", "upcoming tracks playlist")
       || (root.queueDisplay && root.queueDisplay.some(function(item) {
            return filterMatch(item.title, item.artist)
          })))

  readonly property bool branchSearchMatches: root.ytSearchLoading
    || (root.ytSearchResults && root.ytSearchResults.length > 0)
    || root.ytSearchError !== ""

  readonly property bool branchLyricsMatches: treeFilterText === ""
    ? (treeCategoryFilter === "all" || treeCategoryFilter === "lyrics")
    : (filterMatch("Synchronized Lyrics", "lrc karaoke words sing")
       || (root.lyricsLines && root.lyricsLines.some(function(line) {
            return filterMatch(line.text, "")
          })))

  readonly property bool branchBarMatches: filterMatch("Cosmetic Changes Visual Appearance", "cover shape artwork notifications bar display")
    || filterMatch("Show album cover", "artwork album image thumbnail bar")
    || filterMatch("Cover shape", "square rounded circle")
    || filterMatch("Track change notifications", "desktop popup toast change notifications")

  readonly property bool branchPlaybackMatches: filterMatch("Playback Changes Controls Engine Audio", "audio quality auto resume bitrate startup video stream music")
    || filterMatch("Audio quality", "best available high bitrate economy data saver")
    || filterMatch("Auto-resume on startup", "playback session start resume")
    || filterMatch("Video playback", "enable video music video stream watch visual")

  readonly property bool branchAppMatches: filterMatch("YouTube Music Desktop App Account", "login cache reset logout browser helper")
    || filterMatch("Switch to Real Desktop App", "focus open real window special music")
    || filterMatch("Web Login Browser Helper", "browser helper google sign in auth")
    || filterMatch("Clear Lyrics & Data Cache", "clear cache lyrics lrc data reset purge")
    || filterMatch("Account Connection Status", "connection status online mpris")
    || filterMatch("Log out / Reset Session", "logout log out disconnect reset token")

  readonly property bool branchShortcutsMatches: filterMatch("Hyprland Shortcuts Hotkeys Keybinds", "super m special music window class media keys")
    || filterMatch("App Dropdown Toggle", "super m keybind shortcut")
    || filterMatch("Special Workspace", "special:music hyprland")
    || filterMatch("Window Class", "com.github.th-ch.youtube-music electron app")
    || filterMatch("MPRIS Media Keys", "XF86AudioPlay next prev stop")

  readonly property bool branchSettingsMatches: treeFilterText === ""
    ? (treeCategoryFilter === "all" || treeCategoryFilter === "settings")
    : (branchPlaybackMatches || branchBarMatches || branchAppMatches || branchShortcutsMatches)

  function expandAllTree() {
    treeNowPlayingOpen = true
    treeQueueOpen = true
    treeSearchOpen = true
    treeLyricsOpen = true
    treeSettingsOpen = true
    treePlaybackOpen = true
    treeBarOpen = true
    treeAppOpen = true
    treeShortcutsOpen = true
  }
  function collapseAllTree() {
    treeNowPlayingOpen = false
    treeQueueOpen = false
    treeSearchOpen = false
    treeLyricsOpen = false
    treeSettingsOpen = false
    treePlaybackOpen = false
    treeBarOpen = false
    treeAppOpen = false
    treeShortcutsOpen = false
  }

  function showToast(msg) {
    ytToastMessage = msg
    toastTimer.restart()
  }
  function executeYtSearch(query) {
    if (!query || query.trim() === "") return
    ytSearchLoading = true
    ytSearchError = ""
    ytSearchQuery = query.trim()
    treeSearchOpen = true
    ytSearchProcess.command = [cli, "search", ytSearchQuery]
    ytSearchProcess.running = true
  }
  property var data: ({ authenticated: true, playlists: [], searchResults: [] })
  property var catalogDisplay: ({ view: "search", revision: 0,
    search: { fieldText: "", query: "", filter: "all", loading: false,
      loadingMore: false, error: "", sections: {
        tracks: { items: [], total: 0, hasMore: false },
        artists: { items: [], total: 0, hasMore: false },
        albums: { items: [], total: 0, hasMore: false },
        playlists: { items: [], total: 0, hasMore: false } } },
    suggestions: { query: "", generation: 0, loading: false, items: [], error: "" },
    entity: {} })
  property bool catalogInitialized: false
  property int catalogReturnPage: 2
  property real catalogSearchContentY: 0
  property var libraryHubDisplay: ({ view: "home", section: "", loading: false,
    error: "", warning: "", items: [], revision: 0 })
  property var collectionDisplay: ({ busy: false, operation: "", error: "", message: "",
    playlistKind: "", playlistTitle: "", recommendations: [], revision: 0 })
  property bool collectionResumePending: false
  property var pendingSuggestionCommand: []
  property string lastError: ""
  property string dismissedError: ""
  property string errorSource: ""
  property string lastActionCommand: ""
  property var lastActionArgument: undefined
  property bool refreshing: false
  property bool hasLoadedStatus: false
  property int pendingVolume: -1
  property int sentVolume: -1
  property int pendingSeek: -1
  property int sentSeek: -1
  property bool seeking: false
  property int busySeconds: 0
  property double positionClockMs: Date.now()
  readonly property real playbackPosition: {
    var position = Number(data.position || 0)
    var observedAt = Number(data.positionObservedAt || 0)
    if (playing && data.stopped !== true && observedAt > 0) {
      var elapsed = Math.max(0, positionClockMs / 1000 - observedAt)
      position += Math.min(3, elapsed)
    }
    var duration = Number(data.duration || 0)
    return Math.max(0, duration > 0 ? Math.min(duration, position) : position)
  }
  readonly property real displayPosition: (seeking || seekProcess.running) && pendingSeek >= 0
    ? pendingSeek : playbackPosition
  readonly property bool authenticated: true
  readonly property bool playing: data.playing === true
  readonly property bool hasTrack: String(data.title || "") !== ""
  readonly property string currentTrackId: String(data.trackId || "")
  readonly property var lyricsLines: lyricsData.lines || []
  readonly property bool lyricsLoading: lyricsData.loading === true
  readonly property int lyricsCurrentIndex: currentLyricsLineIndex()
  readonly property bool trackInfoLoading: trackInfoData.loading === true
  readonly property var trackInfoRows: buildTrackInfoRows()
  readonly property bool currentTrackPaneOpen: lyricsOpen || trackInfoOpen
  readonly property color foreground: bar ? bar.foreground : Color.foreground
  readonly property color dim: Qt.darker(foreground, 1.5)
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family
  // Keep the queue model independent from frequently replaced status objects.
  // Rebinding ListView to an equivalent JS array resets its internal viewport.
  property var queueDisplay: []
  readonly property int activeQueueIndex: Number(data.queueIndex || 0) - 1
  readonly property var activeQueueRow: activeQueueIndex >= 0
      && activeQueueIndex < queueDisplay.length
    ? queueDisplay[activeQueueIndex] : null
  readonly property bool activeQueueTargetValid: activeQueueRow !== null
    && String(activeQueueRow.trackId || "") === currentTrackId
  readonly property var libraryDisplay: data.libraryTracks || []
  readonly property bool browsingLibrary: String(data.libraryBrowseName || "") !== ""
  readonly property bool browsingCollection: browsingLibrary
  readonly property var trackListDisplay: browsingLibrary ? libraryDisplay : queueDisplay
  readonly property var catalogRows: buildCatalogRows()
  readonly property var libraryRows: []
  readonly property string playbackMode: String(preference("playbackMode", "repeatQueue"))
  readonly property string playbackModeIcon: playbackMode === "shuffle" ? "󰒟"
    : (playbackMode === "repeatTrack" ? "󰑘" : (playbackMode === "repeatQueue" ? "󰑖" : "󰐕"))
  readonly property string playbackModeLabel: playbackMode === "shuffle" ? "Shuffle"
    : (playbackMode === "repeatTrack" ? "Repeat track"
    : (playbackMode === "repeatQueue" ? "Repeat queue" : "In order"))
  readonly property bool busy: data.connecting === true || data.restoring === true
    || data.loading === true || actionProcess.running || settingsProcess.running
    || (refreshing && !hasLoadedStatus)
  readonly property var networkInfo: data.network || ({})
  readonly property bool hasVisibleError: lastError !== "" && lastError !== dismissedError
  readonly property bool queueListLoading: data.loading === true
  readonly property bool searchListLoading: root.ytSearchLoading
  readonly property string errorTitle: errorSource === "status"
    ? "No connection to music player"
    : "YouTube Music error"
  readonly property string loadingMessage: {
    if (refreshing && !hasLoadedStatus) return "Checking player status…"
    if (data.connecting === true) return "Connecting to YouTube Music…"
    if (data.restoring === true) return "Restoring playback state…"
    if (settingsProcess.running) return "Saving settings…"
    if (actionProcess.running && lastActionCommand === "like") return "Updating like status…"
    if (actionProcess.running && lastActionCommand === "dislike") return "Updating dislike status…"
    if (actionProcess.running) return "Performing action…"
    return "Loading…"
  }
  readonly property string loaderTooltip: {
    var lines = ["Current: " + loadingMessage]
    if (busySeconds > 0) lines.push("Waiting: " + busySeconds + " s")
    return lines.join("\n")
  }
  property int previousQueueIndex: 0

  function preference(key, fallback) {
    var preferences = data.preferences || {}
    return preferences[key] === undefined ? fallback : preferences[key]
  }
  function checkNetwork() {}
  function setPreference(key, value) {
    if (settingsProcess.running) return
    var preferences = {}
    var current = data.preferences || {}
    for (var preferenceKey in current) preferences[preferenceKey] = current[preferenceKey]
    preferences[key] = value
    var copy = {}
    for (var dataKey in data) copy[dataKey] = data[dataKey]
    copy.preferences = preferences
    data = copy
    settingsProcess.command = [cli, "setting", key, String(value)]
    settingsProcess.running = true
  }
  function setCoverExpanded(value) {
    var next = value === true && authenticated && hasTrack && !settingsOpen
    if (coverExpanded === next) return
    if (next) {
      playerActionsOpen = false
      coverStablePanelHeight = panel.contentHeight
    }
    coverTransitioning = true
    coverTransitionTimer.restart()
    coverExpanded = next
    if (next) {
      lyricsOpen = false
      trackInfoOpen = false
      page = 0
      
      stationSearchField.focus = false
      panelScroll.contentY = 0
      keyCatcher.forceActiveFocus()
    }
  }
  function openSettings() {
    playerActionsOpen = false
    setCoverExpanded(false)
    treeSettingsOpen = true
    treePlaybackOpen = true
    treeBarOpen = true
    treeAppOpen = true
    treeShortcutsOpen = true
    treeCategoryFilter = "settings"
    settingsOpen = false
    setLyricsOpen(false)
    Qt.callLater(function() { persistentSearchInput.forceActiveFocus() })
  }
  function closeSettings() {
    settingsOpen = false
    confirmLogout = false
    treeCategoryFilter = "all"
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }
  function openCollectionTrack() {}
  function openPlayerActions() {}
  function closePlayerActions() {}
  function openCurrentTrackCollection() {}
  function runPlayerMenuAction(command) {
    closePlayerActions(false)
    if (command === "settings") openSettings()
    else action(command)
  }
  function selectCurrentTrackPane(index) {
    if (index === 1) setLyricsOpen(true)
    else if (index === 2) setTrackInfoOpen(true)
    else {
      setLyricsOpen(false)
      setTrackInfoOpen(false)
    }
  }
  function formatTime(value) {
    var seconds = Math.max(0, Math.round(Number(value || 0)))
    return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0")
  }
  function emptyLyrics(trackId, loading) {
    return { trackId: String(trackId || ""), loading: loading === true,
      available: false, synced: false, format: "", writers: [], lines: [], error: "" }
  }
  function currentLyricsLineIndex() {
    if (!lyricsData.synced || String(lyricsData.trackId || "") !== currentTrackId) return -1
    var current = -1
    for (var i = 0; i < lyricsLines.length; i++) {
      var timestamp = Number(lyricsLines[i].time)
      if (timestamp < 0) continue
      if (timestamp <= displayPosition + .05) current = i
      else break
    }
    return current
  }
  function setLyricsOpen(value) {
    var next = value === true && hasTrack
    if (lyricsOpen === next) return
    lyricsOpen = next
    lyricsAutoScroll = true
    if (!next) return
    trackInfoOpen = false
    if (String(lyricsData.trackId || "") !== currentTrackId)
      lyricsData = emptyLyrics(currentTrackId, true)
    refreshLyrics(false)
    lyricsScrollTimer.restart()
  }
  function refreshLyrics(force) {
    if (!lyricsOpen || !hasTrack || lyricsProcess.running) return
    lyricsProcess.command = [cli, force === true ? "lyrics_refresh" : "lyrics"]
    lyricsProcess.running = true
  }
  function applyLyrics(text) {
    try {
      var parsed = JSON.parse(String(text || "{}"))
      if (String(parsed.trackId || "") !== currentTrackId) {
        lyricsData = emptyLyrics(currentTrackId, true)
        lyricsPollTimer.restart()
        return
      }
      lyricsData = parsed
      if (parsed.loading === true) lyricsPollTimer.restart()
      else lyricsScrollTimer.restart()
    } catch (e) {
      var failed = emptyLyrics(currentTrackId, false)
      failed.error = "Music service returned invalid lyrics"
      lyricsData = failed
    }
  }
  function scrollToCurrentLyric() {
    if (!lyricsOpen || !lyricsAutoScroll || !lyricsData.synced
        || lyricsCurrentIndex < 0 || lyricsCurrentIndex >= lyricsList.count) return
    lyricsList.positionViewAtIndex(lyricsCurrentIndex, ListView.Center)
  }
  function seekToLyric(value) {
    if (!lyricsData.synced || Number(value) < 0) return
    pendingSeek = Math.max(0, Math.min(Number(data.duration || value), Math.round(Number(value))))
    lyricsAutoScroll = true
    commitSeek()
  }
  function emptyTrackInfo(trackId, loading) {
    return { trackId: String(trackId || ""), loading: loading === true,
      available: false, credits: [], error: "" }
  }
  function buildTrackInfoRows() {
    var rows = []
    function add(label, value) {
      var text = String(value === undefined || value === null ? "" : value).trim()
      if (text !== "") rows.push({ kind: "detail", label: label, value: text })
    }
    var albumTitle = String(trackInfoData.album || "").trim()
    if (albumTitle !== "") rows.push({ kind: "detail", label: "Album",
      value: albumTitle, entityType: "album", entityId: String(trackInfoData.albumId || "") })
    add("Release date", trackInfoData.releaseDate || trackInfoData.year)
    add("Genre", trackInfoData.genre)
    add("Label", (trackInfoData.labels || []).join(", "))
    var trackNumber = Number(trackInfoData.trackNumber || 0)
    var discNumber = Number(trackInfoData.discNumber || 0)
    if (trackNumber > 0)
      add("Track number", String(trackNumber) + (discNumber > 1 ? " · disc " + discNumber : ""))
    if (Number(trackInfoData.duration || 0) > 0)
      add("Duration", formatTime(trackInfoData.duration))
    add("Version", trackInfoData.version)
    if (trackInfoData.explicit === true) add("Content", "Explicit lyrics")
    add("Other titles", (trackInfoData.aliases || []).join(", "))
    if (String(trackInfoData.description || "").trim() !== "")
      rows.push({ kind: "detail", label: "Description",
        value: String(trackInfoData.description).trim() })
    var credits = trackInfoData.credits || []
    if (credits.length > 0) rows.push({ kind: "section", label: "CREDITS", value: "" })
    for (var i = 0; i < credits.length; i++) {
      var credit = credits[i] || {}
      add(String(credit.title || "Contributor"), credit.value)
    }
    return rows
  }
  function setTrackInfoOpen(value) {
    var next = value === true && hasTrack
    if (trackInfoOpen === next) return
    trackInfoOpen = next
    if (!next) return
    lyricsOpen = false
    if (String(trackInfoData.trackId || "") !== currentTrackId)
      trackInfoData = emptyTrackInfo(currentTrackId, true)
    refreshTrackInfo(false)
  }
  function refreshTrackInfo(force) {}
  function applyTrackInfo(text) {}
  function refresh() {
    if (statusProcess.running) return
    refreshing = true; statusProcess.command = [cli, "details"]; statusProcess.running = true
  }
  function maybeLoadMoreLibrary() {
    if (!root.browsingLibrary || root.data.libraryHasMore !== true
        || root.data.libraryLoadingMore === true || actionProcess.running) return
    if (queueList.contentY + queueList.height >= queueList.contentHeight - Style.space(50))
      root.action("load_more_library")
  }
  function normalizeShortcutKey(value) {
    return String(value || "").toLowerCase()
  }
  function runPlayerShortcut(value) {
    var t = normalizeShortcutKey(value)
    if (!hasTrack) return false
    if (t === " ") action("pause")
    else if (t === "l") action("like")
    else if (t === "d") action("dislike")
    else if (t === "n") action("next")
    else if (t === "p") action("previous")
    else if (t === "f") setCoverExpanded(!coverExpanded)
    else return false
    return true
  }
  function prepareCatalogNavigation(returnPage) {
    if (Number(returnPage) === 1) catalogReturnPage = 1
    else if (String(catalogDisplay.view || "search") === "search") catalogReturnPage = 2
    selectPage(2)
  }
  function openCatalogArtist(artistId, returnPage) {}
  function openCatalogAlbum(albumId, returnPage) {}
  function openCatalogPlaylist(row, returnPage) {}
  function startSuggestionRequest() {}
  function requestSuggestions(query, generation) {}
  function buildCatalogRows() {
    var rows = []
    var snapshot = catalogDisplay || {}
    var view = String(snapshot.view || "search")
    var search = snapshot.search || {}
    var sections = search.sections || {}
    var labels = { tracks: "TRACKS", artists: "ARTISTS",
      albums: "ALBUMS", playlists: "PLAYLISTS" }
    if (view === "search") {
      if (String(search.query || "") === "" && search.loading !== true) {
        rows.push({ kind: "empty", title: "Enter search query" })
        return rows
      }
      var names = ["tracks", "artists", "albums", "playlists"]
      var selected = String(search.filter || "all")
      for (var i = 0; i < names.length; i++) {
        var name = names[i]
        if (selected !== "all" && selected + "s" !== name) continue
        var section = sections[name] || { items: [], total: 0, hasMore: false }
        rows.push({ kind: "section", title: labels[name], count: Number(section.total || 0) })
        var items = section.items || []
        for (var j = 0; j < items.length; j++)
          rows.push({ kind: name.slice(0, -1), value: items[j], source: "search" })
        if (items.length === 0 && search.loading !== true)
          rows.push({ kind: "empty", title: "No results found" })
      }
      if (String(search.error || "") !== "") {
        rows.push({ kind: "error", title: search.error })
        rows.push({ kind: "retrySearch", title: "Retry search" })
      }
      var hasMore = false
      for (var n = 0; n < names.length; n++)
        if ((sections[names[n]] || {}).hasMore === true) hasMore = true
      if (hasMore || search.loadingMore === true)
        rows.push({ kind: "loadSearch", title: search.loadingMore ? "Loading…" : "Load more" })
      return rows
    }
    var entity = snapshot.entity || {}
    rows.push({ kind: "entityHeader", value: entity })
    if (String(entity.description || "") !== "")
      rows.push({ kind: "description", title: entity.description })
    if (String(entity.error || "") !== "") {
      rows.push({ kind: "error", title: entity.error })
      rows.push({ kind: "retryEntity", title: "Retry" })
    }
    if (String(entity.warning || "") !== "") rows.push({ kind: "warning", title: entity.warning })
    var tracks = entity.tracks || []
    if (tracks.length > 0) rows.push({ kind: "section", title: view === "artist" ? "POPULAR TRACKS" : "TRACKS", count: tracks.length })
    for (var k = 0; k < tracks.length; k++)
      rows.push({ kind: "track", value: tracks[k], source: "entity" })
    if ((view === "album" || view === "playlist") && (entity.hasMore === true || entity.loadingMore === true))
      rows.push({ kind: "loadEntity", title: entity.loadingMore ? "Loading…" : "Load more tracks" })
    if (view === "artist") {
      var releaseSections = [{ key: "albums", title: "ALBUMS" }, { key: "singles", title: "SINGLES" }]
      for (var r = 0; r < releaseSections.length; r++) {
        var releaseSection = releaseSections[r]
        var releases = entity[releaseSection.key] || []
        rows.push({ kind: "section", title: releaseSection.title, count: releases.length })
        for (var a = 0; a < releases.length; a++) rows.push({ kind: "album", value: releases[a] })
        if ((entity.releaseErrors || {})[releaseSection.key])
          rows.push({ kind: "error", title: entity.releaseErrors[releaseSection.key] })
        if ((entity.releaseHasMore || {})[releaseSection.key] === true
            || (entity.releaseLoading || {})[releaseSection.key] === true)
          rows.push({ kind: "loadRelease", section: releaseSection.key,
            title: (entity.releaseLoading || {})[releaseSection.key] ? "Loading…" : "Load more" })
      }
      var similar = entity.similar || []
      if (similar.length > 0)
        rows.push({ kind: "section", title: "SIMILAR ARTISTS", count: similar.length })
      for (var s = 0; s < similar.length; s++)
        rows.push({ kind: "artist", value: similar[s] })
    }
    return rows
  }
  function action(command, argument) {
    if (actionProcess.running) return false
    lastActionCommand = command
    lastActionArgument = argument
    dismissedError = ""
    errorSource = ""
    var loadingKinds = { "artist": "artist", "likes": "likes", "playlist": "playlist",
      "browse_personal": "personal", "wave": "wave", "track_radio": "radio",
      "play_station": "station", "search": "search" }
    var args = [cli, command]
    if (Array.isArray(argument)) {
      for (var i = 0; i < argument.length; i++) args.push(String(argument[i]))
    } else if (argument !== undefined && argument !== null) args.push(String(argument))
    actionProcess.command = args; actionProcess.running = true
    return true
  }
  function retryLastOperation() {
    dismissedError = ""
    lastError = ""
    if (errorSource === "status" || lastActionCommand === "") refresh()
    else action(lastActionCommand, lastActionArgument)
  }
  function queueVolume(value) {
    var next = Math.max(0, Math.min(100, Math.round(Number(value))))
    pendingVolume = next
    var copy = {}
    for (var key in data) copy[key] = data[key]
    copy.volume = next
    copy.muted = false
    data = copy
    volumeDebounce.restart()
  }
  function volumeFromPointer(mouse, area) {
    queueVolume(mouse.x / Math.max(1, area.width) * 100)
  }
  function previewSeek(mouse, area) {
    var ratio = Math.max(0, Math.min(1, mouse.x / Math.max(1, area.width)))
    pendingSeek = Math.round(ratio * Number(data.duration || 0))
  }
  function commitSeek() {
    seeking = false
    if (pendingSeek < 0 || Number(data.duration || 0) <= 0) return
    seekCommitTimer.restart()
  }
  function applyStatus(text) {
    try {
      var parsed = JSON.parse(String(text || "{}"))
      var queueChanged = Number(parsed.queueIndex || 0) !== previousQueueIndex
      var previousContentY = queueList ? queueList.contentY : 0
      if (Number(parsed.queueRevision || 0) === Number(data.queueRevision || 0)) {
        parsed.queueTracks = queueDisplay
      } else {
        queueDisplay = parsed.queueTracks || []
      }
      if (pendingVolume >= 0 && (actionsVolumeDrag.pressed
          || volumeProcess.running || volumeDebounce.running)) {
        parsed.volume = pendingVolume
        parsed.muted = false
      }
      data = parsed
      positionClockMs = Date.now()
      hasLoadedStatus = true
      var nextError = String(parsed.error || "")
      if (nextError !== lastError) dismissedError = ""
      lastError = nextError
      errorSource = lastError === "" ? "" : "backend"
      previousQueueIndex = Number(parsed.queueIndex || 0)
      if (queueChanged && page === 0) queueScrollTimer.restart()
      if (browseChanged && String(parsed.libraryBrowseName || "") !== "")
        Qt.callLater(function() { if (queueList) queueList.contentY = 0 })
      else if (libraryExpanded)
        Qt.callLater(function() {
          if (queueList) queueList.contentY = Math.min(previousContentY,
            Math.max(0, queueList.contentHeight - queueList.height))
        })
    } catch (e) {
      console.warn("YouTube Music status update failed:", String(e))
      errorSource = "status"
      lastError = "Music service returned invalid response"
    }
  }
  function scrollToCurrentTrack() {
    if (page !== 0 || browsingCollection || !queueList) return
    var index = Number(data.queueIndex || 0) - 1
    if (index < 0 || index >= queueList.count) return

    var item = queueList.itemAtIndex(index)
    var rowHeight = Style.space(50)
    var itemTop = item ? item.y : queueList.originY + index * rowHeight
    var itemBottom = itemTop + (item ? item.height : rowHeight)
    var viewportTop = queueList.contentY
    var viewportBottom = viewportTop + queueList.height
    var tolerance = 1
    if (itemTop >= viewportTop - tolerance && itemBottom <= viewportBottom + tolerance) return

    var targetY = itemTop < viewportTop ? itemTop : itemBottom - queueList.height
    var minimumY = queueList.originY
    var maximumY = Math.max(minimumY, minimumY + queueList.contentHeight - queueList.height)
    queueList.contentY = Math.max(minimumY, Math.min(targetY, maximumY))
  }
  function selectPage(index) {
    playerActionsOpen = false
    setCoverExpanded(false)
    settingsOpen = false
    confirmLogout = false
    page = Math.max(0, Math.min(2, index))
    if (page !== 0) {
      setLyricsOpen(false)
      setTrackInfoOpen(false)
    }
    if (page === 0) queueScrollTimer.restart()
    if (page === 2) {
      Qt.callLater(function() {
        if (root.page !== 2 || root.settingsOpen) return
        panelScroll.contentY = 0
        
      })
    } else {
      // A hidden TextField keeps active focus unless it is transferred
      // explicitly, which would make it consume shortcuts from other pages.
      
      stationSearchField.focus = false
      keyCatcher.forceActiveFocus()
    }
  }

  onBusyChanged: if (busy) busySeconds = 0
  onHasTrackChanged: if (!hasTrack) {
    playerActionsOpen = false
    setCoverExpanded(false)
    setLyricsOpen(false)
    setTrackInfoOpen(false)
  }
  onCurrentTrackIdChanged: {
    if (lyricsOpen) {
      lyricsData = emptyLyrics(currentTrackId, true)
      lyricsAutoScroll = true
      lyricsPollTimer.restart()
    }
    if (trackInfoOpen) {
      trackInfoData = emptyTrackInfo(currentTrackId, true)
      trackInfoPollTimer.restart()
    }
  }
  onLyricsCurrentIndexChanged: if (lyricsAutoScroll) lyricsScrollTimer.restart()

  onOpenedChanged: {
    if (opened) {
      positionClockMs = Date.now()
      refresh()
      Qt.callLater(function() { keyCatcher.forceActiveFocus() })
      queueScrollTimer.restart()
    } else {
      settingsOpen = false
      confirmLogout = false
    }
  }

  Timer {
    id: toastTimer
    interval: 3000
    repeat: false
    onTriggered: root.ytToastMessage = ""
  }

  Process {
    id: ytSearchProcess
    command: []
    stdout: StdioCollector { id: ytSearchOut; waitForEnd: true }
    stderr: StdioCollector { id: ytSearchErr; waitForEnd: true }
    onExited: function(exitCode) {
      root.ytSearchLoading = false
      if (exitCode === 0) {
        try {
          root.ytSearchResults = JSON.parse(ytSearchOut.text)
          root.ytSearchError = ""
        } catch (e) {
          root.ytSearchResults = []
          root.ytSearchError = "Failed to parse search results"
        }
      } else {
        root.ytSearchResults = []
        root.ytSearchError = String(ytSearchErr.text || "Search failed")
      }
    }
  }

  Process {
    id: statusProcess; command: []
    stdout: StdioCollector { id: statusOut; waitForEnd: true }
    stderr: StdioCollector { id: statusErr; waitForEnd: true }
    onExited: function(exitCode) {
      root.refreshing = false
      if (exitCode === 0) root.applyStatus(statusOut.text)
      else {
        root.errorSource = "status"
        root.lastError = String(statusErr.text || "YouTube Music is unavailable")
      }
    }
  }
  Process {
    id: lyricsProcess; command: []
    stdout: StdioCollector { id: lyricsOut; waitForEnd: true }
    stderr: StdioCollector { id: lyricsErr; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode === 0) root.applyLyrics(lyricsOut.text)
      else {
        var failed = root.emptyLyrics(root.currentTrackId, false)
        failed.error = String(lyricsErr.text || "Failed to load lyrics")
        root.lyricsData = failed
      }
    }
  }
  Process {
    id: actionProcess; command: []
    stdout: StdioCollector { id: actionOut; waitForEnd: true }
    stderr: StdioCollector { id: actionErr; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.errorSource = "action"
        root.lastError = String(actionErr.text || actionOut.text || "Failed to perform action")
      }
      settleTimer.restart()
    }
  }
  Process {
    id: settingsProcess
    command: []
    stdout: StdioCollector { id: settingsOut; waitForEnd: true }
    stderr: StdioCollector { id: settingsErr; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.errorSource = "action"
        root.lastError = String(settingsErr.text || settingsOut.text || "Failed to save setting")
      }
      settleTimer.restart()
    }
  }
  Process {
    id: volumeProcess
    command: []
    onExited: {
      if (root.pendingVolume !== root.sentVolume) volumeDebounce.restart()
      else settleTimer.restart()
    }
  }
  Process {
    id: seekProcess
    command: []
    onExited: {
      if (root.pendingSeek !== root.sentSeek) seekCommitTimer.restart()
      else {
        root.pendingSeek = -1
        settleTimer.restart()
      }
    }
  }
  Timer {
    id: volumeDebounce
    interval: 45
    repeat: false
    onTriggered: {
      if (volumeProcess.running || root.pendingVolume < 0) return
      root.sentVolume = root.pendingVolume
      volumeProcess.command = [root.cli, "volume", String(root.sentVolume)]
      volumeProcess.running = true
    }
  }
  Timer {
    id: seekCommitTimer
    interval: 0
    repeat: false
    onTriggered: {
      if (seekProcess.running || root.pendingSeek < 0) return
      root.sentSeek = root.pendingSeek
      seekProcess.command = [root.cli, "seek", String(root.sentSeek)]
      seekProcess.running = true
    }
  }
  Timer {
    interval: 3500
    running: root.opened
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }
  Timer {
    interval: 500
    running: root.opened && root.playing
    repeat: true
    onTriggered: root.positionClockMs = Date.now()
  }
  Timer { id: settleTimer; interval: 350; repeat: false; onTriggered: root.refresh() }
  Timer { id: queueScrollTimer; interval: 120; repeat: false; onTriggered: root.scrollToCurrentTrack() }
  Timer { id: lyricsPollTimer; interval: 500; repeat: false; onTriggered: root.refreshLyrics(false) }
  Timer { id: lyricsScrollTimer; interval: 100; repeat: false; onTriggered: root.scrollToCurrentLyric() }
  Timer {
    id: lyricsResumeScrollTimer
    interval: 3500
    repeat: false
    onTriggered: {
      root.lyricsAutoScroll = true
      root.scrollToCurrentLyric()
    }
  }
  Timer {
    id: coverTransitionTimer
    interval: root.coverTransitionDuration + 40
    repeat: false
    onTriggered: root.coverTransitioning = false
  }
  Timer {
    id: busyDurationTimer
    interval: 1000
    repeat: true
    running: root.busy
    onTriggered: root.busySeconds += 1
  }
  Timer {
    id: apiProbeDelay
    interval: 1800
    repeat: false
    running: root.busy
    onTriggered: root.checkNetwork()
  }
  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem || root.hostWidget
    owner: root.hostWidget || root
    bar: root.bar
    open: root.opened
    screen: (panel.anchorItem && panel.anchorItem.QsWindow && panel.anchorItem.QsWindow.window)
      ? panel.anchorItem.QsWindow.window.screen
      : (root.bar && root.bar.screen ? root.bar.screen : Quickshell.screens[0])
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(430))
    contentHeight: (root.coverExpanded || root.coverTransitioning)
        && root.coverStablePanelHeight > 0
      ? root.coverStablePanelHeight
      : panel.fittedContentHeight(Math.max(Style.space(480), content.implicitHeight), Style.space(620))

    // PanelKeyCatcher reserves h/j/k/l for directional navigation before
    // onTextKey runs. Give player shortcuts the first chance, especially L.
    Item {
    Item {
      id: shortcutInterceptor
      Keys.onPressed: function(event) {
        if (event.modifiers & ~Qt.KeypadModifier) return
        if (persistentSearchInput.activeFocus || !root.hasTrack) return
        var t = event.text ? String(event.text).toLowerCase() : ""
        if (!t && event.key >= Qt.Key_A && event.key <= Qt.Key_Z)
          t = String.fromCharCode(event.key).toLowerCase()
        if (root.runPlayerShortcut(t)) event.accepted = true
      }
    }

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      transform: Translate {
        y: panel.open ? 0 : Style.space(26)
        Behavior on y {
          NumberAnimation {
            duration: 200
            easing.type: Easing.OutCubic
          }
        }
      }
      Keys.forwardTo: [shortcutInterceptor]
      blocked: persistentSearchInput.activeFocus
      onCloseRequested: {
        if (persistentSearchInput.text !== "") {
          persistentSearchInput.text = ""
          root.treeFilterText = ""
        } else {
          root.close()
        }
      }
      onTextKey: function(t) {
        if (persistentSearchInput.activeFocus) return
        var shortcut = root.normalizeShortcutKey(t)
        if (shortcut === "/" || shortcut === "s") {
          persistentSearchInput.forceActiveFocus()
        } else {
          root.runPlayerShortcut(shortcut)
        }
      }

      Flickable {
        id: panelScroll
        anchors.fill: parent
        contentWidth: width
        contentHeight: content.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        ScrollBar.vertical: ScrollBar {
          policy: ScrollBar.AsNeeded
          bottomPadding: Style.space(4)
        }

        Column {
          id: content
          property real stableGutter: Style.space(14)
          x: stableGutter / 2
          width: panelScroll.width - stableGutter
          spacing: Style.space(10)

          Item {
            id: uiModeToggleBar
            visible: true
            width: parent.width
            height: Style.space(32)

            Row {
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              spacing: Style.space(6)
              Text {
                textFormat: Text.PlainText
                text: "󰗃"
                color: "#FF0000"
                font.family: root.fontFamily
                font.pixelSize: 20
                anchors.verticalCenter: parent.verticalCenter
              }
              Text {
                textFormat: Text.PlainText
                text: "YouTube Music"
                color: root.foreground
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
                font.bold: true
                anchors.verticalCenter: parent.verticalCenter
              }
            }

            Row {
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              spacing: Style.space(6)

              BorderSurface {
                height: Style.space(26); width: appBtnText.implicitWidth + Style.space(16)
                radius: height / 2
                color: appBtnMouse.containsMouse ? Qt.rgba(1, 0, 0, 0.25) : Qt.rgba(1, 0, 0, 0.12)
                borderSpec: Border.controlSpec("normal", "#FF0000", "#FF0000")
                Text {
                  id: appBtnText
                  anchors.centerIn: parent
                  textFormat: Text.PlainText
                  text: "󰗃 Switch to App"
                  color: "#FF4444"
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                  font.bold: true
                }
                MouseArea {
                  id: appBtnMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.action("switch_to_app")
                }
              }

              BorderSurface {
                height: Style.space(26); width: expandTreeText.implicitWidth + Style.space(12)
                radius: height / 2
                color: expandTreeMouse.containsMouse ? Style.hoverFillFor(root.foreground, Color.accent) : "transparent"
                borderSpec: Border.controlSpec("normal", root.dim, Color.accent)
                Text {
                  id: expandTreeText
                  anchors.centerIn: parent
                  textFormat: Text.PlainText
                  text: "󰅀 All"
                  color: root.foreground
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption - 1
                }
                MouseArea {
                  id: expandTreeMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.expandAllTree()
                }
              }

              BorderSurface {
                height: Style.space(26); width: collapseTreeText.implicitWidth + Style.space(12)
                radius: height / 2
                color: collapseTreeMouse.containsMouse ? Style.hoverFillFor(root.foreground, Color.accent) : "transparent"
                borderSpec: Border.controlSpec("normal", root.dim, Color.accent)
                Text {
                  id: collapseTreeText
                  anchors.centerIn: parent
                  textFormat: Text.PlainText
                  text: "󰅃 All"
                  color: root.dim
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption - 1
                }
                MouseArea {
                  id: collapseTreeMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.collapseAllTree()
                }
              }

              BorderSurface {
                height: Style.space(26); width: loginText.implicitWidth + Style.space(12)
                radius: height / 2
                color: loginMouse.containsMouse ? Style.hoverFillFor(root.foreground, Color.accent) : "transparent"
                borderSpec: Border.controlSpec("normal", root.dim, Color.accent)
                Text {
                  id: loginText
                  anchors.centerIn: parent
                  textFormat: Text.PlainText
                  text: "󰍹"
                  color: root.dim
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                }
                MouseArea {
                  id: loginMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.action("web_login")
                }
              }
            }
          }

          // Persistent Search Bar (Always visible at top of extension)
          BorderSurface {
            id: persistentSearchBox
            visible: true
            width: parent.width
            height: Style.space(38)
            radius: Style.cornerRadius
            color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.06)
            borderSpec: persistentSearchInput.activeFocus
              ? Border.controlSpec("focus", "#FF0000", "#FF0000")
              : Border.controlSpec("normal", root.dim, Color.accent)

            Row {
              anchors.fill: parent
              anchors.leftMargin: Style.space(10)
              anchors.rightMargin: Style.space(8)
              spacing: Style.space(8)

              Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                text: "󰍉"
                color: persistentSearchInput.activeFocus ? "#FF0000" : root.dim
                font.family: root.fontFamily
                font.pixelSize: 18
              }

              TextField {
                id: persistentSearchInput
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - Style.space(78)
                placeholderText: "Search options, settings, or songs..."
                placeholderTextColor: root.dim
                color: root.foreground
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                background: null
                selectByMouse: true
                onTextChanged: {
                  root.treeFilterText = text.trim()
                  if (root.treeFilterText !== "") {
                    root.treeNowPlayingOpen = root.branchNowPlayingMatches
                    root.treeQueueOpen = root.branchQueueMatches
                    root.treeLyricsOpen = root.branchLyricsMatches
                    root.treeSettingsOpen = root.branchSettingsMatches
                    root.treePlaybackOpen = root.branchPlaybackMatches
                    root.treeBarOpen = root.branchBarMatches
                    root.treeAppOpen = root.branchAppMatches
                  } else {
                    root.treeNowPlayingOpen = true
                    root.treeQueueOpen = false
                    root.treeLyricsOpen = false
                    root.treeSettingsOpen = false
                    root.treePlaybackOpen = false
                    root.treeBarOpen = false
                    root.treeAppOpen = false
                  }
                }
                Keys.onEscapePressed: {
                  if (persistentSearchInput.text !== "") {
                    persistentSearchInput.text = ""
                    root.treeFilterText = ""
                  } else {
                    root.close()
                  }
                }
                onAccepted: {
                  if (text.trim() !== "") {
                    root.executeYtSearch(text.trim())
                    root.treeSearchOpen = true
                  }
                }
              }

              Button {
                visible: persistentSearchInput.text !== ""
                anchors.verticalCenter: parent.verticalCenter
                width: Style.space(24); height: Style.space(24)
                horizontalPadding: 0; verticalPadding: 0
                iconText: "󰅖"; iconSize: Style.font.caption
                foreground: root.dim
                tooltipText: "Clear filter (Esc)"
                onClicked: {
                  persistentSearchInput.text = ""
                  root.treeFilterText = ""
                  persistentSearchInput.forceActiveFocus()
                }
              }

              Button {
                anchors.verticalCenter: parent.verticalCenter
                width: Style.space(28); height: Style.space(26)
                horizontalPadding: 0; verticalPadding: 0
                iconText: "󰐊"; iconSize: Style.font.caption
                foreground: "#FF0000"
                tooltipText: "Search YouTube Music Online"
                enabled: !root.ytSearchLoading && persistentSearchInput.text.trim() !== ""
                onClicked: {
                  root.executeYtSearch(persistentSearchInput.text)
                  root.treeSearchOpen = true
                }
              }
            }
          }

          BorderSurface {
            visible: root.treeFilterText !== ""
            width: parent.width
            height: Style.space(32)
            radius: Style.cornerRadius / 2
            color: Qt.rgba(1, 0, 0, 0.12)
            borderSpec: Border.controlSpec("normal", "#FF0000", "#FF0000")

            Row {
              anchors.fill: parent
              anchors.leftMargin: Style.space(10); anchors.rightMargin: Style.space(8)
              spacing: Style.space(8)
              Text {
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText; text: "󰍉"; color: "#FF0000"; font.pixelSize: 14
              }
              Text {
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                width: parent.width - Style.space(80)
                text: "Filter: \"" + root.treeFilterText + "\" · Press Enter for YT Music"
                color: "#FFFFFF"; font.family: root.fontFamily; font.pixelSize: Style.font.caption; font.bold: true
                elide: Text.ElideRight
              }
              Button {
                anchors.verticalCenter: parent.verticalCenter
                width: Style.space(22); height: Style.space(22); radius: height / 2
                horizontalPadding: 0; verticalPadding: 0
                iconText: "󰅖"; iconSize: 11; foreground: "#FFFFFF"
                tooltipText: "Clear filter"
                onClicked: {
                  persistentSearchInput.text = ""
                  root.treeFilterText = ""
                }
              }
            }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                root.executeYtSearch(root.treeFilterText)
                root.treeSearchOpen = true
              }
            }
          }

          BorderSurface {
            id: errorCard
            visible: root.hasVisibleError
            width: parent.width
            height: visible ? errorContent.implicitHeight + Style.space(20) : 0
            radius: Style.cornerRadius
            color: Qt.rgba(Color.urgent.r, Color.urgent.g, Color.urgent.b, .08)
            borderSpec: Border.controlSpec("normal", Color.urgent, Color.urgent)

            Column {
              id: errorContent
              anchors.left: parent.left; anchors.right: parent.right
              anchors.margins: Style.space(10)
              anchors.verticalCenter: parent.verticalCenter
              spacing: Style.space(5)

              Row {
                width: parent.width
                spacing: Style.space(5)
                Text {
                  textFormat: Text.PlainText
                  width: parent.width - retryErrorButton.width - dismissErrorButton.width - Style.space(10)
                  anchors.verticalCenter: parent.verticalCenter
                  text: root.errorTitle
                  color: Color.urgent; font.family: root.fontFamily
                  font.pixelSize: Style.font.bodySmall; font.bold: true
                }
                Button {
                  id: retryErrorButton
                  iconText: "󰑐"; iconSize: Style.font.icon
                  horizontalPadding: Style.space(5); verticalPadding: Style.space(3)
                  tooltipText: "Retry"; foreground: Color.urgent
                  onClicked: root.retryLastOperation()
                }
                Button {
                  id: dismissErrorButton
                  iconText: "󰅖"; iconSize: Style.font.icon
                  horizontalPadding: Style.space(5); verticalPadding: Style.space(3)
                  tooltipText: "Hide"; foreground: root.dim
                  onClicked: root.dismissedError = root.lastError
                }
              }
              Text {
                textFormat: Text.PlainText
                width: parent.width
                text: root.lastError; wrapMode: Text.WordWrap
                color: root.foreground; font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }
            }
          }
            Column {
              id: treeViewRoot
            visible: true
              width: parent.width
              spacing: Style.space(8)

              // ----------------- Branch 1: Now Playing -----------------
              BorderSurface {
                visible: root.branchNowPlayingMatches
                width: parent.width; radius: Style.cornerRadius
                color: Style.normalFillFor(root.foreground, Color.accent)
                borderSpec: Border.controlSpec("normal", root.treeNowPlayingOpen ? "#FF0000" : root.foreground, Color.accent)

                Column {
                  width: parent.width; spacing: 0

                  Item {
                    width: parent.width; height: Style.space(40)
                    Row {
                      anchors.left: parent.left; anchors.leftMargin: Style.space(12); anchors.verticalCenter: parent.verticalCenter
                      spacing: Style.space(8)
                      Text {
                        textFormat: Text.PlainText; text: "├──"; color: "#FF0000"; font.family: "Monospace"; font.bold: true; font.pixelSize: 14
                      }
                      Text {
                        textFormat: Text.PlainText; text: root.treeNowPlayingOpen ? "󰝰" : "󰉋"
                        color: "#FF0000"; font.family: root.fontFamily; font.pixelSize: 16
                      }
                      Text {
                        textFormat: Text.PlainText; text: "Now Playing"
                        color: root.foreground; font.family: root.fontFamily; font.pixelSize: Style.font.bodySmall; font.bold: true
                      }
                      Text {
                        textFormat: Text.PlainText; visible: root.hasTrack
                        text: "· " + String(root.data.title || "") + (root.data.artist ? " - " + String(root.data.artist) : "")
                        color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.caption; elide: Text.ElideRight
                        width: Math.min(implicitWidth, parent.width - Style.space(160))
                      }
                    }
                    Text {
                      textFormat: Text.PlainText
                      anchors.right: parent.right; anchors.rightMargin: Style.space(12); anchors.verticalCenter: parent.verticalCenter
                      text: root.treeNowPlayingOpen ? "󰅃" : "󰅀"; color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.body
                    }
                    MouseArea {
                      anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                      onClicked: root.treeNowPlayingOpen = !root.treeNowPlayingOpen
                    }
                  }

                  Column {
                    visible: root.treeNowPlayingOpen
                    width: parent.width - Style.space(24); x: Style.space(16)
                    spacing: Style.space(10); bottomPadding: Style.space(12)

                    // Child 1: Artwork + Title + Artist + Like + Real App
                    Row {
                      visible: root.filterMatch("Now Playing Artwork Title Artist Like App", "song name cover thumb app " + String(root.data.title || "") + " " + String(root.data.artist || ""))
                      width: parent.width; spacing: Style.space(8)
                      Text {
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText; text: "│  ├──"; color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.35); font.family: "Monospace"; font.bold: true
                      }
                      BorderSurface {
                        width: Style.space(48); height: Style.space(48); radius: Style.cornerRadius / 2; clip: true
                        anchors.verticalCenter: parent.verticalCenter
                        color: Style.normalFillFor(root.foreground, Color.accent)
                        borderSpec: Border.controlSpec("normal", root.foreground, Color.accent)
                        Image {
                          anchors.fill: parent; source: root.data.artUrl || ""; fillMode: Image.PreserveAspectCrop; asynchronous: true
                          visible: source !== ""
                        }
                        Text {
                          anchors.centerIn: parent; visible: !root.data.artUrl; text: "󰝚"; color: root.foreground; font.pixelSize: 20
                        }
                      }
                      Column {
                        width: parent.width - Style.space(170); anchors.verticalCenter: parent.verticalCenter; spacing: 2
                        Text {
                          textFormat: Text.PlainText; width: parent.width
                          text: root.hasTrack ? String(root.data.title) : "No song playing"
                          color: root.foreground; font.family: root.fontFamily; font.pixelSize: Style.font.bodySmall; font.bold: true; elide: Text.ElideRight
                        }
                        Text {
                          textFormat: Text.PlainText; width: parent.width
                          text: root.hasTrack ? String(root.data.artist) : "YouTube Music"
                          color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.caption; elide: Text.ElideRight
                        }
                      }
                      Button {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Style.space(32); height: Style.space(32); radius: height / 2
                        horizontalPadding: 0; verticalPadding: 0
                        iconSize: 18; iconText: root.data.liked ? "󰋑" : "󰋕"
                        foreground: root.data.liked ? Color.accent : root.foreground
                        enabled: root.hasTrack
                        onClicked: root.action("like")
                      }
                      Button {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Style.space(32); height: Style.space(32); radius: height / 2
                        horizontalPadding: 0; verticalPadding: 0
                        iconSize: 16; iconText: "󰗃"
                        foreground: "#FF0000"; tooltipText: "Switch to Real App"
                        onClicked: root.action("switch_to_app")
                      }
                    }

                    // Child 2: Seek bar
                    Row {
                      visible: root.filterMatch("Seek progress bar scrubber position duration time", "timeline")
                      width: parent.width; spacing: Style.space(8)
                      Text {
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText; text: "│  ├──"; color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.35); font.family: "Monospace"; font.bold: true
                      }
                      Item {
                        width: parent.width - Style.space(36); height: Style.space(20)
                        anchors.verticalCenter: parent.verticalCenter
                        Rectangle {
                          id: treeProgressLine; anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                          height: Style.space(6); radius: height / 2
                          color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, .15)
                          Rectangle {
                            width: parent.width * Math.min(1, root.displayPosition / Math.max(1, Number(root.data.duration || 1)))
                            height: parent.height; radius: parent.radius; color: "#FF0000"
                          }
                          MouseArea {
                            id: treeSeekArea; anchors.fill: parent
                            anchors.topMargin: -Style.space(8); anchors.bottomMargin: -Style.space(8)
                            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                            preventStealing: true
                            onPressed: function(mouse) { root.seeking = true; root.previewSeek(mouse, treeSeekArea) }
                            onPositionChanged: function(mouse) { if (pressed) root.previewSeek(mouse, treeSeekArea) }
                            onReleased: function(mouse) { root.previewSeek(mouse, treeSeekArea); root.commitSeek() }
                            onCanceled: root.seeking = false
                          }
                        }
                      }
                    }

                    // Child 3: Controls + Volume
                    Row {
                      visible: root.filterMatch("Play pause next previous controls volume slider sound audio", "transport mute")
                      width: parent.width; spacing: Style.space(8)
                      Text {
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText; text: "│  └──"; color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.35); font.family: "Monospace"; font.bold: true
                      }
                      Row {
                        anchors.verticalCenter: parent.verticalCenter; spacing: Style.space(10)
                        Button {
                          width: Style.space(34); height: Style.space(32); iconSize: 18; iconText: "󰒮"
                          foreground: root.foreground; enabled: root.hasTrack; onClicked: root.action("previous")
                        }
                        Button {
                          width: Style.space(40); height: Style.space(36); radius: height / 2; iconSize: 22
                          foreground: "#FF0000"; bordered: true; enabled: root.hasTrack
                          onClicked: root.action("pause")
                          Text {
                            textFormat: Text.PlainText; z: 2; anchors.centerIn: parent
                            text: root.playing ? "󰏤" : "󰐊"; color: parent.foreground; font.family: root.fontFamily; font.pixelSize: parent.iconSize
                          }
                        }
                        Button {
                          width: Style.space(34); height: Style.space(32); iconSize: 18; iconText: "󰒭"
                          foreground: root.foreground; enabled: root.hasTrack; onClicked: root.action("next")
                        }
                      }
                      Item { width: Style.space(6); height: 1 }
                      Row {
                        anchors.verticalCenter: parent.verticalCenter; spacing: Style.space(6)
                        Text {
                          textFormat: Text.PlainText; anchors.verticalCenter: parent.verticalCenter
                          text: "󰕾"; color: root.dim; font.family: root.fontFamily; font.pixelSize: 16
                        }
                        Item {
                          width: Style.space(80); height: Style.space(20); anchors.verticalCenter: parent.verticalCenter
                          Rectangle {
                            id: treeVolLine; anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                            height: Style.space(4); radius: height / 2; color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, .2)
                            Rectangle {
                              width: parent.width * (Math.max(0, Math.min(100, Number(root.data.volume || 100))) / 100)
                              height: parent.height; radius: parent.radius; color: root.foreground
                            }
                            MouseArea {
                              anchors.fill: parent; anchors.margins: -Style.space(6)
                              cursorShape: Qt.PointingHandCursor
                              onPositionChanged: function(mouse) {
                                if (pressed) {
                                  var pct = Math.max(0, Math.min(1, mouse.x / treeVolLine.width))
                                  root.queueVolume(Math.round(pct * 100))
                                }
                              }
                              onClicked: function(mouse) {
                                var pct = Math.max(0, Math.min(1, mouse.x / treeVolLine.width))
                                root.queueVolume(Math.round(pct * 100))
                              }
                            }
                          }
                        }
                        Text {
                          textFormat: Text.PlainText; anchors.verticalCenter: parent.verticalCenter
                          text: String(root.data.volume || 100) + "%"
                          color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.caption
                        }
                      }
                    }
                  }
                }
              }

              // ----------------- Branch 2: Up Next / Queue -----------------
              BorderSurface {
                visible: root.branchQueueMatches
                width: parent.width; radius: Style.cornerRadius
                color: Style.normalFillFor(root.foreground, Color.accent)
                borderSpec: Border.controlSpec("normal", root.treeQueueOpen ? "#FF0000" : root.foreground, Color.accent)

                Column {
                  width: parent.width; spacing: 0

                  Item {
                    width: parent.width; height: Style.space(40)
                    Row {
                      anchors.left: parent.left; anchors.leftMargin: Style.space(12); anchors.verticalCenter: parent.verticalCenter
                      spacing: Style.space(8)
                      Text {
                        textFormat: Text.PlainText; text: "├──"; color: "#FF0000"; font.family: "Monospace"; font.bold: true; font.pixelSize: 14
                      }
                      Text {
                        textFormat: Text.PlainText; text: root.treeQueueOpen ? "󰝰" : "󰉋"
                        color: "#FF0000"; font.family: root.fontFamily; font.pixelSize: 16
                      }
                      Text {
                        textFormat: Text.PlainText; text: "Up Next & Queue"
                        color: root.foreground; font.family: root.fontFamily; font.pixelSize: Style.font.bodySmall; font.bold: true
                      }
                      Text {
                        textFormat: Text.PlainText
                        text: "(" + (root.queueDisplay ? root.queueDisplay.length : 0) + " tracks)"
                        color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.caption
                      }
                    }
                    Text {
                      textFormat: Text.PlainText
                      anchors.right: parent.right; anchors.rightMargin: Style.space(12); anchors.verticalCenter: parent.verticalCenter
                      text: root.treeQueueOpen ? "󰅃" : "󰅀"; color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.body
                    }
                    MouseArea {
                      anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                      onClicked: root.treeQueueOpen = !root.treeQueueOpen
                    }
                  }

                  Column {
                    visible: root.treeQueueOpen
                    width: parent.width - Style.space(24); x: Style.space(16)
                    spacing: Style.space(6); bottomPadding: Style.space(12)

                    Text {
                      textFormat: Text.PlainText
                      visible: !root.queueDisplay || root.queueDisplay.length === 0
                      text: "    └── Queue is empty (play a song or album to populate)"
                      color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.caption
                    }

                    Repeater {
                      model: (root.queueDisplay || []).filter(function(item) {
                        return root.filterMatch(item.title, item.artist)
                      })
                      Item {
                        width: parent.width; height: Style.space(32)
                        required property var modelData
                        required property int index
                        readonly property bool isCurrent: !root.browsingCollection
                          && Number(root.data.queueIndex || 0) - 1 === Number(modelData.index)

                        Row {
                          anchors.fill: parent; spacing: Style.space(8)
                          Text {
                            anchors.verticalCenter: parent.verticalCenter
                            textFormat: Text.PlainText
                            text: (index === (root.queueDisplay ? root.queueDisplay.length - 1 : 0)) ? "│  └── " : "│  ├── "
                            color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.35); font.family: "Monospace"; font.bold: true
                          }
                          Text {
                            anchors.verticalCenter: parent.verticalCenter; textFormat: Text.PlainText
                            text: isCurrent ? "󰐊" : String(index + 1)
                            color: isCurrent ? "#FF0000" : root.dim
                            font.family: root.fontFamily; font.pixelSize: Style.font.caption
                          }
                          Text {
                            anchors.verticalCenter: parent.verticalCenter; textFormat: Text.PlainText
                            width: parent.width - Style.space(130)
                            text: String(modelData.title || "") + (modelData.artist ? " · " + modelData.artist : "")
                            color: isCurrent ? "#FFFFFF" : root.foreground
                            font.family: root.fontFamily; font.pixelSize: Style.font.caption; font.bold: isCurrent
                            elide: Text.ElideRight
                          }
                          Text {
                            anchors.verticalCenter: parent.verticalCenter; textFormat: Text.PlainText
                            text: root.formatTime(modelData.duration)
                            color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.caption
                          }
                        }
                        MouseArea {
                          anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                          onClicked: {
                            if (modelData.trackId) root.action("play_id", modelData.trackId)
                          }
                        }
                      }
                    }
                  }
                }
              }

              // ----------------- Branch 3: Search Results -----------------
              BorderSurface {
                visible: root.branchSearchMatches
                width: parent.width; radius: Style.cornerRadius
                color: Style.normalFillFor(root.foreground, Color.accent)
                borderSpec: Border.controlSpec("normal", "#FF0000", Color.accent)

                Column {
                  width: parent.width; spacing: 0

                  Item {
                    width: parent.width; height: Style.space(40)
                    Row {
                      anchors.left: parent.left; anchors.leftMargin: Style.space(12); anchors.verticalCenter: parent.verticalCenter
                      spacing: Style.space(8)
                      Text {
                        textFormat: Text.PlainText; text: "├──"; color: "#FF0000"; font.family: "Monospace"; font.bold: true; font.pixelSize: 14
                      }
                      Text {
                        textFormat: Text.PlainText; text: root.treeSearchOpen ? "󰝰" : "󰉋"
                        color: "#FF0000"; font.family: root.fontFamily; font.pixelSize: 16
                      }
                      Text {
                        textFormat: Text.PlainText; text: "Search Results"
                        color: root.foreground; font.family: root.fontFamily; font.pixelSize: Style.font.bodySmall; font.bold: true
                      }
                      Text {
                        textFormat: Text.PlainText
                        text: root.ytSearchLoading ? "(Searching...)" : ("(" + (root.ytSearchResults ? root.ytSearchResults.length : 0) + " found)")
                        color: "#FF0000"; font.family: root.fontFamily; font.pixelSize: Style.font.caption
                      }
                    }
                    Text {
                      textFormat: Text.PlainText
                      anchors.right: parent.right; anchors.rightMargin: Style.space(12); anchors.verticalCenter: parent.verticalCenter
                      text: root.treeSearchOpen ? "󰅃" : "󰅀"; color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.body
                    }
                    MouseArea {
                      anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                      onClicked: root.treeSearchOpen = !root.treeSearchOpen
                    }
                  }

                  Column {
                    visible: root.treeSearchOpen
                    width: parent.width - Style.space(24); x: Style.space(16)
                    spacing: Style.space(6); bottomPadding: Style.space(12)

                    Repeater {
                      model: root.ytSearchResults || []
                      Item {
                        width: parent.width; height: Style.space(38)
                        required property var modelData
                        required property int index

                        Row {
                          anchors.fill: parent; spacing: Style.space(8)
                          Text {
                            anchors.verticalCenter: parent.verticalCenter; textFormat: Text.PlainText
                            text: (index === (root.ytSearchResults ? root.ytSearchResults.length - 1 : 0)) ? "│  └── " : "│  ├── "
                            color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.35); font.family: "Monospace"; font.bold: true
                          }
                          Rectangle {
                            width: Style.space(30); height: Style.space(30); radius: 4; clip: true
                            anchors.verticalCenter: parent.verticalCenter
                            Image { anchors.fill: parent; source: modelData.artUrl || ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                          }
                          Column {
                            width: parent.width - Style.space(155); anchors.verticalCenter: parent.verticalCenter; spacing: 1
                            Text {
                              textFormat: Text.PlainText; width: parent.width; text: String(modelData.title || "")
                              color: root.foreground; font.family: root.fontFamily; font.pixelSize: Style.font.caption; font.bold: true; elide: Text.ElideRight
                            }
                            Text {
                              textFormat: Text.PlainText; width: parent.width; text: String(modelData.artist || "")
                              color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.caption - 1; elide: Text.ElideRight
                            }
                          }
                          Text {
                            textFormat: Text.PlainText; anchors.verticalCenter: parent.verticalCenter
                            text: root.formatTime(modelData.duration); color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.caption
                          }
                          Button {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Style.space(26); height: Style.space(26); radius: height / 2
                            horizontalPadding: 0; verticalPadding: 0
                            iconText: "󰐊"; iconSize: 12; foreground: "#FF0000"; bordered: true
                            onClicked: {
                              root.action("play_id", modelData.id)
                              root.showToast("Playing: " + modelData.title)
                            }
                          }
                        }
                        MouseArea {
                          anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                          onClicked: {
                            root.action("play_id", modelData.id)
                            root.showToast("Playing: " + modelData.title)
                          }
                        }
                      }
                    }
                  }
                }
              }

              // ----------------- Branch 4: Synchronized Lyrics -----------------
              BorderSurface {
                visible: root.branchLyricsMatches
                width: parent.width; radius: Style.cornerRadius
                color: Style.normalFillFor(root.foreground, Color.accent)
                borderSpec: Border.controlSpec("normal", root.treeLyricsOpen ? "#FF0000" : root.foreground, Color.accent)

                Column {
                  width: parent.width; spacing: 0

                  Item {
                    width: parent.width; height: Style.space(40)
                    Row {
                      anchors.left: parent.left; anchors.leftMargin: Style.space(12); anchors.verticalCenter: parent.verticalCenter
                      spacing: Style.space(8)
                      Text {
                        textFormat: Text.PlainText; text: "├──"; color: "#FF0000"; font.family: "Monospace"; font.bold: true; font.pixelSize: 14
                      }
                      Text {
                        textFormat: Text.PlainText; text: root.treeLyricsOpen ? "󰝰" : "󰉋"
                        color: "#FF0000"; font.family: root.fontFamily; font.pixelSize: 16
                      }
                      Text {
                        textFormat: Text.PlainText; text: "Synchronized Lyrics"
                        color: root.foreground; font.family: root.fontFamily; font.pixelSize: Style.font.bodySmall; font.bold: true
                      }
                      Text {
                        textFormat: Text.PlainText
                        text: root.lyricsLoading ? "(Loading...)" : (root.lyricsLines.length > 0 ? "(" + root.lyricsLines.length + " lines)" : "(Click to expand)")
                        color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.caption
                      }
                    }
                    Text {
                      textFormat: Text.PlainText
                      anchors.right: parent.right; anchors.rightMargin: Style.space(12); anchors.verticalCenter: parent.verticalCenter
                      text: root.treeLyricsOpen ? "󰅃" : "󰅀"; color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.body
                    }
                    MouseArea {
                      anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                      onClicked: {
                        root.treeLyricsOpen = !root.treeLyricsOpen
                        if (root.treeLyricsOpen) root.setLyricsOpen(true)
                        else root.setLyricsOpen(false)
                      }
                    }
                  }

                  Column {
                    visible: root.treeLyricsOpen
                    width: parent.width - Style.space(24); x: Style.space(16)
                    spacing: Style.space(4); bottomPadding: Style.space(12)

                    ListView {
                      width: parent.width; height: Style.space(200); clip: true
                      model: root.lyricsLines || []
                      boundsBehavior: Flickable.StopAtBounds
                      ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                      delegate: Text {
                        textFormat: Text.PlainText; width: parent.width
                        readonly property bool isCurrent: root.lyricsCurrentIndex === index
                        text: "│  " + (isCurrent ? "▶ " : "   ") + modelData.text
                        color: isCurrent ? "#FF0000" : (root.lyricsCurrentIndex > index ? root.dim : root.foreground)
                        font.family: root.fontFamily; font.pixelSize: isCurrent ? Style.font.bodySmall : Style.font.caption
                        font.bold: isCurrent
                        wrapMode: Text.WordWrap
                      }
                    }
                  }
                }
              }

              // ----------------- Branch 5: Extension & Desktop Settings -----------------
              BorderSurface {
                visible: root.branchSettingsMatches
                width: parent.width; radius: Style.cornerRadius
                color: Style.normalFillFor(root.foreground, Color.accent)
                borderSpec: Border.controlSpec("normal", root.treeSettingsOpen ? "#FF0000" : root.foreground, Color.accent)

                Column {
                  width: parent.width; spacing: 0

                  Item {
                    width: parent.width; height: Style.space(40)
                    Row {
                      anchors.left: parent.left; anchors.leftMargin: Style.space(12); anchors.verticalCenter: parent.verticalCenter
                      spacing: Style.space(8)
                      Text {
                        textFormat: Text.PlainText; text: "└──"; color: "#FF0000"; font.family: "Monospace"; font.bold: true; font.pixelSize: 14
                      }
                      Text {
                        textFormat: Text.PlainText; text: root.treeSettingsOpen ? "󰝰" : "󰉋"
                        color: "#FF0000"; font.family: root.fontFamily; font.pixelSize: 16
                      }
                      Text {
                        textFormat: Text.PlainText; text: "Extension & Desktop Settings"
                        color: root.foreground; font.family: root.fontFamily; font.pixelSize: Style.font.bodySmall; font.bold: true
                      }
                      Text {
                        textFormat: Text.PlainText
                        text: root.treeFilterText !== "" ? "(Matching options)" : "(3 groups · Click to expand)"
                        color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.caption
                      }
                    }
                    Text {
                      textFormat: Text.PlainText
                      anchors.right: parent.right; anchors.rightMargin: Style.space(12); anchors.verticalCenter: parent.verticalCenter
                      text: root.treeSettingsOpen ? "󰅃" : "󰅀"; color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.body
                    }
                    MouseArea {
                      anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                      onClicked: root.treeSettingsOpen = !root.treeSettingsOpen
                    }
                  }

                  Column {
                    visible: root.treeSettingsOpen
                    width: parent.width - Style.space(24); x: Style.space(16)
                    spacing: Style.space(8); bottomPadding: Style.space(12)

                    // Group 1: 🎨 Cosmetic Changes
                    BorderSurface {
                      visible: root.branchBarMatches
                      width: parent.width; radius: Style.cornerRadius / 2
                      color: Qt.rgba(0, 0, 0, 0.2)
                      borderSpec: Border.controlSpec("normal", root.dim, Color.accent)
                      Column {
                        width: parent.width; spacing: 0
                        Item {
                          width: parent.width; height: Style.space(34)
                          Row {
                            anchors.left: parent.left; anchors.leftMargin: Style.space(10); anchors.verticalCenter: parent.verticalCenter; spacing: Style.space(6)
                            Text { textFormat: Text.PlainText; text: "├──"; color: "#FF0000"; font.family: "Monospace"; font.bold: true }
                            Text { textFormat: Text.PlainText; text: "🎨 Cosmetic Changes"; color: root.foreground; font.family: root.fontFamily; font.pixelSize: Style.font.caption; font.bold: true }
                          }
                          Text {
                            anchors.right: parent.right; anchors.rightMargin: Style.space(10); anchors.verticalCenter: parent.verticalCenter
                            textFormat: Text.PlainText; text: root.treeBarOpen ? "󰅃" : "󰅀"; color: root.dim; font.pixelSize: Style.font.caption
                          }
                          MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.treeBarOpen = !root.treeBarOpen }
                        }
                        Column {
                          visible: root.treeBarOpen; width: parent.width - Style.space(20); x: Style.space(14); spacing: Style.space(6); bottomPadding: Style.space(8)

                          // Option 1: Show album cover (ToggleSwitch on/off + Tooltip)
                          Item {
                            visible: root.filterMatch("Show album cover", "artwork album image thumbnail bar")
                            width: parent.width; height: Style.space(34)
                            Row {
                              anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; spacing: Style.space(8)
                              Text {
                                textFormat: Text.PlainText; text: "Show album cover"; color: root.foreground
                                font.family: root.fontFamily; font.pixelSize: Style.font.caption; font.bold: true
                              }
                            }
                            ToggleSwitch {
                              id: switchCover
                              anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                              checked: Boolean(root.preference("showCover", true))
                              foreground: root.foreground; accent: Color.accent
                              interactive: false
                            }
                            MouseArea {
                              id: mouseCover
                              anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                              onClicked: root.setPreference("showCover", !switchCover.checked)
                            }
                            PanelToolTip {
                              visible: mouseCover.containsMouse
                              text: "Displays or hides the current track's album cover artwork on the status bar icon."
                            }
                          }

                          // Option 2: Cover shape
                          Item {
                            visible: root.filterMatch("Cover shape", "square rounded circle")
                            width: parent.width; height: dropdownCoverShape.implicitHeight
                            Dropdown {
                              id: dropdownCoverShape
                              width: parent.width; label: "Cover shape"; value: String(root.preference("coverShape", "rounded"))
                              foreground: root.foreground; fontFamily: root.fontFamily
                              options: [{ value: "square", label: "Square" }, { value: "rounded", label: "Rounded" }, { value: "circle", label: "Circle" }]
                              onChanged: function(value) { root.setPreference("coverShape", value) }
                            }
                            MouseArea {
                              id: mouseCoverShape
                              anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton
                            }
                            PanelToolTip {
                              visible: mouseCoverShape.containsMouse && !dropdownCoverShape.popupOpen
                              text: "Selects the corner curvature (Square, Rounded, or Circular) for the bar album art."
                            }
                          }

                          // Option 3: Track change notifications
                          Item {
                            visible: root.filterMatch("Track change notifications", "desktop popup toast change notifications")
                            width: parent.width; height: dropdownNotifications.implicitHeight
                            Dropdown {
                              id: dropdownNotifications
                              width: parent.width; label: "Track notifications"; value: String(root.preference("notifications", "off"))
                              foreground: root.foreground; fontFamily: root.fontFamily
                              options: [{ value: "off", label: "Disabled" }, { value: "all", label: "Always show" }]
                              onChanged: function(value) { root.setPreference("notifications", value) }
                            }
                            MouseArea {
                              id: mouseNotif
                              anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton
                            }
                            PanelToolTip {
                              visible: mouseNotif.containsMouse && !dropdownNotifications.popupOpen
                              text: "Controls whether a desktop toast notification pops up whenever the playing track changes."
                            }
                          }
                        }
                      }
                    }

                    // Group 2: 🎵 Playback Controls
                    BorderSurface {
                      visible: root.branchPlaybackMatches
                      width: parent.width; radius: Style.cornerRadius / 2
                      color: Qt.rgba(0, 0, 0, 0.2)
                      borderSpec: Border.controlSpec("normal", root.dim, Color.accent)
                      Column {
                        width: parent.width; spacing: 0
                        Item {
                          width: parent.width; height: Style.space(34)
                          Row {
                            anchors.left: parent.left; anchors.leftMargin: Style.space(10); anchors.verticalCenter: parent.verticalCenter; spacing: Style.space(6)
                            Text { textFormat: Text.PlainText; text: "├──"; color: "#FF0000"; font.family: "Monospace"; font.bold: true }
                            Text { textFormat: Text.PlainText; text: "🎵 Playback Controls"; color: root.foreground; font.family: root.fontFamily; font.pixelSize: Style.font.caption; font.bold: true }
                          }
                          Text {
                            anchors.right: parent.right; anchors.rightMargin: Style.space(10); anchors.verticalCenter: parent.verticalCenter
                            textFormat: Text.PlainText; text: root.treePlaybackOpen ? "󰅃" : "󰅀"; color: root.dim; font.pixelSize: Style.font.caption
                          }
                          MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.treePlaybackOpen = !root.treePlaybackOpen }
                        }
                        Column {
                          visible: root.treePlaybackOpen; width: parent.width - Style.space(20); x: Style.space(14); spacing: Style.space(6); bottomPadding: Style.space(8)

                          // Option 1: Audio quality
                          Item {
                            visible: root.filterMatch("Audio quality", "best available high bitrate economy data saver")
                            width: parent.width; height: dropdownQuality.implicitHeight
                            Dropdown {
                              id: dropdownQuality
                              width: parent.width; label: "Audio quality"; value: String(root.preference("audioQuality", "best"))
                              foreground: root.foreground; fontFamily: root.fontFamily
                              options: [{ value: "best", label: "Best available (High bitrate)" }, { value: "economy", label: "Data saver" }]
                              onChanged: function(nextValue) { root.setPreference("audioQuality", nextValue) }
                            }
                            MouseArea {
                              id: mouseQuality
                              anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton
                            }
                            PanelToolTip {
                              visible: mouseQuality.containsMouse && !dropdownQuality.popupOpen
                              text: "Chooses audio stream bitrate (High bitrate 256kbps AAC vs Data saver 128kbps)."
                            }
                          }

                          // Option 2: Auto-resume on startup (ToggleSwitch on/off + Tooltip)
                          Item {
                            visible: root.filterMatch("Auto-resume on startup", "playback session start resume")
                            width: parent.width; height: Style.space(34)
                            Row {
                              anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; spacing: Style.space(8)
                              Text {
                                textFormat: Text.PlainText; text: "Auto-resume on startup"; color: root.foreground
                                font.family: root.fontFamily; font.pixelSize: Style.font.caption; font.bold: true
                              }
                            }
                            ToggleSwitch {
                              id: switchAutoResume
                              anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                              checked: Boolean(root.preference("autoResume", true))
                              foreground: root.foreground; accent: Color.accent
                              interactive: false
                            }
                            MouseArea {
                              id: mouseAutoResume
                              anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                              onClicked: root.setPreference("autoResume", !switchAutoResume.checked)
                            }
                            PanelToolTip {
                              visible: mouseAutoResume.containsMouse
                              text: "Automatically resumes playback and restores the last playing track when your desktop starts."
                            }
                          }

                          // Option 3: Enable video playback (ToggleSwitch on/off + Tooltip)
                          Item {
                            visible: root.filterMatch("Video playback", "enable video music video stream watch visual")
                            width: parent.width; height: Style.space(34)
                            Row {
                              anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; spacing: Style.space(8)
                              Text {
                                textFormat: Text.PlainText; text: "Enable video playback"; color: root.foreground
                                font.family: root.fontFamily; font.pixelSize: Style.font.caption; font.bold: true
                              }
                            }
                            ToggleSwitch {
                              id: switchEnableVideo
                              anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                              checked: Boolean(root.preference("enableVideo", false))
                              foreground: root.foreground; accent: Color.accent
                              interactive: false
                            }
                            MouseArea {
                              id: mouseEnableVideo
                              anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                              onClicked: root.setPreference("enableVideo", !switchEnableVideo.checked)
                            }
                            PanelToolTip {
                              visible: mouseEnableVideo.containsMouse
                              text: "Toggles music video playback on or off. When disabled, forces audio-only mode to save CPU, GPU, and RAM."
                            }
                          }
                        }
                      }
                    }

                    // Group 3: 󰒓 Desktop App & System
                    BorderSurface {
                      visible: root.branchAppMatches
                      width: parent.width; radius: Style.cornerRadius / 2
                      color: Qt.rgba(0, 0, 0, 0.2)
                      borderSpec: Border.controlSpec("normal", root.dim, Color.accent)
                      Column {
                        width: parent.width; spacing: 0
                        Item {
                          width: parent.width; height: Style.space(34)
                          Row {
                            anchors.left: parent.left; anchors.leftMargin: Style.space(10); anchors.verticalCenter: parent.verticalCenter; spacing: Style.space(6)
                            Text { textFormat: Text.PlainText; text: "└──"; color: "#FF0000"; font.family: "Monospace"; font.bold: true }
                            Text { textFormat: Text.PlainText; text: "󰒓 Desktop App & System"; color: root.foreground; font.family: root.fontFamily; font.pixelSize: Style.font.caption; font.bold: true }
                          }
                          Text {
                            anchors.right: parent.right; anchors.rightMargin: Style.space(10); anchors.verticalCenter: parent.verticalCenter
                            textFormat: Text.PlainText; text: root.treeAppOpen ? "󰅃" : "󰅀"; color: root.dim; font.pixelSize: Style.font.caption
                          }
                          MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.treeAppOpen = !root.treeAppOpen }
                        }
                        Column {
                          visible: root.treeAppOpen; width: parent.width - Style.space(20); x: Style.space(14); spacing: Style.space(6); bottomPadding: Style.space(8)
                          Item {
                            id: itemSwitchApp
                            visible: root.filterMatch("Switch to Real Desktop App", "focus open real window special music")
                            width: parent.width; height: Style.space(32)
                            Text { textFormat: Text.PlainText; anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "Switch to Real Desktop App"; color: root.foreground; font.family: root.fontFamily; font.pixelSize: Style.font.caption }
                            Button { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: "Switch"; iconText: "󰗃"; foreground: "#FF0000"; bordered: true; onClicked: root.action("switch_to_app") }
                            HoverHandler { id: hoverSwitchApp }
                            PanelToolTip {
                              visible: hoverSwitchApp.hovered
                              text: "Toggles open or focuses the full YouTube Music desktop application window (SUPER+M)."
                            }
                          }
                          Item {
                            id: itemWebLogin
                            visible: root.filterMatch("Web Login Browser Helper", "browser helper google sign in auth")
                            width: parent.width; height: Style.space(32)
                            Text { textFormat: Text.PlainText; anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "Web Login Browser Helper"; color: root.foreground; font.family: root.fontFamily; font.pixelSize: Style.font.caption }
                            Button { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: "Login"; iconText: "󰍹"; foreground: root.foreground; bordered: true; onClicked: root.action("web_login") }
                            HoverHandler { id: hoverWebLogin }
                            PanelToolTip {
                              visible: hoverWebLogin.hovered
                              text: "Opens your default web browser to sign into Google / YouTube Music and save your login session."
                            }
                          }
                          Item {
                            id: itemClearCache
                            visible: root.filterMatch("Clear Lyrics & Data Cache", "clear cache lyrics lrc data reset purge")
                            width: parent.width; height: Style.space(32)
                            Text { textFormat: Text.PlainText; anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "Clear Lyrics & Data Cache"; color: root.foreground; font.family: root.fontFamily; font.pixelSize: Style.font.caption }
                            Button { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: "Clear"; iconText: "󰃢"; foreground: Color.urgent; bordered: true; onClicked: { root.action("clear_cache"); root.showToast("Lyrics & Data Cache cleared") } }
                            HoverHandler { id: hoverClearCache }
                            PanelToolTip {
                              visible: hoverClearCache.hovered
                              text: "Deletes cached .lrc synchronized lyric files and thumbnail image data to reclaim disk space."
                            }
                          }
                          Row {
                            visible: root.filterMatch("App Hotkey Dropdown", "super m special music shortcut keybind")
                            width: parent.width; spacing: Style.space(8)
                            Text { textFormat: Text.PlainText; text: "Hotkey:"; color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.caption }
                            Text { textFormat: Text.PlainText; text: "Super + M"; color: "#FF0000"; font.family: root.fontFamily; font.pixelSize: Style.font.caption; font.bold: true }
                            Text { textFormat: Text.PlainText; text: "· special:music"; color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.caption }
                          }
                        }
                      }
                    }
                  }
                }
              }
            }
        }
      }
    }

    Item {
      id: cornerLoader
      property real savedAngle: 0
      visible: root.busy
      z: 100
      anchors.top: parent.top; anchors.right: parent.right
      anchors.topMargin: Style.space(9); anchors.rightMargin: Style.space(10)
      width: Style.space(24); height: Style.space(24)

      Rectangle {
        anchors.centerIn: parent
        width: Style.space(18); height: width; radius: width / 2
        color: "transparent"
        border.width: Style.spacing.hairline
        border.color: Qt.rgba(Color.accent.r, Color.accent.g, Color.accent.b, .2)
      }

      Canvas {
        id: loaderArc
        anchors.centerIn: parent
        width: Style.space(18); height: width
        antialiasing: true
        rotation: cornerLoader.savedAngle
        onPaint: {
          var context = getContext("2d")
          context.clearRect(0, 0, width, height)
          context.beginPath()
          context.arc(width / 2, height / 2, width / 2 - Style.space(1.5),
            -Math.PI / 2, Math.PI * .85, false)
          context.lineWidth = Style.space(2)
          context.lineCap = "round"
          context.strokeStyle = Color.accent
          context.stroke()
        }
      }

      Timer {
        interval: 40
        repeat: true
        running: root.busy && root.opened
        onTriggered: cornerLoader.savedAngle = (cornerLoader.savedAngle + 18) % 360
      }

      MouseArea {
        id: cornerLoaderMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.ArrowCursor
        onEntered: root.checkNetwork()
      }

      PanelToolTip {
        visible: cornerLoaderMouse.containsMouse
        text: root.loaderTooltip
        fontFamily: root.fontFamily
      }
    }
  }
}
}
