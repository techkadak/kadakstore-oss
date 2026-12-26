package com.techkadak.glassdialer

import android.Manifest
import android.app.Activity
import android.app.role.RoleManager
import android.content.*
import android.content.pm.PackageManager
import android.media.MediaMetadataRetriever
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.*
import android.widget.Toast
import androidx.activity.compose.*
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.foundation.shape.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.*
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.*
import androidx.core.content.ContextCompat
import kotlinx.coroutines.*
import org.json.*
import java.io.File
import java.text.SimpleDateFormat
import java.util.*

// ---------- data ----------
data class NoteItem(val id:Long,val title:String,val body:String,val remindAt:Long,val created:Long)
fun parseNotes(s:String):List<NoteItem>{val out=mutableListOf<NoteItem>();try{val a=JSONArray(s);for(i in 0 until a.length()){val o=a.getJSONObject(i);out+=NoteItem(o.optLong("id"),o.optString("t"),o.optString("b"),o.optLong("r"),o.optLong("c"))}}catch(_:Exception){};return out.sortedByDescending{it.created}}
fun notesJson(l:List<NoteItem>):String{val a=JSONArray();l.forEach{a.put(JSONObject().put("id",it.id).put("t",it.title).put("b",it.body).put("r",it.remindAt).put("c",it.created))};return a.toString()}
data class DeletedItem(val name:String,val number:String,val type:Int,val date:Long,val duration:Long,val deletedAt:Long)
fun parseDeleted(s:String):List<DeletedItem>{val out=mutableListOf<DeletedItem>();try{val a=JSONArray(s);for(i in 0 until a.length()){val o=a.getJSONObject(i);out+=DeletedItem(o.optString("n"),o.optString("num"),o.optInt("ty"),o.optLong("d"),o.optLong("du"),o.optLong("del"))}}catch(_:Exception){};return out}
fun deletedJson(l:List<DeletedItem>):String{val a=JSONArray();l.forEach{a.put(JSONObject().put("n",it.name).put("num",it.number).put("ty",it.type).put("d",it.date).put("du",it.duration).put("del",it.deletedAt))};return a.toString()}
data class GroupItem(val name:String,val members:String,val bg:String,val ring:String)
fun parseGroups(s:String):List<GroupItem>{val out=mutableListOf<GroupItem>();try{val a=JSONArray(s);for(i in 0 until a.length()){val o=a.getJSONObject(i);out+=GroupItem(o.optString("n"),o.optString("m"),o.optString("bg"),o.optString("ring"))}}catch(_:Exception){};return out}
fun groupsJson(l:List<GroupItem>):String{val a=JSONArray();l.forEach{a.put(JSONObject().put("n",it.name).put("m",it.members).put("bg",it.bg).put("ring",it.ring))};return a.toString()}
fun speedMap(s:String):Map<String,Pair<String,String>> = s.lines().mapNotNull{val p=it.split("|");if(p.size>=3)p[0] to (p[1] to p[2])else null}.toMap()

val BG_CATEGORIES=listOf(
 "Neon Night" to listOf(Color(0xFF0A0618),Color(0xFF3B1470),Color(0xFFFF2FB3)),
 "Ocean" to listOf(Color(0xFF062A4D),Color(0xFF0E7A8A),Color(0xFF54D8FF)),
 "Sunset" to listOf(Color(0xFF2B1035),Color(0xFFB83A5A),Color(0xFFFF8C5A)),
 "Forest" to listOf(Color(0xFF03231B),Color(0xFF0B6B4A),Color(0xFFB6FF3C)),
 "Space" to listOf(Color(0xFF050510),Color(0xFF1B2A6B),Color(0xFFB78CFF)),
 "Rose" to listOf(Color(0xFF2B1220),Color(0xFF8A2B5A),Color(0xFFFF8FBF)),
 "Gold" to listOf(Color(0xFF1A1206),Color(0xFF6B4A0B),Color(0xFFFFC46B)),
 "Ice" to listOf(Color(0xFF0A1B33),Color(0xFF2A6BA8),Color(0xFFBDEBFF)),
 "Fire" to listOf(Color(0xFF1A0505),Color(0xFF8A1B0B),Color(0xFFFF7A3C)),
 "Minimal Black" to listOf(Color.Black,Color(0xFF111111),Color.Black),
)
val ANSWER_STYLES=listOf("Two Button","Swipe Up / Down","iPhone Slide","Samsung Style","Google Style","Huawei Style","Asus Style","Glow Light","Simple You","Kadak Pill Slider","Kadak Ring","Kadak Split")
val LAYOUTS=listOf("Simple","Compact","Minimal","Horizon","Blue Berry")

@Composable fun ToggleRow(label:String,desc:String,value:Boolean,accent:Color,onChange:(Boolean)->Unit){
 Row(Modifier.fillMaxWidth().padding(vertical=6.dp),verticalAlignment=Alignment.CenterVertically){
  Column(Modifier.weight(1f)){Text(label,color=Color.White,fontWeight=FontWeight.SemiBold)
   if(desc.isNotEmpty())Text(desc,color=Color.White.copy(.7f),fontSize=12.sp)}
  Switch(value,onChange)
 }
}
@Composable fun SectionTitle(s:String){Text(s,color=Color.White,fontWeight=FontWeight.ExtraBold,fontSize=18.sp);Spacer(Modifier.height(6.dp))}

// ---------- Speed Dial ----------
@Composable fun SpeedDialScreen(p:Prefs,accent:Color,back:()->Unit){
 val ctx=LocalContext.current;val scope=rememberCoroutineScope()
 var map by remember(p.speedDial){mutableStateOf(speedMap(p.speedDial))}
 var editDigit by remember{mutableStateOf<String?>(null)}
 var name by remember{mutableStateOf("")};var number by remember{mutableStateOf("")}
 val contacts=remember{loadContacts(ctx)}
 fun saveMap(m:Map<String,Pair<String,String>>){map=m;scope.launch{ctx.save{this[Keys.speedDial]=m.entries.joinToString("\n"){"${it.key}|${it.value.first}|${it.value.second}"}}}}
 Column(Modifier.fillMaxSize()){BackHeader("Speed Dial",accent,back)
 LazyColumn(Modifier.padding(horizontal=16.dp),verticalArrangement=Arrangement.spacedBy(10.dp),contentPadding=PaddingValues(bottom=16.dp)){
  item{Text("Keypad par number ko long-press karne se speed dial call lagegi. 1 = Voicemail ke liye rakha hai.",color=Color.White.copy(.85f))}
  items((2..9).map{it.toString()}){d->
   val e=map[d]
   GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
    Row(verticalAlignment=Alignment.CenterVertically){
     Box(Modifier.size(52.dp).clip(CircleShape).background(accent),contentAlignment=Alignment.Center){Text(d,color=Color.Black,fontWeight=FontWeight.ExtraBold,fontSize=22.sp)}
     Spacer(Modifier.width(12.dp))
     Column(Modifier.weight(1f)){Text(e?.first?:"Khali hai",color=Color.White,fontWeight=FontWeight.Bold);Text(e?.second?:"Assign karo",color=Color.White.copy(.7f),fontSize=13.sp)}
     if(e!=null)IconButton(onClick={placeCall(ctx,e.second)}){Icon(Icons.Default.Call,"Call",tint=accent)}
     TextButton(onClick={editDigit=d;name=e?.first?:"";number=e?.second?:""}){Text(if(e==null)"Assign" else "Badlo")}
     if(e!=null)TextButton(onClick={saveMap(map-d)}){Text("Hatao",color=Color(0xFFFF7A7A))}
    }
   }
  }
 }}
 editDigit?.let{d->
  AlertDialog(onDismissRequest={editDigit=null},title={Text("Speed Dial $d")},text={Column{
   OutlinedTextField(name,{name=it},label={Text("Naam")},modifier=Modifier.fillMaxWidth())
   OutlinedTextField(number,{number=it},label={Text("Number")},modifier=Modifier.fillMaxWidth())
   Spacer(Modifier.height(8.dp));Text("Ya contact chuno:",color=Color.White.copy(.8f),fontSize=12.sp)
   LazyColumn(Modifier.height(180.dp)){items(contacts.take(60)){c->
    TextButton(onClick={name=c.name;number=c.number}){Text("${c.name} • ${c.number}")}}}
  }},confirmButton={TextButton(onClick={if(number.isNotBlank()){saveMap(map+(d to (name.ifEmpty{number} to number)));toast(ctx,"Speed dial $d set ho gaya")};editDigit=null}){Text("Save")}},
   dismissButton={TextButton(onClick={editDigit=null}){Text("Cancel")}})
 }
}

// ---------- Notes & Reminders ----------
@Composable fun NotesScreen(p:Prefs,accent:Color,back:()->Unit){
 val ctx=LocalContext.current;val scope=rememberCoroutineScope()
 var notes by remember(p.notes){mutableStateOf(parseNotes(p.notes))}
 var q by remember{mutableStateOf("")};var editing by remember{mutableStateOf<NoteItem?>(null)};var showNew by remember{mutableStateOf(false)}
 fun save(l:List<NoteItem>){notes=l;scope.launch{ctx.save{this[Keys.notes]=notesJson(l)}}}
 val shown=notes.filter{q.isEmpty()||it.title.contains(q,true)||it.body.contains(q,true)}
 Column(Modifier.fillMaxSize()){BackHeader("Notes & Reminders",accent,back)
 Column(Modifier.padding(horizontal=16.dp)){
  OutlinedTextField(q,{q=it},Modifier.fillMaxWidth(),placeholder={Text("Notes search karo")},leadingIcon={Icon(Icons.Default.Search,null)},singleLine=true,shape=RoundedCornerShape(28.dp))
  Spacer(Modifier.height(10.dp))
  GlassButton("➕ Naya Note / Reminder",accent,Modifier.fillMaxWidth()){showNew=true}
  Spacer(Modifier.height(10.dp))
  if(shown.isEmpty())Text("Koi note nahi hai. Call ke baad ya yahan se note banao, reminder bhi lag sakta hai.",color=Color.White)
  LazyColumn(verticalArrangement=Arrangement.spacedBy(10.dp),contentPadding=PaddingValues(bottom=16.dp)){
   items(shown,key={it.id}){n->
    GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
     Text(n.title,color=Color.White,fontWeight=FontWeight.Bold,fontSize=17.sp)
     if(n.body.isNotEmpty())Text(n.body,color=Color.White.copy(.85f))
     if(n.remindAt>0)Text("⏰ "+SimpleDateFormat("dd MMM, hh:mm a",Locale.ENGLISH).format(Date(n.remindAt)),color=accent,fontSize=13.sp)
     Row{
      TextButton(onClick={editing=n}){Text("Edit")}
      TextButton(onClick={val clip=ctx.getSystemService(ClipboardManager::class.java);clip.setPrimaryClip(ClipData.newPlainText("note",n.title+"\n"+n.body));toast(ctx,"Copy ho gaya")}){Text("Copy")}
      TextButton(onClick={val i=Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT,n.title+"\n"+n.body);ctx.startActivity(Intent.createChooser(i,"Note bhejo"))}){Text("Share")}
      TextButton(onClick={save(notes.filter{it.id!=n.id});toast(ctx,"Note delete ho gaya")}){Text("Delete",color=Color(0xFFFF7A7A))}
     }
    }
   }
  }
 }}
 if(showNew||editing!=null){
  val base=editing
  var title by remember(base?.id,showNew){mutableStateOf(base?.title?:"")}
  var body by remember(base?.id,showNew){mutableStateOf(base?.body?:"")}
  var remindMins by remember(base?.id,showNew){mutableIntStateOf(0)}
  AlertDialog(onDismissRequest={showNew=false;editing=null},title={Text(if(base==null)"Naya Note" else "Note Edit")},text={Column{
   OutlinedTextField(title,{title=it},label={Text("Title")},modifier=Modifier.fillMaxWidth())
   OutlinedTextField(body,{body=it},label={Text("Note")},modifier=Modifier.fillMaxWidth(),minLines=3)
   Spacer(Modifier.height(8.dp));Text("Reminder:",fontWeight=FontWeight.Bold)
   Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){
    listOf(0 to "Nahi",10 to "10 min",60 to "1 ghanta",1440 to "Kal").forEach{(m,l)->
     FilterChip(remindMins==m,{remindMins=m},label={Text(l)})}
   }
  }},confirmButton={TextButton(onClick={
   if(title.isBlank()){toast(ctx,"Title likho")}else{
    val id=base?.id?:System.currentTimeMillis()
    val remindAt=if(remindMins>0)System.currentTimeMillis()+remindMins*60000L else (base?.remindAt?:0)
    val item=NoteItem(id,title,body,remindAt,base?.created?:System.currentTimeMillis())
    save(if(base==null)listOf(item)+notes else notes.map{if(it.id==id)item else it})
    if(remindAt>System.currentTimeMillis())scheduleReminder(ctx,id,title,body,remindAt)
    toast(ctx,"Note save ho gaya ✓");showNew=false;editing=null}
  }){Text("Save")}},dismissButton={TextButton(onClick={showNew=false;editing=null}){Text("Cancel")}})
 }
}

// ---------- Recently Deleted ----------
@Composable fun DeletedScreen(p:Prefs,accent:Color,back:()->Unit){
 val ctx=LocalContext.current;val scope=rememberCoroutineScope()
 val cutoff=System.currentTimeMillis()-p.deletedRetention*86400000L
 var items by remember(p.deletedLogs){mutableStateOf(parseDeleted(p.deletedLogs).filter{it.deletedAt>cutoff})}
 fun save(l:List<DeletedItem>){items=l;scope.launch{ctx.save{this[Keys.deletedLogs]=deletedJson(l)}}}
 Column(Modifier.fillMaxSize()){BackHeader("Recently Deleted",accent,back)
 Column(Modifier.padding(horizontal=16.dp)){
  Text("Delete ki hui call history yahan ${p.deletedRetention} din rehti hai. Restore karne se wapas history me aa jayegi.",color=Color.White.copy(.85f))
  Spacer(Modifier.height(8.dp))
  Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){
   listOf(7,30,90).forEach{d->FilterChip(p.deletedRetention==d,{scope.launch{ctx.save{this[Keys.deletedRetention]=d}}},label={Text("$d din")})}
  }
  Spacer(Modifier.height(10.dp))
  if(items.isEmpty())Text("Koi deleted call nahi hai.",color=Color.White)
  LazyColumn(verticalArrangement=Arrangement.spacedBy(10.dp),contentPadding=PaddingValues(bottom=16.dp)){
   items(items){d->
    GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
     Row(verticalAlignment=Alignment.CenterVertically){
      Avatar(d.name.ifEmpty{d.number},accent);Spacer(Modifier.width(12.dp))
      Column(Modifier.weight(1f)){Text(d.name.ifEmpty{d.number},color=Color.White,fontWeight=FontWeight.Bold)
       Text("${d.number} • ${SimpleDateFormat("dd MMM, hh:mm a",Locale.ENGLISH).format(Date(d.date))}",color=Color.White.copy(.7f),fontSize=12.sp)}
     }
     Row{
      TextButton(onClick={
       try{val v=ContentValues().apply{put(CallLog.Calls.NUMBER,d.number);put(CallLog.Calls.TYPE,d.type);put(CallLog.Calls.DATE,d.date);put(CallLog.Calls.DURATION,d.duration);put(CallLog.Calls.CACHED_NAME,d.name)}
        ctx.contentResolver.insert(CallLog.Calls.CONTENT_URI,v);save(items-d);toast(ctx,"Restore ho gaya ✓")}
       catch(e:Exception){toast(ctx,"Restore nahi hua — default dialer + permission chahiye")}
      }){Text("Restore")}
      TextButton(onClick={save(items-d);toast(ctx,"Hamesha ke liye delete")}){Text("Permanent Delete",color=Color(0xFFFF7A7A))}
     }
    }
   }
  }
  if(items.isNotEmpty())GlassButton("Sab permanent delete karo",Color(0xFFFF7A7A),Modifier.fillMaxWidth()){save(emptyList())}
 }}
}

// ---------- Groups ----------
@Composable fun GroupsScreen(p:Prefs,accent:Color,back:()->Unit){
 val ctx=LocalContext.current;val scope=rememberCoroutineScope()
 var groups by remember(p.groups){mutableStateOf(parseGroups(p.groups))}
 var name by remember{mutableStateOf("")};var member by remember{mutableStateOf("")}
 var q by remember{mutableStateOf("")}
 fun save(l:List<GroupItem>){groups=l;scope.launch{ctx.save{this[Keys.groups]=groupsJson(l)}}}
 Column(Modifier.fillMaxSize()){BackHeader("Groups",accent,back)
 LazyColumn(Modifier.padding(horizontal=16.dp),verticalArrangement=Arrangement.spacedBy(10.dp),contentPadding=PaddingValues(bottom=16.dp)){
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   SectionTitle("Naya Group")
   OutlinedTextField(name,{name=it},label={Text("Group naam (Family, Dost…)")},modifier=Modifier.fillMaxWidth())
   OutlinedTextField(member,{member=it},label={Text("Members ke number, comma se alag")},modifier=Modifier.fillMaxWidth())
   Spacer(Modifier.height(8.dp))
   GlassButton("Group banao",accent){if(name.isBlank())toast(ctx,"Naam likho")else{save(groups+GroupItem(name,member,"",""));name="";member="";toast(ctx,"Group ban gaya ✓")}}
   Text("Group background/ringtone: pehle Video Studio me video ya Call Settings me ringtone chuno, phir group par 'Lagao' dabao.",color=Color.White.copy(.7f),fontSize=12.sp)
  }}
  item{OutlinedTextField(q,{q=it},Modifier.fillMaxWidth(),placeholder={Text("Group search")},singleLine=true,shape=RoundedCornerShape(28.dp))}
  items(groups.filter{q.isEmpty()||it.name.contains(q,true)}){g->
   GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
    Text(g.name,color=Color.White,fontWeight=FontWeight.ExtraBold,fontSize=18.sp)
    Text(g.members.ifEmpty{"Koi member nahi"},color=Color.White.copy(.8f),fontSize=13.sp)
    if(g.bg.isNotEmpty())Text("🎬 Group call background laga hai",color=accent,fontSize=12.sp)
    if(g.ring.isNotEmpty())Text("🔔 Group ringtone lagi hai",color=accent,fontSize=12.sp)
    Row{
     TextButton(onClick={val nums=g.members.split(",").map{it.trim()}.filter{it.isNotEmpty()}
      if(nums.isEmpty())toast(ctx,"Member number daalo")else ctx.startActivity(Intent(Intent.ACTION_SENDTO,Uri.parse("smsto:"+nums.joinToString(";"))))}){Text("Group Message")}
     TextButton(onClick={if(p.videoUri.isEmpty())toast(ctx,"Pehle Video Studio me video chuno")else{save(groups.map{if(it.name==g.name)it.copy(bg=p.videoUri)else it});toast(ctx,"Group background lag gaya")}}) {Text("Video Lagao")}
     TextButton(onClick={if(p.ringtoneUri.isEmpty())toast(ctx,"Pehle Call Settings me ringtone chuno")else{save(groups.map{if(it.name==g.name)it.copy(ring=p.ringtoneUri)else it});toast(ctx,"Group ringtone lag gayi")}}) {Text("Ringtone Lagao")}
    }
    Row{
     TextButton(onClick={val i=Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT,"Group: ${g.name}\n${g.members}");ctx.startActivity(Intent.createChooser(i,"Group share"))}){Text("Share")}
     TextButton(onClick={save(groups-g);toast(ctx,"Group delete")}){Text("Delete",color=Color(0xFFFF7A7A))}
    }
   }
  }
 }}
}

// ---------- Call Backgrounds ----------
@Composable fun BackgroundsScreen(p:Prefs,accent:Color,back:()->Unit,open:(String)->Unit){
 val ctx=LocalContext.current;val scope=rememberCoroutineScope()
 val imgPicker=rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()){uri->
  if(uri!=null){try{ctx.contentResolver.takePersistableUriPermission(uri,Intent.FLAG_GRANT_READ_URI_PERMISSION)}catch(_:Exception){}
   scope.launch{ctx.save{this[Keys.bgImage]=uri.toString();this[Keys.bgCategory]=-1}};toast(ctx,"Call background photo lag gayi ✓")}}
 Column(Modifier.fillMaxSize()){BackHeader("Call Backgrounds",accent,back)
 LazyColumn(Modifier.padding(horizontal=16.dp),verticalArrangement=Arrangement.spacedBy(12.dp),contentPadding=PaddingValues(bottom=16.dp)){
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   SectionTitle("Apni Photo / Video")
   Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){
    GlassButton("Photo chuno",accent){imgPicker.launch(arrayOf("image/*"))}
    GlassButton("Video Studio",accent){open("video")}
   }
   if(p.bgImage.isNotEmpty()){Spacer(Modifier.height(8.dp));GlassButton("Photo hatao",Color(0xFFFF7A7A)){scope.launch{ctx.save{this[Keys.bgImage]=""}}}}
   ToggleRow("Contact ki photo background","Jis contact ki photo hai, call par wahi peeche dikhegi",p.contactImageBg,accent){v->scope.launch{ctx.save{this[Keys.contactImageBg]=v}}}
   LiquidSlider("Background tint / dark",p.bgTint,accent){v->scope.launch{ctx.save{this[Keys.bgTint]=v}}}
   LiquidSlider("Background blur overlay",p.videoBlur,accent){v->scope.launch{ctx.save{this[Keys.videoBlur]=v}}}
   Text("Kisi ek contact ke liye alag video: Video Studio me number daal kar lagao. Group ke liye: Groups screen.",color=Color.White.copy(.7f),fontSize=12.sp)
  }}
  item{SectionTitle("Categories")}
  item{
   LazyVerticalGridBox(p,accent,scope)
  }
 }}
}
@Composable fun LazyVerticalGridBox(p:Prefs,accent:Color,scope:CoroutineScope){
 val ctx=LocalContext.current
 Column(verticalArrangement=Arrangement.spacedBy(10.dp)){
  BG_CATEGORIES.chunked(2).forEach{row->
   Row(horizontalArrangement=Arrangement.spacedBy(10.dp)){
    row.forEach{(name,colors)->
     val idx=BG_CATEGORIES.indexOfFirst{it.first==name}
     Box(Modifier.weight(1f).height(110.dp).clip(RoundedCornerShape(22.dp)).background(Brush.linearGradient(colors))
      .border(if(p.bgCategory==idx)3.dp else 1.dp,if(p.bgCategory==idx)accent else Color.White.copy(.4f),RoundedCornerShape(22.dp))
      .clickable{scope.launch{ctx.save{this[Keys.bgCategory]=idx;this[Keys.bgImage]=""}};toast(ctx,"$name background lag gaya")}.padding(12.dp)){
      Column(Modifier.align(Alignment.BottomStart)){
       Text(name,color=Color.White,fontWeight=FontWeight.Bold)
       Text(if(p.bgCategory==idx)"Applied ✓" else "Tap karke lagao",color=Color.White.copy(.85f),fontSize=11.sp)
      }
     }
    }
    if(row.size==1)Spacer(Modifier.weight(1f))
   }
  }
 }
}

// ---------- Personalize ----------
@Composable fun PersonalizeScreen(p:Prefs,accent:Color,back:()->Unit){
 val ctx=LocalContext.current;val scope=rememberCoroutineScope()
 val tabNames=listOf("Recent","Contacts","Keypad","Favourites","Settings")
 var order by remember(p.tabOrder){mutableStateOf(p.tabOrder.split(",").mapNotNull{it.toIntOrNull()}.ifEmpty{listOf(0,1,2,3,4)})}
 var visible by remember(p.tabVisible){mutableStateOf(p.tabVisible.split(",").mapNotNull{it.toIntOrNull()}.toSet().ifEmpty{setOf(0,1,2,3,4)})}
 fun saveTabs(){scope.launch{ctx.save{this[Keys.tabOrder]=order.joinToString(",");this[Keys.tabVisible]=visible.joinToString(",")}}}
 Column(Modifier.fillMaxSize()){BackHeader("Personalize",accent,back)
 LazyColumn(Modifier.padding(horizontal=16.dp),verticalArrangement=Arrangement.spacedBy(12.dp),contentPadding=PaddingValues(bottom=16.dp)){
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   SectionTitle("Layout Style")
   Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){LAYOUTS.forEachIndexed{i,l->
    FilterChip(p.layout==i,{scope.launch{ctx.save{this[Keys.layout]=i}}},label={Text(l,fontSize=11.sp)})}}
   Spacer(Modifier.height(10.dp));SectionTitle("Contact Avatar Style")
   Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){listOf("Circle","Rounded","Square","Gradient").forEachIndexed{i,l->
    FilterChip(p.avatarStyle==i,{scope.launch{ctx.save{this[Keys.avatarStyle]=i}}},label={Text(l,fontSize=11.sp)})}}
   Spacer(Modifier.height(10.dp));SectionTitle("App Font Size")
   LiquidSlider("Font size",((p.fontScale-0.85f)/0.5f).coerceIn(0f,1f),accent){v->scope.launch{ctx.save{this[Keys.fontScale]=0.85f+v*0.5f}}}
  }}
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   SectionTitle("Tabs — dikhao, order, default")
   order.forEachIndexed{pos,id->
    Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically){
     Checkbox(id in visible,{v->visible=if(v)visible+id else visible-id;if(visible.isEmpty())visible=setOf(2);saveTabs()})
     Text(tabNames[id],color=Color.White,modifier=Modifier.weight(1f))
     IconButton(onClick={if(pos>0){val l=order.toMutableList();val t=l[pos-1];l[pos-1]=l[pos];l[pos]=t;order=l;saveTabs()}}){Icon(Icons.Default.KeyboardArrowUp,"Upar",tint=accent)}
     IconButton(onClick={if(pos<order.size-1){val l=order.toMutableList();val t=l[pos+1];l[pos+1]=l[pos];l[pos]=t;order=l;saveTabs()}}){Icon(Icons.Default.KeyboardArrowDown,"Neeche",tint=accent)}
     FilterChip(p.defaultTab==id,{scope.launch{ctx.save{this[Keys.defaultTab]=id}}},label={Text("Default",fontSize=10.sp)})
    }
   }
   Text("App dobara khulne par default tab khulega.",color=Color.White.copy(.7f),fontSize=12.sp)
  }}
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   SectionTitle("App Icon Badlo")
   Text("Home screen wala icon badal jayega. Thoda time lag sakta hai dikhne me.",color=Color.White.copy(.8f),fontSize=12.sp)
   Spacer(Modifier.height(8.dp))
   val icons=listOf("Default" to ".IconDefault","Neon" to ".IconNeon","Gold" to ".IconGold","Blue" to ".IconBlue","Pink" to ".IconPink","Black" to ".IconBlack")
   Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){icons.take(3).forEach{(label,comp)->
    GlassButton(label,accent){setAppIcon(ctx,comp);toast(ctx,"Icon $label ho gaya")}}}
   Spacer(Modifier.height(8.dp))
   Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){icons.drop(3).forEach{(label,comp)->
    GlassButton(label,accent){setAppIcon(ctx,comp);toast(ctx,"Icon $label ho gaya")}}}
  }}
 }}
}
fun setAppIcon(ctx:Context,chosen:String){
 val all=listOf(".IconDefault",".IconNeon",".IconGold",".IconBlue",".IconPink",".IconBlack")
 all.forEach{comp->
  val state=if(comp==chosen)PackageManager.COMPONENT_ENABLED_STATE_ENABLED else PackageManager.COMPONENT_ENABLED_STATE_DISABLED
  try{ctx.packageManager.setComponentEnabledSetting(ComponentName(ctx,ctx.packageName+comp),state,PackageManager.DONT_KILL_APP)}catch(_:Exception){}
 }
}

// ---------- Call Settings (Jolt wale saare toggles) ----------
@Composable fun CallSettingsScreen(p:Prefs,accent:Color,back:()->Unit){
 val ctx=LocalContext.current;val scope=rememberCoroutineScope()
 val permLauncher=rememberLauncherForActivityResult(ActivityResultContracts.RequestMultiplePermissions()){}
 fun need(vararg perms:String){val missing=perms.filter{ContextCompat.checkSelfPermission(ctx,it)!=PackageManager.PERMISSION_GRANTED}
  if(missing.isNotEmpty())permLauncher.launch(missing.toTypedArray())}
 var ringTarget by remember{mutableStateOf("main")}
 val ringPicker=rememberLauncherForActivityResult(ActivityResultContracts.StartActivityForResult()){res->
  val uri=res.data?.getParcelableExtra<Uri>(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
  if(uri!=null){scope.launch{ctx.save{when(ringTarget){"sim1"->this[Keys.sim1Ring]=uri.toString();"sim2"->this[Keys.sim2Ring]=uri.toString();else->this[Keys.ringtoneUri]=uri.toString()}}}
   toast(ctx,"Ringtone set ho gayi ✓")}}
 val audioPicker=rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()){uri->
  if(uri!=null){try{ctx.contentResolver.takePersistableUriPermission(uri,Intent.FLAG_GRANT_READ_URI_PERMISSION)}catch(_:Exception){}
   scope.launch{ctx.save{when(ringTarget){"sim1"->this[Keys.sim1Ring]=uri.toString();"sim2"->this[Keys.sim2Ring]=uri.toString();else->this[Keys.ringtoneUri]=uri.toString()}}}
   toast(ctx,"Custom audio ringtone set ✓")}}
 fun pickRing(target:String){ringTarget=target
  val i=Intent(RingtoneManager.ACTION_RINGTONE_PICKER).putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE,RingtoneManager.TYPE_RINGTONE)
   .putExtra(RingtoneManager.EXTRA_RINGTONE_TITLE,"Ringtone chuno").putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT,true)
  try{ringPicker.launch(i)}catch(_:Exception){toast(ctx,"Ringtone picker nahi khula")}}
 var status by remember(p.callStatus){mutableStateOf(p.callStatus)}
 var voicemail by remember(p.voicemailNumber){mutableStateOf(p.voicemailNumber)}
 var rejectMsg by remember(p.rejectMsg){mutableStateOf(p.rejectMsg)}
 Column(Modifier.fillMaxSize()){BackHeader("Call Settings",accent,back)
 LazyColumn(Modifier.padding(horizontal=16.dp),verticalArrangement=Arrangement.spacedBy(12.dp),contentPadding=PaddingValues(bottom=16.dp)){
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   SectionTitle("Incoming Call")
   ToggleRow("Flash Alerts","Call aane par torch blink karegi",p.flash,accent){v->if(v)need(Manifest.permission.CAMERA);scope.launch{ctx.save{this[Keys.flash]=v}}}
   ToggleRow("Flip To Silence","Phone ulta rakhne se ring band",p.flipSilence,accent){v->scope.launch{ctx.save{this[Keys.flipSilence]=v}}}
   ToggleRow("Vibrate on Incoming","Ring ke saath vibration",p.vibrateRing,accent){v->scope.launch{ctx.save{this[Keys.vibrateRing]=v}}}
   ToggleRow("Vibrate When Answered","Call uthte hi halki vibration",p.vibrateAnswer,accent){v->scope.launch{ctx.save{this[Keys.vibrateAnswer]=v}}}
   Text("Vibration Style",color=Color.White,fontWeight=FontWeight.SemiBold)
   Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){listOf("Normal","Long","Heartbeat").forEachIndexed{i,l->
    FilterChip(p.vibrationStyle==i,{scope.launch{ctx.save{this[Keys.vibrationStyle]=i}}},label={Text(l,fontSize=11.sp)})}}
   ToggleRow("Caller ID Announcement","Naam bol kar batayega kaun call kar raha hai",p.callerAnnounce,accent){v->scope.launch{ctx.save{this[Keys.callerAnnounce]=v}}}
   ToggleRow("Banner Style Incoming","Phone khula ho toh upar banner, lock ho toh full screen",p.incomingBanner,accent){v->scope.launch{ctx.save{this[Keys.incomingBanner]=v}}}
   ToggleRow("Call Bubble","Call ke time chhota bubble, tap karke wapas call screen",p.callBubble,accent){v->
    scope.launch{ctx.save{this[Keys.callBubble]=v}}
    if(v&&!Settings.canDrawOverlays(ctx)){toast(ctx,"Overlay permission do");ctx.startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,Uri.parse("package:${ctx.packageName}")))}}
   ToggleRow("Show Call Summary","Call khatam hone par summary screen",p.afterCall,accent){v->scope.launch{ctx.save{this[Keys.afterCall]=v}}}
  }}
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   SectionTitle("Auto Reject / Block")
   ToggleRow("Reject Unknown Numbers","Jo contact me nahi, uski call auto cut",p.autoRejectUnknown,accent){v->scope.launch{ctx.save{this[Keys.autoRejectUnknown]=v}}}
   ToggleRow("Reject All Calls","Saari incoming calls auto cut (dhyaan se!)",p.rejectAll,accent){v->scope.launch{ctx.save{this[Keys.rejectAll]=v}}}
   ToggleRow("Hide Blocked Calls","Blocked numbers ki calls history me mat dikhao",p.hideBlocked,accent){v->scope.launch{ctx.save{this[Keys.hideBlocked]=v}}}
   OutlinedTextField(rejectMsg,{rejectMsg=it},label={Text("Auto-reject par SMS message (khali = nahi bhejna)")},modifier=Modifier.fillMaxWidth())
   GlassButton("Message Save Karo",accent){if(rejectMsg.isNotBlank())need(Manifest.permission.SEND_SMS);scope.launch{ctx.save{this[Keys.rejectMsg]=rejectMsg}};toast(ctx,"Save ho gaya")}
  }}
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   SectionTitle("Ringtone / SIM")
   ToggleRow("Use Kadak Ringtone (App Ringer)","System ki jagah app wali ringtone/video sound bajegi",p.appRinger,accent){v->scope.launch{ctx.save{this[Keys.appRinger]=v}}}
   ToggleRow("Call Waiting Sound","Baat karte time dusri call aaye toh beep",p.callWaitingSound,accent){v->scope.launch{ctx.save{this[Keys.callWaitingSound]=v}}}
   ToggleRow("Operator / SIM Name","Call button ke neeche SIM naam dikhao",p.showOperator,accent){v->scope.launch{ctx.save{this[Keys.showOperator]=v}}}
   Spacer(Modifier.height(6.dp))
   Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){GlassButton("Ringtone",accent){pickRing("main")};GlassButton("SIM 1",accent){pickRing("sim1")};GlassButton("SIM 2",accent){pickRing("sim2")}}
   Spacer(Modifier.height(6.dp))
   Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){GlassButton("Custom Audio",accent){ringTarget="main";audioPicker.launch(arrayOf("audio/*"))}
    GlassButton("System Ringtone Badlo",accent){
     if(!Settings.System.canWrite(ctx)){ctx.startActivity(Intent(Settings.ACTION_MANAGE_WRITE_SETTINGS,Uri.parse("package:${ctx.packageName}")))}
     else pickRing("main")}}
   if(p.ringtoneUri.isNotEmpty())Text("Ringtone lagi hai ✓  SIM1: ${if(p.sim1Ring.isNotEmpty())"✓" else "—"}  SIM2: ${if(p.sim2Ring.isNotEmpty())"✓" else "—"}",color=accent,fontSize=12.sp)
  }}
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   SectionTitle("Dialer / Recent / Contacts")
   ToggleRow("Dial Pad Tone","Number dabane par tone baje",p.dialTone,accent){v->scope.launch{ctx.save{this[Keys.dialTone]=v}}}
   ToggleRow("Group Calls in Recent","Ek hi number ki calls (2), (3) karke dikhao",p.groupCalls,accent){v->scope.launch{ctx.save{this[Keys.groupCalls]=v}}}
   ToggleRow("Group Missed Calls","Missed calls bhi group karo",p.groupMissed,accent){v->scope.launch{ctx.save{this[Keys.groupMissed]=v}}}
   ToggleRow("Swipe to Call / Message","Recent/Contacts me swipe karo",p.swipeCall,accent){v->scope.launch{ctx.save{this[Keys.swipeCall]=v}}}
   ToggleRow("Contacts A–Z","Band = Z–A order",p.sortAsc,accent){v->scope.launch{ctx.save{this[Keys.sortAsc]=v}}}
   ToggleRow("System Contact Page","Contact tap par phone wala page khule",p.systemContactPage,accent){v->scope.launch{ctx.save{this[Keys.systemContactPage]=v}}}
   ToggleRow("Proximity Speaker Control","Phone kaan se door = speaker, paas = earpiece",p.proximitySpeaker,accent){v->scope.launch{ctx.save{this[Keys.proximitySpeaker]=v}}}
  }}
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   SectionTitle("Auto Redial")
   ToggleRow("Auto Redial","Outgoing call fail ho toh khud dobara try kare",p.autoRedial,accent){v->scope.launch{ctx.save{this[Keys.autoRedial]=v}}}
   LiquidSlider("Redial delay (${p.autoRedialDelay}s)",p.autoRedialDelay/30f,accent){v->scope.launch{ctx.save{this[Keys.autoRedialDelay]=(v*30).toInt().coerceIn(1,30)}}}
   LiquidSlider("Max tries (${p.autoRedialMax})",p.autoRedialMax/10f,accent){v->scope.launch{ctx.save{this[Keys.autoRedialMax]=(v*10).toInt().coerceIn(1,10)}}}
  }}
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   SectionTitle("Voicemail / Call Status")
   OutlinedTextField(voicemail,{voicemail=it},label={Text("Voicemail number (keypad 1 long-press)")},modifier=Modifier.fillMaxWidth())
   GlassButton("Voicemail Save",accent){scope.launch{ctx.save{this[Keys.voicemailNumber]=voicemail}};toast(ctx,"Save ho gaya")}
   Spacer(Modifier.height(10.dp))
   OutlinedTextField(status,{status=it},label={Text("Mera Call Status (Busy, Driving…)")},modifier=Modifier.fillMaxWidth())
   Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){
    GlassButton("Status Save",accent){scope.launch{ctx.save{this[Keys.callStatus]=status}};toast(ctx,"Status lag gaya")}
    GlassButton("Status Share",accent){val i=Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT,"Mera status: $status — Kadak Dialer");ctx.startActivity(Intent.createChooser(i,"Status share"))}
   }
   Text("Note: Status abhi phone par dikhta/share hota hai. Dusre ke call screen par dikhane ke liye server chahiye, woh fake nahi banaya.",color=Color.White.copy(.7f),fontSize=12.sp)
  }}
 }}
}

// ---------- Backup / Troubleshoot / Performance ----------
fun backupJson(p:Prefs):String{
 val o=JSONObject()
 o.put("app","Kadak Dialer").put("version",2)
 o.put("theme",p.theme).put("anim",p.anim).put("answerStyle",p.answerStyle).put("layout",p.layout)
 o.put("accent",p.accent).put("glassAlpha",p.glassAlpha.toDouble()).put("blur",p.blur.toDouble())
 o.put("snow",p.snow).put("haptics",p.haptics).put("speedDial",p.speedDial)
 o.put("notes",p.notes).put("groups",p.groups).put("deletedLogs",p.deletedLogs)
 o.put("pName",p.pName).put("pPhone",p.pPhone).put("pEmail",p.pEmail).put("pAbout",p.pAbout)
 o.put("callStatus",p.callStatus).put("voicemailNumber",p.voicemailNumber).put("favOrder",p.favOrder)
 o.put("tabOrder",p.tabOrder).put("tabVisible",p.tabVisible).put("defaultTab",p.defaultTab)
 o.put("flash",p.flash).put("flipSilence",p.flipSilence).put("callerAnnounce",p.callerAnnounce)
 o.put("autoRejectUnknown",p.autoRejectUnknown).put("groupCalls",p.groupCalls).put("afterCall",p.afterCall)
 return o.toString(2)
}
@Composable fun BackupScreen(p:Prefs,accent:Color,back:()->Unit){
 val ctx=LocalContext.current;val scope=rememberCoroutineScope();var status by remember{mutableStateOf("")}
 val export=rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("application/json")){uri->
  if(uri!=null){try{ctx.contentResolver.openOutputStream(uri)?.use{it.write(backupJson(p).toByteArray())};status="Backup save ho gaya ✓"}catch(e:Exception){status="Backup fail: ${e.message}"}}}
 val import=rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()){uri->
  if(uri!=null){try{val text=ctx.contentResolver.openInputStream(uri)?.bufferedReader()?.readText()?:""
   val o=JSONObject(text)
   scope.launch{ctx.save{
    this[Keys.theme]=o.optInt("theme",1);this[Keys.anim]=o.optInt("anim",1);this[Keys.answerStyle]=o.optInt("answerStyle",0)
    this[Keys.layout]=o.optInt("layout",0);this[Keys.accent]=o.optInt("accent",-1)
    this[Keys.glassAlpha]=o.optDouble("glassAlpha",.18).toFloat();this[Keys.blur]=o.optDouble("blur",.5).toFloat()
    this[Keys.snow]=o.optBoolean("snow",true);this[Keys.haptics]=o.optBoolean("haptics",true)
    this[Keys.speedDial]=o.optString("speedDial");this[Keys.notes]=o.optString("notes","[]")
    this[Keys.groups]=o.optString("groups","[]");this[Keys.deletedLogs]=o.optString("deletedLogs","[]")
    this[Keys.profileName]=o.optString("pName","Rohit");this[Keys.profilePhone]=o.optString("pPhone")
    this[Keys.profileEmail]=o.optString("pEmail");this[Keys.profileAbout]=o.optString("pAbout","Tech Kadak")
    this[Keys.callStatus]=o.optString("callStatus");this[Keys.voicemailNumber]=o.optString("voicemailNumber")
    this[Keys.favOrder]=o.optString("favOrder");this[Keys.tabOrder]=o.optString("tabOrder","0,1,2,3,4")
    this[Keys.tabVisible]=o.optString("tabVisible","0,1,2,3,4");this[Keys.defaultTab]=o.optInt("defaultTab",2)
    this[Keys.flash]=o.optBoolean("flash");this[Keys.flipSilence]=o.optBoolean("flipSilence")
    this[Keys.callerAnnounce]=o.optBoolean("callerAnnounce");this[Keys.autoRejectUnknown]=o.optBoolean("autoRejectUnknown")
    this[Keys.groupCalls]=o.optBoolean("groupCalls",true);this[Keys.afterCall]=o.optBoolean("afterCall",true)
   }};status="Restore ho gaya ✓"}catch(e:Exception){status="Restore fail — sahi backup file chuno"}}}
 Column(Modifier.fillMaxSize()){BackHeader("Backup & Troubleshoot",accent,back)
 LazyColumn(Modifier.padding(horizontal=16.dp),verticalArrangement=Arrangement.spacedBy(12.dp),contentPadding=PaddingValues(bottom=16.dp)){
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   SectionTitle("Backup & Restore")
   Text("Themes, speed dial, notes, groups, profile aur settings ek file me save honge. File tumhare phone/Drive me jahan chaho rakho.",color=Color.White.copy(.85f))
   Spacer(Modifier.height(8.dp))
   Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){
    GlassButton("Backup Banao",accent){export.launch("kadak-dialer-backup.json")}
    GlassButton("Restore Karo",accent){import.launch(arrayOf("application/json","text/plain","*/*"))}
   }
   if(status.isNotEmpty())Text(status,color=accent)
  }}
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   SectionTitle("Troubleshoot")
   fun check(label:String,ok:Boolean){Text("${if(ok)"✅" else "❌"} $label",color=Color.White)}
   check("Default phone app",isDefaultDialer(ctx))
   check("Contacts permission",ContextCompat.checkSelfPermission(ctx,Manifest.permission.READ_CONTACTS)==PackageManager.PERMISSION_GRANTED)
   check("Call log permission",ContextCompat.checkSelfPermission(ctx,Manifest.permission.READ_CALL_LOG)==PackageManager.PERMISSION_GRANTED)
   check("Call permission",ContextCompat.checkSelfPermission(ctx,Manifest.permission.CALL_PHONE)==PackageManager.PERMISSION_GRANTED)
   check("Notification permission",Build.VERSION.SDK_INT<33||ContextCompat.checkSelfPermission(ctx,Manifest.permission.POST_NOTIFICATIONS)==PackageManager.PERMISSION_GRANTED)
   check("Overlay (call bubble)",Settings.canDrawOverlays(ctx))
   val pm=ctx.getSystemService(PowerManager::class.java)
   check("Battery optimization se bahar",pm.isIgnoringBatteryOptimizations(ctx.packageName))
   Spacer(Modifier.height(8.dp))
   Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){
    GlassButton("Battery Setting",accent){try{ctx.startActivity(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,Uri.parse("package:${ctx.packageName}")))}catch(_:Exception){ctx.startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))}}
    GlassButton("App Settings",accent){ctx.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,Uri.parse("package:${ctx.packageName}")))}
   }
   Text("Incoming call screen na aaye toh: default dialer banao, notification permission do, battery optimization band karo.",color=Color.White.copy(.7f),fontSize=12.sp)
  }}
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   SectionTitle("App Performance")
   val cacheSize=remember{try{ctx.cacheDir.walkTopDown().filter{it.isFile}.sumOf{it.length()}/1024} catch(_:Exception){0}}
   Text("Cache: ${cacheSize} KB",color=Color.White)
   GlassButton("Cache Saaf Karo",accent){try{ctx.cacheDir.deleteRecursively();toast(ctx,"Cache saaf ho gaya")}catch(_:Exception){}}
  }}
 }}
}

// ---------- Audio Recorder + Trimmer ----------
@Composable fun RecorderScreen(p:Prefs,accent:Color,back:()->Unit){
 val ctx=LocalContext.current;val scope=rememberCoroutineScope()
 var recording by remember{mutableStateOf(false)};var recorder by remember{mutableStateOf<MediaRecorder?>(null)}
 var file by remember{mutableStateOf<File?>(null)};var status by remember{mutableStateOf("")}
 var trimUri by remember{mutableStateOf<Uri?>(null)};var durationSec by remember{mutableIntStateOf(30)}
 var startSec by remember{mutableIntStateOf(0)};var endSec by remember{mutableIntStateOf(30)}
 val perm=rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()){granted->if(!granted)toast(ctx,"Mic permission chahiye")}
 val audioPicker=rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()){uri->
  if(uri!=null){trimUri=uri;try{val r=MediaMetadataRetriever();r.setDataSource(ctx,uri)
   durationSec=((r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLong()?:30000)/1000).toInt().coerceAtLeast(1)
   endSec=minOf(30,durationSec);startSec=0;r.release()}catch(_:Exception){}}}
 Column(Modifier.fillMaxSize()){BackHeader("Audio Recorder & Trimmer",accent,back)
 LazyColumn(Modifier.padding(horizontal=16.dp),verticalArrangement=Arrangement.spacedBy(12.dp),contentPadding=PaddingValues(bottom=16.dp)){
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   SectionTitle("Audio Recorder")
   Text("Apni awaaz record karke ringtone banao.",color=Color.White.copy(.85f));Spacer(Modifier.height(8.dp))
   Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){
    if(!recording)GlassButton("● Record",Color(0xFFFF5252)){
     if(ContextCompat.checkSelfPermission(ctx,Manifest.permission.RECORD_AUDIO)!=PackageManager.PERMISSION_GRANTED){perm.launch(Manifest.permission.RECORD_AUDIO)}
     else{val f=File(ctx.filesDir,"rec_${System.currentTimeMillis()}.m4a");file=f
      try{val r=if(Build.VERSION.SDK_INT>=31)MediaRecorder(ctx) else @Suppress("DEPRECATION")MediaRecorder()
       r.setAudioSource(MediaRecorder.AudioSource.MIC);r.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
       r.setAudioEncoder(MediaRecorder.AudioEncoder.AAC);r.setOutputFile(f.absolutePath);r.prepare();r.start()
       recorder=r;recording=true;status="Recording chal rahi hai…"}catch(e:Exception){status="Record nahi hua: ${e.message}"}}}}
    else GlassButton("■ Stop",accent){try{recorder?.stop();recorder?.release()}catch(_:Exception){};recorder=null;recording=false;status="Record ho gaya ✓"}
   }
   file?.let{f->if(!recording){Spacer(Modifier.height(8.dp));Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){
    GlassButton("▶ Suno",accent){try{MediaPlayer().apply{setDataSource(f.absolutePath);prepare();start()}}catch(_:Exception){toast(ctx,"Nahi chala")}}
    GlassButton("Ringtone Set",accent){
     if(!Settings.System.canWrite(ctx)){ctx.startActivity(Intent(Settings.ACTION_MANAGE_WRITE_SETTINGS,Uri.parse("package:${ctx.packageName}")))}
     else status=if(setRingtone(ctx,f))"Ringtone set ho gayi ✓" else "Set nahi hui"}}}}}
  }}
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   SectionTitle("Audio Trimmer (5–30 second)")
   GlassButton("Audio Chuno",accent){audioPicker.launch(arrayOf("audio/*"))}
   if(trimUri!=null){
    Text("Total: ${durationSec}s • Trim: ${startSec}s – ${endSec}s",color=Color.White)
    LiquidSlider("Start (${startSec}s)",if(durationSec>0)startSec.toFloat()/durationSec else 0f,accent){v->startSec=(v*durationSec).toInt().coerceIn(0,maxOf(0,endSec-5))}
    LiquidSlider("End (${endSec}s)",if(durationSec>0)endSec.toFloat()/durationSec else 0f,accent){v->endSec=(v*durationSec).toInt().coerceIn(minOf(durationSec,startSec+5),minOf(durationSec,startSec+30))}
    GlassButton("Trim Karo",accent){status="Trim ho raha hai…";scope.launch(Dispatchers.IO){
     val f=try{trimAudio(ctx,trimUri!!,startSec,endSec)}catch(e:Exception){null}
     withContext(Dispatchers.Main){file=f;status=if(f!=null)"Trim ho gaya ✓ Upar se suno / ringtone set karo" else "Trim fail — dusra audio try karo"}}}
   }
   if(status.isNotEmpty())Text(status,color=accent)
  }}
 }}
}

// ---------- Widget ----------
@Composable fun WidgetScreen(p:Prefs,accent:Color,back:()->Unit){
 val ctx=LocalContext.current;val scope=rememberCoroutineScope()
 val contacts=remember{loadContacts(ctx).filter{it.starred}.ifEmpty{loadContacts(ctx).take(20)}}
 Column(Modifier.fillMaxSize()){BackHeader("Contact Widget",accent,back)
 LazyColumn(Modifier.padding(horizontal=16.dp),verticalArrangement=Arrangement.spacedBy(10.dp),contentPadding=PaddingValues(bottom=16.dp)){
  item{Text("Home screen par Kadak Dialer widget lagao (long-press home screen → Widgets). Neeche se chuno widget par kaun sa contact dikhe — tap karne se call lagegi.",color=Color.White.copy(.9f))}
  if(p.widgetContact.isNotEmpty())item{Text("Abhi widget par: ${p.widgetContact.replace("|"," • ")}",color=accent,fontWeight=FontWeight.Bold)}
  items(contacts){c->
   GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth().clickable{
    scope.launch{ctx.save{this[Keys.widgetContact]="${c.name}|${c.number}"}}
    updateKadakWidget(ctx,c.name,c.number);toast(ctx,"Widget par ${c.name} lag gaya ✓")}){
    Row(verticalAlignment=Alignment.CenterVertically){Avatar(c.name,accent);Spacer(Modifier.width(12.dp))
     Column{Text(c.name,color=Color.White,fontWeight=FontWeight.Bold);Text(c.number,color=Color.White.copy(.7f),fontSize=13.sp)}}
   }
  }
 }}
}
