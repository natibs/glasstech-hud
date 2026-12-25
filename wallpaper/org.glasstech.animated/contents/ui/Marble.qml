import QtQuick

Canvas {
    required property int seed
    property bool gilt: false
    height: width
    onPaint: {
        var c=getContext("2d"), state=seed
        function rand() { state=(state*16807)%2147483647; return state/2147483647 }
        c.reset(); c.scale(width/200,height/200)
        c.beginPath(); c.arc(100,100,99,0,2*Math.PI); c.clip()
        var g=c.createRadialGradient(61,43,3,76,62,142)
        g.addColorStop(0,"#fffefb")
        g.addColorStop(.39,gilt?"#e4c584":"#f6f5f2")
        g.addColorStop(.76,gilt?"#a57731":"#d2cec8")
        g.addColorStop(.93,gilt?"#694116":"#918c85")
        g.addColorStop(1,gilt?"#cea85c":"#bfbab1")
        c.fillStyle=g; c.fillRect(0,0,200,200)
        var metal=c.createLinearGradient(0,0,175,140)
        metal.addColorStop(0,"#8d6625"); metal.addColorStop(.36,"#fce8a8")
        metal.addColorStop(.68,"#886020"); metal.addColorStop(.85,"#d9b358"); metal.addColorStop(1,"#76511b")
        function vein(x,y,angle,n,w) {
            for(var j=0;j<n;j++) {
                var a=angle+(rand()-.5)*1.55, dx=5*Math.cos(a), dy=5*Math.sin(a)
                c.beginPath(); c.moveTo(x,y); x+=dx; y+=dy; c.lineTo(x,y)
                c.lineCap="round"; c.lineWidth=w*(.3+rand()); c.strokeStyle=metal; c.stroke()
                if(w>1 && rand()<.14) vein(x,y,angle+1.2,15,w*.22)
            }
        }
        for(var k=0;k<95;k++) {
            c.beginPath(); c.moveTo(-10,k*3)
            c.bezierCurveTo(60,k*3-80*rand(),120,k*3-10,220,k*3-95)
            c.strokeStyle=k%2?"rgba(95,87,77,.045)":"rgba(255,255,255,.18)"
            c.lineWidth=rand()*3; c.stroke()
        }
        vein(-3,165,-.72,66,3.4); vein(30,202,-.46,50,6)
        vein(45,-4,1.25,28,1.2); vein(110,69,-.3,30,.8)
    }
}
