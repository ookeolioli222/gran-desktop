import QtQuick
import QtQuick.Window
import org.kde.plasma.private.volume as Audio
import org.kde.plasma.private.mpris as Mpris
Rectangle {
    GranLanguage { id:granLang }
 id: bar
 radius:height/2
 color:api.focused?"#9AE3DE":mouse.containsMouse?"#34526b":"#b015304a"
 property var sink:Audio.PreferredDevice.sink
 property int volume:sink?(sink.muted?0:Math.round(sink.volume/Audio.PulseAudio.NormalVolume*100)):-1
 property string feedback:""
 property bool ready:false
 property string track:players.currentPlayer?.track??""
 property bool playing:players.currentPlayer?.playbackStatus===Mpris.PlaybackStatus.Playing
 property double stamp:Date.now()/1000
 readonly property int secs:Math.max(0,Math.ceil((api.data.end||0)-stamp))
 readonly property int displayWidth:Screen.width
 onDisplayWidthChanged: if(ready)sizeDelay.restart()
 function show(t){feedback=t;fade.restart()}
 onVolumeChanged:if(ready && volume>=0)show(volume?granLang.t("Głośność   ")+volume+"%":granLang.t("Dźwięk wyłączony"))
 onTrackChanged:if(ready && track)show("♫   "+track)
 Mpris.Mpris2Model{id:players}
 GranLink{id:api;interval:4000;onUpdated:{bar.stamp=Date.now()/1000;if(data.notice)bar.show(granLang.t(data.notice));if(!bar.ready || api.data.displayWidth!==bar.displayWidth){bar.ready=true;sizeDelay.restart()}}}
 Timer{id:sizeDelay;interval:750;onTriggered:api.run("screen",bar.displayWidth)}
 Timer{id:fade;interval:3200;onTriggered:bar.feedback=""}
 Timer{interval:1000;repeat:true;running:!!api.data.end;onTriggered:bar.stamp=Date.now()/1000}
 Text {
  renderType:Text.NativeRendering;font.hintingPreference:Font.PreferVerticalHinting
  anchors.centerIn:parent;width:parent.width-18;horizontalAlignment:Text.AlignHCenter;elide:Text.ElideRight;textFormat:Text.PlainText
  text:bar.feedback || (api.data.end && bar.secs>0 ? (api.data.duration!==1500?granLang.t("Przerwa  "):granLang.t("Sesja ")+((api.data.completed||0)+1)+"/4  ")+Math.floor(bar.secs/60)+":"+String(bar.secs%60).padStart(2,"0") : api.focused?granLang.t("◌   Skupienie"):bar.playing && bar.track?"♫   "+bar.track:mouse.containsMouse?granLang.t("Włącz skupienie"):"◌   Grań")
  font.family:"IBM Plex Sans";font.pixelSize:14;font.weight:Font.Medium;color:api.focused?"#0c2136":"#baeae9"
 }
 MouseArea{id:mouse;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
  onClicked:api.run("quick")
 }
 Accessible.name:api.data.end?granLang.t("Wstrzymaj minutnik"):granLang.t("Zacznij skupienie")
 Accessible.role:Accessible.Button
}
