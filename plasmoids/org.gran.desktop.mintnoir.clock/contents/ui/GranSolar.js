// Pozycja Słońca wg NOAA, https://gml.noaa.gov/grad/solcalc/solareqns.PDF
// Liczymy zdarzenia w milisekundach UTC. Zmiana czasu nie przesuwa animacji.
var minute = 60000
var day = 86400000
var rad = Math.PI / 180
function clamp(x) { return Math.min(1, Math.max(0, x)) }
function smooth(a,b,x) {
    var p = clamp((x-a)/(b-a))
    return p*p*(3-2*p)
}
function events(date, lat, lon) {
    var year = date.getUTCFullYear()
    var start = Date.UTC(year, 0, 1)
    var d = Date.UTC(year,date.getUTCMonth(),date.getUTCDate())
    var g = 2*Math.PI*(d-start)/(Date.UTC(year+1, 0, 1)-start)
    var eq = 229.18*(0.000075+0.001868*Math.cos(g)-0.032077*Math.sin(g)
                      -0.014615*Math.cos(2*g)-0.040849*Math.sin(2*g))
    var dec = 0.006918-0.399912*Math.cos(g)+0.070257*Math.sin(g)
          -0.006758*Math.cos(2*g)+0.000907*Math.sin(2*g)
          -0.002697*Math.cos(3*g)+0.001480*Math.sin(3*g)
    var a = Math.sin(lat*rad)*Math.sin(dec)
    var b = Math.cos(lat*rad)*Math.cos(dec)
    var h = Math.acos(Math.max(-1,Math.min(1,(Math.cos(90.833*rad)-a)/b)))/rad
    var noon = d + (720-4*lon-eq)*minute
    return {rise:noon-4*h*minute, set:noon+4*h*minute, noon:noon, a:a, b:b}
}
function state(ms,lat,lon) {
    var today=events(new Date(ms+lon*4*minute),lat,lon)
    var solar=(ms-today.rise)/Math.max(1,today.set-today.rise)
    var p=clamp(solar)
    var distance=Math.min(ms-today.rise,today.set-ms)/minute
    var alt=Math.asin(today.a+today.b*Math.cos(2*Math.PI*(ms-today.noon)/day))/rad
    var morning=ms<today.noon
    var other=events(new Date(today.noon+(morning?-day:day)),lat,lon)
    var dusk=morning?other.set:today.set
    var dawn=morning?today.rise:other.rise
    var n=clamp((ms-dusk)/Math.max(1,dawn-dusk))
    // Środek tarczy startuje tuż pod granią. Pierwsze i ostatnie promienie
    // wypadają blisko lokalnych godzin wschodu i zachodu.
    var sx=.385+.315*p
    var sy=.517-.105*p-.336*Math.sin(Math.PI*p)
    var mx=.413+.324*n
    var my=.515-.148*n-.305*Math.sin(Math.PI*n)
    return {sx:sx, sy:sy, mx:mx, my:my, sun:smooth(-1,4,distance),
            moon:smooth(4,32,-distance), daylight:smooth(-2,13,alt),
            glow:smooth(-8,-.4,alt)*(1-smooth(.2,12,alt)),
            twilight:smooth(-13,-3,alt), evening:morning?0:1, altitude:alt,
            wave:(ms%120000)/120000 * 2*Math.PI,
            rise:today.rise, set:today.set, noon:today.noon}
}
