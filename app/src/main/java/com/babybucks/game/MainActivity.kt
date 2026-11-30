package com.babybucks.game

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlin.random.Random

private data class Item(val name: String, val cost: Double, val price: Double, val emoji: String)
private data class Customer(val name: String, val quote: String, val offer: Double, val mood: String, val counters: Int = 0)
private data class Pedestrian(val id: Int, val x: Float, val direction: Int, val outfit: Int, val laneY: Float, val speed: Float, val gait: Float = 0f)
private val cream = Color(0xFFFF91B3)
private val ink = Color(0xFF263E36)
private val rust = Color(0xFF805478)
private val sage = Color(0xFF6F8C63)
private val cardWhite = Color(0xFFFFF8E9)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val prefs = getSharedPreferences("save", MODE_PRIVATE)
        setContent {
            var cash by remember { mutableDoubleStateOf(prefs.getFloat("cash", 20f).toDouble()) }
            var sold by remember { mutableIntStateOf(prefs.getInt("sold", 0)) }
            var rep by remember { mutableIntStateOf(prefs.getInt("rep", 50)) }
            var day by remember { mutableIntStateOf(prefs.getInt("day", 1)) }
            var stock0 by remember { mutableIntStateOf(8) }
            var stock1 by remember { mutableIntStateOf(10) }
            var stock2 by remember { mutableIntStateOf(3) }
            var customer by remember { mutableStateOf<Customer?>(null) }
            var chosen by remember { mutableIntStateOf(0) }
            var status by remember { mutableStateOf("A fresh morning. Let's open for business!") }
            var dayProgress by remember { mutableFloatStateOf(0f) }
            var walkPhase by remember { mutableFloatStateOf(0f) }
            val pedestrians = remember { mutableStateListOf<Pedestrian>() }
            var nextPedestrianId by remember { mutableIntStateOf(0) }
            var peopleSinceCustomer by remember { mutableIntStateOf(0) }
            var nextCustomerAfter by remember { mutableIntStateOf(Random.nextInt(1, 6)) }
            var customerVisualMood by remember { mutableStateOf<String?>(null) }
            var customerWalkProgress by remember { mutableFloatStateOf(0f) }
            var customerApproachFromRight by remember { mutableStateOf(false) }
            var reportOpen by remember { mutableStateOf(false) }
            var insideHome by remember { mutableStateOf(false) }
            var dailyRevenue by remember { mutableDoubleStateOf(0.0) }
            var dailyCosts by remember { mutableDoubleStateOf(0.0) }
            var dailyRestock by remember { mutableDoubleStateOf(0.0) }
            val items = listOf(Item("Lemonade", .25, 1.00, "🍋"), Item("Candy bar", .70, 1.25, "🍫"), Item("Mystery DVD", 1.50, 3.00, "📀"))

            fun save() {
                prefs.edit().putFloat("cash", cash.toFloat()).putInt("sold", sold).putInt("rep", rep).putInt("day", day).apply()
            }
            fun visitor() {
                if (dayProgress >= 1f || customer != null || customerVisualMood != null) return
                val item = Random.nextInt(3)
                chosen = item
                // Each visitor has a personality that shapes their opening offer.
                val mood = listOf("Friendly", "CHEAP", "In a hurry", "Dramatic", "Suspicious").random()
                val offerRange = when (mood) {
                    "Friendly" -> listOf(.90, 1.0, 1.0, 1.25)
                    "CHEAP" -> listOf(.35, .50, .50, .65)
                    "In a hurry" -> listOf(.80, .90, 1.0, 1.0)
                    "Dramatic" -> listOf(.50, .65, .90, 1.25)
                    else -> listOf(.50, .65, .80, .90)
                }
                val offer = (items[item].price * offerRange.random() * 100).toInt() / 100.0
                val quote = when (mood) {
                    "Friendly" -> listOf("You have the good stuff! What's the damage?", "I'll support the neighborhood.").random()
                    "CHEAP" -> listOf("I have 43 cents and a dream.", "What's your absolute lowest price?", "I found this cheaper in my imagination.").random()
                    "In a hurry" -> listOf("Quick, quick! I have places to be!", "I can do one offer. Make it fast!").random()
                    "Dramatic" -> listOf("This purchase will change my entire life!", "I shall pay... if the vibes are right.").random()
                    else -> listOf("Is this legally lemonade?", "Why are you looking at me like that?").random()
                }
                customer = Customer(listOf("Marty", "Aunt Linda", "Skateboard kid", "Mr. Pickles", "The bargain boss", "Tina").random(), quote, offer, mood)
                customerVisualMood = mood
                customerWalkProgress = 0f
                customerApproachFromRight = Random.nextBoolean()
                status = "A customer wandered up to your stand."
            }
            fun closeDay() {
                if (reportOpen) return
                customer = null
                dayProgress = 1f
                reportOpen = true
                status = "The sun went down. Time to count the day's business."
                save()
            }
            fun startNextDay() {
                day++
                dayProgress = 0f
                dailyRevenue = 0.0
                dailyCosts = 0.0
                dailyRestock = 0.0
                customer = null
                insideHome = false
                rep = (rep + 2).coerceAtMost(100)
                reportOpen = false
                status = "Good morning! Your stand is open again."
                save()
            }

            LaunchedEffect(customer, customerVisualMood) {
                if (customer != null) {
                    customerVisualMood = customer?.mood
                    while (customerWalkProgress < 1f && customer != null) {
                        delay(when (customer?.mood) {
                            "In a hurry" -> 28L
                            "Dramatic" -> 72L
                            "Suspicious" -> 64L
                            else -> 52L
                        })
                        customerWalkProgress = (customerWalkProgress + when (customer?.mood) {
                            "In a hurry" -> 0.055f
                            "Dramatic" -> 0.028f
                            else -> 0.035f
                        }).coerceAtMost(1f)
                    }
                } else if (customerVisualMood != null) {
                    customerWalkProgress = 1f
                    while (customerWalkProgress < 2f && customer == null) {
                        delay(if (customerVisualMood == "In a hurry") 28L else 52L)
                        customerWalkProgress = (customerWalkProgress + if (customerVisualMood == "In a hurry") 0.06f else 0.04f).coerceAtMost(2f)
                    }
                    customerVisualMood = null
                }
            }

            // Keep the customer walk cycle, but background pedestrians appear one at a time.
            LaunchedEffect(Unit) {
                while (true) {
                    delay(70)
                    walkPhase = (walkPhase + 0.012f) % 1.2f
                }
            }
            // Spawn walkers at irregular intervals, while a separate loop moves them every frame.
            LaunchedEffect(day, insideHome, reportOpen) {
                while (!insideHome && !reportOpen) {
                    delay(Random.nextLong(1700L, 2900L))
                    if (pedestrians.size < 5) {
                        val direction = if (Random.nextBoolean()) 1 else -1
                        val spawnX = if (direction > 0) -35f else 435f
                        // Pick a lane with enough breathing room so neighbors never spawn on top of each other.
                        val openLanes = listOf(211f, 226f, 240f).filter { lane ->
                            pedestrians.none { p ->
                                kotlin.math.abs(p.x - spawnX) < 78f && kotlin.math.abs(p.laneY - lane) < 8f
                            }
                        }
                        if (openLanes.isNotEmpty()) {
                            pedestrians.add(
                                Pedestrian(
                                    nextPedestrianId++,
                                    spawnX,
                                    direction,
                                    Random.nextInt(6),
                                    openLanes.random(),
                                    Random.nextFloat() * 1.4f + 2.8f
                                )
                            )
                            peopleSinceCustomer++
                            if (peopleSinceCustomer >= nextCustomerAfter && customer == null && customerVisualMood == null) {
                                visitor()
                                peopleSinceCustomer = 0
                                nextCustomerAfter = Random.nextInt(1, 6)
                            }
                        }
                    }
                }
                pedestrians.clear()
            }
            LaunchedEffect(day, insideHome, reportOpen) {
                while (!insideHome && !reportOpen) {
                    delay(45L)
                    for (i in pedestrians.indices.reversed()) {
                        val p = pedestrians[i]
                        val moved = p.copy(
                            x = p.x + p.direction * p.speed,
                            gait = p.gait + 0.12f
                        )
                        if ((p.direction > 0 && moved.x > 435f) || (p.direction < 0 && moved.x < -35f)) {
                            pedestrians.removeAt(i)
                        } else {
                            pedestrians[i] = moved
                        }
                    }
                }
            }
            LaunchedEffect(day, reportOpen) {
                while (!reportOpen && dayProgress < 1f) {
                    delay(1200)
                    dayProgress = (dayProgress + .01f).coerceAtMost(1f)
                    if (dayProgress >= 1f) closeDay()
                }
            }

            MaterialTheme(colorScheme = lightColorScheme(primary = rust, secondary = sage, background = cream, surface = cardWhite)) {
                Column(Modifier.fillMaxSize().background(cream).then(if (insideHome) Modifier.verticalScroll(rememberScrollState()) else Modifier).padding(10.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.SpaceBetween) {
                        Column {
                            Text("Baby Bucks", fontSize = 25.sp, fontWeight = FontWeight.Black, color = Color(0xFF65434E))
                            Text("NEIGHBORHOOD CLUB", fontSize = 10.sp, color = Color(0xFF65434E))
                        }
                        Surface(color = Color(0xFFE3EBCF), shape = RoundedCornerShape(16.dp)) {
                            Column(Modifier.padding(horizontal = 14.dp, vertical = 9.dp), horizontalAlignment = Alignment.End) {
                                Text("WALLET", fontSize = 9.sp, color = sage, fontWeight = FontWeight.Bold)
                                Text("$" + "%.2f".format(cash), fontSize = 20.sp, color = Color(0xFF355D3B), fontWeight = FontWeight.Black)
                            }
                        }
                    }
                    if (!insideHome) {
                        Card(colors = CardDefaults.cardColors(containerColor = cardWhite), shape = RoundedCornerShape(20.dp)) {
                            Column(Modifier.padding(8.dp)) {
                                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                                    Text("DAY $day", fontWeight = FontWeight.Black, color = ink)
                                    Text(when {
                                        dayProgress < .25f -> "☀️ Morning"
                                        dayProgress < .55f -> "🌤️ Afternoon"
                                        dayProgress < .82f -> "🌇 Evening"
                                        else -> "🌙 Almost closing"
                                    }, color = rust, fontWeight = FontWeight.Bold, fontSize = 12.sp)
                                }
                                NeighborhoodScene(
                                    Modifier.fillMaxWidth().aspectRatio(400f / 285f).clip(RoundedCornerShape(14.dp)),
                                    dayProgress,
                                    walkPhase,
                                    pedestrians.toList(),
                                    customer?.mood ?: customerVisualMood,
                                    customerWalkProgress,
                                    customerApproachFromRight
                                )
                                
                            }
                        }
                        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                            StatPill("📦 Sold", sold.toString(), Modifier.weight(1f))
                            StatPill("⭐ Rep", "$rep/100", Modifier.weight(1f))
                            StatPill("🧺 Stock", (stock0 + stock1 + stock2).toString(), Modifier.weight(1f))
                        }
                        Card(colors = CardDefaults.cardColors(containerColor = Color(0xFFFFF8E9)), shape = RoundedCornerShape(18.dp)) {
                            Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                                    Text("AT THE STAND", fontWeight = FontWeight.Black, color = ink)
                                    val mood = customer?.mood ?: "No customer"
                                    val moodColor = when (mood) {
                                        "CHEAP" -> Color(0xFFFFD34E)
                                        "In a hurry" -> Color(0xFFFF9A42)
                                        "Dramatic" -> Color(0xFFB58AD9)
                                        "Suspicious" -> Color(0xFF7D9DCE)
                                        "ANGRY" -> Color(0xFFE34B43)
                                        "Friendly" -> Color(0xFF75B985)
                                        else -> Color(0xFFE5D9CC)
                                    }
                                    Surface(color = moodColor, shape = RoundedCornerShape(20.dp)) {
                                        Text(mood, Modifier.padding(horizontal = 9.dp, vertical = 4.dp), fontSize = 10.sp, fontWeight = FontWeight.Bold, color = ink)
                                    }
                                }
                                Text(customer?.let { it.name + ": “" + it.quote + "”" } ?: "People are strolling by. Someone may stop soon.", fontSize = 13.sp, color = ink)
                                if (customer != null) {
                                    Text("🛍️ Wants to buy: " + items[chosen].emoji + " " + items[chosen].name, fontSize = 14.sp, fontWeight = FontWeight.Bold, color = rust)
                                }
                                if (customer != null && customerWalkProgress >= .96f) {
                                    val c = customer!!
                                    val item = items[chosen]
                                    Text("They offer  $%.2f".format(c.offer), fontSize = 17.sp, fontWeight = FontWeight.Black, color = rust)
                                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                        Button(onClick = {
                                            val available = when (chosen) { 0 -> stock0; 1 -> stock1; else -> stock2 }
                                            if (available <= 0) status = "Sold out! Go inside tonight to order more."
                                            else {
                                                cash += c.offer
                                                dailyRevenue += c.offer
                                                dailyCosts += item.cost
                                                when (chosen) { 0 -> stock0--; 1 -> stock1--; else -> stock2-- }
                                                sold++
                                                val belowCost = c.offer < item.cost
                                                rep = (rep + if (belowCost) -4 else 2).coerceIn(0, 100)
                                                status = if (belowCost) "Ouch! You sold below cost. They'll remember that deal!" else "Cha-ching! Sale complete."
                                                customer = null
                                                save()
                                            }
                                        }, Modifier.weight(1f), enabled = !reportOpen) { Text("Accept") }
                                        OutlinedButton(onClick = {
                                            val updated = c.copy(offer = (c.offer + .25).coerceAtMost(items[chosen].price), counters = c.counters + 1)
                                            if (c.mood == "In a hurry" || c.mood == "ANGRY" || updated.counters >= 2) {
                                                customer = null
                                                rep = (rep - 2).coerceAtLeast(0)
                                                status = if (c.mood == "In a hurry") "Too slow! They were in a hurry and walked off." else "They got fed up and stormed away!"
                                                save()
                                            } else {
                                                customer = updated.copy(mood = if (updated.counters == 1 && c.mood == "CHEAP") "ANGRY" else c.mood)
                                                status = "You countered. Watch their mood!"
                                            }
                                        }, Modifier.weight(1f), enabled = !reportOpen) { Text("+$0.25") }
                                        OutlinedButton(onClick = {
                                            customer = null
                                            rep = (rep - 1).coerceAtLeast(0)
                                            status = "No deal. Maybe the next customer is better."
                                            save()
                                        }, Modifier.weight(1f), enabled = !reportOpen) { Text("Pass") }
                                    }
                                }
                            }
                        }
                        Text(status, fontSize = 11.sp, color = Color(0xFF65434E), maxLines = 2)
                        Button(onClick = { closeDay() }, Modifier.fillMaxWidth(), enabled = !reportOpen) { Text("🌙 Close shop for the day") }
                    } else {
                        Card(colors = CardDefaults.cardColors(containerColor = Color(0xFFE7DCCB)), shape = RoundedCornerShape(22.dp)) {
                            Column(Modifier.fillMaxWidth().padding(14.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(9.dp)) {
                                Text("🏠 HOME • NIGHT", fontWeight = FontWeight.Black, color = rust, fontSize = 19.sp)
                                Text("You made it home. Put your feet up and use the office computer to prepare tomorrow.", color = ink, fontSize = 12.sp)
                                Card(colors = CardDefaults.cardColors(containerColor = Color(0xFF5B514C)), shape = RoundedCornerShape(14.dp)) {
                                    Column(Modifier.padding(12.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                                        Text("🖥️ BABY BUCKS SUPPLY CO.", color = Color(0xFFECE2D5), fontWeight = FontWeight.Black, fontSize = 13.sp)
                                        Surface(color = Color(0xFFB9D8C0), shape = RoundedCornerShape(7.dp)) {
                                            Column(Modifier.padding(12.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                                                Text("ONLINE ORDER TERMINAL", color = Color(0xFF355D3B), fontWeight = FontWeight.Bold, fontSize = 10.sp)
                                                Text("Wallet: $%.2f".format(cash), color = Color(0xFF355D3B), fontWeight = FontWeight.Black, fontSize = 17.sp)
                                                Text("Choose supplies for tomorrow", color = Color(0xFF355D3B), fontSize = 10.sp)
                                            }
                                        }
                                    }
                                }
                                Text("CURRENT INVENTORY", color = rust, fontWeight = FontWeight.Black, fontSize = 12.sp)
                                Text("🍋 Lemonade: $stock0     🍫 Candy: $stock1     📀 DVDs: $stock2", color = ink, fontSize = 12.sp)
                                Text("PLACE AN ORDER", color = rust, fontWeight = FontWeight.Black, fontSize = 12.sp)
                                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    OutlinedButton(onClick = {
                                        if (cash >= 2.50) { cash -= 2.50; stock0 += 10; status = "Ordered 10 lemonade supplies."; save() } else status = "Not enough cash for lemonade supplies."
                                    }, Modifier.weight(1f)) { Text("🍋 10  $2.50", fontSize = 10.sp) }
                                    OutlinedButton(onClick = {
                                        if (cash >= 3.50) { cash -= 3.50; stock1 += 5; status = "Ordered 5 candy bars."; save() } else status = "Not enough cash for candy."
                                    }, Modifier.weight(1f)) { Text("🍫 5  $3.50", fontSize = 10.sp) }
                                    OutlinedButton(onClick = {
                                        if (cash >= 4.50) { cash -= 4.50; stock2 += 3; status = "Ordered 3 mystery DVDs."; save() } else status = "Not enough cash for DVDs."
                                    }, Modifier.weight(1f)) { Text("📀 3  $4.50", fontSize = 10.sp) }
                                }
                                Text(status, color = ink, fontSize = 11.sp)
                                Button(onClick = { startNextDay() }, Modifier.fillMaxWidth()) { Text("🌅 Head outside & open Day ${day + 1}") }
                            }
                        }
                    }
                }
            }
            if (reportOpen) {
                val net = dailyRevenue - dailyCosts - dailyRestock
                AlertDialog(
                    onDismissRequest = { },
                    title = { Text("🌙 Day $day report", fontWeight = FontWeight.Black, color = rust) },
                    text = {
                        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            Text("The stand is closed. Here's how your day went:")
                            ReportLine("Sales revenue", dailyRevenue)
                            ReportLine("Cost of goods", -dailyCosts)
                            ReportLine("Restocking", -dailyRestock)
                            Divider()
                            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                Text("DAILY PROFIT / LOSS", fontWeight = FontWeight.Black, color = ink)
                                Text((if (net >= 0) "+" else "") + "$%.2f".format(net), fontWeight = FontWeight.Black, color = if (net >= 0) sage else Color(0xFFB33B36))
                            }
                            Text("Cash in wallet: $%.2f".format(cash), fontWeight = FontWeight.Bold)
                            Text("Total items sold: $sold")
                        }
                    },
                    confirmButton = { Button(onClick = { reportOpen = false; insideHome = true }) { Text("🏠 Go inside to your computer") } },
                    shape = RoundedCornerShape(22.dp), containerColor = cardWhite
                )
            }
        }
    }
}

@Composable
private fun StatPill(label: String, value: String, modifier: Modifier = Modifier) {
    Surface(modifier, color = Color(0xFFECE2D5), shape = RoundedCornerShape(13.dp)) {
        Column(Modifier.padding(9.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Text(label, fontSize = 10.sp, color = ink)
            Text(value, fontWeight = FontWeight.Black, color = ink, fontSize = 13.sp)
        }
    }
}

@Composable
private fun ReportLine(label: String, amount: Double) {
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
        Text(label, color = ink)
        Text((if (amount < 0) "-$" else "$") + "%.2f".format(kotlin.math.abs(amount)), color = ink)
    }
}


@Composable
private fun NeighborhoodScene(
    modifier: Modifier = Modifier,
    dayProgress: Float,
    walkPhase: Float,
    pedestrians: List<Pedestrian>,
    customerMood: String?,
    customerWalkProgress: Float,
    customerApproachFromRight: Boolean
) {
    Canvas(modifier) {
        val sx = size.width / 400f
        val sy = size.height / 285f
        scale(sx, sy, pivot = Offset.Zero) {
            fun polygon(color: Color, vararg xy: Float) {
                val path = Path()
                path.moveTo(xy[0], xy[1])
                var i = 2
                while (i < xy.size) { path.lineTo(xy[i], xy[i + 1]); i += 2 }
                path.close()
                drawPath(path, color)
            }
            fun outlinedRect(x: Float, y: Float, w: Float, h: Float, fill: Color, radius: Float = 5f) {
                drawRoundRect(fill, Offset(x, y), Size(w, h), androidx.compose.ui.geometry.CornerRadius(radius, radius))
                drawRoundRect(Color(0x553E352E), Offset(x, y), Size(w, h), androidx.compose.ui.geometry.CornerRadius(radius, radius), style = Stroke(1.3f))
            }
            fun shaded(colors: List<Color>, vararg xy: Float) {
                val p = Path().apply {
                    moveTo(xy[0], xy[1])
                    for (i in 2 until xy.size step 2) lineTo(xy[i], xy[i+1])
                    close()
                }
                val top = xy.filterIndexed { i, _ -> i % 2 == 1 }.minOrNull() ?: 0f
                val bottom = xy.filterIndexed { i, _ -> i % 2 == 1 }.maxOrNull() ?: 285f
                drawPath(p, Brush.verticalGradient(colors, startY = top, endY = bottom.coerceAtLeast(top + 1f)))
            }
            val texture = Random(92)
            val pink = Color(0xFFFF91B3)
            drawRect(Brush.verticalGradient(listOf(pink, Color(0xFFFFB5C8)),endY=285f),size=Size(400f,285f))
            val outline=Color(0xFF65434E)
            // Diagonal isometric pavement; walking lanes follow its slope.
            polygon(Color(0xFFAD85B1),0f,225f,400f,150f,400f,218f,0f,293f)
            polygon(Color(0xFFDCC0DB),0f,215f,400f,140f,400f,208f,0f,283f)
            for(i in 0..8){
                val x=i*55f-20f
                drawLine(outline.copy(alpha=.45f),Offset(x,215f-x*.1875f),Offset(x+26f,278f-x*.1875f),1f)
            }
            // Minimal ornamental shrubs.
            for(i in 0..5){
                val x=18f+i*72f
                val y=85f+(i%2)*32f
                for(j in 0..7){
                    val angle=j*.7854f
                    drawCircle(Color(0xFFE9789F),12f,Offset(x+kotlin.math.cos(angle)*12f,y+kotlin.math.sin(angle)*10f))
                }
            }
            // Oversized lemon landmark with striped straw.
            drawOval(Color(0x448B3157),Offset(278f,115f),Size(102f,25f))
            drawOval(outline,Offset(276f,31f),Size(102f,99f))
            drawOval(Color(0xFFE6B900),Offset(278f,33f),Size(98f,95f))
            drawOval(Color(0xFFFFE32B),Offset(279f,33f),Size(94f,86f))
            drawOval(Color(0xFFFFF6A0),Offset(290f,43f),Size(29f,35f))
            polygon(outline,337f,48f,348f,3f,357f,5f,346f,50f)
            for(i in 0..5){
                val y=7f+i*7f
                drawLine(if(i%2==0) Color(0xFFE7C5E1) else Color(0xFF9674A6),Offset(348f-i*1.7f,y),Offset(355f-i*1.7f,y+2f),5f)
            }
            polygon(Color(0xFF4B283D),326f,90f,358f,78f,363f,99f,333f,111f)
            // Timber market stall, dimensional counter and painted sign.
            polygon(Color(0x557B3855),132f,160f,250f,135f,280f,153f,163f,184f)
            polygon(outline,140f,111f,245f,90f,270f,108f,270f,149f,164f,175f,140f,156f)
            polygon(Color(0xFF936D60),142f,114f,164f,130f,164f,172f,142f,155f)
            polygon(Color(0xFF76534E),164f,130f,268f,109f,268f,148f,164f,172f)
            for(i in 0..9){
                val x=169f+i*10f
                drawLine(outline,Offset(x,130f-i*2f),Offset(x,171f-i*2f),.9f)
            }
            polygon(Color(0xFFC49A82),135f,109f,243f,85f,274f,107f,164f,134f)
            drawLine(outline,Offset(135f,109f),Offset(164f,134f),1.5f)
            polygon(Color(0xFF80594E),158f,73f,166f,71f,166f,166f,158f,168f)
            polygon(Color(0xFF80594E),248f,53f,256f,51f,256f,144f,248f,146f)
            polygon(outline,151f,76f,262f,49f,262f,71f,151f,98f)
            polygon(Color(0xFF9D7567),153f,78f,260f,52f,260f,69f,153f,95f)
            drawContext.canvas.nativeCanvas.apply {
                val paint=android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
                    color=android.graphics.Color.rgb(255,226,57)
                    textSize=12f
                    typeface=android.graphics.Typeface.create("sans-serif-condensed",android.graphics.Typeface.BOLD)
                }
                save()
                rotate(-13f,161f,89f)
                drawText("BABY BUCKS",161f,89f,paint)
                restore()
            }
            for(i in 0..8){
                val x=174f+i*9f
                polygon(if(i%2==0) Color(0xFFFFE32B) else pink,x,144f-i*2f,x+8f,142f-i*2f,x+8f,151f-i*2f,x,153f-i*2f)
            }
            outlinedRect(181f,101f,12f,18f,Color(0xFFFFDF39),4f)
            outlinedRect(211f,103f,7f,10f,Color(0xFFFFED87),2f)
            // Cooler and roadside sign.
            drawOval(Color(0x448B3157),Offset(28f,185f),Size(68f,16f))
            outlinedRect(27f,160f,66f,32f,Color(0xFFAE83C1),8f)
            outlinedRect(25f,153f,70f,17f,Color(0xFFF4E3F0),7f)
            drawCircle(Color(0xFFFFDE25),6f,Offset(74f,157f))
            drawLine(outline,Offset(45f,143f),Offset(45f,156f),3f)
            outlinedRect(13f,109f,64f,35f,Color(0xFFFFE3E9),2f)
            drawContext.canvas.nativeCanvas.drawText("OPEN",25f,132f,android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply{color=android.graphics.Color.rgb(101,67,78);textSize=16f;typeface=android.graphics.Typeface.DEFAULT_BOLD})
            drawRect(Color(0xFF382A60).copy(alpha=((dayProgress-.55f)/.45f).coerceIn(0f,1f)*.42f),size=Size(400f,285f))
            // Character drawing: rounded body, hair, face, arms and animated legs.
            fun person(x: Float, y: Float, shirt: Color, skin: Color, hair: Color, phase: Float, scalePerson: Float = 1f, mood: String? = null) {
                scale(scalePerson, scalePerson, pivot = Offset(x, y)) {
                    drawOval(Color(0x443B392F), Offset(x - 12f, y - 2f), Size(24f, 7f))
                    val step = kotlin.math.sin(phase * 4f) * 6f
                    drawLine(Color(0xFF51453F), Offset(x - 4f, y - 17f), Offset(x - 6f + step, y - 2f), 4f, cap = androidx.compose.ui.graphics.StrokeCap.Round)
                    drawLine(Color(0xFF51453F), Offset(x + 4f, y - 17f), Offset(x + 6f - step, y - 2f), 4f, cap = androidx.compose.ui.graphics.StrokeCap.Round)
                    drawOval(Color(0xFF51453F), Offset(x - 11f + step, y - 5f), Size(10f, 4f))
                    drawOval(Color(0xFF51453F), Offset(x + 2f - step, y - 5f), Size(10f, 4f))
                    drawRoundRect(shirt, Offset(x - 9f, y - 43f), Size(18f, 27f), androidx.compose.ui.geometry.CornerRadius(7f, 7f))
                    drawLine(skin, Offset(x - 8f, y - 38f), Offset(x - 14f, y - 23f + step * .3f), 4f, cap = androidx.compose.ui.graphics.StrokeCap.Round)
                    drawLine(skin, Offset(x + 8f, y - 38f), Offset(x + 14f, y - 25f - step * .3f), 4f, cap = androidx.compose.ui.graphics.StrokeCap.Round)
                    drawCircle(Brush.radialGradient(listOf(skin, Color(0xFF986C55)), center = Offset(x - 3f, y - 55f), radius = 17f), 10f, Offset(x, y - 52f))
                    drawCircle(skin, 3f, Offset(x - 9f, y - 51f))
                    drawCircle(skin, 3f, Offset(x + 9f, y - 51f))
                    drawLine(Color(0x887D443D), Offset(x - 2f, y - 47f), Offset(x + 3f, y - 47f), 1.2f, cap = androidx.compose.ui.graphics.StrokeCap.Round)
                    drawLine(Color(0x33FFFFFF), Offset(x - 5f, y - 37f), Offset(x - 5f, y - 22f), 3f, cap = androidx.compose.ui.graphics.StrokeCap.Round)
                    drawArc(hair, 180f, 180f, false, Offset(x - 10f, y - 62f), Size(20f, 17f), style = Stroke(5f))
                    drawCircle(Color(0xFF3D332F), 1.1f, Offset(x - 3f, y - 52f))
                    drawCircle(Color(0xFF3D332F), 1.1f, Offset(x + 3f, y - 52f))
                    if (mood != null) {
                        val moodColor = when (mood) {
                            "CHEAP" -> Color(0xFFFFD34E)
                            "In a hurry" -> Color(0xFFFF9A42)
                            "Dramatic" -> Color(0xFFB58AD9)
                            "Suspicious" -> Color(0xFF7D9DCE)
                            "ANGRY" -> Color(0xFFE34B43)
                            else -> Color(0xFF75B985)
                        }
                        drawCircle(Color.White, 10f, Offset(x + 13f, y - 70f))
                        drawCircle(moodColor, 7f, Offset(x + 13f, y - 70f))
                    }
                }
            }
            val outfits = listOf(
                Triple(Color(0xFF557F91), Color(0xFFE5B18E), Color(0xFF4B3730)),
                Triple(Color(0xFFB56F55), Color(0xFF9A684C), Color(0xFF332B29)),
                Triple(Color(0xFF718D5F), Color(0xFFD8A17F), Color(0xFF654B36)),
                Triple(Color(0xFF9279A8), Color(0xFFF0C49E), Color(0xFF4B302B))
            )
            // A small, spaced-out stream of neighbors; each has its own direction, lane and pace.
            val passerbyOutfits = listOf(
                Triple(Color(0xFF557F91), Color(0xFFE5B18E), Color(0xFF4B3730)),
                Triple(Color(0xFFB56F55), Color(0xFF9A684C), Color(0xFF332B29)),
                Triple(Color(0xFF718D5F), Color(0xFFD8A17F), Color(0xFF654B36)),
                Triple(Color(0xFF9279A8), Color(0xFFF0C49E), Color(0xFF4B302B)),
                Triple(Color(0xFFE0B85D), Color(0xFF8F5E45), Color(0xFF292421)),
                Triple(Color(0xFF6D777F), Color(0xFFEFC7A5), Color(0xFF8A6348))
            )
            pedestrians.sortedBy { it.laneY }.forEach { p ->
                val outfit = passerbyOutfits[p.outfit.coerceIn(0, passerbyOutfits.lastIndex)]
                val stride = p.gait
                val bob = kotlin.math.sin(stride * 2f) * 1.8f
                scale(if (p.direction < 0) -1f else 1f, 1f, pivot = Offset(p.x, p.laneY - (p.x-200f)*.1875f)) {
                    person(p.x, p.laneY + bob - (p.x-200f)*.1875f, outfit.first, outfit.second, outfit.third, stride, 0.88f)
                }
            }
            if (customerMood != null) {
                val moodSkin = Color(0xFFE6B18F)
                val startX = if (customerApproachFromRight) 430f else -30f
                val exitX = if (customerApproachFromRight) -35f else 435f
                val progress = customerWalkProgress.coerceIn(0f, 2f)
                val x = if (progress <= 1f) startX + (224f - startX) * progress
                    else 224f + (exitX - 224f) * (progress - 1f)
                val moving = progress in 0.02f..0.98f || progress in 1.02f..1.98f
                val y = (if (progress <= 1f) 228f - 45f * ((progress - .72f) / .28f).coerceIn(0f, 1f) else 183f + 45f * ((progress - 1f) / .28f).coerceIn(0f, 1f)) + if (moving) kotlin.math.sin(walkPhase * 5f) * 2.2f else 0f
                val facingLeft = if (progress <= 1f) customerApproachFromRight else !customerApproachFromRight
                scale(if (facingLeft) -1f else 1f, 1f, pivot = Offset(x, y)) {
                    person(x, y, Color(0xFFCF806E), moodSkin, Color(0xFF5A382E), walkPhase * 5f, 1.12f, if (progress >= .96f && progress <= 1.04f) customerMood else null)
                }
            }
        }
    }
}
