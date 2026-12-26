package com.techkadak.glassdialer

import android.app.PendingIntent
import android.app.Service
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.IBinder
import android.view.Gravity
import android.view.MotionEvent
import android.view.WindowManager
import android.widget.RemoteViews
import android.widget.TextView

class KadakWidgetProvider:AppWidgetProvider(){
 override fun onUpdate(ctx:Context,mgr:AppWidgetManager,ids:IntArray){
  val prefs=ctx.getSharedPreferences("kadak_widget",Context.MODE_PRIVATE)
  val name=prefs.getString("name","Kadak Dialer")?:"Kadak Dialer"
  val number=prefs.getString("number","")?:""
  ids.forEach{id->mgr.updateAppWidget(id,buildViews(ctx,name,number))}
 }
 companion object{
  fun buildViews(ctx:Context,name:String,number:String):RemoteViews{
   val v=RemoteViews(ctx.packageName,R.layout.widget_contact)
   v.setTextViewText(R.id.widget_name,name)
   v.setTextViewText(R.id.widget_number,if(number.isEmpty())"Tap karke dialer kholo" else number)
   val intent=if(number.isNotEmpty())Intent(Intent.ACTION_CALL,Uri.fromParts("tel",number,null))
    else Intent(ctx,MainActivity::class.java)
   intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
   val pi=PendingIntent.getActivity(ctx,7,intent,PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
   v.setOnClickPendingIntent(R.id.widget_root,pi)
   return v
  }
 }
}
fun updateKadakWidget(ctx:Context,name:String,number:String){
 ctx.getSharedPreferences("kadak_widget",Context.MODE_PRIVATE).edit().putString("name",name).putString("number",number).apply()
 val mgr=AppWidgetManager.getInstance(ctx)
 val ids=mgr.getAppWidgetIds(ComponentName(ctx,KadakWidgetProvider::class.java))
 ids.forEach{id->mgr.updateAppWidget(id,KadakWidgetProvider.buildViews(ctx,name,number))}
}

/** Ongoing call bubble (overlay). Tap = call screen wapas. */
class CallBubbleService:Service(){
 private var wm:WindowManager?=null; private var view:TextView?=null
 override fun onBind(i:Intent?):IBinder?=null
 override fun onCreate(){
  super.onCreate()
  wm=getSystemService(WINDOW_SERVICE) as WindowManager
  val tv=TextView(this).apply{
   text="📞";textSize=26f;setTextColor(Color.BLACK);gravity=Gravity.CENTER
   background=GradientDrawable().apply{shape=GradientDrawable.OVAL;setColor(Color.parseColor("#B6FF3C"));setStroke(3,Color.WHITE)}
  }
  val type=if(Build.VERSION.SDK_INT>=26)WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY else @Suppress("DEPRECATION")WindowManager.LayoutParams.TYPE_PHONE
  val params=WindowManager.LayoutParams(150,150,type,
   WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,PixelFormat.TRANSLUCENT).apply{
   gravity=Gravity.TOP or Gravity.END;x=24;y=220}
  var downX=0f;var downY=0f;var moved=false
  tv.setOnTouchListener{v,e->
   when(e.action){
    MotionEvent.ACTION_DOWN->{downX=e.rawX;downY=e.rawY;moved=false;true}
    MotionEvent.ACTION_MOVE->{
     val dx=(downX-e.rawX).toInt();val dy=(e.rawY-downY).toInt()
     if(kotlin.math.abs(dx)>12||kotlin.math.abs(dy)>12)moved=true
     params.x=dx.coerceAtLeast(0);params.y=(220+dy).coerceAtLeast(0)
     try{wm?.updateViewLayout(v,params)}catch(_:Exception){};true}
    MotionEvent.ACTION_UP->{
     if(!moved){startActivity(Intent(this,InCallActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))}
     true}
    else->false
   }
  }
  view=tv
  try{wm?.addView(tv,params)}catch(_:Exception){stopSelf()}
 }
 override fun onDestroy(){
  try{view?.let{wm?.removeView(it)}}catch(_:Exception){}
  super.onDestroy()
 }
}
