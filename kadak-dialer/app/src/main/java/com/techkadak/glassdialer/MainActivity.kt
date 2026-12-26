package com.techkadak.glassdialer

import android.Manifest
import android.app.Activity
import android.app.role.RoleManager
import android.content.*
import android.content.pm.PackageManager
import android.media.*
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.*
import android.telecom.PhoneAccountHandle
import android.telecom.TelecomManager
import android.view.HapticFeedbackConstants
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.compose.*
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.foundation.lazy.grid.*
import androidx.compose.foundation.shape.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.*
import androidx.compose.ui.draw.*
import androidx.compose.ui.graphics.*
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.*
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.*
import androidx.compose.ui.viewinterop.AndroidView
import androidx.core.content.ContextCompat
import androidx.media3.common.*
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.PlayerView
import kotlinx.coroutines.*
import java.io.File
import java.text.SimpleDateFormat
import java.util.*

class MainActivity:ComponentActivity(){
 override fun onCreate(b:Bundle?){super.onCreate(b);setContent{App()}}
}

fun toast(ctx:Context,s:String){Toast.makeText(ctx,s,Toast.LENGTH_SHORT).show()}

@Composable fun App(){
 val ctx=LocalContext.current
 val p by ctx.prefsFlow().collectAsState(Prefs())
 val t=THEMES[p.theme.coerceIn(0,11)]
 val accent=if(p.accent>=0)Color(p.accent)else t.accent
 var tab by remember{mutableIntStateOf(-1)}
 var plus by remember{mutableStateOf(false)}
 var screen by remember{mutableStateOf("")} // themes, anims, video, profile, about, blocked
 var refresh by remember{mutableIntStateOf(0)}
 val scope=rememberCoroutineScope()
 val permLauncher=rememberLauncherForActivityResult(ActivityResultContracts.RequestMultiplePermissions()){refresh++}
 LaunchedEffect(Unit){
  val need=listOf(Manifest.permission.READ_CONTACTS,Manifest.permission.READ_CALL_LOG,Manifest.permission.CALL_PHONE,Manifest.permission.ANSWER_PHONE_CALLS)
   .filter{ContextCompat.checkSelfPermission(ctx,it)!=PackageManager.PERMISSION_GRANTED}
  if(need.isNotEmpty())permLauncher.launch(need.toTypedArray())
 }
 if(tab<0)tab=p.defaultTab
 AvatarPrefs.style=p.avatarStyle
 val allTabs=listOf("Recent" to Icons.Default.History,"Contacts" to Icons.Default.Person,"Keypad" to Icons.Default.Dialpad,"Favourites" to Icons.Default.Star,"Settings" to Icons.Default.Settings)
 val order=p.tabOrder.split(",").mapNotNull{it.toIntOrNull()}.ifEmpty{listOf(0,1,2,3,4)}
 val visible=p.tabVisible.split(",").mapNotNull{it.toIntOrNull()}.toSet()
 val tabIds=order.filter{it in visible}.ifEmpty{listOf(2)}
 val tabs=tabIds.map{allTabs[it]}
 val density=LocalDensity.current
 CompositionLocalProvider(LocalDensity provides Density(density.density,density.fontScale*p.fontScale)){
 MaterialTheme(colorScheme=darkColorScheme(primary=accent,background=t.bg[0],surface=Color.Transparent,onSurface=Color.White)){
 Background(p,t){
  Column(Modifier.fillMaxSize().statusBarsPadding()){
   Row(Modifier.fillMaxWidth().padding(horizontal=20.dp,vertical=12.dp),verticalAlignment=Alignment.CenterVertically){
    Column(Modifier.weight(1f)){
     Text("Kadak Dialer",color=Color.White,fontSize=26.sp,fontWeight=FontWeight.ExtraBold)
     Text(t.name,color=accent,fontSize=13.sp)
    }
    if(!isDefaultDialer(ctx)) GlassButton("Default banao",accent){
     if(Build.VERSION.SDK_INT>=29){
      val rm=ctx.getSystemService(RoleManager::class.java)
      if(rm.isRoleAvailable(RoleManager.ROLE_DIALER))(ctx as Activity).startActivityForResult(rm.createRequestRoleIntent(RoleManager.ROLE_DIALER),42)
     }else ctx.startActivity(Intent(TelecomManager.ACTION_CHANGE_DEFAULT_DIALER).putExtra(TelecomManager.EXTRA_CHANGE_DEFAULT_DIALER_PACKAGE_NAME,ctx.packageName))
    }
   }
   Box(Modifier.weight(1f)){
    AnimatedContent(screen.ifEmpty{"tab$tab"},transitionSpec={
     (fadeIn(tween(280))+slideInHorizontally(spring(Spring.DampingRatioLowBouncy,Spring.StiffnessLow)){it/6}) togetherWith
     (fadeOut(tween(180))+slideOutHorizontally(tween(240)){-it/8})
    },label="screen"){key->
     when{
      key=="themes"->ThemeStudio(p,t,accent){screen=""}
      key=="anims"->AnimStudio(p,accent){screen=""}
      key=="video"->VideoStudio(p,accent){screen=""}
      key=="profile"->ProfileEditor(p,accent){screen=""}
      key=="about"->AboutScreen(p,t,accent){screen=""}
      key=="blocked"->BlockedScreen(accent){screen=""}
      key=="speed"->SpeedDialScreen(p,accent){screen=""}
      key=="notes"->NotesScreen(p,accent){screen=""}
      key=="deleted"->DeletedScreen(p,accent){screen=""}
      key=="groups"->GroupsScreen(p,accent){screen=""}
      key=="backgrounds"->BackgroundsScreen(p,accent,{screen=""},{screen=it})
      key=="personalize"->PersonalizeScreen(p,accent){screen=""}
      key=="callsettings"->CallSettingsScreen(p,accent){screen=""}
      key=="backup"->BackupScreen(p,accent){screen=""}
      key=="recorder"->RecorderScreen(p,accent){screen=""}
      key=="widget"->WidgetScreen(p,accent){screen=""}
      tab==0->RecentsScreen(p,accent,refresh)
      tab==1->ContactsScreen(p,accent,refresh,false)
      tab==2->KeypadScreen(p,accent,refresh)
      tab==3->ContactsScreen(p,accent,refresh,true)
      else->SettingsScreen(p,t,accent,{screen=it})
     }
    }
    Box(Modifier.align(Alignment.BottomEnd)){ PlusMenu(plus,listOf(
     "New Contact" to {plus=false;ctx.startActivity(Intent(Intent.ACTION_INSERT,ContactsContract.Contacts.CONTENT_URI))},
     "Theme Studio" to {plus=false;screen="themes"},
     "Video Wallpaper" to {plus=false;screen="video"},
     "Call Animations" to {plus=false;screen="anims"},
     "My Profile" to {plus=false;screen="profile"},
     "Speed Dial" to {plus=false;screen="speed"},
     "Notes & Reminder" to {plus=false;screen="notes"},
     "Call Backgrounds" to {plus=false;screen="backgrounds"},
     "Groups" to {plus=false;screen="groups"},
    ),accent)}
   }
   FloatingNav(tabIds.indexOf(tab).coerceAtLeast(0),tabs,accent,plus,{tab=tabIds[it];screen="";plus=false},{plus=!plus})
  }
 }
 }
 }
}

@Composable fun RecentsScreen(p:Prefs,accent:Color,refresh:Int){
 val ctx=LocalContext.current; val clip=LocalClipboardManager.current
 var filter by remember{mutableIntStateOf(0)}; var localRefresh by remember{mutableIntStateOf(0)}
 var q by remember{mutableStateOf("")}; var clearConfirm by remember{mutableStateOf(false)}
 val scope2=rememberCoroutineScope()
 var selected by remember{mutableStateOf<RecentItem?>(null)}
 val recents=remember(refresh,localRefresh){loadRecents(ctx)}
 val contacts=remember(refresh){loadContacts(ctx)}
 val favNums=contacts.filter{it.starred}.map{it.number.filter{c->c.isDigit()}.takeLast(10)}.toSet()
 val blockedNums=remember(refresh){val set=mutableSetOf<String>();try{ctx.contentResolver.query(BlockedNumberContract.BlockedNumbers.CONTENT_URI,arrayOf(BlockedNumberContract.BlockedNumbers.COLUMN_ORIGINAL_NUMBER),null,null,null)?.use{c->while(c.moveToNext())set+=normNum(c.getString(0)?:"")}}catch(_:Exception){};set}
 val filtered=recents.filter{(q.isEmpty()||it.name.contains(q,true)||it.number.contains(q))&&(!p.hideBlocked||normNum(it.number) !in blockedNums)&&when(filter){1->it.type==CallLog.Calls.MISSED_TYPE;2->it.type==CallLog.Calls.INCOMING_TYPE;3->it.type==CallLog.Calls.OUTGOING_TYPE;4->normNum(it.number) in favNums;else->true}}
 val shown=if(p.groupCalls){val seen=mutableMapOf<String,RecentItem>();val counts=mutableMapOf<String,Int>()
   filtered.forEach{r->val k=normNum(r.number)+if(p.groupMissed||r.type!=CallLog.Calls.MISSED_TYPE)"" else "-m"+r.id
    counts[k]=(counts[k]?:0)+1;if(k !in seen)seen[k]=r}
   seen.entries.map{(k,r)->r.copy(count=counts[k]?:1)} }else filtered
 Column(Modifier.fillMaxSize().padding(horizontal=16.dp)){
  Row(verticalAlignment=Alignment.CenterVertically){
   OutlinedTextField(q,{q=it},Modifier.weight(1f),placeholder={Text("Recent search karo")},leadingIcon={Icon(Icons.Default.Search,null)},singleLine=true,shape=RoundedCornerShape(28.dp))
   IconButton(onClick={clearConfirm=true}){Icon(Icons.Default.DeleteSweep,"Clear all",tint=Color(0xFFFF7A7A))}
  }
  Spacer(Modifier.height(8.dp))
  LazyRow(horizontalArrangement=Arrangement.spacedBy(8.dp)){
   items(listOf("All","Missed","Incoming","Outgoing","Favourites").withIndex().toList()){(i,l)->
    FilterChip(filter==i,{filter=i},label={Text(l)})
   }
  }
  Spacer(Modifier.height(10.dp))
  if(shown.isEmpty())GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){Text("Koi call history nahi hai. Permission di hai toh calls yahan dikhengi.",color=Color.White)}
  LazyColumn(verticalArrangement=Arrangement.spacedBy(10.dp),contentPadding=PaddingValues(bottom=16.dp)){
   items(shown,key={it.id}){r->
    GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth().animateItem().swipeCallText(p.swipeCall,{placeCall(ctx,r.number)},{ctx.startActivity(Intent(Intent.ACTION_SENDTO,Uri.parse("smsto:${r.number}")))}).clickable{selected=r}){
     Row(verticalAlignment=Alignment.CenterVertically){
      Avatar(r.name.ifEmpty{r.number},accent)
      Spacer(Modifier.width(12.dp))
      Column(Modifier.weight(1f)){
       Text(r.name.ifEmpty{r.number}+if(r.count>1)" (${r.count})" else "",color=if(r.type==CallLog.Calls.MISSED_TYPE)Color(0xFFFF7A7A)else Color.White,fontWeight=FontWeight.Bold)
       Text("${when(r.type){1->"Incoming";2->"Outgoing";3->"Missed";5->"Rejected";else->"Call"}} • ${SimpleDateFormat("dd MMM, hh:mm a",Locale.ENGLISH).format(Date(r.date))} • ${r.duration}s",color=Color.White.copy(.75f),fontSize=12.sp)
      }
      IconButton(onClick={placeCall(ctx,r.number)}){Icon(Icons.Default.Call,"Call",tint=accent)}
      IconButton(onClick={ctx.startActivity(Intent(Intent.ACTION_SENDTO,Uri.parse("smsto:${r.number}")))}){Icon(Icons.Default.Message,"SMS",tint=Color.White)}
     }
    }
   }
  }
 }

 selected?.let{r->
  AlertDialog(onDismissRequest={selected=null},title={Text(r.name.ifEmpty{r.number})},text={Text(r.number)},
   confirmButton={TextButton(onClick={placeCall(ctx,r.number);selected=null}){Text("Call")}},
   dismissButton={Column{
    Row{TextButton(onClick={ctx.startActivity(Intent(Intent.ACTION_SENDTO,Uri.parse("smsto:${r.number}")));selected=null}){Text("Message")}
     TextButton(onClick={clip.setText(androidx.compose.ui.text.AnnotatedString(r.number));toast(ctx,"Number copy ho gaya");selected=null}){Text("Copy")}}
    Row{TextButton(onClick={ctx.startActivity(Intent(Intent.ACTION_INSERT,ContactsContract.Contacts.CONTENT_URI).putExtra(ContactsContract.Intents.Insert.PHONE,r.number));selected=null}){Text("Add Contact")}
     TextButton(onClick={try{val v=ContentValues().apply{put(BlockedNumberContract.BlockedNumbers.COLUMN_ORIGINAL_NUMBER,r.number)}
       ctx.contentResolver.insert(BlockedNumberContract.BlockedNumbers.CONTENT_URI,v);toast(ctx,"Block ho gaya")}catch(e:Exception){toast(ctx,"Block ke liye default dialer banao")};selected=null}){Text("Block")}}
    Row{TextButton(onClick={
      val item=NoteItem(System.currentTimeMillis(),"Call note: "+r.name.ifEmpty{r.number},"Number: ${r.number}",0,System.currentTimeMillis())
      scope2.launch{ctx.save{this[Keys.notes]=notesJson(listOf(item)+parseNotes(p.notes))}};toast(ctx,"Note ban gaya — Notes me dekho");selected=null}){Text("Add Note")}
     TextButton(onClick={ctx.startActivity(Intent(Intent.ACTION_SENDTO,Uri.parse("smsto:${r.number}")).putExtra("sms_body","Hey, just wanted to discuss something. No problem if you are busy."));selected=null}){Text("Call Reason SMS")}}
    TextButton(onClick={try{ctx.contentResolver.delete(CallLog.Calls.CONTENT_URI,"${CallLog.Calls._ID}=?",arrayOf(r.id.toString()))
      val del=DeletedItem(r.name,r.number,r.type,r.date,r.duration,System.currentTimeMillis())
      scope2.launch{ctx.save{this[Keys.deletedLogs]=deletedJson(listOf(del)+parseDeleted(p.deletedLogs))}}
      localRefresh++;toast(ctx,"Recently Deleted me gaya")}catch(e:Exception){toast(ctx,"Delete nahi hua — permission check karo")};selected=null}){Text("Delete from history",color=Color(0xFFFF7A7A))}
   }})
 }
 if(clearConfirm){
  AlertDialog(onDismissRequest={clearConfirm=false},title={Text("Saari call history saaf karein?")},
   text={Text("Saari calls Recently Deleted me chali jayengi, wahan se restore ho sakti hain.")},
   confirmButton={TextButton(onClick={
    try{val dels=recents.map{DeletedItem(it.name,it.number,it.type,it.date,it.duration,System.currentTimeMillis())}
     scope2.launch{ctx.save{this[Keys.deletedLogs]=deletedJson(dels+parseDeleted(p.deletedLogs))}}
     ctx.contentResolver.delete(CallLog.Calls.CONTENT_URI,null,null);localRefresh++;toast(ctx,"History saaf — Recently Deleted me hai")}
    catch(e:Exception){toast(ctx,"Clear nahi hua — default dialer + permission chahiye")}
    clearConfirm=false}){Text("Haan, saaf karo",color=Color(0xFFFF7A7A))}},
   dismissButton={TextButton(onClick={clearConfirm=false}){Text("Cancel")}})
 }
}

@Composable fun ContactsScreen(p:Prefs,accent:Color,refresh:Int,favOnly:Boolean){
 val ctx=LocalContext.current; val scope=rememberCoroutineScope()
 var q by remember{mutableStateOf("")}; var localRefresh by remember{mutableIntStateOf(0)}
 val favOrderList=p.favOrder.split(",").filter{it.isNotEmpty()}
 val contacts=remember(refresh,localRefresh,p.sortAsc,p.favOrder){loadContacts(ctx)}.filter{(!favOnly||it.starred)&&(q.isEmpty()||it.name.contains(q,true)||it.number.contains(q))}
  .let{list->if(favOnly&&favOrderList.isNotEmpty())list.sortedBy{val i=favOrderList.indexOf(normNum(it.number));if(i<0)999 else i}
   else if(p.sortAsc)list.sortedBy{it.name.lowercase()} else list.sortedByDescending{it.name.lowercase()}}
 var selected by remember{mutableStateOf<ContactItem?>(null)}
 Column(Modifier.fillMaxSize().padding(horizontal=16.dp)){
  Row(verticalAlignment=Alignment.CenterVertically){
   OutlinedTextField(q,{q=it},Modifier.weight(1f),placeholder={Text(if(favOnly)"Search favourites" else "Search contacts")},leadingIcon={Icon(Icons.Default.Search,null)},singleLine=true,shape=RoundedCornerShape(28.dp))
   Spacer(Modifier.width(8.dp))
   Box(Modifier.size(52.dp).clip(CircleShape).background(accent).clickable{ctx.startActivity(Intent(Intent.ACTION_INSERT,ContactsContract.Contacts.CONTENT_URI))},contentAlignment=Alignment.Center){
    Icon(Icons.Default.PersonAdd,"New Contact",tint=Color.Black)}
  }
  Spacer(Modifier.height(10.dp))
  if(contacts.isEmpty())GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){Text(if(favOnly)"Koi favourite nahi. Contacts me star dabao." else "Contacts nahi mile. Permission check karo.",color=Color.White)}
  LazyColumn(verticalArrangement=Arrangement.spacedBy(10.dp),contentPadding=PaddingValues(bottom=16.dp)){
   items(contacts,key={it.id}){c->
    GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth().animateItem().swipeCallText(p.swipeCall,{placeCall(ctx,c.number)},{ctx.startActivity(Intent(Intent.ACTION_SENDTO,Uri.parse("smsto:${c.number}")))}).clickable{
     if(p.systemContactPage)ctx.startActivity(Intent(Intent.ACTION_VIEW,ContentUris.withAppendedId(ContactsContract.Contacts.CONTENT_URI,c.contactId))) else selected=c}){
     Row(verticalAlignment=Alignment.CenterVertically){
      Avatar(c.name,accent); Spacer(Modifier.width(12.dp))
      Column(Modifier.weight(1f)){Text(c.name,color=Color.White,fontWeight=FontWeight.Bold);Text(c.number,color=Color.White.copy(.75f),fontSize=13.sp)}
      if(favOnly){Column{
       IconButton(onClick={val cur=contacts.map{normNum(it.number)}.toMutableList();val i=cur.indexOf(normNum(c.number))
        if(i>0){val t=cur[i-1];cur[i-1]=cur[i];cur[i]=t;scope.launch{ctx.save{this[Keys.favOrder]=cur.joinToString(",")}}}}){Icon(Icons.Default.KeyboardArrowUp,"Upar",tint=accent,modifier=Modifier.size(20.dp))}
       IconButton(onClick={val cur=contacts.map{normNum(it.number)}.toMutableList();val i=cur.indexOf(normNum(c.number))
        if(i>=0&&i<cur.size-1){val t=cur[i+1];cur[i+1]=cur[i];cur[i]=t;scope.launch{ctx.save{this[Keys.favOrder]=cur.joinToString(",")}}}}){Icon(Icons.Default.KeyboardArrowDown,"Neeche",tint=accent,modifier=Modifier.size(20.dp))}
      }}
      IconButton(onClick={
       try{val v=ContentValues().apply{put(ContactsContract.Contacts.STARRED,if(c.starred)0 else 1)}
        ctx.contentResolver.update(ContentUris.withAppendedId(ContactsContract.Contacts.CONTENT_URI,c.contactId),v,null,null);localRefresh++
       }catch(e:Exception){toast(ctx,"Favourite change nahi hua")}
      }){Icon(if(c.starred)Icons.Default.Star else Icons.Default.StarBorder,"Fav",tint=accent)}
      IconButton(onClick={placeCall(ctx,c.number)}){Icon(Icons.Default.Call,"Call",tint=accent)}
     }
    }
   }
  }
 }
 selected?.let{c->
  AlertDialog(onDismissRequest={selected=null},title={Text(c.name)},text={Text(c.number)},
   confirmButton={TextButton(onClick={placeCall(ctx,c.number);selected=null}){Text("Call")}},
   dismissButton={Row{
    TextButton(onClick={ctx.startActivity(Intent(Intent.ACTION_SENDTO,Uri.parse("smsto:${c.number}")));selected=null}){Text("Message")}
    TextButton(onClick={ctx.startActivity(Intent(Intent.ACTION_VIEW,ContentUris.withAppendedId(ContactsContract.Contacts.CONTENT_URI,c.contactId)));selected=null}){Text("Edit / View")}
    TextButton(onClick={
     try{val uri=Uri.withAppendedPath(BlockedNumberContract.BlockedNumbers.CONTENT_URI,"")
      val v=ContentValues().apply{put(BlockedNumberContract.BlockedNumbers.COLUMN_ORIGINAL_NUMBER,c.number)}
      ctx.contentResolver.insert(BlockedNumberContract.BlockedNumbers.CONTENT_URI,v);toast(ctx,"Block ho gaya (default dialer par kaam karega)")
     }catch(e:Exception){toast(ctx,"Block ke liye Kadak Dialer ko default banao")}
     selected=null}){Text("Block")}
   }})
 }
}

@OptIn(ExperimentalFoundationApi::class)
@Composable fun KeypadScreen(p:Prefs,accent:Color,refresh:Int){
 val ctx=LocalContext.current; val view=LocalView.current; val clip=LocalClipboardManager.current
 var number by rememberSaveable{mutableStateOf("")}
 var simDialog by remember{mutableStateOf(false)}
 val contacts=remember(refresh){loadContacts(ctx)}
 val suggestions=if(number.length>=2)contacts.filter{t9(it.name).contains(number)||it.number.filter{c->c.isDigit()}.contains(number)}.take(2)else emptyList()
 val scopeK=rememberCoroutineScope()
 fun callWithSim(){
  if(number.isEmpty()){toast(ctx,"Pehle number dial karo");return}
  val tm=ctx.getSystemService(TelecomManager::class.java)
  val accounts=try{tm.callCapablePhoneAccounts}catch(_:Exception){emptyList()}
  val always=p.alwaysSim.lines().firstOrNull{normNum(it.substringBefore("|"))==normNum(number)}?.substringAfter("|")
  val alwaysAccount=accounts.firstOrNull{it.id==always}
  when{
   alwaysAccount!=null->placeCall(ctx,number,alwaysAccount)
   accounts.size>1->simDialog=true
   else->placeCall(ctx,number)
  }
 }
 Column(Modifier.fillMaxSize().padding(horizontal=22.dp),horizontalAlignment=Alignment.CenterHorizontally){
  // Fixed-height number area: layout kabhi hilta nahi, number hamesha yahi dikhta hai
  Box(Modifier.fillMaxWidth().height(64.dp),contentAlignment=Alignment.Center){
   Text(number.ifEmpty{"Number dial karo"},color=if(number.isEmpty())Color.White.copy(.55f) else Color.White,
    fontSize=when{number.length>15->22.sp;number.length>11->28.sp;else->36.sp},
    fontWeight=FontWeight.ExtraBold,maxLines=1,
    modifier=Modifier.combinedClickable(onClick={},onLongClick={if(number.isNotEmpty()){clip.setText(androidx.compose.ui.text.AnnotatedString(number));toast(ctx,"Copy ho gaya")}}))
  }
  // Fixed-height suggestions area (2 rows reserve) taaki keypad upar-neeche na ho
  Box(Modifier.fillMaxWidth().height(118.dp)){
   Column{
    suggestions.forEach{c->
     Row(Modifier.fillMaxWidth().height(52.dp).clip(RoundedCornerShape(18.dp)).background(Color.White.copy(.14f)).clickable{number=c.number.filter{ch->ch.isDigit()||ch=='+'}}.padding(horizontal=10.dp),verticalAlignment=Alignment.CenterVertically){
      Avatar(c.name,accent,36);Spacer(Modifier.width(10.dp))
      Column{Text(c.name,color=Color.White,fontWeight=FontWeight.Bold,maxLines=1);Text(c.number,color=Color.White.copy(.7f),fontSize=12.sp,maxLines=1)}
     };Spacer(Modifier.height(6.dp))
    }
   }
  }
  val keys=listOf(listOf("1" to "","2" to "ABC","3" to "DEF"),listOf("4" to "GHI","5" to "JKL","6" to "MNO"),listOf("7" to "PQRS","8" to "TUV","9" to "WXYZ"),listOf("*" to "","0" to "+","#" to ""))
  keys.forEach{row->
   Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceEvenly){
    row.forEach{(k,sub)->
     Box(Modifier.size(74.dp).clip(CircleShape)
      .background(Brush.linearGradient(listOf(Color.White.copy(p.glassAlpha+.10f),Color.White.copy(p.glassAlpha*.4f))))
      .border(1.dp,Color.White.copy(.4f),CircleShape)
      .combinedClickable(onClick={
        if(p.haptics)view.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP)
        if(p.dialTone){try{ToneGenerator(AudioManager.STREAM_DTMF,60).startTone(when(k){"*"->ToneGenerator.TONE_DTMF_S;"#"->ToneGenerator.TONE_DTMF_P;else->k.toIntOrNull()?:0},120)}catch(_:Exception){}}
        if(number.length<20)number+=k
       },onLongClick={
        when{
         k=="0"&&number.length<20->number+="+"
         k=="1"->{
          if(p.voicemailNumber.isNotEmpty())placeCall(ctx,p.voicemailNumber)
          else try{ctx.startActivity(Intent(Intent.ACTION_CALL,Uri.parse("voicemail:")))}catch(_:Exception){toast(ctx,"Voicemail number Call Settings me daalo")}}
         number.isEmpty()&&speedMap(p.speedDial).containsKey(k)->{
          val e=speedMap(p.speedDial)[k]!!;toast(ctx,"Speed dial: ${e.first}");placeCall(ctx,e.second)}
        }
       }),
      contentAlignment=Alignment.Center){
      Column(horizontalAlignment=Alignment.CenterHorizontally){Text(k,color=Color.White,fontSize=28.sp,fontWeight=FontWeight.Bold);if(sub.isNotEmpty())Text(sub,color=accent,fontSize=10.sp)}
     }
    }
   };Spacer(Modifier.height(10.dp))
  }
  // Bottom row: Paste | Call | bada saaf Backspace (long-press = pura saaf)
  Row(Modifier.fillMaxWidth().padding(bottom=6.dp),horizontalArrangement=Arrangement.SpaceEvenly,verticalAlignment=Alignment.CenterVertically){
   Column(horizontalAlignment=Alignment.CenterHorizontally){
    Box(Modifier.size(58.dp).clip(CircleShape).background(Color.White.copy(.16f)).border(1.dp,Color.White.copy(.4f),CircleShape)
     .clickable{val t=clip.getText()?.text;if(t.isNullOrEmpty())toast(ctx,"Clipboard khaali hai")else{number=t.filter{c->c.isDigit()||c=='+'||c=='*'||c=='#'};toast(ctx,"Paste ho gaya")}},
     contentAlignment=Alignment.Center){Icon(Icons.Default.ContentPaste,"Paste",tint=Color.White)}
    Text("Paste",color=Color.White.copy(.8f),fontSize=11.sp)
   }
   Column(horizontalAlignment=Alignment.CenterHorizontally){
    Box(Modifier.size(72.dp).clip(CircleShape).background(Brush.linearGradient(listOf(Color(0xFF2BFF7A),Color(0xFF00B84F)))).clickable{callWithSim()},contentAlignment=Alignment.Center){
     Icon(Icons.Default.Call,"Call",tint=Color.White,modifier=Modifier.size(34.dp))
    }
    Text("Call",color=Color.White.copy(.8f),fontSize=11.sp)
    if(p.showOperator){val tm2=ctx.getSystemService(TelecomManager::class.java)
     val labels=try{tm2.callCapablePhoneAccounts.mapIndexed{i,a->"SIM${i+1}: ${tm2.getPhoneAccount(a)?.label?:""}"}}catch(_:Exception){emptyList()}
     if(labels.size>1)Text(labels.joinToString("  •  "),color=accent,fontSize=10.sp,maxLines=1)}
   }
   Column(horizontalAlignment=Alignment.CenterHorizontally){
    Box(Modifier.size(58.dp).clip(CircleShape)
     .background(if(number.isEmpty())Color.White.copy(.06f) else Color(0xFFFF5252).copy(.85f))
     .border(1.dp,Color.White.copy(.4f),CircleShape)
     .combinedClickable(onClick={
       if(p.haptics)view.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP)
       number=number.dropLast(1)
      },onLongClick={number="";toast(ctx,"Pura number saaf ho gaya")}),
     contentAlignment=Alignment.Center){Icon(Icons.Default.Backspace,"Number kaato",tint=Color.White,modifier=Modifier.size(28.dp))}
    Text("Kaato",color=Color.White.copy(.8f),fontSize=11.sp)
   }
  }
  // Extra options row: Add Contact / Message / Clear
  Row(Modifier.fillMaxWidth().padding(bottom=4.dp),horizontalArrangement=Arrangement.SpaceEvenly){
   TextButton(onClick={if(number.isEmpty())toast(ctx,"Pehle number dial karo")else ctx.startActivity(Intent(Intent.ACTION_INSERT,ContactsContract.Contacts.CONTENT_URI).putExtra(ContactsContract.Intents.Insert.PHONE,number))}){Text("➕ Add Contact",color=accent)}
   TextButton(onClick={if(number.isEmpty())toast(ctx,"Pehle number dial karo")else ctx.startActivity(Intent(Intent.ACTION_SENDTO,Uri.parse("smsto:$number")))}){Text("💬 Message",color=accent)}
   TextButton(onClick={number=""}){Text("✕ Clear",color=Color(0xFFFF7A7A))}
  }
 }
 if(simDialog){
  val tm=ctx.getSystemService(TelecomManager::class.java)
  val accounts=try{tm.callCapablePhoneAccounts}catch(_:Exception){emptyList<PhoneAccountHandle>()}
  AlertDialog(onDismissRequest={simDialog=false},title={Text("SIM chuno")},text={Column{
   accounts.forEachIndexed{i,a->TextButton(onClick={simDialog=false;placeCall(ctx,number,a)}){Text("SIM ${i+1} — ${tm.getPhoneAccount(a)?.label?:""}")}}
   Spacer(Modifier.height(6.dp))
   Text("Hamesha is number ke liye SIM yaad rakho:",fontSize=12.sp)
   accounts.forEachIndexed{i,a->TextButton(onClick={simDialog=false
     scopeK.launch{ctx.save{val old=this[Keys.alwaysSim]?:""
      this[Keys.alwaysSim]=(old.lines().filter{normNum(it.substringBefore("|"))!=normNum(number)}+("$number|${a.id}")).joinToString("\n")}}
     toast(ctx,"SIM ${i+1} yaad ho gaya");placeCall(ctx,number,a)}){Text("Hamesha SIM ${i+1}")}}
  }},confirmButton={TextButton(onClick={simDialog=false}){Text("Cancel")}})
 }
}

@Composable fun SettingsScreen(p:Prefs,t:GlassTheme,accent:Color,open:(String)->Unit){
 val ctx=LocalContext.current; val scope=rememberCoroutineScope()
 LazyColumn(Modifier.fillMaxSize().padding(horizontal=16.dp),verticalArrangement=Arrangement.spacedBy(12.dp),contentPadding=PaddingValues(bottom=16.dp)){
  item{GlassCard(p,t,Modifier.fillMaxWidth()){
   Row(verticalAlignment=Alignment.CenterVertically){Avatar(p.pName,accent,60);Spacer(Modifier.width(12.dp))
    Column(Modifier.weight(1f)){Text(p.pName,color=Color.White,fontSize=20.sp,fontWeight=FontWeight.Bold);Text(p.pAbout,color=accent)}
    GlassButton("Edit",accent){open("profile")}}
  }}
  item{GlassCard(p,t,Modifier.fillMaxWidth()){
   Text("Appearance",color=Color.White,fontWeight=FontWeight.ExtraBold,fontSize=18.sp);Spacer(Modifier.height(8.dp))
   Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){GlassButton("12 Themes",accent){open("themes")};GlassButton("Animations",accent){open("anims")}}
   Spacer(Modifier.height(8.dp));GlassButton("Video Wallpaper Studio",accent){open("video")}
   LiquidSlider("Glass transparency",p.glassAlpha,accent){v->scope.launch{ctx.save{this[Keys.glassAlpha]=v}}}
   LiquidSlider("Blur strength",p.blur,accent){v->scope.launch{ctx.save{this[Keys.blur]=v}}}
   Text("Accent colour",color=Color.White);Row(horizontalArrangement=Arrangement.spacedBy(10.dp)){
    listOf(0xFFB6FF3C,0xFF54D8FF,0xFFFF2FB3,0xFFFFC46B,0xFFB78CFF,0xFF34F5A5).forEach{c->
     Box(Modifier.size(36.dp).clip(CircleShape).background(Color(c)).border(2.dp,Color.White.copy(.6f),CircleShape).clickable{scope.launch{ctx.save{this[Keys.accent]=c.toInt()}}})
    }
    TextButton(onClick={scope.launch{ctx.save{this[Keys.accent]=-1}}}){Text("Theme wala")}
   }
  }}
  item{GlassCard(p,t,Modifier.fillMaxWidth()){
   Text("Snowfall",color=Color.White,fontWeight=FontWeight.ExtraBold,fontSize=18.sp)
   Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween,verticalAlignment=Alignment.CenterVertically){
    Text("Snowfall on/off",color=Color.White);Switch(p.snow,{v->scope.launch{ctx.save{this[Keys.snow]=v}}})}
   LiquidSlider("Snow intensity",p.snowLevel,accent){v->scope.launch{ctx.save{this[Keys.snowLevel]=v}}}
   LiquidSlider("Snow speed",p.snowSpeed,accent){v->scope.launch{ctx.save{this[Keys.snowSpeed]=v}}}
   LiquidSlider("Snow size",p.snowSize,accent){v->scope.launch{ctx.save{this[Keys.snowSize]=v}}}
  }}
  item{GlassCard(p,t,Modifier.fillMaxWidth()){
   Text("Kadak Features",color=Color.White,fontWeight=FontWeight.ExtraBold,fontSize=18.sp);Spacer(Modifier.height(8.dp))
   listOf("⚡ Speed Dial" to "speed","📝 Notes & Reminders" to "notes","🗑 Recently Deleted" to "deleted",
    "👥 Groups" to "groups","🖼 Call Backgrounds" to "backgrounds","🎨 Personalize (Layout/Tabs/Icon)" to "personalize",
    "📞 Call Settings (Flash/Flip/Auto-Reject)" to "callsettings","🎙 Audio Recorder & Trimmer" to "recorder",
    "🧩 Contact Widget" to "widget","💾 Backup & Troubleshoot" to "backup").forEach{(label,key)->
    Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).clickable{open(key)}.padding(vertical=11.dp,horizontal=6.dp),verticalAlignment=Alignment.CenterVertically){
     Text(label,color=Color.White,modifier=Modifier.weight(1f),fontWeight=FontWeight.SemiBold)
     Icon(Icons.Default.KeyboardArrowRight,"Open",tint=accent)}}
  }}
  item{GlassCard(p,t,Modifier.fillMaxWidth()){
   Text("General",color=Color.White,fontWeight=FontWeight.ExtraBold,fontSize=18.sp)
   Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween,verticalAlignment=Alignment.CenterVertically){
    Text("Haptic feedback",color=Color.White);Switch(p.haptics,{v->scope.launch{ctx.save{this[Keys.haptics]=v}}})}
   Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween,verticalAlignment=Alignment.CenterVertically){
    Text("Reduce motion",color=Color.White);Switch(p.reduceMotion,{v->scope.launch{ctx.save{this[Keys.reduceMotion]=v}}})}
   Text(if(isDefaultDialer(ctx))"Kadak Dialer default phone app hai ✓" else "Default phone app nahi hai — upar wala button dabao",color=accent)
   Spacer(Modifier.height(8.dp))
   Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){
    GlassButton("Blocked numbers",accent){open("blocked")}
    GlassButton("About",accent){open("about")}
   }
  }}
 }
}

@Composable fun BackHeader(title:String,accent:Color,back:()->Unit){
 Row(Modifier.fillMaxWidth().padding(horizontal=16.dp,vertical=6.dp),verticalAlignment=Alignment.CenterVertically){
  IconButton(onClick=back){Icon(Icons.Default.ArrowBack,"Back",tint=Color.White)}
  Text(title,color=Color.White,fontSize=22.sp,fontWeight=FontWeight.ExtraBold)
 }
}
@Composable fun ThemeStudio(p:Prefs,current:GlassTheme,accent:Color,back:()->Unit){
 val ctx=LocalContext.current;val scope=rememberCoroutineScope()
 Column(Modifier.fillMaxSize()){BackHeader("Theme Studio — 12 Themes",accent,back)
 LazyVerticalGrid(GridCells.Fixed(2),Modifier.padding(horizontal=16.dp),horizontalArrangement=Arrangement.spacedBy(12.dp),verticalArrangement=Arrangement.spacedBy(12.dp),contentPadding=PaddingValues(bottom=16.dp)){
  itemsIndexed(THEMES){i,th->
   Column(Modifier.clip(RoundedCornerShape(24.dp)).background(Brush.linearGradient(th.bg)).border(if(p.theme==i)2.dp else 1.dp,if(p.theme==i)th.accent else Color.White.copy(.35f),RoundedCornerShape(24.dp)).padding(14.dp)){
    if(th.snow)Text("❄ ❄ ❄",color=Color.White)
    Box(Modifier.fillMaxWidth().height(54.dp).clip(RoundedCornerShape(16.dp)).background(Color.White.copy(.22f)).border(1.dp,Color.White.copy(.5f),RoundedCornerShape(16.dp)),contentAlignment=Alignment.Center){
     Text("123 456",color=Color.White,fontWeight=FontWeight.Bold)}
    Spacer(Modifier.height(8.dp));Text(th.name,color=Color.White,fontWeight=FontWeight.Bold,fontSize=14.sp)
    Spacer(Modifier.height(8.dp))
    GlassButton(if(p.theme==i)"Applied ✓" else "Apply Theme",th.accent,Modifier.fillMaxWidth()){
     scope.launch{ctx.save{this[Keys.theme]=i;if(th.snow)this[Keys.snow]=true}};toast(ctx,"${th.name} lag gaya")}
   }
  }
 }}
}
@Composable fun AnimStudio(p:Prefs,accent:Color,back:()->Unit){
 val ctx=LocalContext.current;val scope=rememberCoroutineScope();var test by remember{mutableIntStateOf(-1)}
 Column(Modifier.fillMaxSize()){BackHeader("Answering Style Studio",accent,back)
 LazyColumn(Modifier.padding(horizontal=16.dp),verticalArrangement=Arrangement.spacedBy(10.dp),contentPadding=PaddingValues(bottom=16.dp)){
  itemsIndexed(ANSWER_STYLES){i,name->
   GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
    Row(verticalAlignment=Alignment.CenterVertically){
     Column(Modifier.weight(1f)){Text(name,color=Color.White,fontWeight=FontWeight.Bold)
      Text(if(p.answerStyle==i)"Abhi ye chal raha hai" else "Answer / reject style ${i+1}",color=Color.White.copy(.7f),fontSize=12.sp)}
     TextButton(onClick={test=i}){Text("Test")}
     GlassButton(if(p.answerStyle==i)"Applied" else "Apply",accent){scope.launch{ctx.save{this[Keys.answerStyle]=i;this[Keys.anim]=i}};toast(ctx,"Answering style lag gaya")}
    }
    AnimatedVisibility(test==i){CallControls(i,accent,preview=true,onAnswer={toast(ctx,"Answer test ✓")},onReject={toast(ctx,"Reject test ✓")})}
   }
  }
 }}
}
@Composable fun ProfileEditor(p:Prefs,accent:Color,back:()->Unit){
 val ctx=LocalContext.current;val scope=rememberCoroutineScope()
 var name by remember(p.pName){mutableStateOf(p.pName)};var phone by remember(p.pPhone){mutableStateOf(p.pPhone)}
 var email by remember(p.pEmail){mutableStateOf(p.pEmail)};var about by remember(p.pAbout){mutableStateOf(p.pAbout)}
 val photoPicker=rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()){uri->
  if(uri!=null){try{ctx.contentResolver.takePersistableUriPermission(uri,Intent.FLAG_GRANT_READ_URI_PERMISSION)}catch(_:Exception){}
   scope.launch{ctx.save{this[Keys.profilePhoto]=uri.toString()}}}}
 Column(Modifier.fillMaxSize()){BackHeader("My Profile",accent,back)
 LazyColumn(Modifier.padding(horizontal=16.dp),verticalArrangement=Arrangement.spacedBy(12.dp)){
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   Column(Modifier.fillMaxWidth(),horizontalAlignment=Alignment.CenterHorizontally){
    Avatar(name,accent,92);Spacer(Modifier.height(8.dp))
    Text(name,color=Color.White,fontSize=24.sp,fontWeight=FontWeight.ExtraBold);Text(about,color=accent)
    if(phone.isNotEmpty())Text(phone,color=Color.White.copy(.8f))
    Spacer(Modifier.height(8.dp));GlassButton("Photo chuno",accent){photoPicker.launch(arrayOf("image/*"))}
   }}}
  item{GlassCard(p,THEMES[p.theme],Modifier.fillMaxWidth()){
   OutlinedTextField(name,{name=it},label={Text("Display name")},modifier=Modifier.fillMaxWidth())
   OutlinedTextField(phone,{phone=it},label={Text("Phone number")},modifier=Modifier.fillMaxWidth())
   OutlinedTextField(email,{email=it},label={Text("Email")},modifier=Modifier.fillMaxWidth())
   OutlinedTextField(about,{about=it},label={Text("About / status")},modifier=Modifier.fillMaxWidth())
   Spacer(Modifier.height(10.dp))
   GlassButton("Save Profile",accent,Modifier.fillMaxWidth()){
    scope.launch{ctx.save{this[Keys.profileName]=name;this[Keys.profilePhone]=phone;this[Keys.profileEmail]=email;this[Keys.profileAbout]=about}}
    toast(ctx,"Profile save ho gaya ✓")}
  }}
 }}
}
@Composable fun AboutScreen(p:Prefs,t:GlassTheme,accent:Color,back:()->Unit){
 Column(Modifier.fillMaxSize()){BackHeader("About",accent,back)
  GlassCard(p,t,Modifier.fillMaxWidth().padding(horizontal=16.dp)){
   Column(Modifier.fillMaxWidth(),horizontalAlignment=Alignment.CenterHorizontally){
    Avatar("R",accent,90);Spacer(Modifier.height(10.dp))
    Text("Kadak Dialer",color=Color.White,fontSize=26.sp,fontWeight=FontWeight.ExtraBold)
    Text("Created by: Rohit",color=accent,fontSize=18.sp,fontWeight=FontWeight.Bold)
    Text("Version 1.1.0 (Build 3)",color=Color.White.copy(.8f))
    Spacer(Modifier.height(10.dp))
    Text("Premium Liquid Glass dialer — 12 themes, snowfall, video caller wallpaper, ringtone extraction aur 12 call animations. Tumhara data phone par hi rehta hai, koi server par nahi jata.",color=Color.White)
    Spacer(Modifier.height(8.dp));Text("© Rohit — Tech Kadak",color=Color.White.copy(.7f),fontSize=12.sp)
   }}}
}
@Composable fun BlockedScreen(accent:Color,back:()->Unit){
 val ctx=LocalContext.current;var refresh by remember{mutableIntStateOf(0)}
 val blocked=remember(refresh){val l=mutableListOf<Pair<Long,String>>()
  try{ctx.contentResolver.query(BlockedNumberContract.BlockedNumbers.CONTENT_URI,arrayOf(BlockedNumberContract.BlockedNumbers.COLUMN_ID,BlockedNumberContract.BlockedNumbers.COLUMN_ORIGINAL_NUMBER),null,null,null)?.use{c->
   while(c.moveToNext())l+=c.getLong(0) to (c.getString(1)?:"")}}catch(_:Exception){};l}
 Column(Modifier.fillMaxSize()){BackHeader("Blocked Numbers",accent,back)
  if(blocked.isEmpty())Text("Koi number block nahi hai. (Block list ke liye Kadak Dialer default hona chahiye)",color=Color.White,modifier=Modifier.padding(16.dp))
  LazyColumn(Modifier.padding(horizontal=16.dp),verticalArrangement=Arrangement.spacedBy(8.dp)){
   items(blocked){(id,num)->Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(18.dp)).background(Color.White.copy(.14f)).padding(14.dp),verticalAlignment=Alignment.CenterVertically){
    Text(num,color=Color.White,modifier=Modifier.weight(1f))
    TextButton(onClick={try{ctx.contentResolver.delete(ContentUris.withAppendedId(BlockedNumberContract.BlockedNumbers.CONTENT_URI,id),null,null);refresh++}catch(_:Exception){}}){Text("Unblock")}
   }}
  }}
}
