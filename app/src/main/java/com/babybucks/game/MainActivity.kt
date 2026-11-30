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
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlin.random.Random

private data class Item(val name: String, val cost: Double, val price: Double, val emoji: String)
private data class Customer(val name: String, val quote: String, val offer: Double, val mood: String, val counters: Int = 0)
private val cream = Color(0xFFFFF5E9)
private val ink = Color(0xFF62483D)
private val rust = Color(0xFF9B5C4C)
private val sage = Color(0xFF6F8C63)
private val cardWhite = Color(0xFFFFFCF7)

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
            var reportOpen by remember { mutableStateOf(false) }
            var dailyRevenue by remember { mutableDoubleStateOf(0.0) }
            var dailyCosts by remember { mutableDoubleStateOf(0.0) }
            var dailyRestock by remember { mutableDoubleStateOf(0.0) }
            val items = listOf(Item("Lemonade", .25, 1.00, "🍋"), Item("Candy bar", .70, 1.25, "🍫"), Item("Mystery DVD", 1.50, 3.00, "📀"))

            fun save() {
                prefs.edit().putFloat("cash", cash.toFloat()).putInt("sold", sold).putInt("rep", rep).putInt("day", day).apply()
            }
            fun visitor() {
                if (dayProgress >= 1f || customer != null) return
                val item = Random.nextInt(3)
                chosen = item
                val offer = (items[item].price * listOf(.35, .50, .65, .80, .90, 1.0, 1.25).random() * 100).toInt() / 100.0
                val moods = listOf("Friendly", "CHEAP", "In a hurry", "Dramatic", "Suspicious")
                val mood = moods.random()
                val quote = when (mood) {
                    "Friendly" -> listOf("You have the good stuff! What's the damage?", "I'll support the neighborhood.").random()
                    "CHEAP" -> listOf("I have 43 cents and a dream.", "What's your absolute lowest price?", "I found this cheaper in my imagination.").random()
                    "In a hurry" -> listOf("Quick, quick! I have places to be!", "I can do one offer. Make it fast!").random()
                    "Dramatic" -> listOf("This purchase will change my entire life!", "I shall pay... if the vibes are right.").random()
                    else -> listOf("Is this legally lemonade?", "Why are you looking at me like that?").random()
                }
                customer = Customer(listOf("Marty", "Aunt Linda", "Skateboard kid", "Mr. Pickles", "The bargain boss", "Tina").random(), quote, offer, mood)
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
                stock0 += 4
                stock1 += 4
                stock2 += 2
                rep = (rep + 2).coerceAtMost(100)
                reportOpen = false
                status = "Good morning! Your stand is open again."
                save()
            }

            LaunchedEffect(Unit) {
                while (true) {
                    delay(70)
                    walkPhase = (walkPhase + 0.012f) % 1.2f
                }
            }
            LaunchedEffect(day, reportOpen) {
                while (!reportOpen && dayProgress < 1f) {
                    delay(1200)
                    dayProgress = (dayProgress + .01f).coerceAtMost(1f)
                    if (dayProgress >= 1f) closeDay()
                }
            }
            LaunchedEffect(day, reportOpen) {
                while (!reportOpen && dayProgress < 1f) {
                    delay(8500)
                    if (customer == null && !reportOpen) visitor()
                }
            }

            MaterialTheme(colorScheme = lightColorScheme(primary = rust, secondary = sage, background = cream, surface = cardWhite)) {
                Column(Modifier.fillMaxSize().background(cream).verticalScroll(rememberScrollState()).padding(14.dp), verticalArrangement = Arrangement.spacedBy(11.dp)) {
                    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.SpaceBetween) {
                        Column {
                            Text("BABY BUCKS", fontSize = 27.sp, fontWeight = FontWeight.Black, color = rust)
                            Text("Little stand. Big business.", fontSize = 12.sp, color = ink)
                        }
                        Surface(color = Color(0xFFE3EBCF), shape = RoundedCornerShape(16.dp)) {
                            Column(Modifier.padding(horizontal = 14.dp, vertical = 9.dp), horizontalAlignment = Alignment.End) {
                                Text("WALLET", fontSize = 9.sp, color = sage, fontWeight = FontWeight.Bold)
                                Text("$" + "%.2f".format(cash), fontSize = 20.sp, color = Color(0xFF355D3B), fontWeight = FontWeight.Black)
                            }
                        }
                    }
                    Card(colors = CardDefaults.cardColors(containerColor = cardWhite), shape = RoundedCornerShape(22.dp)) {
                        Column(Modifier.padding(10.dp)) {
                            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                                Text("DAY $day", fontWeight = FontWeight.Black, color = ink)
                                Text(when {
                                    dayProgress < .25f -> "☀️ Morning"
                                    dayProgress < .55f -> "🌤️ Afternoon"
                                    dayProgress < .82f -> "🌇 Evening"
                                    else -> "🌙 Almost closing"
                                }, color = rust, fontWeight = FontWeight.Bold, fontSize = 12.sp)
                            }
                            Canvas(Modifier.fillMaxWidth().height(190.dp)) {
                                val p = dayProgress
                                val sky = when {
                                    p < .55f -> Color(0xFFB9D9E5)
                                    p < .82f -> Color(0xFFE9B58F)
                                    else -> Color(0xFF4D5878)
                                }
                                drawRect(sky, size = size)
                                drawCircle(if (p > .82f) Color(0xFFFFE6A3) else Color(0xFFFFD36E), 23f, Offset(size.width * (.12f + .76f * p), size.height * (.25f + .17f * kotlin.math.sin(p * Math.PI).toFloat())))
                                drawRect(Color(0xFFB8C98F), Offset(0f, size.height * .57f), Size(size.width, size.height * .25f))
                                drawRect(Color(0xFF88827D), Offset(0f, size.height * .82f), Size(size.width, size.height * .18f))
                                drawRect(Color(0xFFF8E9D8), Offset(size.width * .34f, size.height * .24f), Size(size.width * .34f, size.height * .39f))
                                drawRect(Color(0xFF9B6558), Offset(size.width * .30f, size.height * .17f), Size(size.width * .42f, size.height * .10f))
                                drawRect(Color(0xFF9B6558), Offset(size.width * .47f, size.height * .43f), Size(size.width * .08f, size.height * .20f))
                                drawCircle(Color(0xFF789365), 28f, Offset(size.width * .87f, size.height * .42f))
                                drawRect(Color(0xFF8B624A), Offset(size.width * .855f, size.height * .48f), Size(10f, 30f))
                                drawRect(Color(0xFF986B4E), Offset(size.width * .06f, size.height * .65f), Size(size.width * .24f, size.height * .15f))
                                for (i in 0..5) drawRect(if (i % 2 == 0) Color(0xFFD77D70) else Color.White, Offset(size.width * (.06f + i * .04f), size.height * .57f), Size(size.width * .021f, size.height * .09f))
                                drawRect(Color(0xFFFFE7A3), Offset(size.width * .105f, size.height * .68f), Size(size.width * .15f, size.height * .045f))
                                // Pedestrians continuously stroll along the sidewalk.
                                val walkers = listOf(
                                    Triple(0.02f, Color(0xFF547F91), Color(0xFFE2B18C)),
                                    Triple(0.39f, Color(0xFFB8795F), Color(0xFF9B6D50)),
                                    Triple(0.73f, Color(0xFF758B61), Color(0xFFD7A17E))
                                )
                                walkers.forEachIndexed { index, walker ->
                                    val x = (((walkPhase + walker.first) % 1.2f) / 1.2f) * 1.18f - .08f
                                    val baseY = size.height * (.80f + (index % 2) * .015f)
                                    val px = size.width * x
                                    drawCircle(walker.third, 8.5f, Offset(px, baseY - 31f))
                                    drawRect(walker.second, Offset(px - 7f, baseY - 22f), Size(14f, 22f))
                                    val step = if ((walkPhase * 30f).toInt() % 2 == 0) 4f else -4f
                                    drawLine(Color(0xFF55463F), Offset(px - 4f, baseY), Offset(px - 6f + step, baseY + 9f), 3f)
                                    drawLine(Color(0xFF55463F), Offset(px + 4f, baseY), Offset(px + 6f - step, baseY + 9f), 3f)
                                }
                                // A shopper pauses beside the stand; their head color shows their mood.
                                if (customer != null) {
                                    val head = when (customer?.mood) {
                                        "CHEAP" -> Color(0xFFFFD34E)
                                        "In a hurry" -> Color(0xFFFF9A42)
                                        "Dramatic" -> Color(0xFFB58AD9)
                                        "Suspicious" -> Color(0xFF7D9DCE)
                                        "ANGRY" -> Color(0xFFE34B43)
                                        "Friendly" -> Color(0xFF75B985)
                                        else -> Color(0xFFD9A080)
                                    }
                                    drawCircle(head, 11f, Offset(size.width * .34f, size.height * .69f))
                                    drawRect(Color(0xFF567B83), Offset(size.width * .34f - 8f, size.height * .75f), Size(16f, 25f))
                                }
                            }
                            Text("A little neighborhood hustle, from sunrise to sunset.", fontSize = 11.sp, color = ink)
                        }
                    }
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(7.dp)) {
                        StatPill("📦 Sold", sold.toString(), Modifier.weight(1f))
                        StatPill("⭐ Rep", "$rep/100", Modifier.weight(1f))
                        StatPill("🧺 Stock", (stock0 + stock1 + stock2).toString(), Modifier.weight(1f))
                    }
                    Text("YOUR STAND", fontWeight = FontWeight.Black, color = rust, fontSize = 13.sp)
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(7.dp)) {
                        items.forEachIndexed { i, item ->
                            val stock = when (i) { 0 -> stock0; 1 -> stock1; else -> stock2 }
                            Card(Modifier.weight(1f), colors = CardDefaults.cardColors(containerColor = cardWhite), shape = RoundedCornerShape(17.dp)) {
                                Column(Modifier.padding(9.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(3.dp)) {
                                    Text(item.emoji, fontSize = 27.sp)
                                    Text(item.name, fontSize = 11.sp, fontWeight = FontWeight.Bold, color = ink)
                                    Text("Cost $%.2f".format(item.cost), fontSize = 10.sp, color = Color.Gray)
                                    Text("Price $%.2f".format(item.price), fontSize = 11.sp, color = sage, fontWeight = FontWeight.Bold)
                                    Surface(color = if (stock > 0) Color(0xFFE8EEDB) else Color(0xFFF8DDDA), shape = RoundedCornerShape(8.dp)) {
                                        Text("Stock $stock", Modifier.padding(horizontal = 7.dp, vertical = 3.dp), fontSize = 10.sp, color = ink)
                                    }
                                }
                            }
                        }
                    }
                    Card(colors = CardDefaults.cardColors(containerColor = Color(0xFFFFE9CC)), shape = RoundedCornerShape(20.dp)) {
                        Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                                Text("🚶 CUSTOMER", fontWeight = FontWeight.Black, color = ink)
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
                                    Text(mood, Modifier.padding(horizontal = 10.dp, vertical = 5.dp), fontSize = 10.sp, fontWeight = FontWeight.Bold, color = ink)
                                }
                            }
                            Text(customer?.let { it.name + ": “" + it.quote + "”" } ?: "The sidewalk is quiet. Call somebody over!", fontSize = 14.sp, color = ink)
                            if (customer != null) {
                                val c = customer!!
                                val item = items[chosen]
                                Text("They offer  $%.2f".format(c.offer), fontSize = 18.sp, fontWeight = FontWeight.Black, color = rust)
                                Text("Your item cost: $%.2f".format(item.cost), fontSize = 11.sp, color = ink)
                                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(7.dp)) {
                                    Button(onClick = {
                                        val available = when (chosen) { 0 -> stock0; 1 -> stock1; else -> stock2 }
                                        if (available <= 0) status = "Sold out! Restock first."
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
                            } else {
                                Text("🚶 People are strolling by... someone might stop at your stand soon.", fontSize = 12.sp, color = ink)
                            }
                        }
                    }
                    Text(status, fontSize = 12.sp, color = ink)
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        OutlinedButton(onClick = {
                            if (cash >= 2.0) {
                                cash -= 2.0
                                dailyRestock += 2.0
                                stock0 += 5
                                stock1 += 3
                                stock2 += 1
                                status = "Restocked the stand for $2.00."
                                save()
                            } else status = "Not enough cash to restock!"
                        }, Modifier.weight(1f), enabled = !reportOpen) { Text("🛒 Restock $2") }
                        Button(onClick = { closeDay() }, Modifier.weight(1f), enabled = !reportOpen) { Text("🌙 Close shop") }
                    }
                    Text("Tip: You can walk away from a bad deal. The best sale isn't always the biggest offer.", fontSize = 10.sp, color = Color.Gray)
                    Spacer(Modifier.height(8.dp))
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
                    confirmButton = { Button(onClick = { startNextDay() }) { Text("🌅 Start next day") } },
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
