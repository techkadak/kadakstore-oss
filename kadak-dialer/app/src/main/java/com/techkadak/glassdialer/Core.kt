package com.techkadak.glassdialer

import android.app.role.RoleManager
import android.content.*
import android.database.Cursor
import android.media.*
import android.net.Uri
import android.os.Build
import android.provider.*
import android.telecom.*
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
}
data class Prefs(val theme:Int=1,val anim:Int=1,val snow:Boolean=true,val snowLevel:Float=.6f,val snowSpeed:Float=.5f,val snowSize:Float=.5f,
 val glassAlpha:Float=.18f,val blur:Float=.5f,val accent:Int=-1,val haptics:Boolean=true,val reduceMotion:Boolean=false,
 val videoUri:String="",val videoBlur:Float=.2f,val videoBright:Float=.7f,val videoSpeed:Float=1f,val trimStart:Float=0f,val trimEnd:Float=1f,
 val pName:String="Rohit",val pPhone:String="",val pEmail:String="",val pAbout:String="Tech Kadak",val pPhoto:String="",val prevRing:String="",val contactVideo:String="")
fun Context.prefsFlow():Flow<Prefs> = dataStore.data.map{p->Prefs(
 p[Keys.theme]?:1,p[Keys.anim]?:1,p[Keys.snow]?:true,p[Keys.snowLevel]?:.6f,p[Keys.snowSpeed]?:.5f,p[Keys.snowSize]?:.5f,
 p[Keys.glassAlpha]?:.18f,p[Keys.blur]?:.5f,p[Keys.accent]?:-1,p[Keys.haptics]?:true,p[Keys.reduceMotion]?:false,
 p[Keys.videoUri]?:"",p[Keys.videoBlur]?:.2f,p[Keys.videoBright]?:.7f,p[Keys.videoSpeed]?:1f,p[Keys.trimStart]?:0f,p[Keys.trimEnd]?:1f,
 p[Keys.profileName]?:"Rohit",p[Keys.profilePhone]?:"",p[Keys.profileEmail]?:"",p[Keys.profileAbout]?:"Tech Kadak",p[Keys.profilePhoto]?:"",p[Keys.prevRingtone]?:"",p[Keys.contactVideo]?:"")}
suspend fun Context.save(block:MutablePreferences.()->Unit){ dataStore.edit{it.block()} }

data class ContactItem(val id:Long,val contactId:Long,val name:String,val number:String,val photo:String?,val starred:Boolean)
data class RecentItem(val id:Long,val name:String,val number:String,val type:Int,val date:Long,val duration:Long)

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
  val cols=arrayOf(CallLog.Calls._ID,CallLog.Calls.CACHED_NAME,CallLog.Calls.NUMBER,CallLog.Calls.TYPE,CallLog.Calls.DATE,CallLog.Calls.DURATION)
  ctx.contentResolver.query(CallLog.Calls.CONTENT_URI,cols,null,null,CallLog.Calls.DATE+" DESC")?.use{c->
   while(c.moveToNext()&&out.size<300) out+=RecentItem(c.getLong(0),c.getString(1)?:"",c.getString(2)?:"",c.getInt(3),c.getLong(4),c.getLong(5))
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

object CallManager{
 var call:Call?=null; var service:GlassInCallService?=null
 val state=MutableStateFlow(0); val number=MutableStateFlow("")
 private val cb=object:Call.Callback(){
  override fun onStateChanged(c:Call,s:Int){ state.value=s; number.value=c.details.handle?.schemeSpecificPart?:"" }
  override fun onDetailsChanged(c:Call,d:Call.Details){ number.value=d.handle?.schemeSpecificPart?:"" }
 }
 fun attach(c:Call){ call?.unregisterCallback(cb); call=c; c.registerCallback(cb); state.value=c.state; number.value=c.details.handle?.schemeSpecificPart?:"" }
 fun clear(c:Call){ if(call==c){call=null;state.value=Call.STATE_DISCONNECTED} }
}
class GlassInCallService:InCallService(){
 override fun onCallAdded(call:Call){
  super.onCallAdded(call); CallManager.service=this; CallManager.attach(call)
  startActivity(Intent(this,InCallActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP))
 }
 override fun onCallRemoved(call:Call){ super.onCallRemoved(call); CallManager.clear(call) }
 override fun onCallAudioStateChanged(s:CallAudioState){ super.onCallAudioStateChanged(s) }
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
