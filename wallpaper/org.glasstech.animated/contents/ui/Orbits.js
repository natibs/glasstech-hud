// JPL approximate elements, Table 1 (1800–2050), J2000.
// https://ssd.jpl.nasa.gov/planets/approx_pos.html
// Mean longitude, degrees/century, eccentricity, perihelion longitude.
// Projected onto the ecliptic; Earth uses the Earth-Moon barycenter.
var bodies = [
    ["Mercury",252.25032,149472.67411,.205636,77.4578],
    ["Venus",181.97910,58517.81539,.006777,131.6025],
    ["Earth",100.46457,35999.37245,.016711,102.9377],
    ["Mars",-4.55343,19140.30268,.093394,-23.9436],
    ["Jupiter",34.39644,3034.74613,.048386,14.7285],
    ["Saturn",49.95424,1222.49362,.053862,92.5989],
    ["Uranus",313.23810,428.48203,.047257,170.9543],
    ["Neptune",-55.12003,218.45945,.008590,44.9648]
]
function longitude(i, ms) {
    var p = bodies[i], rad = Math.PI / 180
    var T = (ms - Date.UTC(2000,0,1,12)) / (36525 * 86400000)
    var M = ((p[1] + p[2]*T - p[4]) % 360) * rad
    var E = M, e = p[3]
    for (var j=0; j<5; ++j)
        E -= (E - e*Math.sin(E) - M) / (1 - e*Math.cos(E))
    return p[4]*rad + Math.atan2(Math.sqrt(1-e*e)*Math.sin(E), Math.cos(E)-e)
}
