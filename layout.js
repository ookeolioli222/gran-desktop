(function(){
    var desk=desktopForScreen(0), area=screenGeometry(0);
    if (!desk || desk.widgets().length || area.width<1200 || area.height<800) {
        print("Use Add Widgets on this desktop. No layout changes made.");
        return;
    }
    var prefix="org.gran.desktop.";
    var scale=Math.min(1.25,(area.height-160)/832,(area.width-100)/1056);
    function add(id,x,y,h){
        desk.addWidget(prefix+id,Math.round(x),Math.round(56+y*scale),Math.round(528*scale),Math.round(h*scale));
    }
    add("mintnoir.clock",24,0,224);
    add("mintnoir.sys",24,240,208);
    add("mintnoir.media",24,464,176);
    add("gran.world",24,656,176);
    add("gran.live",area.width-24-528*scale,0,832);
    var edges=panels().map(function(p){return p.location});
    function bar(edge,height,ids){
        if(edges.indexOf(edge)!==-1){print("Panel occupied: "+edge);return;}
        var p=new Panel;
        p.location=edge;p.height=height;
        ids.forEach(function(id){p.addWidget(prefix+id)});
    }
    bar("top",38,["mintnoir.menu","gran.control"]);
    bar("bottom",60,["mintnoir.dock"]);
    desk.wallpaperPlugin="org.gran.desktop.tatry";
})();
