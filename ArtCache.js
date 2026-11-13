.pragma library
// Shared by every bar instance (one per monitor), so all screens show the
// same high-resolution cover and each album is only looked up once.

var cache = {}      // key -> url ("" = no HD copy found)
var waiting = {}    // key -> [callbacks] while a lookup is in flight

function norm(t) { return String(t || "").toLowerCase().replace(/[^a-z0-9]+/g, " ").trim() }

function lookup(key, artist, album, done) {
  if (!key) { done(""); return }
  if (cache.hasOwnProperty(key)) { done(cache[key]); return }
  if (waiting[key]) { waiting[key].push(done); return }
  waiting[key] = [done]

  var x = new XMLHttpRequest()
  x.onreadystatechange = function() {
    if (x.readyState !== XMLHttpRequest.DONE) return
    var url = ""
    try {
      var results = JSON.parse(x.responseText).results || []
      var a = norm(artist).split(" ")[0]
      for (var i = 0; i < results.length; i++) {
        if (a && norm(results[i].artistName).indexOf(a) === -1) continue
        if (results[i].artworkUrl100) { url = results[i].artworkUrl100.replace("100x100bb", "700x700bb"); break }
      }
    } catch (e) {}
    if (x.status === 200) cache[key] = url          // don't cache network failures
    var cbs = waiting[key] || []
    delete waiting[key]
    for (var j = 0; j < cbs.length; j++) cbs[j](url)
  }
  x.open("GET", "https://itunes.apple.com/search?entity=album&limit=5&term=" + encodeURIComponent(artist + " " + album))
  x.send()
}
