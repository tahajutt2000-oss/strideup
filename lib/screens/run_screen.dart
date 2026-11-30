import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geolocator_android/geolocator_android.dart'
    show AndroidSettings, ForegroundNotificationConfig;

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets.dart';

enum RunPhase { idle, countdown, running, paused, finished }

class RunScreen extends StatefulWidget {
  const RunScreen({super.key});

  @override
  State<RunScreen> createState() => _RunScreenState();
}

class _RunScreenState extends State<RunScreen> {
  RunPhase phase = RunPhase.idle;
  double goalKm = 0; // 0 = free run
  int count = 3;
  int elapsed = 0;
  double distM = 0;
  final List<List<double>> route = [];
  Position? last;
  StreamSubscription<Position>? sub;
  Timer? timer;
  bool goalAnnounced = false;
  String? gpsMsg;

  @override
  void dispose() {
    sub?.cancel();
    timer?.cancel();
    super.dispose();
  }

  // ───────────── permissions ─────────────

  Future<bool> _ensurePermission() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      _snack('Please turn on GPS / location services first.');
      return false;
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied) {
      _snack('Location permission is needed to track your run.');
      return false;
    }
    if (perm == LocationPermission.deniedForever) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Location is blocked. Enable it in app settings.'),
          action: SnackBarAction(
            label: 'Settings',
            onPressed: () => Geolocator.openAppSettings(),
          ),
        ),
      );
      return false;
    }
    return true;
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ───────────── run flow ─────────────

  Future<void> _start() async {
    final ok = await _ensurePermission();
    if (!ok || !mounted) return;
    setState(() {
      phase = RunPhase.countdown;
      count = 3;
    });
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (count > 1) {
        setState(() => count--);
      } else {
        t.cancel();
        _begin();
      }
    });
  }

  void _begin() {
    elapsed = 0;
    distM = 0;
    route.clear();
    last = null;
    goalAnnounced = false;
    gpsMsg = null;
    setState(() => phase = RunPhase.running);

    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (phase == RunPhase.running && mounted) {
        setState(() => elapsed++);
      }
    });
    _startGps();
  }

  void _startGps() {
    sub?.cancel();
    final LocationSettings settings = defaultTargetPlatform == TargetPlatform.android
        ? AndroidSettings(
            accuracy: LocationAccuracy.bestForNavigation,
            distanceFilter: 4,
            intervalDuration: const Duration(seconds: 2),
            foregroundNotificationConfig: const ForegroundNotificationConfig(
              notificationTitle: 'StrideUp is tracking your run',
              notificationText: 'Tap to return to the app',
              enableWakeLock: true,
            ),
          )
        : const LocationSettings(
            accuracy: LocationAccuracy.bestForNavigation,
            distanceFilter: 4,
          );
    sub = Geolocator.getPositionStream(locationSettings: settings).listen(
      _onPosition,
      onError: (Object _) {
        if (mounted) setState(() => gpsMsg = 'GPS signal lost');
      },
    );
  }

  void _onPosition(Position p) {
    if (phase != RunPhase.running || !mounted) return;
    if (p.accuracy > 35) {
      setState(() => gpsMsg = 'Weak GPS signal');
      return;
    }
    final prev = last;
    if (prev == null) {
      last = p;
      route.add([p.latitude, p.longitude]);
      setState(() => gpsMsg = null);
      return;
    }
    final d = Geolocator.distanceBetween(
        prev.latitude, prev.longitude, p.latitude, p.longitude);
    if (d < 2) return; // jitter
    if (d > 150) {
      // GPS jump – ignore this fix but restart from it
      last = p;
      return;
    }
    last = p;
    route.add([p.latitude, p.longitude]);
    setState(() {
      distM += d;
      gpsMsg = null;
    });
    if (goalKm > 0 && !goalAnnounced && distM >= goalKm * 1000) {
      goalAnnounced = true;
      _snack('Goal reached – ${goalKm.toStringAsFixed(0)} km! 🎉');
    }
  }

  void _togglePause() {
    if (phase == RunPhase.running) {
      last = null; // don't count the gap while paused
      setState(() => phase = RunPhase.paused);
    } else if (phase == RunPhase.paused) {
      setState(() => phase = RunPhase.running);
    }
  }

  void _finish() {
    sub?.cancel();
    timer?.cancel();
    setState(() => phase = RunPhase.finished);
  }

  void _reset() {
    setState(() {
      phase = RunPhase.idle;
      elapsed = 0;
      distM = 0;
      route.clear();
      last = null;
      gpsMsg = null;
    });
  }

  void _save() {
    AppStore.I.addRun(RunRecord(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      date: DateTime.now(),
      distanceKm: distM / 1000,
      durationSec: elapsed,
      route: _downsample(route, 300),
    ));
    _reset();
    _snack('Run saved 🙌');
  }

  List<List<double>> _downsample(List<List<double>> r, int maxPts) {
    double rnd(double v) => (v * 1e6).round() / 1e6;
    List<double> fix(List<double> p) => [rnd(p[0]), rnd(p[1])];
    if (r.length <= maxPts) return r.map(fix).toList();
    final step = r.length / maxPts;
    return [
      for (var i = 0; i < maxPts; i++) fix(r[(i * step).floor()]),
      fix(r.last),
    ];
  }

  // ───────────── UI ─────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: SafeArea(child: _body()));
  }

  Widget _body() {
    switch (phase) {
      case RunPhase.idle:
        return _idle();
      case RunPhase.countdown:
        return _countdown();
      case RunPhase.running:
      case RunPhase.paused:
        return _active();
      case RunPhase.finished:
        return _summary();
    }
  }

  Widget _idle() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        const Text('Run',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text(
          'Set a goal and hit start. We track distance, pace and route with GPS.',
          style: TextStyle(color: C.muted, height: 1.4),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final g in const [0.0, 3.0, 5.0, 10.0])
              ChoiceChip(
                label: Text(g == 0 ? 'Free run' : '${g.toStringAsFixed(0)} km'),
                selected: goalKm == g,
                showCheckmark: false,
                selectedColor: C.accent,
                backgroundColor: C.surface2,
                side: BorderSide.none,
                labelStyle: TextStyle(
                  color: goalKm == g ? Colors.black : Colors.white,
                  fontWeight: FontWeight.w800,
                ),
                onSelected: (_) => setState(() => goalKm = g),
              ),
          ],
        ),
        const SizedBox(height: 20),
        const RouteView(
          points: [],
          height: 220,
          emptyText: 'Your route will appear here',
        ),
        const SizedBox(height: 36),
        Center(
          child: GestureDetector(
            onTap: _start,
            child: Container(
              width: 156,
              height: 156,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: C.accent,
                boxShadow: [
                  BoxShadow(
                    color: C.accent.withOpacity(0.35),
                    blurRadius: 44,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  'START',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),
        const Center(
          child: Text(
            'Keep GPS on and allow location access.\nBest accuracy outdoors.',
            textAlign: TextAlign.center,
            style: TextStyle(color: C.muted, fontSize: 13, height: 1.4),
          ),
        ),
      ],
    );
  }

  Widget _countdown() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('GET READY',
              style: TextStyle(
                  color: C.muted, letterSpacing: 2, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Text('$count',
              style: const TextStyle(
                  fontSize: 160, fontWeight: FontWeight.w900, color: C.accent)),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, String unit) {
    return Expanded(
      child: StatBlock(
        label: label,
        value: value,
        unit: unit,
        align: CrossAxisAlignment.center,
      ),
    );
  }

  Widget _active() {
    final paused = phase == RunPhase.paused;
    final km = distM / 1000;
    final pace = km > 0.02 ? elapsed / km : 0.0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Row(
          children: [
            Pill(
              text: paused ? 'PAUSED' : 'RUNNING',
              color: paused ? C.warn : C.accent,
              icon: paused ? Icons.pause_rounded : Icons.circle,
            ),
            const Spacer(),
            if (gpsMsg != null)
              Pill(text: gpsMsg!, icon: Icons.gps_off_rounded, color: C.warn),
          ],
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            fmtDuration(elapsed),
            style: const TextStyle(
                fontSize: 76, fontWeight: FontWeight.w900, height: 1),
          ),
        ),
        const SizedBox(height: 6),
        const Center(
          child: Text('TIME',
              style: TextStyle(
                  color: C.muted,
                  fontSize: 12,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 26),
        Row(
          children: [
            _stat('DISTANCE', km.toStringAsFixed(2), 'km'),
            _stat('AVG PACE', fmtPace(pace), '/km'),
            _stat('CALORIES', '${(km * 65).round()}', 'kcal'),
          ],
        ),
        if (goalKm > 0) ...[
          const SizedBox(height: 20),
          LinearProgressIndicator(
            value: (km / goalKm).clamp(0.0, 1.0).toDouble(),
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: C.surface2,
            color: C.accent,
          ),
          const SizedBox(height: 6),
          Text(
            'Goal ${goalKm.toStringAsFixed(0)} km',
            style: const TextStyle(color: C.muted, fontSize: 12),
          ),
        ],
        const SizedBox(height: 20),
        RouteView(points: route, height: 220, emptyText: 'Waiting for GPS…'),
        const SizedBox(height: 28),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            roundButton(
              icon: paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              onTap: _togglePause,
              size: 80,
            ),
            const SizedBox(width: 28),
            roundButton(
              icon: Icons.stop_rounded,
              onTap: _finish,
              color: C.warn,
              iconColor: Colors.white,
              size: 80,
            ),
          ],
        ),
      ],
    );
  }

  Widget _summary() {
    final km = distM / 1000;
    final pace = km > 0.02 ? elapsed / km : 0.0;
    final tooShort = distM < 50;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Text(tooShort ? 'Run finished' : 'Great run! 🎉',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(fmtDateTime(DateTime.now()),
            style: const TextStyle(color: C.muted)),
        const SizedBox(height: 20),
        AppCard(
          child: Column(
            children: [
              Row(
                children: [
                  _stat('DISTANCE', km.toStringAsFixed(2), 'km'),
                  _stat('TIME', fmtDuration(elapsed), ''),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  _stat('AVG PACE', fmtPace(pace), '/km'),
                  _stat('CALORIES', '${(km * 65).round()}', 'kcal'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        RouteView(points: route, height: 240, emptyText: 'No route recorded'),
        const SizedBox(height: 24),
        if (tooShort)
          const Padding(
            padding: EdgeInsets.only(bottom: 14),
            child: Text(
              'This run was too short to save (under 50 m).',
              style: TextStyle(color: C.muted),
            ),
          )
        else
          FilledButton(
            style: primaryButton(),
            onPressed: _save,
            child: const Text('Save run'),
          ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: _reset,
          style: TextButton.styleFrom(
            foregroundColor: C.warn,
            minimumSize: const Size.fromHeight(48),
          ),
          child: const Text('Discard'),
        ),
      ],
    );
  }
}
