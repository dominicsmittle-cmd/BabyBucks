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
private val cream = Color(0xFF172B29)
private val ink = Color(0xFF263E36)
private val rust = Color(0xFF34745D)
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
                            Text("Baby Bucks", fontSize = 25.sp, fontWeight = FontWeight.Black, color = Color(0xFFFFE4A0))
                            Text("NEIGHBORHOOD CLUB", fontSize = 10.sp, color = Color(0xFFB7D6C3))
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
                        Text(status, fontSize = 11.sp, color = Color(0xFFD2E5D7), maxLines = 2)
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
            val sky = if (dayProgress < .55f) Color(0xFF9DD9E9) else if (dayProgress < .82f) Color(0xFFF3B08A) else Color(0xFF4C577C)
            drawRect(Brush.verticalGradient(listOf(sky, Color(0xFFF8E6BE)), endY = 140f), size = Size(400f,285f))
            drawCircle(Color(0x33FFF4C1), 30f, Offset(345f-dayProgress*90f,29f))
            drawCircle(Color(0xFFFFE8A5), 15f, Offset(345f-dayProgress*90f,29f))
            // Distant neighborhood and layered hedges.
            for (i in 0..4) {
                val x = i * 92f - 20f
                shaded(listOf(Color(0xFFB8C7B7),Color(0xFF92B1A1)),x,48f,x+67f,48f,x+67f,94f,x,94f)
                polygon(Color(0xFF829D99),x-8f,49f,x+30f,19f,x+75f,49f)
            }
            shaded(listOf(Color(0xFF83B66D),Color(0xFFB2CC79),Color(0xFF78A65D)),0f,76f,400f,54f,400f,205f,0f,220f)
            repeat(280) {
                val x=texture.nextFloat()*400f
                val y=95f+texture.nextFloat()*89f
                drawLine(Color(0x24608340),Offset(x,y),Offset(x+1.5f,y-2.5f),.8f)
            }
            // Stone walkway and soft cast shadows.
            shaded(listOf(Color(0xFFECE1C9),Color(0xFFC4B49B)),300f,107f,330f,107f,366f,172f,323f,176f)
            for(i in 0..5) {
                val t=i/5f
                drawLine(Color(0xFFB6AA94),Offset(300f+23f*t,107f+69f*t),Offset(330f+36f*t,107f+65f*t),1f)
            }
            drawOval(Brush.radialGradient(listOf(Color(0x66516B43),Color.Transparent),center=Offset(300f,117f),radius=105f),Offset(194f,94f),Size(206f,49f))
            // Cottage with proper pitched roof, eaves, siding and porch.
            shaded(listOf(Color(0xFFFFF0D5),Color(0xFFE3C8A5)),208f,44f,346f,54f,346f,116f,208f,106f)
            shaded(listOf(Color(0xFFC8AB88),Color(0xFFA78A70)),346f,54f,388f,29f,388f,91f,346f,116f)
            for(i in 0..7) {
                val y=55f+i*7f
                drawLine(Color(0x339C795A),Offset(209f,y),Offset(345f,y+10f),.9f)
            }
            polygon(Color(0xFF8D6A61),198f,46f,275f,1f,357f,54f,346f,61f,208f,51f)
            shaded(listOf(Color(0xFFBD8170),Color(0xFF875B59)),275f,1f,319f,-19f,398f,29f,357f,54f)
            shaded(listOf(Color(0xFFD99B7D),Color(0xFFA66A60)),198f,46f,275f,1f,357f,54f)
            for(i in 1..5) {
                val t=i/6f
                drawLine(Color(0x44834E48),Offset(275f-77f*t,1f+45f*t),Offset(275f+82f*t,1f+53f*t),1.4f)
            }
            outlinedRect(226f,58f,39f,31f,Color(0xFFFFF2D8),3f)
            drawRoundRect(Brush.verticalGradient(listOf(Color(0xFF6198AC),Color(0xFFBCE0D7)),startY=61f,endY=86f),Offset(230f,62f),Size(31f,23f),androidx.compose.ui.geometry.CornerRadius(2f))
            drawLine(Color(0xFFFFF4DE),Offset(245f,62f),Offset(245f,85f),2f)
            drawLine(Color(0xFFFFF4DE),Offset(230f,73f),Offset(261f,73f),2f)
            outlinedRect(296f,61f,31f,48f,Color(0xFF527D77),3f)
            outlinedRect(302f,67f,19f,15f,Color(0xFFB6D8CF),2f)
            drawCircle(Color(0xFFF6CF79),2f,Offset(320f,91f))
            polygon(Color(0xFFD9C4A7),291f,108f,333f,111f,342f,118f,298f,115f)
            polygon(Color(0xFFBFA78C),298f,115f,342f,118f,342f,123f,298f,120f)
            // Layered garden beds, fence and rounded tree canopy.
            drawOval(Color(0xFF769B57),Offset(4f,126f),Size(125f,46f))
            drawOval(Color(0xFF8B7151),Offset(10f,130f),Size(111f,33f))
            for(i in 0..9) {
                val x=5f+i*19f
                polygon(Color(0xFFF5E7CE),x,99f,x+4f,94f,x+8f,99f,x+8f,130f,x,130f)
                drawLine(Color(0xFFC7B59A),Offset(x+8f,99f),Offset(x+8f,130f),1.5f)
            }
            drawLine(Color(0xFFE9D8B8),Offset(3f,107f),Offset(185f,107f),4f)
            drawLine(Color(0xFFE9D8B8),Offset(3f,121f),Offset(185f,121f),4f)
            drawOval(Brush.radialGradient(listOf(Color(0x77516A40),Color.Transparent),center=Offset(65f,144f),radius=53f),Offset(10f,126f),Size(110f,37f))
            shaded(listOf(Color(0xFFB18A5E),Color(0xFF74563E)),48f,75f,61f,75f,65f,141f,44f,141f)
            for(i in 0..17) {
                val angle=i*2.399f
                val r=if(i<5) 12f else 26f
                val x=53f+kotlin.math.cos(angle)*r
                val y=68f+kotlin.math.sin(angle)*r*.75f
                drawCircle(Brush.radialGradient(listOf(Color(0xFFA8CB78),Color(0xFF507E4B)),center=Offset(x-5f,y-7f),radius=26f),19f,Offset(x,y))
            }
            for(i in 0..22) {
                val x=14f+texture.nextFloat()*104f
                val y=135f+texture.nextFloat()*24f
                drawLine(Color(0xFF527D45),Offset(x,y+4f),Offset(x,y-3f),1.5f)
                for(j in 0..4) {
                    val angle=j*1.2566f
                    drawCircle(if(i%3==0) Color(0xFFF8C65F) else if(i%3==1) Color(0xFFF0A2A0) else Color(0xFFF9E9D4),2.2f,Offset(x+kotlin.math.cos(angle)*2.3f,y+kotlin.math.sin(angle)*2.3f))
                }
                drawCircle(Color(0xFFB78A49),1.4f,Offset(x,y))
            }
            // Wide pedestrian pavement, beveled curb and textured asphalt.
            shaded(listOf(Color(0xFFE9E1D0),Color(0xFFC9C4B7)),0f,190f,400f,171f,400f,249f,0f,263f)
            for(i in 0..8) {
                val x=i*52f
                drawLine(Color(0xFFBDB7A8),Offset(x,190f-i*2.5f),Offset(x+12f,260f-i*2.5f),1.2f)
                drawLine(Color(0xFFF4EBDD),Offset(x+2f,190f-i*2.5f),Offset(x+14f,260f-i*2.5f),.8f)
            }
            shaded(listOf(Color(0xFF777F80),Color(0xFF515B61)),0f,263f,400f,249f,400f,285f,0f,285f)
            drawLine(Color(0xFFF1E3C9),Offset(0f,261f),Offset(400f,247f),3f)
            drawLine(Color(0xFF9B9A8C),Offset(0f,265f),Offset(400f,251f),2f)
            for(i in 0..5) {
                val x=i*85f-20f
                drawLine(Color(0x99F1D18A),Offset(x,282f-i*2.8f),Offset(x+35f,281f-i*2.8f),2.5f)
            }
            // Stand shadow, counter, canopy and striped awning.
            drawOval(Color(0x443B392F), Offset(135f, 170f), Size(145f, 24f))
            polygon(Color(0xFF8B573C), 146f, 116f, 257f, 111f, 278f, 126f, 166f, 133f)
            polygon(Color(0xFFB9784E), 146f, 116f, 257f, 111f, 257f, 157f, 146f, 163f)
            polygon(Color(0xFF86513B), 257f, 111f, 278f, 126f, 278f, 170f, 257f, 157f)
            outlinedRect(155f, 125f, 12f, 37f, Color(0xFF9A6344), 2f)
            outlinedRect(245f, 120f, 10f, 38f, Color(0xFF9A6344), 2f)
            polygon(Color(0xFF9A6344), 132f, 91f, 259f, 84f, 280f, 99f, 151f, 108f)
            polygon(Color(0xFFFFF0D7), 132f, 91f, 259f, 84f, 280f, 99f, 151f, 108f)
            for (i in 0..5) {
                val x = 137f + i * 23f
                polygon(if (i % 2 == 0) Color(0xFFC96D5D) else Color(0xFFFFF1D8), x, 93f, x + 22f, 92f, x + 25f, 113f, x + 3f, 115f)
            }
            outlinedRect(174f, 69f, 74f, 19f, Color(0xFFE8C18B), 4f)
            // Sign lettering represented by clear painted strokes.
            drawLine(ink, Offset(184f, 78f), Offset(237f, 75f), 2f)
            drawLine(ink, Offset(191f, 83f), Offset(229f, 81f), 1.3f)
            // Displayed goods on counter.
            drawCircle(Color(0xFFF3D17C), 7f, Offset(181f, 122f))
            outlinedRect(198f, 115f, 16f, 12f, Color(0xFF7D9F9A), 3f)
            drawCircle(Color(0xFFB47A52), 7f, Offset(232f, 121f))
            // Small mailbox and potted plants.
            outlinedRect(367f, 133f, 5f, 30f, Color(0xFF7B6551), 2f)
            outlinedRect(356f, 125f, 27f, 14f, Color(0xFF6D91A0), 4f)
            outlinedRect(277f, 144f, 15f, 17f, Color(0xFFB86D52), 3f)
            drawCircle(Color(0xFF6E985C), 11f, Offset(284f, 140f))
            // Evening light is applied to the environment before drawing characters.
            val dusk = ((dayProgress - .48f) / .52f).coerceIn(0f,1f)
            drawRect(Color(0xFF263451).copy(alpha = dusk * .42f), size = Size(400f,285f))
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
                scale(if (p.direction < 0) -1f else 1f, 1f, pivot = Offset(p.x, p.laneY)) {
                    person(p.x, p.laneY + bob, outfit.first, outfit.second, outfit.third, stride, 0.88f)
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
