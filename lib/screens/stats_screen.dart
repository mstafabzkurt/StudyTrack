import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import '../services/firestore_service.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final String? userId = FirebaseAuth.instance.currentUser?.uid;

  List<String> weekDays = []; // günler
  List<double> dailyMinutes = List.filled(7, 0.0); // grafiğin çubuk boyu
  Map<String, int> totalLessonStats = {};  // toplam kaç
  List<Map<String, int>> dailyLessonDetails = List.generate(7, (index) => {}); // detaylı günlük

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('tr_TR', null).then((_) { // türkçe tarih formatı
      _fetchWeeklyStats();
    });
  }

  Future<void> _fetchWeeklyStats() async {
    if (userId == null) return;
    DateTime now = DateTime.now();
    
    // Günler
    weekDays.clear();
    for (int i = 6; i >= 0; i--) {
      DateTime date = now.subtract(Duration(days: i));
      weekDays.add(DateFormat('EEEE', 'tr_TR').format(date));
    }

    // Firebasedeki veriler
    QuerySnapshot snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('study_sessions')
        .where('date', isGreaterThan: now.subtract(const Duration(days: 7))) // sadece son 7 gün
        .get();

    // Listeler sıfırlanınca
    setState(() {
      dailyMinutes = List.filled(7, 0.0);
      totalLessonStats.clear();
      dailyLessonDetails = List.generate(7, (index) => {});
    });

    for (var doc in snapshot.docs) { 
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>; // veri -> map
      Timestamp timestamp = data['date'];
      int minutes = data['minutes'];
      String lessonName = data['lessonName'] ?? 'Bilinmeyen Ders';
      DateTime date = timestamp.toDate();

      DateTime dateClean = DateTime(date.year, date.month, date.day);
      DateTime nowClean = DateTime(now.year, now.month, now.day);
      int difference = nowClean.difference(dateClean).inDays; // kayıt kaç gün önce

      if (difference >= 0 && difference < 7) {
        int index = 6 - difference;
        
        setState(() {
           dailyMinutes[index] += minutes.toDouble(); // toplam süreye ekleme

          if (totalLessonStats.containsKey(lessonName)) { 
            totalLessonStats[lessonName] = totalLessonStats[lessonName]! + minutes;
          } else {
            totalLessonStats[lessonName] = minutes;
          }

          if (dailyLessonDetails[index].containsKey(lessonName)) {
            dailyLessonDetails[index][lessonName] = dailyLessonDetails[index][lessonName]! + minutes;
          } else {
            dailyLessonDetails[index][lessonName] = minutes;
          }
        });
      }
    }

    setState(() {
      isLoading = false;
    });
  }

  // SIFIRLAMA ONAY PENCERESİ 
  void _showResetConfirmation() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text("Tüm İstatistikleri Sıfırla?"),
          content: const Text(
            "Bu işlem geri alınamaz!\n\n"
            "• Tüm çalışma geçmişin silinecek.\n"
            "• Haftalık raporun boşalacak.\n"
            "• Hedef ilerlemelerin %0 olacak.",
            style: TextStyle(color: Colors.redAccent),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Vazgeç", style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext);  
                
                setState(() => isLoading = true); 
                
                // Firebasede silme işlemi
                await _firestoreService.resetStatistics(); // firebaseden sıfırlama fonksiyonu çağrılır.
                
                await _fetchWeeklyStats(); // sayfa yenilenir.
                
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Tüm istatistikler sıfırlandı! 🧹")),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text("Sıfırla, Eminim", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

// MANUEL EKLEME 
  void _showManualEntryDialog() {
    // KONTROLCÜ
    TextEditingController lessonNameController = TextEditingController(); 
    TextEditingController minutesController = TextEditingController();

    // Tarih Listesi 
    List<DateTime> last7Days = List.generate(7, (index) {
      return DateTime.now().subtract(Duration(days: index));
    });
    DateTime selectedDate = last7Days.first; // VARSAYILAN BUGÜN 

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("Manuel Ders Ekle 📝"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  //  hangi ders?
                  TextField(
                    controller: lessonNameController,
                    decoration: const InputDecoration(
                      labelText: "Ders Adı",
                      hintText: "Örn: Biyoloji, Geometri...",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.book),
                    ),
                  ),
                  const SizedBox(height: 15),

                  // ne kadar?
                  TextField(
                    controller: minutesController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: "Kaç Dakika?",
                      hintText: "Örn: 45",
                      border: OutlineInputBorder(),
                      suffixText: "dk",
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    ),
                  ),
                  const SizedBox(height: 15),

                  // ne zaman?
                  const Text("Ne Zaman?", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  DropdownButton<DateTime>(
                    isExpanded: true,
                    value: selectedDate,
                    items: last7Days.map((date) {
                      String label;
                      if (date == last7Days.first) label = "Bugün";
                      else if (date == last7Days[1]) label = "Dün";
                      else label = DateFormat('d MMM EEEE', 'tr_TR').format(date);
                      return DropdownMenuItem<DateTime>(value: date, child: Text(label));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setDialogState(() { selectedDate = val; });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("İptal")),
                ElevatedButton(
                  onPressed: () async {
                    // İsim ve dakika boş mu
                    if (lessonNameController.text.isNotEmpty && minutesController.text.isNotEmpty) {
                      int minutes = int.tryParse(minutesController.text) ?? 0;
                      if (minutes > 0) {
                        

                        await _firestoreService.addManualSessionByName(
                          lessonNameController.text.trim(), // Firebasee aktar
                          minutes, 
                          selectedDate
                        );
                        
                        if (mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Kayıt başarıyla eklendi! ✅")),
                          );
                          _fetchWeeklyStats(); 
                        }
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white),
                  child: const Text("Kaydet"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // DERS - EN COK -> EN AZ
    var sortedLessons = totalLessonStats.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      appBar: AppBar(
        title: const Text("Haftalık Rapor"),
        actions: [
          // SIFIRLA BUTONU
          IconButton(
            tooltip: "Verileri Sıfırla",
            icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
            onPressed: _showResetConfirmation,
          ),
          // 2. MANUEL EKLEME BUTONU
          IconButton(
            tooltip: "Geçmiş Çalışma Ekle",
            icon: const Icon(Icons.playlist_add, size: 30, color: Colors.deepPurple),
            onPressed: _showManualEntryDialog,
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Son 7 Günlük Aktivite", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  
                  // GRAFİK
                  SizedBox(
                    height: 200,
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: dailyMinutes.isNotEmpty ? (dailyMinutes.reduce((a, b) => a > b ? a : b) + 10) : 60, // TAVAN YUKSEKLIGI
                        barTouchData: BarTouchData(
                          enabled: true,
                          touchTooltipData: BarTouchTooltipData( // BALONCUK YAZI
                            getTooltipColor: (group) => Colors.blueGrey,
                            getTooltipItem: (group, groupIndex, rod, rodIndex) {
                              return BarTooltipItem('${rod.toY.toInt()} dk', const TextStyle(color: Colors.white, fontWeight: FontWeight.bold));
                            },
                          ),
                        ),
                        titlesData: FlTitlesData(
                          show: true,
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (double value, TitleMeta meta) {
                                if (value.toInt() >= 0 && value.toInt() < weekDays.length) {
                                  return Padding(padding: const EdgeInsets.only(top: 8.0), child: Text(weekDays[value.toInt()].substring(0, 3), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)));
                                }
                                return const SizedBox.shrink();
                              },
                            ),
                          ),
                          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        barGroups: List.generate(7, (index) {
                          return BarChartGroupData(
                            x: index,
                            barRods: [
                              BarChartRodData(
                                toY: dailyMinutes[index],
                                color: dailyMinutes[index] > 0 ? Colors.deepPurple : Colors.grey.shade300,
                                width: 14,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 30),
                  const Divider(),
                  
                  // DERS DAĞILIMI
                  const Text("Genel Ders Dağılımı", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  if (sortedLessons.isEmpty) const Text("Veri yok.", style: TextStyle(color: Colors.grey))
                  else Wrap(spacing: 8.0, children: sortedLessons.map((entry) {
                    // HER DERS İÇİN AYRI KUTU
                      return Chip(label: Text("${entry.key}: ${entry.value} dk"), backgroundColor: Colors.deepPurple.shade50, labelStyle: const TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold));
                    }).toList(),
                  ),

                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 10),

                  // GÜNLÜK DETAYLAR
                  const Text("Günlük Detaylar", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),

                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 7,
                    itemBuilder: (context, index) {
                      int reverseIndex = 6 - index; // LİSTEYİ TERSTEN GÖSTER - BUGUN EN USTTE 
                      String dayName = weekDays.isNotEmpty ? weekDays[reverseIndex] : "";
                      int totalMin = dailyMinutes[reverseIndex].toInt();
                      Map<String, int> lessons = dailyLessonDetails[reverseIndex];

                      if (totalMin == 0) return const SizedBox.shrink(); // CALISMA YOKSA EKRAN BOŞ

                      return Card( // VARSA ACILIR KAPANIR KART 
                        margin: const EdgeInsets.only(bottom: 8),
                        elevation: 1,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        child: ExpansionTile(
                          leading: CircleAvatar(backgroundColor: Colors.deepPurple, child: Text(dayName.substring(0, 1), style: const TextStyle(color: Colors.white))),
                          title: Text(dayName, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text("Toplam: $totalMin dk çalışma"),
                          children: [
                            ...lessons.entries.map((entry) {
                              return ListTile(
                                dense: true,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                                leading: const Icon(Icons.check_circle_outline, size: 18, color: Colors.green),
                                title: Text(entry.key),
                                trailing: Text("${entry.value} dk", style: const TextStyle(fontWeight: FontWeight.bold)),
                              );
                            }),
                            const SizedBox(height: 5),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 50),
                ],
              ),
            ),
    );
  }
}