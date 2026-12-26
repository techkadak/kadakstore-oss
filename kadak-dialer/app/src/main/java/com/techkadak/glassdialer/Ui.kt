package com.techkadak.glassdialer

import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.draw.*
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.*
import kotlin.math.*
import kotlin.random.Random

@Composable fun GlassCard(p:Prefs,t:GlassTheme,modifier:Modifier=Modifier,content:@Composable ColumnScope.()->Unit){
 val accent=if(p.accent>=0)Color(p.accent)else t.accent
 Column(modifier.clip(RoundedCornerShape(24.dp))
  .background(Brush.linearGradient(listOf(Color.White.copy(alpha=p.glassAlpha+.06f),Color.White.copy(alpha=p.glassAlpha*.45f))))
  .border(1.dp,Brush.linearGradient(listOf(Color.White.copy(.55f),accent.copy(.25f),Color.White.copy(.12f))),RoundedCornerShape(24.dp))
  .padding(when(p.layout){1->10.dp;2->12.dp;3->14.dp;else->16.dp}),content=content)
}
@Composable fun GlassButton(text:String,accent:Color,modifier:Modifier=Modifier,onClick:()->Unit){
 var pressed by remember{mutableStateOf(false)}
 val scale by animateFloatAsState(if(pressed).94f else 1f,spring(Spring.DampingRatioMediumBouncy,Spring.StiffnessMedium),label="btn")
 Box(modifier.scale(scale).clip(RoundedCornerShape(50)).background(Brush.horizontalGradient(listOf(accent,accent.copy(.65f))))
  .clickable{pressed=true;onClick()}.padding(horizontal=20.dp,vertical=12.dp),contentAlignment=Alignment.Center){
  Text(text,color=Color.Black,fontWeight=FontWeight.Bold)
 }
 LaunchedEffect(pressed){if(pressed){kotlinx.coroutines.delay(140);pressed=false}}
}
@Composable fun Snowfall(p:Prefs){
 if(!p.snow)return
 val count=(30+p.snowLevel*110).toInt()
 val flakes=remember(count){List(count){Triple(Random.nextFloat(),Random.nextFloat(),.4f+Random.nextFloat())}}
 val tr=rememberInfiniteTransition(label="snow")
 val time by tr.animateFloat(0f,1f,infiniteRepeatable(tween((26000-18000*p.snowSpeed).toInt().coerceAtLeast(4000),easing=LinearEasing),RepeatMode.Restart),label="t")
 Canvas(Modifier.fillMaxSize()){
  flakes.forEach{(x,y,s)->
   val yy=((y+time*s)%1f)*size.height
   val xx=x*size.width+sin((time*6.28f*s)+x*20f)*18f
   drawCircle(Color.White.copy(alpha=.35f+.5f*s/1.4f),radius=(1.5f+p.snowSize*4f)*s,center=Offset(xx,yy))
  }
 }
}
@Composable fun Background(p:Prefs,t:GlassTheme,content:@Composable BoxScope.()->Unit){
 val shift=rememberInfiniteTransition(label="bg")
 val off by shift.animateFloat(0f,1f,infiniteRepeatable(tween(14000,easing=LinearEasing),RepeatMode.Reverse),label="off")
 Box(Modifier.fillMaxSize().background(Brush.linearGradient(t.bg,start=Offset(off*300f,0f),end=Offset(1000f,1600f)))){
  // aurora glow blobs
  Canvas(Modifier.fillMaxSize()){
   drawCircle(t.accent.copy(.16f),radius=size.width*.55f,center=Offset(size.width*(.2f+off*.5f),size.height*.16f))
   drawCircle(Color.White.copy(.07f),radius=size.width*.4f,center=Offset(size.width*.85f,size.height*.75f))
  }
  if(t.snow||p.snow)Snowfall(p)
  content()
 }
}
@Composable fun LiquidSlider(label:String,value:Float,accent:Color,onChange:(Float)->Unit){
 Column{ Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween){
   Text(label,color=Color.White); Text("${(value*100).toInt()}%",color=accent,fontWeight=FontWeight.Bold)}
  Slider(value=value,onValueChange=onChange,colors=SliderDefaults.colors(thumbColor=accent,activeTrackColor=accent,inactiveTrackColor=Color.White.copy(.25f)))
 }
}
object AvatarPrefs{var style:Int=0}
@Composable fun Avatar(name:String,accent:Color,size:Int=52){
 val shape=when(AvatarPrefs.style){1->RoundedCornerShape(16.dp);2->RoundedCornerShape(4.dp);else->CircleShape}
 Box(Modifier.size(size.dp).clip(shape).background(Brush.linearGradient(listOf(accent,accent.copy(.45f)))).border(1.dp,Color.White.copy(.5f),shape),contentAlignment=Alignment.Center){
  Text(name.trim().take(1).uppercase().ifEmpty{"?"},color=Color.Black,fontWeight=FontWeight.ExtraBold,fontSize=(size/2.4).sp)
 }
}
/** Floating glass bottom nav with morphing indicator + plus button that morphs into menu (reference video style). */
@Composable fun FloatingNav(tab:Int,tabs:List<Pair<String,ImageVector>>,accent:Color,plusOpen:Boolean,onTab:(Int)->Unit,onPlus:()->Unit){
 Row(Modifier.fillMaxWidth().padding(horizontal=14.dp,vertical=10.dp),verticalAlignment=Alignment.Bottom){
  Box(Modifier.weight(1f).clip(RoundedCornerShape(36.dp))
   .background(Color.Black.copy(.38f)).border(1.dp,Color.White.copy(.28f),RoundedCornerShape(36.dp)).padding(6.dp)){
   Row(Modifier.fillMaxWidth()){
    tabs.forEachIndexed{i,(label,icon)->
     val sel=i==tab
     val w by animateFloatAsState(if(sel)1.55f else 1f,spring(Spring.DampingRatioLowBouncy,Spring.StiffnessLow),label="navw")
     val bg by animateColorAsState(if(sel)Color.White.copy(.92f) else Color.Transparent,tween(320),label="navbg")
     Box(Modifier.weight(w).clip(RoundedCornerShape(30.dp)).background(bg).clickable{onTab(i)}.padding(vertical=9.dp),contentAlignment=Alignment.Center){
      Column(horizontalAlignment=Alignment.CenterHorizontally){
       Icon(icon,label,tint=if(sel)Color.Black else Color.White,modifier=Modifier.size(22.dp))
       AnimatedVisibility(sel,enter=fadeIn()+expandVertically(spring(Spring.DampingRatioMediumBouncy)),exit=fadeOut()+shrinkVertically()){
        Text(label,color=Color.Black,fontSize=10.sp,fontWeight=FontWeight.Bold)
       }
      }
     }
    }
   }
  }
  Spacer(Modifier.width(10.dp))
  val rot by animateFloatAsState(if(plusOpen)135f else 0f,spring(Spring.DampingRatioMediumBouncy,Spring.StiffnessLow),label="plus")
  val ps by animateFloatAsState(if(plusOpen)1.12f else 1f,spring(Spring.DampingRatioMediumBouncy),label="pluss")
  Box(Modifier.size(60.dp).scale(ps).rotate(rot).clip(CircleShape)
   .background(Brush.linearGradient(listOf(Color.White,accent.copy(.8f))))
   .border(1.dp,Color.White.copy(.7f),CircleShape).clickable{onPlus()},contentAlignment=Alignment.Center){
   Text("+",fontSize=30.sp,color=Color.Black,fontWeight=FontWeight.Light)
  }
 }
}
@Composable fun PlusMenu(open:Boolean,items:List<Pair<String,()->Unit>>,accent:Color){
 AnimatedVisibility(open,enter=fadeIn(tween(200))+scaleIn(spring(Spring.DampingRatioMediumBouncy,Spring.StiffnessLow),transformOrigin=TransformOrigin(.9f,1f))+slideInVertically{it/3},
  exit=fadeOut(tween(160))+scaleOut(tween(200),transformOrigin=TransformOrigin(.9f,1f))){
  Column(Modifier.padding(end=18.dp,bottom=4.dp).width(230.dp).clip(RoundedCornerShape(28.dp))
   .background(Color.White.copy(.92f)).border(1.dp,Color.White,RoundedCornerShape(28.dp)).padding(10.dp)){
   items.forEachIndexed{i,(label,act)->
    var vis by remember{mutableStateOf(false)}
    LaunchedEffect(open){vis=false;kotlinx.coroutines.delay(i*55L);vis=true}
    AnimatedVisibility(vis,enter=fadeIn()+slideInHorizontally{it/2}){
     Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(18.dp)).clickable{act()}.padding(12.dp),verticalAlignment=Alignment.CenterVertically){
      Box(Modifier.size(34.dp).clip(CircleShape).background(accent.copy(.35f)),contentAlignment=Alignment.Center){Text(label.take(1),fontWeight=FontWeight.Bold,color=Color.Black)}
      Spacer(Modifier.width(10.dp)); Text(label,color=Color.Black,fontWeight=FontWeight.SemiBold)
     }
    }
   }
  }
 }
}

/** Swipe right = call, swipe left = message (Jolt style). */
fun Modifier.swipeCallText(enabled:Boolean,onCall:()->Unit,onMessage:()->Unit):Modifier=
 if(!enabled)this else this.pointerInput(Unit){
  var total=0f
  androidx.compose.foundation.gestures.detectHorizontalDragGestures(
   onDragStart={total=0f},
   onDragEnd={when{total>140f->onCall();total<-140f->onMessage()};total=0f},
   onHorizontalDrag={_,d->total+=d})
 }
