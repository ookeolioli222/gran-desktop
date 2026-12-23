import QtQuick
import QtMultimedia
import org.kde.plasma.private.batterymonitor as Battery
Item {
 id:stage
 property bool paused:false
 property bool saving:false
 property bool rain:false
 property bool busy:false
 property bool background:false
 onBusyChanged:stabilise.restart()
 Timer{id:stabilise;interval:stage.busy?1800:550;onTriggered:stage.background=stage.busy}
 readonly property bool wide:width>0 && height>0 && width/height>=2.06
 readonly property bool active:width>0 && height>0 && visible && !paused && GraphicsInfo.api!==GraphicsInfo.Software
 Battery.PowerProfilesControl{id:power}
 property bool ecoProfile:power.activeProfile==="power-saver"
 property bool fallback:false
 readonly property string clipName:wide?(saving?"WideEco.mp4":ecoProfile||background||fallback?"Wide.mp4":"Panorama50.mp4"):(saving?"Eco.mp4":"Dawn.mp4")
 property int resumeAt:0
 onClipNameChanged:changeClip.restart()
 Timer{
  id:changeClip;interval:210
  onTriggered:{
   if(!stage.width||!stage.height)return
   const target=Qt.resolvedUrl(stage.clipName)
   if(player.source.toString()===target.toString())return
   stage.resumeAt=player.position
   player.source=target
  }
 }
 Image {
  anchors.fill:parent
  source:stage.wide?"Wide.jpg":"still.jpg"
  fillMode:Image.PreserveAspectCrop
  visible:player.position===0 || player.error!==MediaPlayer.NoError
 }
 MediaPlayer {
  id:player
  onDurationChanged:if(player.duration>0 && stage.resumeAt>0)Qt.callLater(stage.resumeOnce)

  videoOutput:screen
  loops:MediaPlayer.Infinite
  onErrorOccurred:(error,msg)=>{
   console.warn("Gran Drive",msg)
   if(stage.clipName==="Panorama50.mp4")stage.fallback=true
  }
  onMediaStatusChanged:if(mediaStatus===MediaPlayer.LoadedMedia && stage.active)play()
  onPlaybackStateChanged:if(playbackState===MediaPlayer.PlayingState && stage.resumeAt>0){
   Qt.callLater(stage.resumeOnce)
  }
 }
 function resumeOnce(){
  if(player.playbackState!==MediaPlayer.PlayingState||player.duration<=0)return
  const startAt=resumeAt
  resumeAt=0
  if(startAt>0 && startAt<player.duration-80)player.position=startAt
 }
 onActiveChanged:{
  if(active){
   if(player.source.toString())player.play()
   else changeClip.restart()
  }else if(player.playbackState===MediaPlayer.PlayingState)player.pause()
 }
 Component.onCompleted:{background=busy;changeClip.restart()}
 VideoOutput {
  id:screen;anchors.fill:parent
  fillMode:VideoOutput.PreserveAspectCrop
  visible:player.error===MediaPlayer.NoError && player.position>0
 }
 Rectangle{
  anchors.fill:parent
  gradient:Gradient{
   orientation:Gradient.Horizontal
   GradientStop{position:0;color:stage.wide?"#bb071021":"#e5071021"}
   GradientStop{position:stage.wide ? .065:.08;color:stage.wide?"#cb08152a":"#d8071123"}
   GradientStop{position:stage.wide ? .230:.255;color:stage.wide?"#ca081429":"#bb061328"}
   GradientStop{position:stage.wide ? .282:.31;color:stage.wide?"#5208172b":"#5c071428"}
   GradientStop{position:stage.wide ? .345:.36;color:stage.wide?"#00081529":"#06081529"}
   GradientStop{position:stage.wide ? .655:.64;color:stage.wide?"#00081529":"#06081529"}
   GradientStop{position:stage.wide ? .718:.69;color:stage.wide?"#5208172b":"#5c071428"}
   GradientStop{position:stage.wide ? .770:.745;color:stage.wide?"#ca081429":"#bb061328"}
   GradientStop{position:stage.wide ? .935:.92;color:stage.wide?"#cb08152a":"#d8071123"}
   GradientStop{position:1;color:stage.wide?"#bb071021":"#e5071021"}
  }
 }
}
