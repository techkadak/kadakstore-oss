package com.techkadak.glassdialer

import android.app.role.RoleManager
import android.content.*
import android.database.Cursor
import android.media.*
import android.net.Uri
import android.os.Build
import android.provider.*
import android.telecom.*
import android.app.*
import android.hardware.*
import android.hardware.camera2.CameraManager
import android.os.*
import android.speech.tts.TextToSpeech
import android.telephony.SmsManager
import androidx.core.app.NotificationCompat
import kotlinx.coroutines.*
import org.json.*
import java.util.Locale
import androidx.compose.ui.graphics.Color
import androidx.datastore.preferences.core.*
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.flow.*
import java.io.File

data class GlassTheme(val name:String,val bg:List<Color>,val accent:Color,val glass:Color,val snow:Boolean=false)
val THEMES=listOf(
 GlassTheme("Crystal Liquid Glass",listOf(Color(0xFF0B1E3A),Color(0xFF123B5C),Color(0xFF0A0F24)),Color(0xFF7DE8FF),Color.White),
 GlassTheme("Snowfall Glass",listOf(Color(0xFF0A1B33),Color(0xFF17456E),Color(0xFF7FB6D9)),Color(0xFFBDEBFF),Color.White,true),
 GlassTheme("Aurora Glass",listOf(Color(0xFF071826),Color(0xFF0B3D3A),Color(0xFF2A1450)),Color(0xFF5CFFC0),Color.White),
 GlassTheme("Midnight Obsidian",listOf(Color(0xFF050507),Color(0xFF101018),Color(0xFF000000)),Color(0xFFB8C4FF),Color.White),
 GlassTheme("Arctic Blue",listOf(Color(0xFF062A4D),Color(0xFF0E5A8A),Color(0xFF9ADCF5)),Color(0xFF54D8FF),Color.White),
 GlassTheme("Neon Pulse",listOf(Color(0xFF0A0618),Color(0xFF1B0533),Color(0xFF03131F)),Color(0xFFFF2FB3),Color.White),
 GlassTheme("Sunset Glass",listOf(Color(0xFF2B1035),Color(0xFF7A2545),Color(0xFFFF8C5A)),Color(0xFFFFC46B),Color.White),
 GlassTheme("Minimal Frost",listOf(Color(0xFFDCE9F2),Color(0xFFF4F8FB),Color(0xFFBFD7E8)),Color(0xFF2477B3),Color(0xFF12344D)),
 GlassTheme("Emerald Glow",listOf(Color(0xFF03231B),Color(0xFF065F46),Color(0xFF02120E)),Color(0xFF34F5A5),Color.White),
 GlassTheme("Rose Quartz",listOf(Color(0xFF2B1220),Color(0xFF6D2B4A),Color(0xFFF2A7C3)),Color(0xFFFF8FBF),Color.White),
 GlassTheme("Cosmic Purple",listOf(Color(0xFF120826),Color(0xFF3B1470),Color(0xFF090314)),Color(0xFFB78CFF),Color.White),
 GlassTheme("AMOLED Pure Black",listOf(Color.Black,Color(0xFF050505),Color.Black),Color(0xFFB6FF3C),Color.White),
)
val CALL_ANIMS=listOf("Classic Circular Swipe","Smooth Pill Slider","Vertical Swipe","Liquid Glass Ring","Expanding Orb","Split Glass Buttons","Ripple Wave","Sliding Panels","3D Rotating Dial","Snowfall Reveal","Audio Wave Animation","Neon Edge Glow")

val Context.dataStore by preferencesDataStore("glass_dialer")
object Keys{
 val theme=intPreferencesKey("theme"); val anim=intPreferencesKey("anim")
 val snow=booleanPreferencesKey("snow"); val snowLevel=floatPreferencesKey("snowLevel")
 val snowSpeed=floatPreferencesKey("snowSpeed"); val snowSize=floatPreferencesKey("snowSize")
 val glassAlpha=floatPreferencesKey("glassAlpha"); val blur=floatPreferencesKey("blur")
 val accent=intPreferencesKey("accent"); val haptics=booleanPreferencesKey("haptics")
 val reduceMotion=booleanPreferencesKey("reduceMotion"); val videoUri=stringPreferencesKey("videoUri")
 val videoBlur=floatPreferencesKey("videoBlur"); val videoBright=floatPreferencesKey("videoBright")
 val videoSpeed=floatPreferencesKey("videoSpeed"); val trimStart=floatPreferencesKey("trimStart"); val trimEnd=floatPreferencesKey("trimEnd")
 val profileName=stringPreferencesKey("pName"); val profilePhone=stringPreferencesKey("pPhone")
 val profileEmail=stringPreferencesKey("pEmail"); val profileAbout=stringPreferencesKey("pAbout")
 val profilePhoto=stringPreferencesKey("pPhoto"); val prevRingtone=stringPreferencesKey("prevRing")
 val contactVideo=stringPreferencesKey("contactVideo") // number|uri lines
 val layout=intPreferencesKey("layout"); val avatarStyle=intPreferencesKey("avatarStyle")
 val fontScale=floatPreferencesKey("fontScale"); val tabOrder=stringPreferencesKey("tabOrder")
 val tabVisible=stringPreferencesKey("tabVisible"); val defaultTab=intPreferencesKey("defaultTab")
 val speedDial=stringPreferencesKey("speedDial"); val notes=stringPreferencesKey("notes")
 val deletedLogs=stringPreferencesKey("deletedLogs"); val groups=stringPreferencesKey("groups")
 val groupCalls=booleanPreferencesKey("groupCalls"); val groupMissed=booleanPreferencesKey("groupMissed")
 val autoRejectUnknown=booleanPreferencesKey("autoRejectUnknown"); val rejectAll=booleanPreferencesKey("rejectAll")
 val rejectMsg=stringPreferencesKey("rejectMsg"); val hideBlocked=booleanPreferencesKey("hideBlocked")
 val flash=booleanPreferencesKey("flash"); val flipSilence=booleanPreferencesKey("flipSilence")
 val vibrateRing=booleanPreferencesKey("vibrateRing"); val vibrateAnswer=booleanPreferencesKey("vibrateAnswer")
 val vibrationStyle=intPreferencesKey("vibrationStyle"); val callerAnnounce=booleanPreferencesKey("callerAnnounce")
 val dialTone=booleanPreferencesKey("dialTone"); val proximitySpeaker=booleanPreferencesKey("proximitySpeaker")
 val afterCall=booleanPreferencesKey("afterCall"); val callBubble=booleanPreferencesKey("callBubble")
 val incomingBanner=booleanPreferencesKey("incomingBanner"); val swipeCall=booleanPreferencesKey("swipeCall")
 val sortAsc=booleanPreferencesKey("sortAsc"); val systemContactPage=booleanPreferencesKey("systemContactPage")
 val appRinger=booleanPreferencesKey("appRinger"); val ringtoneUri=stringPreferencesKey("ringtoneUri")
 val sim1Ring=stringPreferencesKey("sim1Ring"); val sim2Ring=stringPreferencesKey("sim2Ring")
 val callWaitingSound=booleanPreferencesKey("callWaitingSound")
 val bgCategory=intPreferencesKey("bgCategory"); val bgImage=stringPreferencesKey("bgImage")
 val contactImageBg=booleanPreferencesKey("contactImageBg"); val bgTint=floatPreferencesKey("bgTint")
 val alwaysSim=stringPreferencesKey("alwaysSim"); val voicemailNumber=stringPreferencesKey("voicemailNumber")
 val callStatus=stringPreferencesKey("callStatus"); val widgetContact=stringPreferencesKey("widgetContact")
 val deletedRetention=intPreferencesKey("deletedRetention"); val autoRedial=booleanPreferencesKey("autoRedial")
 val autoRedialDelay=intPreferencesKey("autoRedialDelay"); val autoRedialMax=intPreferencesKey("autoRedialMax")
 val showOperator=booleanPreferencesKey("showOperator"); val favOrder=stringPreferencesKey("favOrder")
 val answerStyle=intPreferencesKey("answerStyle")
}
data class Prefs(val theme:Int=1,val anim:Int=1,val snow:Boolean=true,val snowLevel:Float=.6f,val snowSpeed:Float=.5f,val snowSize:Float=.5f,
 val glassAlpha:Float=.18f,val blur:Float=.5f,val accent:Int=-1,val haptics:Boolean=true,val reduceMotion:Boolean=false,
 val videoUri:String="",val videoBlur:Float=.2f,val videoBright:Float=.7f,val videoSpeed:Float=1f,val trimStart:Float=0f,val trimEnd:Float=1f,
 val pName:String="Rohit",val pPhone:String="",val pEmail:String="",val pAbout:String="Tech Kadak",val pPhoto:String="",val prevRing:String="",val contactVideo:String="",
 val layout:Int=0,val avatarStyle:Int=0,val fontScale:Float=1f,val tabOrder:String="0,1,2,3,4",val tabVisible:String="0,1,2,3,4",val defaultTab:Int=2,
 val speedDial:String="",val notes:String="[]",val deletedLogs:String="[]",val groups:String="[]",
 val groupCalls:Boolean=true,val groupMissed:Boolean=false,val autoRejectUnknown:Boolean=false,val rejectAll:Boolean=false,
 val rejectMsg:String="",val hideBlocked:Boolean=false,val flash:Boolean=false,val flipSilence:Boolean=false,
 val vibrateRing:Boolean=false,val vibrateAnswer:Boolean=false,val vibrationStyle:Int=0,val callerAnnounce:Boolean=false,
 val dialTone:Boolean=false,val proximitySpeaker:Boolean=false,val afterCall:Boolean=true,val callBubble:Boolean=false,
 val incomingBanner:Boolean=false,val swipeCall:Boolean=true,val sortAsc:Boolean=true,val systemContactPage:Boolean=false,
 val appRinger:Boolean=false,val ringtoneUri:String="",val sim1Ring:String="",val sim2Ring:String="",
 val callWaitingSound:Boolean=true,val bgCategory:Int=-1,val bgImage:String="",val contactImageBg:Boolean=false,val bgTint:Float=.3f,
 val alwaysSim:String="",val voicemailNumber:String="",val callStatus:String="",val widgetContact:String="",
 val deletedRetention:Int=30,val autoRedial:Boolean=false,val autoRedialDelay:Int=5,val autoRedialMax:Int=3,
 val showOperator:Boolean=true,val favOrder:String="",val answerStyle:Int=0)
fun Context.prefsFlow():Flow<Prefs> = dataStore.data.map{p->Prefs(
 theme=p[Keys.theme]?:1,anim=p[Keys.anim]?:1,snow=p[Keys.snow]?:true,snowLevel=p[Keys.snowLevel]?:.6f,snowSpeed=p[Keys.snowSpeed]?:.5f,snowSize=p[Keys.snowSize]?:.5f,
 glassAlpha=p[Keys.glassAlpha]?:.18f,blur=p[Keys.blur]?:.5f,accent=p[Keys.accent]?:-1,haptics=p[Keys.haptics]?:true,reduceMotion=p[Keys.reduceMotion]?:false,
 videoUri=p[Keys.videoUri]?:"",videoBlur=p[Keys.videoBlur]?:.2f,videoBright=p[Keys.videoBright]?:.7f,videoSpeed=p[Keys.videoSpeed]?:1f,trimStart=p[Keys.trimStart]?:0f,trimEnd=p[Keys.trimEnd]?:1f,
 pName=p[Keys.profileName]?:"Rohit",pPhone=p[Keys.profilePhone]?:"",pEmail=p[Keys.profileEmail]?:"",pAbout=p[Keys.profileAbout]?:"Tech Kadak",pPhoto=p[Keys.profilePhoto]?:"",prevRing=p[Keys.prevRingtone]?:"",contactVideo=p[Keys.contactVideo]?:"",
 layout=p[Keys.layout]?:0,avatarStyle=p[Keys.avatarStyle]?:0,fontScale=p[Keys.fontScale]?:1f,tabOrder=p[Keys.tabOrder]?:"0,1,2,3,4",tabVisible=p[Keys.tabVisible]?:"0,1,2,3,4",defaultTab=p[Keys.defaultTab]?:2,
 speedDial=p[Keys.speedDial]?:"",notes=p[Keys.notes]?:"[]",deletedLogs=p[Keys.deletedLogs]?:"[]",groups=p[Keys.groups]?:"[]",
 groupCalls=p[Keys.groupCalls]?:true,groupMissed=p[Keys.groupMissed]?:false,autoRejectUnknown=p[Keys.autoRejectUnknown]?:false,rejectAll=p[Keys.rejectAll]?:false,
 rejectMsg=p[Keys.rejectMsg]?:"",hideBlocked=p[Keys.hideBlocked]?:false,flash=p[Keys.flash]?:false,flipSilence=p[Keys.flipSilence]?:false,
 vibrateRing=p[Keys.vibrateRing]?:false,vibrateAnswer=p[Keys.vibrateAnswer]?:false,vibrationStyle=p[Keys.vibrationStyle]?:0,callerAnnounce=p[Keys.callerAnnounce]?:false,
 dialTone=p[Keys.dialTone]?:false,proximitySpeaker=p[Keys.proximitySpeaker]?:false,afterCall=p[Keys.afterCall]?:true,callBubble=p[Keys.callBubble]?:false,
 incomingBanner=p[Keys.incomingBanner]?:false,swipeCall=p[Keys.swipeCall]?:true,sortAsc=p[Keys.sortAsc]?:true,systemContactPage=p[Keys.systemContactPage]?:false,
 appRinger=p[Keys.appRinger]?:false,ringtoneUri=p[Keys.ringtoneUri]?:"",sim1Ring=p[Keys.sim1Ring]?:"",sim2Ring=p[Keys.sim2Ring]?:"",
 callWaitingSound=p[Keys.callWaitingSound]?:true,bgCategory=p[Keys.bgCategory]?:-1,bgImage=p[Keys.bgImage]?:"",contactImageBg=p[Keys.contactImageBg]?:false,bgTint=p[Keys.bgTint]?:.3f,
 alwaysSim=p[Keys.alwaysSim]?:"",voicemailNumber=p[Keys.voicemailNumber]?:"",callStatus=p[Keys.callStatus]?:"",widgetContact=p[Keys.widgetContact]?:"",
 deletedRetention=p[Keys.deletedRetention]?:30,autoRedial=p[Keys.autoRedial]?:false,autoRedialDelay=p[Keys.autoRedialDelay]?:5,autoRedialMax=p[Keys.autoRedialMax]?:3,
 showOperator=p[Keys.showOperator]?:true,favOrder=p[Keys.favOrder]?:"",answerStyle=p[Keys.answerStyle]?:0)}
suspend fun Context.save(block:MutablePreferences.()->Unit){ dataStore.edit{it.block()} }

data class ContactItem(val id:Long,val contactId:Long,val name:String,val number:String,val photo:String?,val starred:Boolean)
data class RecentItem(val id:Long,val name:String,val number:String,val type:Int,val date:Long,val duration:Long,val accountId:String="",val count:Int=1)

fun loadContacts(ctx:Context):List<ContactItem>{
 val out=mutableListOf<ContactItem>()
 try{
  val uri=ContactsContract.CommonDataKinds.Phone.CONTENT_URI
  val cols=arrayOf(ContactsContract.CommonDataKinds.Phone._ID,ContactsContract.CommonDataKinds.Phone.CONTACT_ID,
   ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME,ContactsContract.CommonDataKinds.Phone.NUMBER,
   ContactsContract.CommonDataKinds.Phone.PHOTO_URI,ContactsContract.CommonDataKinds.Phone.STARRED)
  ctx.contentResolver.query(uri,cols,null,null,ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME+" ASC")?.use{c->
   while(c.moveToNext()) out+=ContactItem(c.getLong(0),c.getLong(1),c.getString(2)?:"Unknown",c.getString(3)?:"",c.getString(4),c.getInt(5)==1)
  }
 }catch(_:Exception){}
 return out.distinctBy{it.number.filter{ch->ch.isDigit()}}
}
fun loadRecents(ctx:Context):List<RecentItem>{
 val out=mutableListOf<RecentItem>()
 try{
  val cols=arrayOf(CallLog.Calls._ID,CallLog.Calls.CACHED_NAME,CallLog.Calls.NUMBER,CallLog.Calls.TYPE,CallLog.Calls.DATE,CallLog.Calls.DURATION,CallLog.Calls.PHONE_ACCOUNT_ID)
  ctx.contentResolver.query(CallLog.Calls.CONTENT_URI,cols,null,null,CallLog.Calls.DATE+" DESC")?.use{c->
   while(c.moveToNext()&&out.size<300) out+=RecentItem(c.getLong(0),c.getString(1)?:"",c.getString(2)?:"",c.getInt(3),c.getLong(4),c.getLong(5),c.getString(6)?:"")
  }
 }catch(_:Exception){}
 return out
}
fun placeCall(ctx:Context,number:String,account:PhoneAccountHandle?=null){
 val tm=ctx.getSystemService(TelecomManager::class.java)
 val uri=Uri.fromParts("tel",number,null)
 try{
  if(account!=null){ val b=android.os.Bundle(); b.putParcelable(TelecomManager.EXTRA_PHONE_ACCOUNT_HANDLE,account); tm.placeCall(uri,b) }
  else tm.placeCall(uri,null)
 }catch(_:SecurityException){
  ctx.startActivity(Intent(Intent.ACTION_CALL,uri).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
 }
}
fun isDefaultDialer(ctx:Context):Boolean{
 return if(Build.VERSION.SDK_INT>=29){
  val rm=ctx.getSystemService(RoleManager::class.java); rm.isRoleHeld(RoleManager.ROLE_DIALER)
 }else ctx.getSystemService(TelecomManager::class.java).defaultDialerPackage==ctx.packageName
}
fun t9(name:String):String=name.lowercase().map{ch->when(ch){in "abc"->'2';in "def"->'3';in "ghi"->'4';in "jkl"->'5';in "mno"->'6';in "pqrs"->'7';in "tuv"->'8';in "wxyz"->'9';else->' '}}.joinToString("")

fun normNum(n:String)=n.filter{it.isDigit()}.takeLast(10)
fun sendSms(ctx:Context,number:String,msg:String):Boolean{
 if(msg.isBlank())return false
 return try{val sm=if(Build.VERSION.SDK_INT>=31)ctx.getSystemService(SmsManager::class.java) else @Suppress("DEPRECATION")SmsManager.getDefault()
  sm.sendTextMessage(number,null,msg,null,null);true}catch(_:Exception){false}
}
object CallManager{
 var call:Call?=null; var service:GlassInCallService?=null
 val state=MutableStateFlow(0); val number=MutableStateFlow("")
 val calls=MutableStateFlow<List<Call>>(emptyList())
 var lastDuration:Int=0; var lastNumber:String=""; var redialAttempts:Int=0; var wasActive:Boolean=false
 private val cb=object:Call.Callback(){
  override fun onStateChanged(c:Call,s:Int){ if(call==c){state.value=s;number.value=c.details.handle?.schemeSpecificPart?:""}
   if(s==Call.STATE_ACTIVE){wasActive=true;redialAttempts=0} }
  override fun onDetailsChanged(c:Call,d:Call.Details){ if(call==c)number.value=d.handle?.schemeSpecificPart?:"" }
  override fun onChildrenChanged(c:Call,children:List<Call>){ calls.value=CallManager.service?.calls?:listOf(c) }
 }
 fun attach(c:Call){ call?.unregisterCallback(cb); call=c; c.registerCallback(cb); state.value=c.state; number.value=c.details.handle?.schemeSpecificPart?:""; lastNumber=number.value }
 fun clear(c:Call){ if(call==c){call=null;state.value=Call.STATE_DISCONNECTED} }
}
class GlassInCallService:InCallService(){
 private var flashOn=false; private var flashHandler:Handler?=null; private var cameraId:String?=null
 private var tts:TextToSpeech?=null; private var ringerPlayer:MediaPlayer?=null
 private var sensorManager:SensorManager?=null; private var flipListener:SensorEventListener?=null
 private var prefsCache:Prefs=Prefs()
 override fun onCallAdded(call:Call){
  super.onCallAdded(call); CallManager.service=this
  val prefs=try{runBlocking{withTimeoutOrNull(1500){prefsFlow().first()}}?:Prefs()}catch(_:Exception){Prefs()}
  prefsCache=prefs
  val num=call.details.handle?.schemeSpecificPart?:""
  val isRinging=call.state==Call.STATE_RINGING
  // Call waiting sound: dusri call ringing jab pehli active ho
  if(isRinging&&calls.any{it!=call&&it.state==Call.STATE_ACTIVE}&&prefs.callWaitingSound){
   try{ToneGenerator(AudioManager.STREAM_VOICE_CALL,80).startTone(ToneGenerator.TONE_SUP_CALL_WAITING,600)}catch(_:Exception){}
  }
  if(isRinging&&(prefs.rejectAll||prefs.autoRejectUnknown)){
   val known=loadContacts(this).any{normNum(it.number)==normNum(num)&&normNum(num).isNotEmpty()}
   if(prefs.rejectAll||!known){
    if(prefs.rejectMsg.isNotBlank())sendSms(this,num,prefs.rejectMsg)
    try{call.reject(false,null)}catch(_:Exception){}
    return
   }
  }
  CallManager.attach(call); CallManager.calls.value=calls
  if(isRinging)startRingingEffects(prefs,num,call)
  if(prefs.callBubble&&Settings.canDrawOverlays(this)){
   try{startService(Intent(this,CallBubbleService::class.java))}catch(_:Exception){}
  }
  val locked=(getSystemService(KEYGUARD_SERVICE) as KeyguardManager).isKeyguardLocked
  if(isRinging&&prefs.incomingBanner&&!locked){
   showIncomingNotification(num)
  }else{
   startActivity(Intent(this,InCallActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP))
  }
 }
 private fun showIncomingNotification(num:String){
  val nm=getSystemService(NotificationManager::class.java)
  if(Build.VERSION.SDK_INT>=26)nm.createNotificationChannel(NotificationChannel("calls","Calls",NotificationManager.IMPORTANCE_HIGH))
  val name=loadContacts(this).firstOrNull{normNum(it.number)==normNum(num)}?.name?:num
  fun pi(action:String,code:Int):PendingIntent{
   val i=Intent(this,CallActionReceiver::class.java).setAction(action)
   return PendingIntent.getBroadcast(this,code,i,PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
  }
  val open=PendingIntent.getActivity(this,3,Intent(this,InCallActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
  val n=NotificationCompat.Builder(this,"calls").setSmallIcon(android.R.drawable.sym_call_incoming)
   .setContentTitle(name.ifEmpty{"Unknown"}).setContentText("Incoming call — $num").setPriority(NotificationCompat.PRIORITY_HIGH)
   .setCategory(NotificationCompat.CATEGORY_CALL).setContentIntent(open).setOngoing(true)
   .addAction(android.R.drawable.sym_call_outgoing,"Answer",pi("com.techkadak.ANSWER",1))
   .addAction(android.R.drawable.sym_call_missed,"Reject",pi("com.techkadak.REJECT",2)).build()
  try{nm.notify(1001,n)}catch(_:Exception){}
 }
 private fun startRingingEffects(prefs:Prefs,num:String,call:Call){
  if(prefs.flash){
   try{val cm=getSystemService(CameraManager::class.java);cameraId=cm.cameraIdList.firstOrNull{id->
     cm.getCameraCharacteristics(id).get(android.hardware.camera2.CameraCharacteristics.FLASH_INFO_AVAILABLE)==true}
    val h=Handler(Looper.getMainLooper());flashHandler=h
    val r=object:Runnable{override fun run(){val id=cameraId?:return;flashOn=!flashOn
     try{cm.setTorchMode(id,flashOn)}catch(_:Exception){};h.postDelayed(this,450)}}
    h.post(r)}catch(_:Exception){}
  }
  if(prefs.vibrateRing){
   try{val v=getSystemService(Vibrator::class.java)
    val pattern=when(prefs.vibrationStyle){1->longArrayOf(0,900,400,900);2->longArrayOf(0,180,120,180,600);else->longArrayOf(0,450,350,450)}
    v.vibrate(VibrationEffect.createWaveform(pattern,0))}catch(_:Exception){}
  }
  if(prefs.callerAnnounce){
   val name=loadContacts(this).firstOrNull{normNum(it.number)==normNum(num)}?.name
   val text=if(name.isNullOrEmpty())"Call from ${num.toCharArray().joinToString(" ")}" else "Call from $name"
   tts=TextToSpeech(this){status->if(status==TextToSpeech.SUCCESS){tts?.language=Locale.ENGLISH;tts?.speak(text,TextToSpeech.QUEUE_FLUSH,null,"caller")}}
  }
  if(prefs.appRinger){
   val accounts=try{getSystemService(TelecomManager::class.java).callCapablePhoneAccounts}catch(_:Exception){emptyList()}
   val idx=accounts.indexOf(call.details.accountHandle)
   val uriStr=when(idx){0->prefs.sim1Ring.ifEmpty{prefs.ringtoneUri};1->prefs.sim2Ring.ifEmpty{prefs.ringtoneUri};else->prefs.ringtoneUri}
   if(uriStr.isNotEmpty()){
    try{ringerPlayer=MediaPlayer().apply{setDataSource(this@GlassInCallService,Uri.parse(uriStr));isLooping=true
     setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
     prepare();start()}}catch(_:Exception){}
   }
  }
  if(prefs.flipSilence){
   try{sensorManager=getSystemService(SensorManager::class.java)
    val acc=sensorManager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
    flipListener=object:SensorEventListener{
     override fun onSensorChanged(e:SensorEvent){if(e.values[2]<-8f){try{getSystemService(TelecomManager::class.java).silenceRinger()}catch(_:Exception){};stopRingingEffects()}}
     override fun onAccuracyChanged(s:Sensor?,a:Int){}
    }
    sensorManager?.registerListener(flipListener,acc,SensorManager.SENSOR_DELAY_NORMAL)}catch(_:Exception){}
  }
 }
 fun stopRingingEffects(){
  flashHandler?.removeCallbacksAndMessages(null);flashHandler=null
  try{cameraId?.let{getSystemService(CameraManager::class.java).setTorchMode(it,false)}}catch(_:Exception){}
  try{getSystemService(Vibrator::class.java).cancel()}catch(_:Exception){}
  try{tts?.stop();tts?.shutdown()}catch(_:Exception){};tts=null
  try{ringerPlayer?.stop();ringerPlayer?.release()}catch(_:Exception){};ringerPlayer=null
  try{flipListener?.let{sensorManager?.unregisterListener(it)}}catch(_:Exception){};flipListener=null
  try{getSystemService(NotificationManager::class.java).cancel(1001)}catch(_:Exception){}
 }
 override fun onCallRemoved(call:Call){
  super.onCallRemoved(call); stopRingingEffects()
  val num=call.details.handle?.schemeSpecificPart?:""
  val prefs=prefsCache
  CallManager.calls.value=calls.filter{it!=call}
  if(calls.size<=1){try{stopService(Intent(this,CallBubbleService::class.java))}catch(_:Exception){}}
  // Auto redial: outgoing fail (user ne nahi kaata) toh dobara try
  val cause=call.details.disconnectCause?.code?:0
  if(prefs.autoRedial&&!CallManager.wasActive&&num.isNotEmpty()&&cause!=DisconnectCause.LOCAL&&CallManager.redialAttempts<prefs.autoRedialMax&&call.details.callDirection==Call.Details.DIRECTION_OUTGOING){
   CallManager.redialAttempts++
   Handler(Looper.getMainLooper()).postDelayed({placeCall(this,num)},(prefs.autoRedialDelay.coerceIn(1,60)*1000).toLong())
  }else if(prefs.afterCall&&CallManager.wasActive){
   startActivity(Intent(this,AfterCallActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    .putExtra("number",num).putExtra("duration",CallManager.lastDuration))
  }
  CallManager.wasActive=false; CallManager.lastDuration=0
  CallManager.clear(call)
 }
 override fun onCallAudioStateChanged(s:CallAudioState){ super.onCallAudioStateChanged(s) }
}
class CallActionReceiver:BroadcastReceiver(){
 override fun onReceive(ctx:Context,intent:Intent){
  when(intent.action){
   "com.techkadak.ANSWER"->CallManager.call?.answer(VideoProfile.STATE_AUDIO_ONLY)
   "com.techkadak.REJECT"->CallManager.call?.reject(false,null)
   "com.techkadak.HANGUP"->CallManager.call?.disconnect()
  }
  CallManager.service?.stopRingingEffects()
 }
}
class MissedCallReceiver:BroadcastReceiver(){
 override fun onReceive(ctx:Context,intent:Intent){
  val nm=ctx.getSystemService(NotificationManager::class.java)
  if(Build.VERSION.SDK_INT>=26)nm.createNotificationChannel(NotificationChannel("missed","Missed calls",NotificationManager.IMPORTANCE_DEFAULT))
  val open=PendingIntent.getActivity(ctx,9,Intent(ctx,MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
  val n=NotificationCompat.Builder(ctx,"missed").setSmallIcon(android.R.drawable.sym_call_missed)
   .setContentTitle("Missed call").setContentText("Kadak Dialer me dekho aur call back karo").setContentIntent(open).setAutoCancel(true).build()
  try{nm.notify(1002,n)}catch(_:Exception){}
 }
}
/** Notes reminder notification receiver */
class ReminderReceiver:BroadcastReceiver(){
 override fun onReceive(ctx:Context,intent:Intent){
  val title=intent.getStringExtra("title")?:"Reminder"; val body=intent.getStringExtra("body")?:""
  val nm=ctx.getSystemService(NotificationManager::class.java)
  if(Build.VERSION.SDK_INT>=26)nm.createNotificationChannel(NotificationChannel("notes","Notes & Reminders",NotificationManager.IMPORTANCE_HIGH))
  val open=PendingIntent.getActivity(ctx,title.hashCode(),Intent(ctx,MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
  val n=NotificationCompat.Builder(ctx,"notes").setSmallIcon(android.R.drawable.ic_dialog_info)
   .setContentTitle(title).setContentText(body).setContentIntent(open).setAutoCancel(true).setPriority(NotificationCompat.PRIORITY_HIGH).build()
  try{nm.notify(title.hashCode(),n)}catch(_:Exception){}
 }
}
fun scheduleReminder(ctx:Context,id:Long,title:String,body:String,atMillis:Long){
 if(atMillis<=System.currentTimeMillis())return
 val i=Intent(ctx,ReminderReceiver::class.java).putExtra("title",title).putExtra("body",body)
 val pi=PendingIntent.getBroadcast(ctx,id.toInt(),i,PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
 val am=ctx.getSystemService(AlarmManager::class.java)
 try{
  if(Build.VERSION.SDK_INT>=31&&!am.canScheduleExactAlarms())am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,atMillis,pi)
  else am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,atMillis,pi)
 }catch(_:Exception){try{am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,atMillis,pi)}catch(_:Exception){}}
}
/** Audio trim (copy, no re-encode) startSec..endSec */
fun trimAudio(ctx:Context,uri:Uri,startSec:Int,endSec:Int):File?{
 val ex=MediaExtractor(); ex.setDataSource(ctx,uri,null)
 var track=-1; var format:MediaFormat?=null
 for(i in 0 until ex.trackCount){val f=ex.getTrackFormat(i);if((f.getString(MediaFormat.KEY_MIME)?:"").startsWith("audio/")){track=i;format=f;break}}
 if(track<0){ex.release();return null}
 ex.selectTrack(track); ex.seekTo(startSec*1000000L,MediaExtractor.SEEK_TO_CLOSEST_SYNC)
 val out=File(ctx.filesDir,"trim_${System.currentTimeMillis()}.m4a")
 val mux=MediaMuxer(out.absolutePath,MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
 val idx=mux.addTrack(format!!); mux.start()
 val buf=java.nio.ByteBuffer.allocate(1024*1024); val info=MediaCodec.BufferInfo(); var first=-1L
 while(true){
  info.offset=0; info.size=ex.readSampleData(buf,0); if(info.size<0)break
  val t=ex.sampleTime; if(first<0)first=t
  if(t>endSec*1000000L)break
  info.presentationTimeUs=t-first; info.flags=ex.sampleFlags
  mux.writeSampleData(idx,buf,info); ex.advance()
 }
 try{mux.stop()}catch(_:Exception){}; mux.release(); ex.release(); return out
}

/** Extract audio track (no re-encode) to .m4a. Returns file or null if no audio. */
fun extractAudio(ctx:Context,uri:Uri):File?{
 val ex=MediaExtractor(); ex.setDataSource(ctx,uri,null)
 var track=-1; var format:MediaFormat?=null
 for(i in 0 until ex.trackCount){ val f=ex.getTrackFormat(i); if((f.getString(MediaFormat.KEY_MIME)?:"").startsWith("audio/")){track=i;format=f;break} }
 if(track<0){ex.release();return null}
 ex.selectTrack(track)
 val out=File(ctx.filesDir,"ringtone_${System.currentTimeMillis()}.m4a")
 val mux=MediaMuxer(out.absolutePath,MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
 val idx=mux.addTrack(format!!); mux.start()
 val buf=java.nio.ByteBuffer.allocate(1024*1024); val info=MediaCodec.BufferInfo()
 while(true){
  info.offset=0; info.size=ex.readSampleData(buf,0)
  if(info.size<0)break
  info.presentationTimeUs=ex.sampleTime; info.flags=ex.sampleFlags
  mux.writeSampleData(idx,buf,info); ex.advance()
 }
 mux.stop(); mux.release(); ex.release(); return out
}
fun setRingtone(ctx:Context,file:File):Boolean{
 if(!Settings.System.canWrite(ctx))return false
 val values=ContentValues().apply{
  put(MediaStore.MediaColumns.DATA,file.absolutePath); put(MediaStore.MediaColumns.TITLE,"Kadak Dialer Ringtone")
  put(MediaStore.MediaColumns.MIME_TYPE,"audio/mp4"); put(MediaStore.Audio.Media.IS_RINGTONE,true)
  put(MediaStore.Audio.Media.IS_NOTIFICATION,false); put(MediaStore.Audio.Media.IS_ALARM,false); put(MediaStore.Audio.Media.IS_MUSIC,false)
 }
 val uri=MediaStore.Audio.Media.getContentUriForPath(file.absolutePath)?:return false
 ctx.contentResolver.delete(uri,MediaStore.MediaColumns.DATA+"=?",arrayOf(file.absolutePath))
 val newUri=ctx.contentResolver.insert(uri,values)?:return false
 RingtoneManager.setActualDefaultRingtoneUri(ctx,RingtoneManager.TYPE_RINGTONE,newUri); return true
}
