package com.techkadak.glassdialer

import android.content.*
import android.media.MediaPlayer
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import android.telecom.Call
import android.telecom.CallAudioState
import android.view.WindowManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.*
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.gestures.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.foundation.shape.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.draw.*
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.*
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.*
import androidx.compose.ui.viewinterop.AndroidView
import androidx.media3.common.*
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.PlayerView
import kotlinx.coroutines.*
import java.io.File

@Composable fun VideoPlayer(uri:String,muted:Boolean=true,speed:Float=1f,modifier:Modifier=Modifier){
 val ctx=LocalContext.current
 val player=remember(uri){ExoPlayer.Builder(ctx).build().apply{
  setMediaItem(MediaItem.fromUri(Uri.parse(uri)));repeatMode=Player.REPEAT_MODE_ALL
  volume=if(muted)0f else 1f;setPlaybackSpeed(speed);prepare();playWhenReady=true}}
 DisposableEffect(uri){onDispose{player.release()}}
 AndroidView(factory={c->PlayerView(c).apply{this.player=player;useController=false;resizeMode=androidx.media3.ui.AspectRatioFrameLayout.RESIZE_MODE_ZOOM}},modifier=modifier)
}

@Composable fun VideoStudio(p:Prefs,accent:Color,back:()->Unit){
 val ctx=LocalContext.current;val scope=rememberCoroutineScope()
 var status by remember{mutableStateOf("")}
 var contactNumber by remember{mutableStateOf("")}
 var extracted by remember{mutableStateOf<File?>(null)}
 val picker=rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()){uri->
  if(uri!=null){try{ctx.contentResolver.takePersistableUriPermission(uri,Intent.FLAG_GRANT_READ_URI_PERMISSION)}catch(_:Exception){}
   scope.launch{ctx.save{this[Keys.videoUri]=uri.toString()}};status="Video wallpaper set ho gaya ✓"}}
 Column(Modifier.fillMaxSize()){BackHeader("Video Wallpaper Studio",accent,back)
 LazyColumn(Modifier.padding(horizontal=16.dp),verticalArrangement=Arrangement.spacedBy(12.dp),contentPadding=PaddingValues(bottom=16.dp)){
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   if(p.videoUri.isNotEmpty()){
    Box(Modifier.fillMaxWidth().height(300.dp).clip(RoundedCornerShape(20.dp))){
     VideoPlayer(p.videoUri,true,p.videoSpeed,Modifier.fillMaxSize())
     Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha=(1f-p.videoBright)*.8f)))
     Column(Modifier.align(Alignment.BottomCenter).padding(14.dp),horizontalAlignment=Alignment.CenterHorizontally){
      Avatar("A",accent,64);Text("Incoming Call Preview",color=Color.White,fontWeight=FontWeight.Bold)}
    }
   }else Text("Abhi koi video wallpaper nahi hai. Gallery se video chuno — call aane par peeche chalega.",color=Color.White)
   Spacer(Modifier.height(10.dp))
   Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){
    GlassButton("Video chuno",accent){picker.launch(arrayOf("video/*"))}
    if(p.videoUri.isNotEmpty())GlassButton("Remove",Color(0xFFFF7A7A)){scope.launch{ctx.save{this[Keys.videoUri]=""}};status="Video hata diya"}
   }
   LiquidSlider("Brightness",p.videoBright,accent){v->scope.launch{ctx.save{this[Keys.videoBright]=v}}}
   LiquidSlider("Blur overlay",p.videoBlur,accent){v->scope.launch{ctx.save{this[Keys.videoBlur]=v}}}
   LiquidSlider("Playback speed",p.videoSpeed/2f,accent){v->scope.launch{ctx.save{this[Keys.videoSpeed]=(v*2f).coerceIn(.25f,2f)}}}
   LiquidSlider("Trim start",p.trimStart,accent){v->scope.launch{ctx.save{this[Keys.trimStart]=v}}}
   LiquidSlider("Trim end",p.trimEnd,accent){v->scope.launch{ctx.save{this[Keys.trimEnd]=v}}}
  }}
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   Text("Kisi ek contact ke liye video",color=Color.White,fontWeight=FontWeight.ExtraBold)
   OutlinedTextField(contactNumber,{contactNumber=it},label={Text("Contact number")},modifier=Modifier.fillMaxWidth())
   Spacer(Modifier.height(8.dp))
   GlassButton("Is number par ye video lagao",accent){
    if(p.videoUri.isEmpty()||contactNumber.isBlank()){toast(ctx,"Pehle video aur number dono chahiye")}
    else scope.launch{ctx.save{val old=this[Keys.contactVideo]?:""
      this[Keys.contactVideo]=(old.lines().filter{!it.startsWith(contactNumber)}+("$contactNumber|${p.videoUri}")).joinToString("\n")}
     toast(ctx,"Contact video set ho gaya ✓")}}
  }}
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   Text("Video ki awaaz = Ringtone",color=Color.White,fontWeight=FontWeight.ExtraBold,fontSize=18.sp)
   Text("Video se audio nikaal kar ringtone banegi. Video muted chalega, ringtone alag bajegi — double awaaz nahi hogi.",color=Color.White.copy(.85f))
   Spacer(Modifier.height(10.dp))
   GlassButton("Audio nikaalo (Extract)",accent){
    if(p.videoUri.isEmpty()){toast(ctx,"Pehle video chuno")}
    else{status="Audio nikaal raha hoon…";scope.launch(Dispatchers.IO){
     val f=try{extractAudio(ctx,Uri.parse(p.videoUri))}catch(e:Exception){null}
     withContext(Dispatchers.Main){extracted=f;status=if(f!=null)"Audio nikal gaya ✓ Preview suno, phir ringtone set karo." else "Is video me audio nahi hai ya format support nahi karta. Dusra video try karo."}}}}}
   extracted?.let{f->
    Spacer(Modifier.height(8.dp))
    Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){
     GlassButton("▶ Preview",accent){try{MediaPlayer().apply{setDataSource(f.absolutePath);prepare();start()}}catch(_:Exception){toast(ctx,"Preview nahi chala")}}
     GlassButton("Ringtone set karo",accent){
      if(!Settings.System.canWrite(ctx)){
       toast(ctx,"Pehle permission do, phir dobara dabao")
       ctx.startActivity(Intent(Settings.ACTION_MANAGE_WRITE_SETTINGS,Uri.parse("package:${ctx.packageName}")))
      }else{
       val prev=android.media.RingtoneManager.getActualDefaultRingtoneUri(ctx,android.media.RingtoneManager.TYPE_RINGTONE)?.toString()?:""
       scope.launch{ctx.save{this[Keys.prevRingtone]=prev}}
       status=if(setRingtone(ctx,f))"Ringtone set ho gayi ✓" else "Ringtone set nahi hui, permission check karo"
      }}}
   }
   if(p.prevRing.isNotEmpty()){Spacer(Modifier.height(8.dp));GlassButton("Purani ringtone wapas",Color.White){
    try{android.media.RingtoneManager.setActualDefaultRingtoneUri(ctx,android.media.RingtoneManager.TYPE_RINGTONE,Uri.parse(p.prevRing));status="Purani ringtone wapas lag gayi ✓"}catch(_:Exception){status="Wapas nahi lagi"}}}
   if(status.isNotEmpty()){Spacer(Modifier.height(8.dp));Text(status,color=accent)}
  }}
 }}
}

/** 12 answer/reject styles. Preview + real call dono me use hota hai. */
@Composable fun CallControls(style:Int,accent:Color,preview:Boolean=false,onAnswer:()->Unit,onReject:()->Unit){
 val pulse=rememberInfiniteTransition(label="pulse")
 val s by pulse.animateFloat(1f,1.18f,infiniteRepeatable(tween(700),RepeatMode.Reverse),label="s")
 Column(Modifier.fillMaxWidth().padding(vertical=14.dp),horizontalAlignment=Alignment.CenterHorizontally){
  when(style%4){
   1->{ // pill slider
    var drag by remember{mutableFloatStateOf(0f)}
    Box(Modifier.fillMaxWidth(.9f).height(68.dp).clip(RoundedCornerShape(40.dp)).background(Color.White.copy(.22f)).border(1.dp,Color.White.copy(.5f),RoundedCornerShape(40.dp))){
     Text("← Reject    Slide    Answer →",color=Color.White,modifier=Modifier.align(Alignment.Center),fontSize=13.sp)
     Box(Modifier.offset(x=(drag).dp).align(Alignment.Center).size(58.dp).clip(CircleShape).background(accent)
      .pointerInput(Unit){detectHorizontalDragGestures(onDragEnd={when{drag>90->onAnswer();drag<-90->onReject()};drag=0f}){_,d->drag=(drag+d/2.5f).coerceIn(-130f,130f)}},
      contentAlignment=Alignment.Center){Icon(Icons.Default.Call,"Answer",tint=Color.Black)}
    }}
   2->{ // vertical
    Column(horizontalAlignment=Alignment.CenterHorizontally){
     Box(Modifier.size(62.dp).scale(s).clip(CircleShape).background(Color(0xFF2BFF7A)).clickable{onAnswer()},contentAlignment=Alignment.Center){Icon(Icons.Default.Call,"Answer",tint=Color.White)}
     Text("↑ Answer",color=Color.White,fontSize=12.sp);Spacer(Modifier.height(10.dp))
     Box(Modifier.size(62.dp).clip(CircleShape).background(Color(0xFFFF3B30)).clickable{onReject()},contentAlignment=Alignment.Center){Icon(Icons.Default.CallEnd,"Reject",tint=Color.White)}
     Text("↓ Reject",color=Color.White,fontSize=12.sp)}}
   3->{ // ring / orb / ripple family
    Box(contentAlignment=Alignment.Center){
     Box(Modifier.size(150.dp).scale(s).clip(CircleShape).border(3.dp,accent.copy(.7f),CircleShape))
     Box(Modifier.size(110.dp).scale(2f-s).clip(CircleShape).border(2.dp,Color.White.copy(.5f),CircleShape))
     Row(horizontalArrangement=Arrangement.spacedBy(36.dp)){
      Box(Modifier.size(64.dp).clip(CircleShape).background(Color(0xFFFF3B30)).clickable{onReject()},contentAlignment=Alignment.Center){Icon(Icons.Default.CallEnd,"Reject",tint=Color.White)}
      Box(Modifier.size(64.dp).scale(s).clip(CircleShape).background(Color(0xFF2BFF7A)).clickable{onAnswer()},contentAlignment=Alignment.Center){Icon(Icons.Default.Call,"Answer",tint=Color.White)}
     }}}
   else->{ // split / classic
    Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceEvenly){
     Column(horizontalAlignment=Alignment.CenterHorizontally){
      Box(Modifier.size(70.dp).clip(CircleShape).background(Color(0xFFFF3B30)).clickable{onReject()},contentAlignment=Alignment.Center){Icon(Icons.Default.CallEnd,"Reject",tint=Color.White,modifier=Modifier.size(32.dp))}
      Text("Reject",color=Color.White)}
     Column(horizontalAlignment=Alignment.CenterHorizontally){
      Box(Modifier.size(70.dp).scale(s).clip(CircleShape).background(Color(0xFF2BFF7A)).clickable{onAnswer()},contentAlignment=Alignment.Center){Icon(Icons.Default.Call,"Answer",tint=Color.White,modifier=Modifier.size(32.dp))}
      Text("Answer",color=Color.White)}}}
  }
  if(style==9)Text("❄ ❄ ❄",color=Color.White)
  if(style==10){Row(horizontalArrangement=Arrangement.spacedBy(3.dp)){repeat(18){i->
   val h by pulse.animateFloat(6f,26f,infiniteRepeatable(tween(350+i*40),RepeatMode.Reverse),label="wave")
   Box(Modifier.width(4.dp).height(h.dp).clip(RoundedCornerShape(2.dp)).background(accent))}}}
 }
}

class InCallActivity:ComponentActivity(){
 override fun onCreate(b:Bundle?){super.onCreate(b)
  if(android.os.Build.VERSION.SDK_INT>=27){setShowWhenLocked(true);setTurnScreenOn(true)}
  window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
  setContent{InCallScreen{finish()}}}
}
@Composable fun InCallScreen(close:()->Unit){
 val ctx=LocalContext.current
 val p by ctx.prefsFlow().collectAsState(Prefs())
 val t=THEMES[p.theme.coerceIn(0,11)];val accent=if(p.accent>=0)Color(p.accent)else t.accent
 val state by CallManager.state.collectAsState()
 val number by CallManager.number.collectAsState()
 var seconds by remember{mutableIntStateOf(0)}
 var muted by remember{mutableStateOf(false)};var speaker by remember{mutableStateOf(false)}
 var hold by remember{mutableStateOf(false)};var showKeypad by remember{mutableStateOf(false)}
 LaunchedEffect(state){if(state==Call.STATE_ACTIVE){while(true){delay(1000);seconds++}}}
 LaunchedEffect(state){if(state==Call.STATE_DISCONNECTED){delay(600);close()}}
 val contactVideo=p.contactVideo.lines().firstOrNull{number.isNotEmpty()&&it.substringBefore("|").filter{c->c.isDigit()}.takeLast(10)==number.filter{c->c.isDigit()}.takeLast(10)}?.substringAfter("|")
 val video=contactVideo?:p.videoUri
 val name=remember(number){loadContacts(ctx).firstOrNull{it.number.filter{c->c.isDigit()}.takeLast(10)==number.filter{c->c.isDigit()}.takeLast(10)}?.name?:number}
 MaterialTheme(colorScheme=darkColorScheme(primary=accent)){
 Box(Modifier.fillMaxSize()){
  if(video.isNotEmpty()){
   VideoPlayer(video,true,p.videoSpeed,Modifier.fillMaxSize())
   Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha=(1f-p.videoBright)*.75f+p.videoBlur*.25f)))
  }else Background(p,t){}
  if(p.snow)Snowfall(p)
  Column(Modifier.fillMaxSize().statusBarsPadding().padding(24.dp),horizontalAlignment=Alignment.CenterHorizontally){
   Spacer(Modifier.height(40.dp));Avatar(name,accent,110);Spacer(Modifier.height(16.dp))
   Text(name.ifEmpty{"Unknown"},color=Color.White,fontSize=30.sp,fontWeight=FontWeight.ExtraBold)
   Text(number,color=Color.White.copy(.85f),fontSize=17.sp)
   Text(when(state){Call.STATE_RINGING->"Incoming call…";Call.STATE_DIALING,Call.STATE_CONNECTING->"Calling…";
    Call.STATE_ACTIVE->"%02d:%02d".format(seconds/60,seconds%60);Call.STATE_HOLDING->"On hold";else->"Call"},color=accent,fontSize=16.sp)
   Spacer(Modifier.weight(1f))
   if(state==Call.STATE_RINGING){
    CallControls(p.anim,accent,onAnswer={CallManager.call?.answer(android.telecom.VideoProfile.STATE_AUDIO_ONLY)},
     onReject={CallManager.call?.reject(false,null)})
   }else{
    if(showKeypad){
     listOf("123","456","789","*0#").forEach{row->Row(horizontalArrangement=Arrangement.spacedBy(18.dp)){
      row.forEach{ch->Box(Modifier.size(58.dp).clip(CircleShape).background(Color.White.copy(.2f)).clickable{
       CallManager.call?.playDtmfTone(ch);CallManager.call?.stopDtmfTone()},contentAlignment=Alignment.Center){
       Text(ch.toString(),color=Color.White,fontSize=22.sp)}}};Spacer(Modifier.height(10.dp))}
    }
    Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceEvenly){
     @Composable fun Btn(icon:androidx.compose.ui.graphics.vector.ImageVector,label:String,on:Boolean,act:()->Unit){
      Column(horizontalAlignment=Alignment.CenterHorizontally){
       Box(Modifier.size(60.dp).clip(CircleShape).background(if(on)accent else Color.White.copy(.22f)).clickable{act()},contentAlignment=Alignment.Center){
        Icon(icon,label,tint=if(on)Color.Black else Color.White)}
       Text(label,color=Color.White,fontSize=11.sp)}}
     Btn(if(muted)Icons.Default.MicOff else Icons.Default.Mic,"Mute",muted){muted=!muted;CallManager.service?.setMuted(muted)}
     Btn(Icons.Default.VolumeUp,"Speaker",speaker){speaker=!speaker
      CallManager.service?.setAudioRoute(if(speaker)CallAudioState.ROUTE_SPEAKER else CallAudioState.ROUTE_EARPIECE)}
     Btn(Icons.Default.Pause,"Hold",hold){hold=!hold;if(hold)CallManager.call?.hold()else CallManager.call?.unhold()}
     Btn(Icons.Default.Dialpad,"Keypad",showKeypad){showKeypad=!showKeypad}
    }
    Spacer(Modifier.height(26.dp))
    Box(Modifier.size(74.dp).clip(CircleShape).background(Color(0xFFFF3B30)).clickable{CallManager.call?.disconnect()},contentAlignment=Alignment.Center){
     Icon(Icons.Default.CallEnd,"End",tint=Color.White,modifier=Modifier.size(34.dp))}
    Text("End Call",color=Color.White)
   }
   Spacer(Modifier.height(30.dp))
  }
 }
 }
}
