import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../services/firestore_service.dart';

class TimerScreen extends StatefulWidget {
  const TimerScreen({super.key});

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  
  Timer? _timer;
  int _seconds = 0;  // DEĞİŞKENLER 
  bool _isActive = false;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable(); 
    _startTimer(); // Sayfa açılır açılmaz başlıyor
  }

  @override
  void dispose() {
    _timer?.cancel();
    WakelockPlus.disable();
    super.dispose();
  }

  void _startTimer() {
    if (_isActive) return;
    setState(() => _isActive = true);
    // DÖNGÜ 
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _seconds++;
      });
    });
  }

  void _pauseTimer() {
    if (_timer != null) {
      _timer!.cancel();
      setState(() => _isActive = false);
    }
  }

  void _resetTimer() {
    _pauseTimer();
    setState(() {
      _seconds = 0;
    });
  }

  String _formatTime(int totalSeconds) {
    int minutes = totalSeconds ~/ 60;
    int seconds = totalSeconds % 60;
    return "${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}";
  }

  Future<void> _endSessionAndSave() async {
    _pauseTimer();
    
    // 1 dakikadan az ise?
    if (_seconds < 60) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("1 dakikadan kısa süreler kaydedilmez.")),
        );
        Navigator.pop(context);
      }
      return;
    }
    
    

    // DERS SEÇME PENCERESİNİ AÇILMASI
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return _LessonSelectionDialog(
          secondsWorked: _seconds,
          firestoreService: _firestoreService,
          onSaved: () {
            Navigator.pop(context); 
            Navigator.pop(context); 
          },
        );
      },
    );
  }
  @override
  Widget build(BuildContext context) {
    double progress = (_seconds % 60) / 60.0;

    return Scaffold(
      backgroundColor: Colors.deepPurple,
      appBar: AppBar(
        title: const Text("Odaklanma Modu"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // SAYAÇ GÖRSELİ 
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 250,
                height: 250,
                child: CircularProgressIndicator(
                  value: 1.0,
                  strokeWidth: 15,
                  color: Colors.white.withOpacity(0.1),
                ),
              ),
              SizedBox(
                width: 250,
                height: 250,
                child: CircularProgressIndicator(
                  value: _isActive ? progress : 0,
                  strokeWidth: 15,
                  color: Colors.white,
                  backgroundColor: Colors.transparent,
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                   Text(
                    _formatTime(_seconds),
                    style: const TextStyle(fontSize: 50, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  Text(
                    _isActive ? "Çalışılıyor..." : "Duraklatıldı",
                    style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 16),
                  ),
                ],
              ),
            ],
          ),
          
          const SizedBox(height: 60),

          // BUTONLAR
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // SIFIRLA
              GestureDetector(
                onTap: _resetTimer,
                child: Container(
                  width: 60, height: 60,
                  decoration: BoxDecoration(color: Colors.grey.shade300, shape: BoxShape.circle),
                  child: const Icon(Icons.refresh_rounded, size: 30, color: Colors.black54),
                ),
              ),
              const SizedBox(width: 20),

              // BAŞLAT VEYA DURAKLAT
              GestureDetector(
                onTap: _isActive ? _pauseTimer : _startTimer,
                child: Container(
                  width: 80, height: 80,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Icon(_isActive ? Icons.pause : Icons.play_arrow_rounded, size: 40, color: Colors.deepPurple),
                ),
              ),
              
              const SizedBox(width: 20),
              
              // BİTİR VE KAYDET
              GestureDetector(
                onTap: _endSessionAndSave,
                child: Container(
                  width: 60, height: 60,
                  decoration: BoxDecoration(color: Colors.greenAccent.shade400, shape: BoxShape.circle),
                  child: const Icon(Icons.check, size: 30, color: Colors.white),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }
}

// DERS SEÇME EKRANI 
class _LessonSelectionDialog extends StatefulWidget {
  final int secondsWorked;
  final FirestoreService firestoreService;
  final VoidCallback onSaved;

  const _LessonSelectionDialog({
    required this.secondsWorked,
    required this.firestoreService,
    required this.onSaved,
  });

  @override
  State<_LessonSelectionDialog> createState() => _LessonSelectionDialogState();
}

class _LessonSelectionDialogState extends State<_LessonSelectionDialog> {
  String? selectedLessonId;
  String? selectedLessonName;
  bool isCreatingNew = false;
  bool _isSaving = false; 
  final TextEditingController _newLessonController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    int minutes = (widget.secondsWorked / 60).floor();

    return AlertDialog(
      title: const Text("Ders Kaydı 📝"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text("Toplam Süre: $minutes dakika"),
          const SizedBox(height: 20),
          
          // YENİ EKLENECEKSE 
          isCreatingNew 
          ? TextField(
              controller: _newLessonController,
              decoration: const InputDecoration(
                labelText: "Yeni Ders Adı",
                border: OutlineInputBorder(),
                hintText: "Örn: Kimya",
              ),
            )
            // DERS ZATEN VARSA
          : StreamBuilder<QuerySnapshot>(
              stream: widget.firestoreService.getLessons(), // Dersleri dinleme
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const CircularProgressIndicator();
                var lessons = snapshot.data!.docs; // Dersleri Listeleme
                
                if (lessons.isEmpty) {
                  return const Text("Hiç kayıtlı ders yok. Yeni ekle 👇");
                }

                return DropdownButton<String>(
                  isExpanded: true,
                  hint: const Text("Hangi dersi çalıştın?"),
                  value: selectedLessonId,
                  items: lessons.map((doc) {  // veritabanı kaydı -> seçilebilir hal
                    return DropdownMenuItem<String>(
                      value: doc.id,
                      child: Text(doc['name']),
                      onTap: () {
                        selectedLessonName = doc['name'];
                      },
                    );
                  }).toList(),
                  onChanged: (val) { 
                    setState(() {
                      selectedLessonId = val;
                    });
                  },
                );
              },
            ),
          
          // Listede olmayan dersi ekleme butonu
          TextButton(
            onPressed: () {
              setState(() {
                isCreatingNew = !isCreatingNew;
                selectedLessonId = null; 
              });
            },
            child: Text(isCreatingNew ? "Listeden Seç" : "Yeni Ders Ekle"),
          )
        ],
      ),
      actions: [
        SizedBox(
          width: double.infinity, 
          child: ElevatedButton(
            onPressed: _isSaving ? null : () async {
              //KONTROLLER 
              if (isCreatingNew && _newLessonController.text.isEmpty) return;
              if (!isCreatingNew && selectedLessonId == null) return;

              setState(() {
                _isSaving = true;
              });

              // DERSİ KAYDETME 
              if (isCreatingNew && _newLessonController.text.isNotEmpty) {
                String newName = _newLessonController.text.trim();
                await widget.firestoreService.addLesson(newName);
                
                setState(() {
                  isCreatingNew = false;
                  _isSaving = false; 
                });
                if(mounted) {
                   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Ders eklendi! Şimdi listeden seçip kaydet.")));
                }
                
              } else if (selectedLessonId != null && selectedLessonName != null) {
                // kaydedilen dersi firebasede update etme
                await widget.firestoreService.saveLessonSession(
                  selectedLessonId!,
                  selectedLessonName!,
                  minutes > 0 ? minutes : 1, 
                );
                
                if(mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Tebrikler! $minutes dk $selectedLessonName çalışıldı. 🎉")));
                  widget.onSaved(); 
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple, 
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            child: _isSaving 
                ? const SizedBox(
                    height: 20, 
                    width: 20, 
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                  )
                : const Text("KAYDET VE BİTİR", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }
}