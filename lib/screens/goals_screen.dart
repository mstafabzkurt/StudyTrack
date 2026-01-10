import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/firestore_service.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this); 
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Hedeflerim"),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.deepPurple,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Colors.deepPurple,
          tabs: const [
            Tab(text: "GÜNLÜK"),
            Tab(text: "HAFTALIK"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          GoalTab(type: "daily"),  
          GoalTab(type: "weekly"), 
        ],
      ),
    );
  }
}

class GoalTab extends StatefulWidget {
  final String type; 
  const GoalTab({super.key, required this.type});

  @override
  State<GoalTab> createState() => _GoalTabState();
}

class _GoalTabState extends State<GoalTab> {
  final FirestoreService _firestoreService = FirestoreService(); 
  late TextEditingController _goalController; 
  bool _isSaving = false; 

  @override
  void initState() {
    super.initState();
    _goalController = TextEditingController();
  }

  @override
  void dispose() {
    _goalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool isDaily = widget.type == 'daily';

    return StreamBuilder<DocumentSnapshot>(
      stream: _firestoreService.getGoals(), 
      builder: (context, goalSnapshot) {
        
        if (goalSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.deepPurple));
        }

        int targetGoal = isDaily ? 60 : 300; 

        if (goalSnapshot.hasData && goalSnapshot.data!.exists) {
          var data = goalSnapshot.data!.data() as Map<String, dynamic>?;
          if (data != null && data.containsKey(widget.type)) {
            targetGoal = data[widget.type];
          }
        }
        
        if (!_goalController.text.isNotEmpty && !_isSaving) {
            _goalController.text = targetGoal.toString();
        }

        return StreamBuilder<QuerySnapshot>( 
          stream: isDaily 
            ? _firestoreService.getTodaySessions() 
            : _firestoreService.getThisWeekSessions(),
          builder: (context, sessionsSnapshot) { 
            
            if (sessionsSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Colors.deepPurple));
            }

            int currentMinutes = 0;
            if (sessionsSnapshot.hasData) {
              for (var doc in sessionsSnapshot.data!.docs) {
                currentMinutes += (doc['minutes'] as int); 
              }
            }

            // Hesaplamalar
            double progress = (targetGoal > 0) ? (currentMinutes / targetGoal) : 0;
            if (progress > 1.0) progress = 1.0;
            int remaining = targetGoal - currentMinutes;
            if (remaining < 0) remaining = 0;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // HEDEF AYARLAMA CARD TASARIMI
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        children: [
                          Text(
                            isDaily ? "Günlük Hedefini Belirle" : "Haftalık Hedefini Belirle",
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 15),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _goalController,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: "Dakika",
                                    border: OutlineInputBorder(),
                                    suffixText: "dk",
                                  ),
                                ),
                              ),
                              const SizedBox(width: 15),
                              
                              //  KAYDET BUTONU 
                              ElevatedButton(
                                onPressed: _isSaving ? null : () async {
                                  int? newGoal = int.tryParse(_goalController.text);
                                  if (newGoal != null && newGoal > 0) {

                                    final scaffoldMessenger = ScaffoldMessenger.of(context);

                                    setState(() { _isSaving = true; });

                                    FocusManager.instance.primaryFocus?.unfocus();

                                    await _firestoreService.updateGoal(widget.type, newGoal);
                                    
                                    setState(() { _isSaving = false; });

                                    if (mounted) {
                                      setState(() { _isSaving = false; });
                                    }
                                    
                                    scaffoldMessenger.showSnackBar(
                                      const SnackBar(
                                        content: Text("Hedef Güncellendi! ✅"),
                                        backgroundColor: Colors.green,
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.deepPurple,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                                  disabledBackgroundColor: Colors.deepPurple.withOpacity(0.6),
                                ),
                                child: _isSaving
                                  ? const SizedBox(
                                      height: 20, width: 20,
                                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                                    )
                                  : const Text("Kaydet"),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  // DAİRESEL YÜZDELİK
                  SizedBox(
                    height: 200,
                    width: 200,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 15,
                          backgroundColor: Colors.grey.shade200,
                          color: progress >= 1 ? Colors.green : Colors.deepPurpleAccent,
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "%${(progress * 100).toInt()}",
                              style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.deepPurple),
                            ),
                            const Text("Tamamlandı", style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // İSTATİSTİK
                  Row(
                    children: [
                      Expanded(child: _buildInfoCard("Toplam Çalışılan", "$currentMinutes dk", Colors.blue)),
                      const SizedBox(width: 15),
                      Expanded(child: _buildInfoCard("Kalan Süre", "$remaining dk", remaining == 0 ? Colors.green : Colors.orange)),
                    ],
                  ),
                  
                  // TEBRİK MESAJI
                  if (remaining == 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 20.0),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(color: Colors.green.shade100, borderRadius: BorderRadius.circular(10)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.emoji_events, color: Colors.green),
                            SizedBox(width: 10),
                            Text("Hedefine Ulaştın! Harikasın! 🎉", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildInfoCard(String title, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 5),
          Text(title, style: TextStyle(fontSize: 12, color: color.withOpacity(0.8))),
        ],
      ),
    );
  }
}