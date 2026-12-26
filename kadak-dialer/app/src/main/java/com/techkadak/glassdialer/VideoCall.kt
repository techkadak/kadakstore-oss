package com.techkadak.glassdialer

import android.content.*
import android.graphics.BitmapFactory
import android.hardware.*
import android.os.VibrationEffect
import android.os.Vibrator
import android.provider.ContactsContract
import androidx.compose.foundation.Image
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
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

/** 12 answer/reject styles. Preview + real call dono me use hota hai. */
@Composable fun CallControls(style:Int,accent:Color,preview:Boolean=false,onAnswer:()->Unit,onReject:()->Unit){
 val pulse=rememberInfiniteTransition(label="pulse")
 val s by pulse.animateFloat(1f,1.18f,infiniteRepeatable(tween(700),RepeatMode.Reverse),label="s")
 Column(Modifier.fillMaxWidth().padding(vertical=14.dp),horizontalAlignment=Alignment.CenterHorizontally){
  val family=when(style){1->2;2,4,9->1;6,7,10->3;8->4;else->0}
  when(family){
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
   4->{ // Simple You minimal
    Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceEvenly){
     TextButton(onClick=onReject){Text("✕ Reject",color=Color(0xFFFF7A7A),fontSize=18.sp)}
     TextButton(onClick=onAnswer){Text("✓ Answer",color=Color(0xFF2BFF7A),fontSize=18.sp)}}}
   else->{ // split / classic (Two Button / Samsung / Huawei / Kadak Split)
    Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceEvenly){
     Column(horizontalAlignment=Alignment.CenterHorizontally){
      Box(Modifier.size(70.dp).clip(CircleShape).background(Color(0xFFFF3B30)).clickable{onReject()},contentAlignment=Alignment.Center){Icon(Icons.Default.CallEnd,"Reject",tint=Color.White,modifier=Modifier.size(32.dp))}
      Text("Reject",color=Color.White)}
     Column(horizontalAlignment=Alignment.CenterHorizontally){
      Box(Modifier.size(70.dp).scale(s).clip(CircleShape).background(Color(0xFF2BFF7A)).clickable{onAnswer()},contentAlignment=Alignment.Center){Icon(Icons.Default.Call,"Answer",tint=Color.White,modifier=Modifier.size(32.dp))}
      Text("Answer",color=Color.White)}}}
  }
  if(style==7)Text("✨ Glow ✨",color=accent)
  if(style==6||style==10){Row(horizontalArrangement=Arrangement.spacedBy(3.dp)){repeat(18){i->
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
 LaunchedEffect(state){if(state==Call.STATE_ACTIVE){
   CallManager.service?.stopRingingEffects()
   if(p.vibrateAnswer){try{ctx.getSystemService(Vibrator::class.java).vibrate(VibrationEffect.createOneShot(180,VibrationEffect.DEFAULT_AMPLITUDE))}catch(_:Exception){}}
   while(true){delay(1000);seconds++;CallManager.lastDuration=seconds}}}
 LaunchedEffect(state){if(state==Call.STATE_DISCONNECTED){delay(600);close()}}
 val contactVideo=p.contactVideo.lines().firstOrNull{number.isNotEmpty()&&normNum(it.substringBefore("|"))==normNum(number)}?.substringAfter("|")
 val groupBg=parseGroups(p.groups).firstOrNull{g->g.members.split(",").any{normNum(it)==normNum(number)&&normNum(number).isNotEmpty()}}?.bg
 val video=contactVideo?:groupBg?.ifEmpty{null}?:p.videoUri
 val contact=remember(number){loadContacts(ctx).firstOrNull{normNum(it.number)==normNum(number)&&normNum(number).isNotEmpty()}}
 val name=contact?.name?:number
 val bgImageUri=if(p.contactImageBg&&!contact?.photo.isNullOrEmpty())contact!!.photo!! else p.bgImage
 val bgBitmap=remember(bgImageUri){if(bgImageUri.isEmpty())null else try{
   ctx.contentResolver.openInputStream(Uri.parse(bgImageUri))?.use{BitmapFactory.decodeStream(it)}}catch(_:Exception){null}}
 // Proximity speaker control
 DisposableEffect(p.proximitySpeaker,state){
  var listener:SensorEventListener?=null;var sm:SensorManager?=null
  if(p.proximitySpeaker&&state==Call.STATE_ACTIVE){
   sm=ctx.getSystemService(SensorManager::class.java)
   val sensor=sm?.getDefaultSensor(Sensor.TYPE_PROXIMITY)
   listener=object:SensorEventListener{
    override fun onSensorChanged(e:SensorEvent){
     val far=e.values[0]>=(sensor?.maximumRange?:5f)
     speaker=far
     CallManager.service?.setAudioRoute(if(far)CallAudioState.ROUTE_SPEAKER else CallAudioState.ROUTE_EARPIECE)}
    override fun onAccuracyChanged(s2:Sensor?,a:Int){}
   }
   sm?.registerListener(listener,sensor,SensorManager.SENSOR_DELAY_NORMAL)
  }
  onDispose{try{listener?.let{sm?.unregisterListener(it)}}catch(_:Exception){}}
 }
 MaterialTheme(colorScheme=darkColorScheme(primary=accent)){
 Box(Modifier.fillMaxSize()){
  when{
   video.isNotEmpty()->{
    VideoPlayer(video,true,p.videoSpeed,Modifier.fillMaxSize())
    Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha=(1f-p.videoBright)*.75f+p.videoBlur*.25f+p.bgTint*.3f)))}
   bgBitmap!=null->{
    Image(bgBitmap.asImageBitmap(),null,Modifier.fillMaxSize(),contentScale=ContentScale.Crop)
    Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha=.25f+p.bgTint*.6f+p.videoBlur*.2f)))}
   p.bgCategory in BG_CATEGORIES.indices->{
    Box(Modifier.fillMaxSize().background(Brush.linearGradient(BG_CATEGORIES[p.bgCategory].second)))
    Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha=p.bgTint*.5f)))}
   else->Background(p,t){}
  }
  if(p.snow)Snowfall(p)
  Column(Modifier.fillMaxSize().statusBarsPadding().padding(24.dp),horizontalAlignment=Alignment.CenterHorizontally){
   Spacer(Modifier.height(40.dp));Avatar(name,accent,110);Spacer(Modifier.height(16.dp))
   Text(name.ifEmpty{"Unknown"},color=Color.White,fontSize=30.sp,fontWeight=FontWeight.ExtraBold)
   Text(number,color=Color.White.copy(.85f),fontSize=17.sp)
   if(p.callStatus.isNotEmpty())Text("Status: ${p.callStatus}",color=Color.White.copy(.75f),fontSize=13.sp)
   Text(when(state){Call.STATE_RINGING->"Incoming call…";Call.STATE_DIALING,Call.STATE_CONNECTING->"Calling…";
    Call.STATE_ACTIVE->"%02d:%02d".format(seconds/60,seconds%60);Call.STATE_HOLDING->"On hold";else->"Call"},color=accent,fontSize=16.sp)
   Spacer(Modifier.weight(1f))
   if(state==Call.STATE_RINGING){
    CallControls(p.answerStyle,accent,onAnswer={CallManager.call?.answer(android.telecom.VideoProfile.STATE_AUDIO_ONLY)},
     onReject={CallManager.call?.reject(false,null)})
    Text("Message ke saath reject:",color=Color.White.copy(.85f),fontSize=13.sp)
    Row(horizontalArrangement=Arrangement.spacedBy(4.dp)){
     listOf("Busy hoon, baad me call karta hoon","Abhi baat nahi kar sakta","Thodi der me call back karunga").forEach{msg->
      TextButton(onClick={
       val sent=sendSms(ctx,number,msg)
       if(!sent)toast(ctx,"SMS permission chahiye — Call Settings me message save karo")
       CallManager.call?.reject(false,null)}){Text(msg.take(18)+"…",fontSize=11.sp,color=accent)}}}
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
    val allCalls by CallManager.calls.collectAsState()
    Spacer(Modifier.height(14.dp))
    Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){
     GlassButton("➕ Add Call",accent){
      ctx.startActivity(Intent(ctx,MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))}
     if(allCalls.size>1)GlassButton("Conference (${allCalls.size})",accent){
      val parent=CallManager.call
      try{parent?.conference(allCalls.firstOrNull{it!=parent})}catch(_:Exception){toast(ctx,"Conference merge nahi hua")}}
     if(allCalls.size>1)GlassButton("Swap",accent){
      val other=allCalls.firstOrNull{it!=CallManager.call}
      if(other!=null){CallManager.attach(other);try{other.unhold()}catch(_:Exception){}}}}
    }
    if(allCalls.size>1){
     allCalls.forEach{c->
      val n=c.details.handle?.schemeSpecificPart?:""
      Row(verticalAlignment=Alignment.CenterVertically){
       Text(n,color=Color.White,modifier=Modifier.weight(1f))
       TextButton(onClick={try{c.disconnect()}catch(_:Exception){}}){Text("Kaato",color=Color(0xFFFF7A7A))}}
     }
    }
    Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){
     TextButton(onClick={
      val scope=kotlinx.coroutines.CoroutineScope(kotlinx.coroutines.Dispatchers.Main)
      val item=NoteItem(System.currentTimeMillis(),"Call note: "+name.ifEmpty{number},"Number: $number",0,System.currentTimeMillis())
      scope.launch{ctx.save{this[Keys.notes]=notesJson(listOf(item)+parseNotes(p.notes))}}
      toast(ctx,"Note ban gaya")}){Text("📝 Add Note",color=accent)}
     TextButton(onClick={toast(ctx,"Remind: Notes screen se reminder lagao")}){Text("⏰ Remind Me",color=accent)}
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

class AfterCallActivity:ComponentActivity(){
 override fun onCreate(b:Bundle?){super.onCreate(b)
  val number=intent.getStringExtra("number")?:""
  val duration=intent.getIntExtra("duration",0)
  setContent{AfterCallScreen(number,duration){finish()}}}
}
@Composable fun AfterCallScreen(number:String,duration:Int,close:()->Unit){
 val ctx=LocalContext.current
 val p by ctx.prefsFlow().collectAsState(Prefs())
 val t=THEMES[p.theme.coerceIn(0,11)];val accent=if(p.accent>=0)Color(p.accent)else t.accent
 val contact=remember(number){loadContacts(ctx).firstOrNull{normNum(it.number)==normNum(number)&&normNum(number).isNotEmpty()}}
 val name=contact?.name?:number
 MaterialTheme(colorScheme=darkColorScheme(primary=accent)){
 Background(p,t){
 Column(Modifier.fillMaxSize().statusBarsPadding().padding(24.dp),horizontalAlignment=Alignment.CenterHorizontally){
  Spacer(Modifier.height(50.dp));Avatar(name,accent,100);Spacer(Modifier.height(14.dp))
  Text(name.ifEmpty{"Unknown"},color=Color.White,fontSize=28.sp,fontWeight=FontWeight.ExtraBold)
  Text(number,color=Color.White.copy(.85f))
  Text("Call duration: %02d:%02d".format(duration/60,duration%60),color=accent,fontWeight=FontWeight.Bold)
  Spacer(Modifier.height(24.dp))
  GlassCard(p,t,Modifier.fillMaxWidth()){
   SectionTitle("After Call Options")
   Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceEvenly){
    Column(horizontalAlignment=Alignment.CenterHorizontally){
     IconButton(onClick={placeCall(ctx,number);close()}){Icon(Icons.Default.Call,"Call again",tint=accent,modifier=Modifier.size(32.dp))}
     Text("Call Again",color=Color.White,fontSize=11.sp)}
    Column(horizontalAlignment=Alignment.CenterHorizontally){
     IconButton(onClick={ctx.startActivity(Intent(Intent.ACTION_SENDTO,Uri.parse("smsto:$number")));close()}){Icon(Icons.Default.Message,"Message",tint=accent,modifier=Modifier.size(32.dp))}
     Text("Message",color=Color.White,fontSize=11.sp)}
    if(contact==null)Column(horizontalAlignment=Alignment.CenterHorizontally){
     IconButton(onClick={ctx.startActivity(Intent(Intent.ACTION_INSERT,ContactsContract.Contacts.CONTENT_URI).putExtra(ContactsContract.Intents.Insert.PHONE,number));close()}){Icon(Icons.Default.PersonAdd,"Add contact",tint=accent,modifier=Modifier.size(32.dp))}
     Text("Add Contact",color=Color.White,fontSize=11.sp)}
    Column(horizontalAlignment=Alignment.CenterHorizontally){
     IconButton(onClick={
      try{val v=android.content.ContentValues().apply{put(android.provider.BlockedNumberContract.BlockedNumbers.COLUMN_ORIGINAL_NUMBER,number)}
       ctx.contentResolver.insert(android.provider.BlockedNumberContract.BlockedNumbers.CONTENT_URI,v);toast(ctx,"Block ho gaya")}
      catch(_:Exception){toast(ctx,"Block ke liye default dialer banao")}
      close()}){Icon(Icons.Default.Block,"Block",tint=Color(0xFFFF7A7A),modifier=Modifier.size(32.dp))}
     Text("Block",color=Color.White,fontSize=11.sp)}
   }
   Spacer(Modifier.height(10.dp))
   Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){
    GlassButton("📝 Note Banao",accent){
     val scope=kotlinx.coroutines.CoroutineScope(kotlinx.coroutines.Dispatchers.Main)
     val item=NoteItem(System.currentTimeMillis(),"Call note: "+name.ifEmpty{number},"Number: $number • Duration ${duration}s",0,System.currentTimeMillis())
     scope.launch{ctx.save{this[Keys.notes]=notesJson(listOf(item)+parseNotes(p.notes))}}
     toast(ctx,"Note ban gaya — Notes me dekho")}
    GlassButton("⏰ Remind Me",accent){
     val at=System.currentTimeMillis()+3600000L
     val item=NoteItem(System.currentTimeMillis(),"Call back: "+name.ifEmpty{number},"Number: $number",at,System.currentTimeMillis())
     val scope=kotlinx.coroutines.CoroutineScope(kotlinx.coroutines.Dispatchers.Main)
     scope.launch{ctx.save{this[Keys.notes]=notesJson(listOf(item)+parseNotes(p.notes))}}
     scheduleReminder(ctx,item.id,item.title,item.body,at);toast(ctx,"1 ghante baad reminder lagega")}
   }
  }
  Spacer(Modifier.height(20.dp))
  GlassButton("Back to Home",accent,Modifier.fillMaxWidth()){
   ctx.startActivity(Intent(ctx,MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));close()}
 }
 }
 }
}
