import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/backend.dart';
import '../services/pin_service.dart';
import '../utils/pin_dialog_utils.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final Map<String, List<Map<String, dynamic>>> _gameScores = {
    'Group the Shapes': [],
    'Colour Match': [],
    'Sort the Numbers': [],
  };

  final Map<String, String> _skillMapping = {
    'Colour Match': 'Color Recognition, Attention',
    'Group the Shapes': 'Categorization, Visual Processing',
    'Sort the Numbers': 'Sequencing, Working Memory',
  };

  final Map<String, bool> _expanded = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchAllScores();
  }

  Future<void> _fetchAllScores() async {
    final user = Backend.auth.currentUser;
    if (user == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    try {
      final gameNames = _gameScores.keys.toList();
      final snapshots = await Future.wait(
        gameNames.map((gameName) => Backend.firestore
            .collection('game_scores')
            .where('userId', isEqualTo: user.uid)
            .where('gameName', isEqualTo: gameName)
            .get()),
      );

      for (int i = 0; i < gameNames.length; i++) {
        final gameName = gameNames[i];
        final List<Map<String, dynamic>> scores = snapshots[i].docs.map((doc) {
          final data = doc.data();
          return {
            'score': (data['score'] as num?)?.toInt() ?? 0,
            // A score that is still waiting for internet has no time yet
            'timestamp': (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
          };
        }).toList();

        scores.sort((a, b) => (b['timestamp'] as DateTime).compareTo(a['timestamp'] as DateTime));

        _gameScores[gameName] = scores;
        _expanded.putIfAbsent(gameName, () => false);
      }
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load dashboard data. ${firebaseMessage(e)}')),
        );
      }
    }
  }

  Map<String, dynamic> _calculateStats(String gameName, List<Map<String, dynamic>> scores) {
    if (scores.isEmpty) {
      return {
        'totalGames': 0,
        'averageScore': 0.0,
        'bestScore': 0.0,
        'latestScore': 0.0,
      };
    }
    int totalGames = scores.length;
    List<int> rawScoreValues = scores.map((s) => (s['score'] as int)).toList();
    List<double> displayedScoreValues;

    if (gameName == 'Group the Shapes') {
      const double maxPossibleScoreForShapeGame = 6.0;
      displayedScoreValues = rawScoreValues.map((score) =>
          (score / maxPossibleScoreForShapeGame * 100.0).clamp(0.0, 100.0)).toList();
    } else {
      displayedScoreValues = rawScoreValues.map((score) => score.toDouble()).toList();
    }

    double sumScores = displayedScoreValues.reduce((a, b) => a + b);
    double averageScore = sumScores / totalGames;
    double bestScore = displayedScoreValues.reduce((a, b) => a > b ? a : b);
    double latestScore = displayedScoreValues.first;

    return {
      'totalGames': totalGames,
      'averageScore': averageScore,
      'bestScore': bestScore,
      'latestScore': latestScore,
    };
  }

  Widget _buildWhiteStatText(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.white70)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
      ],
    );
  }

  Widget _buildGameCard(String game, List<Map<String, dynamic>> scores) {
    final stats = _calculateStats(game, scores);
    final isExpanded = _expanded[game] ?? false;
    final reversedScores = scores.take(10).toList().reversed.toList(); // the chart shows the last 10 games

    List<FlSpot> chartSpots = [];
    if (game == 'Group the Shapes') {
      const double maxPossibleScoreForShapeGame = 6.0;
      for (int i = 0; i < reversedScores.length; i++) {
        double normalizedScore = ((reversedScores[i]['score'] as int) / maxPossibleScoreForShapeGame * 100.0).clamp(0.0, 100.0);
        chartSpots.add(FlSpot(i.toDouble(), normalizedScore));
      }
    } else {
      for (int i = 0; i < reversedScores.length; i++) {
        chartSpots.add(FlSpot(i.toDouble(), (reversedScores[i]['score'] as int).toDouble()));
      }
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [Colors.blue.shade300, Colors.blue.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.shade200.withAlpha((255 * 0.5).round()),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          setState(() {
            _expanded.updateAll((key, value) => false);
            _expanded[game] = !isExpanded;
          });
        },
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$game - ${_skillMapping[game]}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                AnimatedRotation(
                  turns: isExpanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 300),
                  child: const Icon(Icons.expand_more, color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildWhiteStatText("Total", stats['totalGames'].toString()),
                _buildWhiteStatText("Avg", "${stats['averageScore'].toStringAsFixed(1)}%"),
                _buildWhiteStatText("Best", "${stats['bestScore'].toStringAsFixed(0)}%"),
                _buildWhiteStatText("Last", "${stats['latestScore'].toStringAsFixed(0)}%"),
              ],
            ),
            if (isExpanded) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 200,
                child: LineChart(
                  LineChartData(
                    minY: 0,
                    maxY: 100,
                    titlesData: FlTitlesData(
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 1,
                          getTitlesWidget: (value, _) {
                            int index = value.toInt();
                            if (index >= 0 && index < reversedScores.length) {
                              return Text(
                                (index + 1).toString(),
                                style: const TextStyle(fontSize: 10, color: Colors.white70),
                              );
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, _) {
                            return Text('${value.toInt()}%',
                                style: const TextStyle(fontSize: 10, color: Colors.white70));
                          },
                          interval: 20,
                          reservedSize: 30,
                        ),
                      ),
                      topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    borderData: FlBorderData(
                      show: true,
                      border: const Border(
                        bottom: BorderSide(color: Colors.white54),
                        left: BorderSide(color: Colors.white54),
                      ),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (value) =>
                          FlLine(color: Colors.white12, strokeWidth: 1),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        isCurved: true,
                        preventCurveOverShooting: true,
                        color: Colors.white,
                        barWidth: 3,
                        belowBarData: BarAreaData(show: false),
                        dotData: FlDotData(show: true),
                        spots: chartSpots,
                      )
                    ],
                    lineTouchData: LineTouchData(
                      enabled: true,
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipColor: (_) => Colors.blueAccent,
                        getTooltipItems: (touchedSpots) {
                          return touchedSpots.map((spot) {
                            return LineTooltipItem(
                              'Score: ${spot.y.toStringAsFixed(0)}%',
                              const TextStyle(color: Colors.white),
                            );
                          }).toList();
                        },
                      ),
                    ),
                  ),
                ),
              )
            ]
          ],
        ),
      ),
    );
  }

  Future<void> _showResetParentalPinDialog() async {
    final oldPinController = TextEditingController();
    final newPinController = TextEditingController();
    final confirmNewPinController = TextEditingController();
    String? errorMessage;
    bool isSaving = false;

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) {
          void showError(String message) => setState(() {
                errorMessage = message;
                isSaving = false;
              });

          Future<void> save() async {
            if (newPinController.text.length != 4 || confirmNewPinController.text.length != 4) {
              return showError('Both new PIN fields must be 4 digits.');
            }
            if (newPinController.text != confirmNewPinController.text) {
              newPinController.clear();
              confirmNewPinController.clear();
              return showError('New PINs do not match.');
            }
            setState(() {
              errorMessage = null;
              isSaving = true;
            });
            try {
              if (oldPinController.text != await PinService.read()) {
                if (dialogContext.mounted) showError('Incorrect Old PIN.');
                return;
              }
              await PinService.save(newPinController.text);
              if (dialogContext.mounted) Navigator.of(dialogContext).pop(true);
            } catch (e) {
              if (dialogContext.mounted) showError('Failed to reset PIN. ${firebaseMessage(e)}');
            }
          }

          return AlertDialog(
            title: const Text('Reset Parental PIN'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  pinField(oldPinController, 'Enter Old PIN'),
                  const SizedBox(height: 16),
                  pinField(newPinController, 'Enter New 4-digit PIN'),
                  const SizedBox(height: 8),
                  pinField(confirmNewPinController, 'Confirm New PIN'),
                  if (errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(errorMessage!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                    ),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: isSaving ? null : () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: isSaving ? null : save,
                child: const Text('Reset PIN'),
              ),
            ],
          );
        },
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Parental PIN reset successfully!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD6EAF8),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Image.asset(
                      'assets/images/ui/back button.png',
                      height: 50,
                      width: 50,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'DASHBOARD',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  _iconButton(
                    onPressed: _showResetParentalPinDialog,
                    icon: Icons.lock_reset,
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                onRefresh: _fetchAllScores,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _gameScores.keys
                        .map((game) => _buildGameCard(game, _gameScores[game]!))
                        .toList(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconButton({required VoidCallback onPressed, required IconData icon}) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFACCEF7),
        shape: BoxShape.circle,
      ),
      padding: const EdgeInsets.all(6),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(30),
        child: Icon(
          icon,
          size: 30,
          color: Colors.black87,
        ),
      ),
    );
  }
}
