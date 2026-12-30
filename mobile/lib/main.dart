// Kikoe Android. Single screen: pick a file (or receive one via share),
// transcribe fully on-device, then save or share the result.
import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:path/path.dart' as p;
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:share_plus/share_plus.dart';

import 'src/l10n.dart';
import 'src/about_screen.dart';
import 'src/app_state.dart';
import 'src/faq_screen.dart';
import 'src/eta.dart';
import 'src/history_screen.dart';
import 'src/sponsor_screen.dart';
import 'src/privacy_screen.dart';
import 'src/licenses_screen.dart';
import 'src/kikoe_theme.dart';
import 'src/model_menu.dart';
import 'src/review_filter.dart';
import 'src/share_handler.dart';
import 'src/review_screen.dart';
import 'src/transcript_editor_screen.dart';

int _wordCount(List<dynamic> segments) {
  var count = 0;
  for (final s in segments) {
    final text = (s.text as String).trim();
    if (text.isEmpty) continue;
    count += text.split(RegExp(r'\s+')).length;
  }
  return count;
}

String _durationLabel(List<dynamic> segments) {
  if (segments.isEmpty) return '0:00';
  final ms = segments.last.endMs as int;
  final totalSeconds = ms ~/ 1000;
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await L10n.instance.load();
  runApp(const KikoeApp());
}

class KikoeApp extends StatefulWidget {
  const KikoeApp({super.key, this.state});

  final AppState? state;

  @override
  State<KikoeApp> createState() => _KikoeAppState();
}

class _KikoeAppState extends State<KikoeApp> {
  late final AppState s;
  late final ShareHandler _share;

  @override
  void initState() {
    super.initState();
    s = widget.state ?? AppState();
    _share = ShareHandler(s);
    // Startup loads settings, creates the model dir and starts the engine.
    // Shares are replayed afterwards so auto-start sees the saved model.
    s.ensureStarted().whenComplete(_share.markStartupComplete);
    _listenForSharedMedia();
  }

  Future<void> _listenForSharedMedia() async {
    // Subscribe early so a share during startup is not missed.
    ReceiveSharingIntent.instance.getMediaStream().listen((files) {
      if (files.isNotEmpty) {
        _share.handle(files.map((f) => f.path).toList());
      }
    });
    try {
      final initial = await ReceiveSharingIntent.instance.getInitialMedia();
      if (initial.isNotEmpty) {
        _share.handle(initial.map((f) => f.path).toList());
      }
    } catch (e) {
      debugPrint('share intent read failed: $e');
    }
  }

  @override
  void dispose() {
    s.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: L10n.instance,
      builder: (context, _) => MaterialApp(
        title: 'Kikoe',
        locale: L10n.instance.flutterLocale,
        supportedLocales: const [Locale('en'), Locale('id')],
        debugShowCheckedModeBanner: false,
        theme: kikoeTheme(),
        home: KikoeHome(state: s),
      ),
    );
  }
}

class KikoeHome extends StatefulWidget {
  const KikoeHome({super.key, required this.state});

  final AppState state;

  @override
  State<KikoeHome> createState() => _KikoeHomeState();
}

class _KikoeHomeState extends State<KikoeHome> {
  AppState get state => widget.state;

  int _tab = 0;

  @override
  void initState() {
    super.initState();
    state.addListener(_onStateChanged);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _requestStorageNotice(),
    );
  }

  bool _noticeRequested = false;

  /// The storage state arrives asynchronously after startup. Checking only on
  /// the first frame would miss it, so this also runs on every state change
  /// until the notice has been handled once.
  void _requestStorageNotice() {
    if (_noticeRequested || state.storageNoticeShown) return;
    if (state.legacyStorageState < 0) return;
    _noticeRequested = true;
    _maybeShowStorageNotice();
  }

  @override
  void dispose() {
    state.removeListener(_onStateChanged);
    super.dispose();
  }

  String? _notifiedLocation;
  String? _notifiedError;
  JobStage? _lastStage;

  void _onStateChanged() {
    final stage = state.stage;
    if (stage == JobStage.done && _lastStage != stage) {
      // ignore: deprecated_member_use
      SemanticsService.announce(
        tr('Transcription finished'),
        TextDirection.ltr,
      );
    }
    _lastStage = stage;
    if (!_noticeRequested &&
        !state.storageNoticeShown &&
        state.legacyStorageState >= 0) {
      _requestStorageNotice();
    }
    final loc = state.savedLocation.isEmpty ? null : state.savedLocation;
    if (loc != null && loc != _notifiedLocation && mounted) {
      _notifiedLocation = loc;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(trArgs('Saved to {path}', {'path': loc})),
          duration: const Duration(seconds: 5),
        ),
      );
    }
    final err = state.saveError;
    if (err != null && err != _notifiedError && mounted) {
      _notifiedError = err;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(trArgs('Could not save: {error}', {'error': err})),
          backgroundColor: const Color(0xFF3A241E),
        ),
      );
    }
  }

  Future<void> _maybeShowStorageNotice() async {
    if (state.storageNoticeShown) return;
    if (state.legacyStorageState < 0) return; // worker not ready yet
    // 0 = not needed (API 29+), 1 = granted. Only the legacy case needs action.
    if (state.legacyStorageState == 2) {
      final allow = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.folder_open, color: kBrand),
          title: Text(tr('Save transcripts to Downloads')),
          content: Text(
            tr(
                  'Kikoe saves your transcripts into Downloads/kikoe so they are easy to find. ',
                ) +
                tr(
                  'On this Android version, that needs the storage permission. ',
                ) +
                tr('Your audio files never leave the device either way.'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(tr('Not now')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(tr('Allow')),
            ),
          ],
        ),
      );
      if (allow == true) {
        await state.requestLegacyStoragePermission();
      }
    }
    await state.markStorageNoticeShown();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowMultiple: true,
      allowedExtensions: const [
        'wav',
        'mp3',
        'm4a',
        'flac',
        'ogg',
        'aac',
        'wma',
        'opus',
        'mp4',
        'mkv',
        'mov',
        'webm',
        'avi',
        '3gp',
      ],
    );
    if (result == null) return;
    final paths = result.files.map((f) => f.path).whereType<String>().toList();
    if (paths.isEmpty) return;
    if (paths.length == 1) {
      state.setInput(paths.single);
    } else {
      state.setInputs(paths);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            shape: const Border(bottom: BorderSide(color: kHairline)),
            titleSpacing: 12,
            title: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: Image.asset('assets/icon.png', width: 30, height: 30),
                ),
                SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Kikoe'),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: kText,
                        letterSpacing: 0.3,
                      ),
                    ),
                    Text(
                      tr('聞こえ · offline'),
                      style: TextStyle(fontSize: 11, color: kDim),
                    ),
                  ],
                ),
              ],
            ),
            actions: [],
          ),
          body: IndexedStack(
            index: _tab,
            children: [
              SafeArea(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    RiseIn(index: 0, child: _StepStrip(state: state)),
                    const SizedBox(height: kSpaceLg),
                    if (state.inputPath == null)
                      RiseIn(index: 1, child: _PickCard(onTap: _pickFile))
                    else
                      RiseIn(
                        index: 1,
                        child: _FileCard(state: state, onChange: _pickFile),
                      ),
                    if (state.queue.length > 1) ...[
                      const SizedBox(height: 10),
                      _QueueStrip(state: state),
                    ],
                    const SizedBox(height: 14),
                    RiseIn(index: 2, child: _ModelSection(state: state)),
                    const SizedBox(height: 14),
                    RiseIn(index: 3, child: _OptionsSection(state: state)),
                    const SizedBox(height: 16),
                    RiseIn(index: 4, child: _ActionButton(state: state)),
                    if (state.stage == JobStage.done &&
                        state.hasNextInQueue) ...[
                      SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: () {
                            state.advanceQueue();
                            if (state.selectedModelCached) {
                              state.transcribe();
                            }
                          },
                          icon: const Icon(Icons.skip_next),
                          label: Text(
                            trArgs('Next: {file}', {
                              'file': p.basename(
                                state.queue[state.queueIndex + 1],
                              ),
                            }),
                          ),
                        ),
                      ),
                    ],
                    if (state.stage == JobStage.decoding ||
                        state.stage == JobStage.transcribing) ...[
                      const SizedBox(height: kSpaceLg),
                      _ProgressCard(state: state),
                    ],
                    if (state.error != null &&
                        state.stage == JobStage.failed) ...[
                      SizedBox(height: 12),
                      _ErrorCard(message: state.error!),
                    ],
                    if (state.segments.isNotEmpty) ...[
                      SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SectionLabel(tr('Transcript')),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: tr('Review transcript'),
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => ReviewScreen(
                                        title: p.basename(
                                          state.inputPath ?? 'file',
                                        ),
                                        segments: state.segments
                                            .map(
                                              (s) => ReviewSegment(
                                                s.startMs,
                                                s.endMs,
                                                s.text,
                                                confidence: s.confidence,
                                                speaker: s.speaker,
                                                words: s.words
                                                    .map(
                                                      (w) => ReviewWord(
                                                        w.startMs,
                                                        w.endMs,
                                                        w.text,
                                                      ),
                                                    )
                                                    .toList(),
                                              ),
                                            )
                                            .toList(),
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(
                                  Icons.fact_check_outlined,
                                  color: kDim,
                                  size: 20,
                                ),
                              ),
                              IconButton(
                                tooltip: tr('Edit transcript'),
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => TranscriptEditorScreen(
                                        segments: state.segments
                                            .map(
                                              (s) => SegmentEntry(
                                                s.startMs,
                                                s.endMs,
                                                s.text,
                                              ),
                                            )
                                            .toList(),
                                        onSave: (entries) {
                                          state.replaceSegments(
                                            entries
                                                .map(
                                                  (e) => Segment(
                                                    e.startMs,
                                                    e.endMs,
                                                    e.text.trim(),
                                                  ),
                                                )
                                                .toList(),
                                          );
                                        },
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  color: kDim,
                                  size: 20,
                                ),
                              ),
                              IconButton(
                                tooltip: tr('Copy transcript'),
                                onPressed: () {
                                  Clipboard.setData(
                                    ClipboardData(
                                      text: state.segments
                                          .map((s) => s.text.trim())
                                          .where((t) => t.isNotEmpty)
                                          .join('\n'),
                                    ),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        tr('Transcript copied to clipboard'),
                                      ),
                                      behavior: SnackBarBehavior.floating,
                                      duration: Duration(seconds: 2),
                                    ),
                                  );
                                },
                                icon: const Icon(
                                  Icons.content_copy,
                                  color: kDim,
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      MotionBox(
                        id: state.segments.length,
                        child: SectionCard(
                          child: SelectableText(
                            state.segments.map((s) => s.text).join(),
                            style: const TextStyle(
                              fontSize: 14,
                              color: kText,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        '${_wordCount(state.segments)} words · ${_durationLabel(state.segments)} · ${state.segments.length} segments',
                        style: const TextStyle(fontSize: 12, color: kDim),
                      ),
                      SizedBox(height: 12),
                      SectionLabel(tr('Save or share')),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final f in AppState.formats)
                            FilledButton.tonalIcon(
                              onPressed: () =>
                                  state.saveTranscription(f, (_) {}),
                              icon: const Icon(Icons.save_alt, size: 18),
                              label: Text(f.toUpperCase()),
                            ),
                          OutlinedButton.icon(
                            onPressed: () =>
                                state.shareTranscription('txt', (path) async {
                                  await SharePlus.instance.share(
                                    ShareParams(
                                      files: [XFile(path)],
                                      text: tr('Kikoe transcript'),
                                    ),
                                  );
                                }),
                            icon: const Icon(Icons.share, size: 18),
                            label: Text(tr('Share')),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Text(
                        tr('Saves into Downloads/kikoe'),
                        style: TextStyle(fontSize: 12, color: kDim),
                      ),
                    ],
                  ],
                ),
              ),
              const HistoryScreen(),
              const MoreScreen(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.mic_none),
                selectedIcon: const Icon(Icons.mic),
                label: tr('Transcribe'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.history_outlined),
                label: tr('History'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.more_horiz),
                label: tr('More'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        shape: const Border(bottom: BorderSide(color: kHairline)),
        title: Text(tr('More')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(kSpaceLg),
        children: [
          LinkTile(
            icon: Icons.help_outline,
            title: tr('FAQ'),
            onTap: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const FaqScreen())),
          ),
          LinkTile(
            icon: Icons.info_outline,
            title: tr('About'),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const AboutScreen())),
          ),
          LinkTile(
            icon: Icons.volunteer_activism,
            title: tr('Sponsor'),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const SponsorScreen())),
          ),
          LinkTile(
            icon: Icons.privacy_tip_outlined,
            title: tr('Privacy policy'),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const PrivacyScreen())),
          ),
          LinkTile(
            icon: Icons.gavel_outlined,
            title: tr('Licenses'),
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const LicensesScreen())),
          ),
        ],
      ),
    );
  }
}

class _StepStrip extends StatelessWidget {
  const _StepStrip({required this.state});

  final AppState state;

  int get _current {
    if (state.inputPath == null) return 0;
    if (state.stage == JobStage.done) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final labels = [tr('Choose file'), tr('Settings'), tr('Result')];
    return KikoeStepStrip(
      current: _current,
      labels: labels,
      semanticsLabel:
          '${tr('Step')} ${_current + 1} ${tr('of')} ${labels.length}: ${labels[_current]}',
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final decoding = state.stage == JobStage.decoding;
    final label = decoding
        ? tr('Decoding media…')
        : state.progress > 0
        ? tr('Transcribing…')
        : tr('Preparing…');
    // Tabular figures keep the percentage and ETA from shifting width as
    // they change, which otherwise makes the row jitter every update.
    const numbers = TextStyle(
      fontSize: 12,
      color: kText,
      fontFeatures: [FontFeature.tabularFigures()],
    );
    return Container(
      padding: const EdgeInsets.all(kSpaceLg),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(kRadiusLg),
        border: Border.all(color: kBrand.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontSize: 13, color: kText),
                ),
              ),
              if (!decoding && state.progress > 0)
                Text('${state.progress}%', style: numbers),
              if (!decoding && state.etaMs != null) ...[
                const SizedBox(width: kSpaceSm),
                Text(
                  '· ${formatEtaLabel(state.etaMs!)}',
                  style: numbers.copyWith(color: kDim),
                ),
              ],
            ],
          ),
          const SizedBox(height: kSpaceMd),
          Semantics(
            label: decoding
                ? tr('Decoding media…')
                : trArgs('Transcribing… {percent}%', {
                    'percent': '${state.progress}',
                  }),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: decoding ? 0 : state.progress / 100),
              duration: kMotion(context, kMotionEnter),
              curve: kCurveOut,
              builder: (context, value, _) => WaveformBars(
                bars: 32,
                height: 40,
                barWidth: 4,
                playing: true,
                progress: decoding ? null : value,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QueueStrip extends StatelessWidget {
  const _QueueStrip({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.playlist_play, color: kBrand, size: 20),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              '${state.queue.length} files queued · #${state.queueIndex + 1}',
              style: const TextStyle(
                fontSize: 12,
                color: kText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            tr('Finish file, tap Next'),
            style: TextStyle(fontSize: 11, color: kDim),
          ),
        ],
      ),
    );
  }
}

class _PickCard extends StatelessWidget {
  const _PickCard({required this.onTap});

  final Future<void> Function() onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kSurface,
      borderRadius: BorderRadius.circular(kRadiusXl),
      child: InkWell(
        borderRadius: BorderRadius.circular(kRadiusXl),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(kRadiusXl),
            border: Border.all(color: kHairline),
            gradient: kGlowGradient,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
            child: Column(
              children: [
                const WaveformBars(bars: 24, height: 52, barWidth: 5),
                const SizedBox(height: kSpaceLg),
                Text(
                  tr('Pick an audio or video file'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: kText,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: kSpaceSm),
                Text(
                  tr(
                    'Or share a file to Kikoe from any app.\nFree, unlimited, 100% offline.',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: kDim,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: kSpaceLg),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: kSpaceLg,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: kBrandGradient,
                    borderRadius: BorderRadius.circular(kRadiusPill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.upload_file,
                        size: 18,
                        color: kOnBrand,
                      ),
                      const SizedBox(width: kSpaceSm),
                      Text(
                        tr('Browse files'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: kOnBrand,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FileCard extends StatelessWidget {
  const _FileCard({required this.state, required this.onChange});

  final AppState state;
  final Future<void> Function() onChange;

  @override
  Widget build(BuildContext context) {
    final path = state.inputPath!;
    final name = p.basename(path);
    int? sizeKb;
    try {
      sizeKb = File(path).lengthSync() ~/ 1024;
    } catch (_) {
      sizeKb = null;
    }
    final isAudio = const [
      '.wav',
      '.mp3',
      '.m4a',
      '.flac',
      '.ogg',
      '.aac',
      '.wma',
      '.opus',
    ].any((e) => path.toLowerCase().endsWith(e));
    return SectionCard(
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: kBrandSoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              isAudio ? Icons.audiotrack : Icons.movie,
              color: kBrand,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: kText,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                if (sizeKb != null)
                  Text(
                    (sizeKb / 1024) >= 1024
                        ? '${(sizeKb / 1024 / 1024).toStringAsFixed(2)} GB'
                        : '${(sizeKb / 1024).toStringAsFixed(1)} MB',
                    style: const TextStyle(color: kDim, fontSize: 12),
                  ),
              ],
            ),
          ),
          TextButton(onPressed: onChange, child: Text(tr('Change'))),
        ],
      ),
    );
  }
}

class _ModelSection extends StatelessWidget {
  const _ModelSection({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final model = state.selectedModel!;
    final percent = state.downloadPercentOf(model.name);
    final cached = state.selectedModelCached;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionLabel(tr('Model')),
          DropdownButton<String>(
            value: state.modelName,
            isExpanded: true,
            dropdownColor: kSurface,
            underline: const SizedBox.shrink(),
            items: [
              ...kMobileModels.map(
                (m) => DropdownMenuItem(
                  value: m.name,
                  child: Text(
                    '${m.name}  ·  ${m.sizeMb.toStringAsFixed(0)} MB',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              ...state.customModels.map(
                (m) => DropdownMenuItem(
                  value: m.name,
                  child: Text(
                    '${m.name}  ·  imported',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: (v) {
              if (v != null) state.setModel(v);
            },
          ),
          if (state.customModels.isNotEmpty) ...[
            SizedBox(height: 4),
            ...state.customModels.map(
              (m) => Row(
                children: [
                  Expanded(
                    child: Text(
                      '${m.name} (${m.sizeMb.toStringAsFixed(0)} MB)',
                      style: const TextStyle(fontSize: 11, color: kDim),
                    ),
                  ),
                  IconButton(
                    tooltip: tr('Delete imported model'),
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 16,
                      color: kDim,
                    ),
                    onPressed: () => state.removeCustomModel(m),
                  ),
                ],
              ),
            ),
          ],
          TextButton.icon(
            onPressed: () async {
              final result = await FilePicker.platform.pickFiles(
                type: FileType.custom,
                allowedExtensions: const ['bin', 'gguf'],
              );
              if (result == null || result.files.single.path == null) return;
              final path = result.files.single.path!;
              await state.importModel(path, p.basenameWithoutExtension(path));
            },
            icon: const Icon(Icons.file_upload_outlined, size: 16),
            label: Text(tr('Import a model…')),
          ),
          SizedBox(height: 10),
          if (percent != null) ...[
            Text(
              trArgs('Downloading {model}… {percent}%', {
                'model': model.name,
                'percent': '$percent',
              }),
              style: const TextStyle(fontSize: 12, color: kText),
            ),
            SizedBox(height: 8),
            LinearProgressIndicator(
              value: percent / 100,
              backgroundColor: kSurface2,
              color: kBrand,
            ),
          ] else if (!cached) ...[
            Text(
              'One-time download, then fully offline. ${model.sizeMb.toStringAsFixed(0)} MB.',
              style: const TextStyle(fontSize: 12, color: kDim),
            ),
            SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: () => state.downloadModel(model.name),
              icon: const Icon(Icons.download),
              label: Text(trArgs('Download {model}', {'model': model.name})),
            ),
            if (state.downloadError != null) ...[
              SizedBox(height: 8),
              Text(
                state.downloadError!,
                style: const TextStyle(fontSize: 12, color: kBrand),
              ),
            ],
          ] else
            Text(
              trArgs('{note} · cached, works offline', {'note': model.note}),
              style: const TextStyle(fontSize: 12, color: kDim),
            ),
        ],
      ),
    );
  }
}

class _PromptField extends StatefulWidget {
  const _PromptField({required this.state});

  final AppState state;

  @override
  State<_PromptField> createState() => _PromptFieldState();
}

class _PromptFieldState extends State<_PromptField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.state.initialPrompt);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: widget.state.setInitialPrompt,
      minLines: 1,
      maxLines: 3,
      style: const TextStyle(fontSize: 12, color: kText),
      decoration: InputDecoration(
        labelText: tr('Custom vocabulary (optional)'),
        hintText: tr('Names, jargon, e.g. Kikoe, Prasetyo, .srt…'),
        hintStyle: const TextStyle(fontSize: 12, color: kDim),
        labelStyle: const TextStyle(fontSize: 12, color: kDim),
        border: InputBorder.none,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 8),
      ),
    );
  }
}

class _OptionsSection extends StatelessWidget {
  const _OptionsSection({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionLabel(tr('Options')),
          SectionLabel(tr('Speed and quality')),
          DropdownButton<String>(
            value: state.speedMode,
            isExpanded: true,
            dropdownColor: kSurface,
            underline: const SizedBox.shrink(),
            items: [
              DropdownMenuItem(value: 'fast', child: Text(tr('Fast'))),
              DropdownMenuItem(value: 'balanced', child: Text(tr('Balanced'))),
              DropdownMenuItem(value: 'accurate', child: Text(tr('Accurate'))),
            ],
            onChanged: (v) {
              if (v != null) state.setSpeedMode(v);
            },
          ),
          Text(
            tr(
              'A preset sets the model and VAD. Pick any model below to override.',
            ),
            style: const TextStyle(fontSize: 11, color: kDim),
          ),
          SizedBox(height: 10),
          Row(
            children: [
              Text(tr('Language'), style: TextStyle(fontSize: 12, color: kDim)),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButton<String>(
                  value: state.language,
                  isExpanded: true,
                  dropdownColor: kSurface,
                  underline: const SizedBox.shrink(),
                  items: AppState.languages
                      .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) state.setLanguage(v);
                  },
                ),
              ),
            ],
          ),
          SwitchListTile(
            value: state.translate,
            onChanged: state.setTranslate,
            title: Text(tr('Translate to English')),
            dense: true,
            contentPadding: EdgeInsets.zero,
          ),
          SwitchListTile(
            value: state.useVad,
            onChanged: state.setUseVad,
            title: Text(tr('Filter silence (VAD)')),
            subtitle: state.useVad && !state.vadReady
                ? Text(
                    tr('Silero model (0.9 MB) downloads once'),
                    style: TextStyle(fontSize: 12),
                  )
                : Text(
                    tr('Skip silent regions with Silero VAD'),
                    style: TextStyle(fontSize: 12),
                  ),
            dense: true,
            contentPadding: EdgeInsets.zero,
          ),
          SizedBox(height: 4),
          SwitchListTile(
            value: state.wordTimestamps,
            onChanged: state.setWordTimestamps,
            title: Text(tr('Word timestamps')),
            subtitle: Text(
              tr('Precise timing for every word (slower)'),
              style: const TextStyle(fontSize: 12),
            ),
            dense: true,
            contentPadding: EdgeInsets.zero,
          ),
          SwitchListTile(
            value: state.diarize,
            onChanged: state.setDiarize,
            title: Text(tr('Detect speakers')),
            subtitle: Text(
              tr('Label speaker changes (experimental)'),
              style: const TextStyle(fontSize: 12),
            ),
            dense: true,
            contentPadding: EdgeInsets.zero,
          ),
          SwitchListTile(
            value: state.autoSave,
            onChanged: state.setAutoSave,
            title: Text(tr('Save automatically')),
            subtitle: Text(
              tr('SRT goes to Downloads/kikoe when done'),
              style: TextStyle(fontSize: 12),
            ),
            dense: true,
            contentPadding: EdgeInsets.zero,
          ),
          _PromptField(state: state),

          SizedBox(height: 6),
          if (state.promptLibrary.isNotEmpty)
            DropdownButton<String>(
              value: state.activePromptName,
              hint: Text(tr('Saved prompts')),
              isExpanded: true,
              dropdownColor: kSurface,
              underline: const SizedBox.shrink(),
              items: state.promptLibrary.keys
                  .map(
                    (k) => DropdownMenuItem(
                      value: k,
                      child: Text(k, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) state.applyPrompt(v);
              },
            ),
          Row(
            children: [
              TextButton.icon(
                onPressed: () async {
                  final controller = TextEditingController();
                  final name = await showDialog<String>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(tr('Save prompt')),
                      content: TextField(
                        controller: controller,
                        autofocus: true,
                        decoration: InputDecoration(
                          labelText: tr('Prompt name'),
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: Text(tr('Cancel')),
                        ),
                        FilledButton(
                          onPressed: () =>
                              Navigator.of(ctx).pop(controller.text),
                          child: Text(tr('Save')),
                        ),
                      ],
                    ),
                  );
                  if (name != null && name.trim().isNotEmpty) {
                    state.savePrompt(name, state.initialPrompt);
                  }
                },
                icon: const Icon(Icons.bookmark_add_outlined, size: 16),
                label: Text(tr('Save prompt')),
              ),
              if (state.activePromptName != null)
                IconButton(
                  tooltip: tr('Delete prompt'),
                  icon: const Icon(Icons.delete_outline, size: 16, color: kDim),
                  onPressed: () => state.removePrompt(state.activePromptName!),
                ),
            ],
          ),
          if (state.downloadPercentOf('vad-silero') != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  const Icon(Icons.download, size: 14, color: kDim),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      trArgs('Downloading Silero VAD model… {percent}%', {
                        'percent': '${state.downloadPercentOf('vad-silero')}',
                      }),
                      style: const TextStyle(fontSize: 12, color: kDim),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final running =
        state.stage == JobStage.decoding ||
        state.stage == JobStage.transcribing;
    final ready = state.inputPath != null && state.selectedModelCached;
    final done = state.stage == JobStage.done;
    final label = running
        ? tr('Cancel')
        : done
        ? tr('Transcribe again')
        : ready
        ? tr('Transcribe')
        : state.inputPath == null
        ? tr('Pick a file first')
        : tr('Download the model first');
    // One control that morphs between the primary action and Cancel keeps the
    // layout stable while a job runs.
    return SizedBox(
      height: 56,
      child: AnimatedSwitcher(
        duration: kMotion(context, kMotionEnter),
        switchInCurve: kCurveOut,
        switchOutCurve: kCurveOut,
        child: running
            ? SizedBox(
                key: const ValueKey('cancel'),
                width: double.infinity,
                height: 56,
                child: FilledButton.icon(
                  onPressed: state.cancelCurrent,
                  style: FilledButton.styleFrom(
                    backgroundColor: kSurface2,
                    foregroundColor: kText,
                  ),
                  icon: const Icon(Icons.stop),
                  label: Text(label),
                ),
              )
            : SizedBox(
                key: const ValueKey('start'),
                width: double.infinity,
                child: BrandGradientButton(
                  label: label,
                  icon: Icons.play_arrow,
                  onPressed: ready ? state.transcribe : null,
                ),
              ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color.fromARGB(255, 46, 22, 18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: kBrand),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontSize: 12, color: kText),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
