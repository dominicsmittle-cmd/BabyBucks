package com.babybucks.game

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlin.random.Random

private data class Item(val name:String,val cost:Double,val price:Double,val emoji:String)
private data class Customer(val name:String,val quote:String,val offer:Double,val mood:String)

class MainActivity : ComponentActivity() {
 override fun onCreate(savedInstanceState:Bundle?) {
  super.onCreate(savedInstanceState)
  val prefs=getSharedPreferences("save",MODE_PRIVATE)
  setContent {
   var cash by remember { mutableDoubleStateOf(prefs.getFloat("cash",20f).toDouble()) }
   var sold by remember { mutableIntStateOf(prefs.getInt("sold",0)) }
   var rep by remember { mutableIntStateOf(prefs.getInt("rep",50)) }
   var day by remember { mutableIntStateOf(prefs.getInt("day",1)) }
   var stock0 by remember { mutableIntStateOf(8) }; var stock1 by remember { mutableIntStateOf(10) }; var stock2 by remember { mutableIntStateOf(3) }
   var customer by remember { mutableStateOf<Customer?>(null) }
   var chosen by remember { mutableIntStateOf(0) }
   var status by remember { mutableStateOf("A sunny day. Let's make some money!") }
   val items=listOf(Item("Lemonade",.25,1.0,"🍋"),Item("Candy bar",.70,1.25,"🍫"),Item("Mystery DVD",1.50,3.0,"📀"))
   fun save(){ prefs.edit().putFloat("cash",cash.toFloat()).putInt("sold",sold).putInt("rep",rep).putInt("day",day).apply() }
   fun visitor(){
    val item=Random.nextInt(3); chosen=item
    val offer=(items[item].price*listOf(.35,.5,.65,.8,.9,1.0,1.25).random()*100).toInt()/100.0
    val names=listOf("Marty","Aunt Linda","Skateboard kid","Mr. Pickles","The bargain boss","Tina")
    val moods=listOf("Friendly","CHEAP","In a hurry","Dramatic","Suspicious")
    val lines=listOf("What's the best you can do?","I'll give you $%.2f. Take it or leave it.".format(offer),"Can I get a friend discount?","I found this cheaper in my imagination.","Throw in something free and we have a deal!")
    customer=Customer(names.random(),lines.random(),offer,moods.random())
    status="A customer wandered up to your stand."
   }
   LaunchedEffect(Unit){ while(true){ delay(10000); if(customer==null) visitor() } }
   MaterialTheme(colorScheme=lightColorScheme(primary=Color(0xFF985B49),secondary=Color(0xFF66835D),background=Color(0xFFFFF3E7))) {
    Column(Modifier.fillMaxSize().background(Color(0xFFFFF3E7)).padding(12.dp)) {
     Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween,verticalAlignment=Alignment.CenterVertically){
      Column { Text("BABY BUCKS",fontSize=25.sp,fontWeight=FontWeight.Black,color=Color(0xFF8D4F40)); Text("Neighborhood hustle • Day $day",fontSize=12.sp) }
      Surface(color=Color(0xFFE2EBCF),shape=RoundedCornerShape(14.dp)){ Text("$"+"%.2f".format(cash),Modifier.padding(12.dp),fontWeight=FontWeight.Bold,color=Color(0xFF355D3B)) }
     }
     Spacer(Modifier.height(8.dp))
     Canvas(Modifier.fillMaxWidth().height(185.dp)){
      drawRect(Color(0xFFE9D1C4),size=size)
      drawRect(Color(0xFFF4E4D8),size=Size(size.width,size.height*.48f))
      drawRect(Color(0xFFB9C98D),topLeft=Offset(0f,size.height*.48f),size=Size(size.width,size.height*.32f))
      drawRect(Color(0xFF88847F),topLeft=Offset(0f,size.height*.80f),size=Size(size.width,size.height*.20f))
      drawRect(Color(0xFFF5E8D9),topLeft=Offset(size.width*.29f,size.height*.12f),size=Size(size.width*.42f,size.height*.40f))
      drawRect(Color(0xFF9B6558),topLeft=Offset(size.width*.25f,size.height*.06f),size=Size(size.width*.50f,size.height*.09f))
      drawRect(Color(0xFF9B6558),topLeft=Offset(size.width*.46f,size.height*.30f),size=Size(size.width*.08f,size.height*.22f))
      drawCircle(Color(0xFF819966),30f,Offset(size.width*.88f,size.height*.27f))
      drawRect(Color(0xFF9B674B),topLeft=Offset(size.width*.07f,size.height*.61f),size=Size(size.width*.25f,size.height*.17f))
      for(i in 0..5) drawRect(if(i%2==0) Color(0xFFC97870) else Color.White,topLeft=Offset(size.width*(.07f+i*.041f),size.height*.54f),size=Size(size.width*.021f,size.height*.08f))
      drawRect(Color(0xFF6B8B66),topLeft=Offset(size.width*.53f,size.height*.64f),size=Size(15f,32f))
      drawCircle(if(customer==null) Color(0xFFD9A080) else if(angry) Color(0xFFE34B43) else when(customer?.mood){ "CHEAP"->Color(0xFFFFD34E); "In a hurry"->Color(0xFFFF9A42); "Dramatic"->Color(0xFFB58AD9); "Suspicious"->Color(0xFF7D9DCE); else->Color(0xFF75B985) },9f,Offset(size.width*.54f,size.height*.62f))
     }
     Spacer(Modifier.height(7.dp))
     Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween){ Chip("📦 Sold $sold"); Chip("⭐ Rep $rep"); Chip("🗓️ Day $day") }
     Spacer(Modifier.height(8.dp)); Text("YOUR STAND",fontWeight=FontWeight.Bold,color=Color(0xFF805346))
     Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){
      items.forEachIndexed { i,p -> Card(Modifier.weight(1f),colors=CardDefaults.cardColors(containerColor=Color.White)){ Column(Modifier.padding(7.dp),horizontalAlignment=Alignment.CenterHorizontally){
       Text(p.emoji,fontSize=24.sp); Text(p.name,fontSize=11.sp,fontWeight=FontWeight.Bold); Text("Cost $%.2f".format(p.cost),fontSize=10.sp,color=Color.Gray)
       Text("Stock "+listOf(stock0,stock1,stock2)[i],fontSize=10.sp); Text("Price $%.2f".format(p.price),fontSize=11.sp,color=Color(0xFF47734A))
      } } }
     }
     Spacer(Modifier.height(8.dp))
     Card(Modifier.fillMaxWidth(),colors=CardDefaults.cardColors(containerColor=Color(0xFFFFE8C9))){
      Column(Modifier.padding(11.dp)){
       Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween){ Text("🚶 CUSTOMER",fontWeight=FontWeight.Bold); Text(customer?.mood ?: "Nobody here",fontSize=12.sp) }
       Text(customer?.let { it.name+": \""+it.quote+"\"" } ?: "The sidewalk is quiet. Call somebody over!",fontSize=14.sp)
       if(customer!=null){
        val c=customer!!; val item=items[chosen]; val margin=c.offer-item.cost
        Text("Offer $%.2f  •  Your cost $%.2f".format(c.offer,item.cost),fontSize=12.sp)
        Text(if(margin<0) "⚠️ Accepting loses you $%.2f!".format(-margin) else "Potential profit: $%.2f".format(margin),fontWeight=FontWeight.Bold,color=if(margin<0) Color(0xFFB33B36) else Color(0xFF387346))
        Row(horizontalArrangement=Arrangement.spacedBy(5.dp)){
         Button(onClick={
          val available=when(chosen){0->stock0;1->stock1;else->stock2}
          if(available<=0){status="Sold out! Restock first."}else{
           cash+=c.offer
           when(chosen){0->stock0--;1->stock1--;else->stock2--}
           sold++; rep=(rep+if(margin<0)-4 else 2).coerceIn(0,100)
           status=if(margin<0) "They got you! You sold below cost." else "Cha-ching! Sale complete."
           customer=null; save()
          }
         },Modifier.weight(1f)){Text("Accept")}
         OutlinedButton(onClick={ customer=c.copy(offer=(c.offer+.25).coerceAtMost(item.price)); status="You countered with 25¢ more." },Modifier.weight(1f)){Text("+$0.25")}
         OutlinedButton(onClick={customer=null;rep=(rep-1).coerceAtLeast(0);status="They walked away.";save()},Modifier.weight(1f)){Text("No deal")}
        }
       }else Button(onClick={visitor()},Modifier.fillMaxWidth()){Text("📣 Call over a customer")}
      }
     }
     Spacer(Modifier.height(5.dp)); Text(status,fontSize=12.sp,color=Color(0xFF795C4E))
     Row(horizontalArrangement=Arrangement.spacedBy(7.dp)){
      OutlinedButton(onClick={if(cash>=2.0){cash-=2;stock0+=5;stock1+=3;stock2++;status="Restocked for $2.00.";save()}else status="Not enough cash!"},Modifier.weight(1f)){Text("🛒 Restock $2")}
      Button(onClick={day++;customer=null;rep=(rep+2).coerceAtMost(100);status="A new day begins!";save()},Modifier.weight(1f)){Text("🌙 End day")}
     }
     Text("Watch your costs. Sometimes no deal is better than a bad deal!",fontSize=10.sp,color=Color.Gray)
    }
   }
  }
 }
}

@Composable private fun Chip(text:String){ Surface(color=Color(0xFFEADFD0),shape=RoundedCornerShape(10.dp)){ Text(text,Modifier.padding(horizontal=8.dp,vertical=6.dp),fontSize=11.sp,fontWeight=FontWeight.SemiBold) } }
