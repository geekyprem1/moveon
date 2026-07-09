import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../theme/premium_theme_helper.dart';
import '../../../utils/haptic_service.dart';
import '../../../providers/providers.dart';
import '../../../utils/recovery_calculator.dart';
import '../domain/coach_message.dart';
import 'coach_controller.dart';
import 'sos_experience_view.dart';
import 'healing_orb.dart';

class CoachScreen extends ConsumerStatefulWidget {
  const CoachScreen({super.key});

  @override
  ConsumerState<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends ConsumerState<CoachScreen> with TickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _reflectionController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  // Rotating Input Placeholders
  final List<String> _placeholders = [
    "Tell me what's hurting today...",
    "What's weighing on your heart?",
    "I'm listening...",
    "Share what's on your mind...",
    "What feels hardest today?",
  ];
  int _placeholderIndex = 0;
  Timer? _placeholderTimer;

  @override
  void initState() {
    super.initState();
    _startPlaceholderRotation();
  }

  void _startPlaceholderRotation() {
    _placeholderTimer = Timer.periodic(const Duration(seconds: 6), (timer) {
      if (mounted) {
        setState(() {
          _placeholderIndex = (_placeholderIndex + 1) % _placeholders.length;
        });
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _reflectionController.dispose();
    _scrollController.dispose();
    _placeholderTimer?.cancel();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutQuad,
        );
      }
    });
  }

  void _showLimitReachedDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          backgroundColor: theme.colorScheme.surface,
          title: Row(
            children: [
              const Icon(Icons.lock_clock_outlined, color: Color(0xFFC76D6A)),
              const SizedBox(width: 12),
              Text(
                "Daily Limit Reached",
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: const Text(
            "You have used all 20 of your free messages for today. \n\nTake this as an invitation to pause, take a deep breath, and let your emotions settle. Break Coach will be here to guide you again tomorrow.",
            style: TextStyle(height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                ref.read(coachControllerProvider.notifier).clearError();
              },
              child: const Text(
                "Reflect & Close",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }


  String _getQuoteForStage(String stage) {
    final dayOfYear = DateTime.now().difference(DateTime(DateTime.now().year, 1, 1)).inDays;
    
    final shockQuotes = [
      "Today is hard. That doesn't mean you're going backward.",
      "Feeling this pain is proof of your capacity to love deeply.",
      "Be gentle with yourself. You are in survival mode right now.",
      "Healing isn't a race. Just focus on getting through the next hour."
    ];
    
    final withdrawalQuotes = [
      "Missing someone doesn't mean you should go back.",
      "Your peace is worth more than a reply.",
      "An urge is just a feeling. It peaks, and then it passes.",
      "Choosing space is choosing yourself."
    ];
    
    final healingQuotes = [
      "Healing is not linear. Be patient with your progress.",
      "Space is where your new self is being built.",
      "You are rebuilding, piece by piece.",
      "Every day of silence is a day of rewiring your heart."
    ];
    
    final growthQuotes = [
      "You are reclaiming your independence, one day at a time.",
      "Growth is uncomfortable, but it is necessary.",
      "The version of you that is coming is stronger than the version that left.",
      "You are learning who you are outside of them."
    ];
    
    final moveOnQuotes = [
      "You are ready for the next chapter. Trust your path.",
      "The best is yet to come.",
      "You have survived the storm. Now, enjoy the calm.",
      "Your heart has healed. You are free."
    ];

    List<String> list;
    switch (stage.toLowerCase()) {
      case 'shock':
        list = shockQuotes;
        break;
      case 'withdrawal':
        list = withdrawalQuotes;
        break;
      case 'healing':
        list = healingQuotes;
        break;
      case 'growth':
        list = growthQuotes;
        break;
      case 'move-on':
      default:
        list = moveOnQuotes;
        break;
    }
    
    return list[dayOfYear % list.length];
  }

  bool _isSosPhrase(String text) {
    final cleanText = text.toLowerCase().trim();
    final sosPhrases = [
      "want to text them",
      "want to text her",
      "want to text him",
      "want to call them",
      "want to call her",
      "want to call him",
      "miss them too much",
      "miss her too much",
      "miss him too much",
      "contact them",
      "contact her",
      "contact him",
      "reach out to them",
      "reach out to her",
      "reach out to him",
      "call my ex",
      "text my ex",
    ];
    return sosPhrases.any((phrase) => cleanText.contains(phrase));
  }

  void _showSosConfirmationDialog(BuildContext context, String originalText, List<CoachMessage> history) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          backgroundColor: theme.colorScheme.surface,
          title: Row(
            children: [
              const Icon(Icons.shield_outlined, color: Color(0xFFC76D6A)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "Take a Mindful Pause",
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          content: const Text(
            "It sounds like you're experiencing a strong urge to reach out. Let's take a pause together. Would you like to enter SOS Mode to ride out this urge?",
            style: TextStyle(height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                // Proceed with normal chat send
                _sendMessageDirectly(originalText, history);
              },
              child: Text(
                "No, just talk",
                style: TextStyle(
                  color: theme.colorScheme.secondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                // Trigger SOS session
                ref.read(coachControllerProvider.notifier).startNewSession('SOS');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC76D6A),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              child: const Text(
                "Yes, enter SOS",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    final coachStateAsync = ref.watch(coachControllerProvider);
    final messagesAsync = ref.watch(coachMessagesProvider);
    final userAsync = ref.watch(appUserProvider);
    final authAsync = ref.watch(authStateProvider);

    // If coach failed because profile wasn't ready yet, auto-recover once user arrives.
    ref.listen(appUserProvider, (previous, next) {
      final becameAvailable =
          next.value != null && (previous?.value == null);
      if (!becameAvailable) return;
      final coach = ref.read(coachControllerProvider);
      if (coach.hasError || !coach.hasValue) {
        ref.read(coachControllerProvider.notifier).retry();
      }
    });

    // Listen for error messages (specifically daily limits)
    ref.listen(coachControllerProvider, (previous, next) {
      next.whenData((data) {
        if (data.errorMessage == 'limit_reached') {
          ref.read(analyticsServiceProvider).logDailyLimitReached();
          _showLimitReachedDialog(context);
        } else if (data.errorMessage != null && data.errorMessage!.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(data.errorMessage!),
              backgroundColor: theme.colorScheme.error,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              action: SnackBarAction(
                label: 'Dismiss',
                textColor: theme.colorScheme.onError,
                onPressed: () {
                  ref.read(coachControllerProvider.notifier).clearError();
                },
              ),
            ),
          );
        }
      });
    });

    // Auth / profile still settling — never flash a scary error on first open.
    final bool authStillLoading = authAsync.isLoading || userAsync.isLoading;
    final bool signedInButProfilePending =
        authAsync.value != null && userAsync.value == null && !userAsync.hasError;

    if (authStillLoading || signedInButProfilePending) {
      if (coachStateAsync.hasError || coachStateAsync.isLoading || !coachStateAsync.hasValue) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      }
    }

    return coachStateAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, stack) {
        // Soft-loading while signed-in profile catches up (first install race).
        if (authAsync.value != null && userAsync.value == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline_rounded, size: 48, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'Break Coach needs a moment to load.\nPull retry if this stays.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () =>
                        ref.read(coachControllerProvider.notifier).retry(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      data: (state) {
        // If active session is in SOS mode, display the full screen SOS view
        if (state.activeSession?.mode == 'SOS') {
          return SosExperienceView(
            onClose: () {
              ref.read(coachControllerProvider.notifier).startNewSession('TALK');
            },
          );
        }

        final user = userAsync.value;
        final streak = user?.noContactStreak ?? 0;
        
        // Calculate recovery stage based on streak and mood history
        final moods = ref.watch(moodHistoryProvider).value ?? [];
        final double score = RecoveryCalculator.calculateTotalScore(
          streakDays: streak,
          recentMoods: moods,
        );
        final stage = RecoveryCalculator.getStage(score);
        final quote = _getQuoteForStage(stage);

        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutQuad,
          builder: (context, value, child) {
            return Transform.translate(
              offset: Offset(0, 30 * (1.0 - value)),
              child: Opacity(
                opacity: value,
                child: child,
              ),
            );
          },
          child: PremiumBackground(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                automaticallyImplyLeading: false,
                actions: [
                  // Remaining mindful moments pill
                  Container(
                    margin: const EdgeInsets.only(right: 16, top: 10, bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: state.messagesRemaining <= 5
                          ? theme.colorScheme.errorContainer.withValues(alpha: 0.12)
                          : theme.colorScheme.primary.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: state.messagesRemaining <= 5
                            ? theme.colorScheme.error.withValues(alpha: 0.3)
                            : theme.colorScheme.primary.withValues(alpha: 0.2),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      "${state.messagesRemaining} mindful moments",
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: state.messagesRemaining <= 5
                            ? theme.colorScheme.error
                            : theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              body: Column(
                children: [
                  // 1. Header Area with badges and minimized orb (if messages exist)
                  _buildHeader(stage, streak, messagesAsync.value?.isNotEmpty ?? false, state, theme),

                  // 2. Main content area (Empty State with large orb or active Chat flow)
                  Expanded(
                    child: messagesAsync.when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      // Don't show raw Firestore errors — fall back to empty coach UI
                      // (rules/index races on first open should not brick the tab).
                      error: (err, _) => _buildEmptyState(quote, state, theme),
                      data: (messages) {
                        if (messages.isEmpty) {
                          return _buildEmptyState(quote, state, theme);
                        }

                        // Scroll to bottom on updates
                        _scrollToBottom();

                        return ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          itemCount: messages.length + 1, // Add emotional reinforcement footer
                          itemBuilder: (context, index) {
                            if (index == messages.length) {
                              return _buildEmotionalReinforcementFooter(theme);
                            }
                            
                            final msg = messages[index];
                            final isUser = msg.role == 'user';
                            
                            // Show inline reflection card only after the latest AI response when criteria match
                            final isLastMessage = index == messages.length - 1;
                            final shouldShowReflectionInline = isLastMessage && 
                                !isUser && 
                                _shouldShowReflection(messages, state);
                            
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _AnimatedMessageBubble(
                                  message: msg,
                                  isUser: isUser,
                                  child: _buildMessageBubble(msg, theme),
                                ),
                                if (shouldShowReflectionInline)
                                  _buildInlineReflectionCard(state, theme),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),

                  // 3. Typing / Thought Indicator
                  if (state.isLoading)
                    _buildTypingIndicator(theme),

                  // 4. Custom Chat Input Area / horizontal scrollable chips
                  _buildChatInputArea(state, messagesAsync.value ?? [], theme),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  bool _shouldShowReflection(List<CoachMessage> messages, CoachState state) {
    if (messages.isEmpty) return false;
    if (state.isReflectionCompleted) return false;

    // Find the latest user message in history
    CoachMessage? lastUserMsg;
    for (int i = messages.length - 1; i >= 0; i--) {
      if (messages[i].role == 'user') {
        lastUserMsg = messages[i];
        break;
      }
    }

    if (lastUserMsg == null) return false;

    // Target frequency: 20-30% of conversations maximum.
    // Using sessionId hashCode to select exactly 25% of sessions/conversations.
    final sessionHash = lastUserMsg.sessionId.hashCode.abs();
    if (sessionHash % 4 != 0) {
      return false;
    }

    final text = lastUserMsg.content.toLowerCase();

    // 1. "I Want To Text Them" or SOS session/interaction
    final isSos = state.activeSession?.mode == 'SOS' || lastUserMsg.isSos;
    if (isSos) return true;

    // 2. "I Miss Them" prompt or containing keywords
    if (text.contains("miss them") || text.contains("want to text")) {
      return true;
    }

    // 3. High emotional intensity keywords
    final emotionalKeywords = [
      "lonely", "angry", "hurt", "pain", "crying", "sad",
      "overthinking", "tears", "ache", "distress", "panic", "anxious"
    ];
    if (emotionalKeywords.any((keyword) => text.contains(keyword))) {
      return true;
    }

    return false;
  }

  Widget _buildInlineReflectionCard(CoachState state, ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    final prompt = state.dailyReflectionQuestion.isNotEmpty
        ? state.dailyReflectionQuestion
        : "What emotion is underneath this feeling?";

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.2)
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.12),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_stories_outlined,
                size: 14,
                color: theme.colorScheme.primary.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 6),
              Text(
                "Mindful Reflection",
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            prompt,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _reflectionController,
            maxLines: 2,
            style: theme.textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: "Reflect and write here...",
              hintStyle: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
              ),
              filled: true,
              fillColor: theme.colorScheme.surface.withValues(alpha: 0.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                final text = _reflectionController.text.trim();
                if (text.isNotEmpty) {
                  ref.read(coachControllerProvider.notifier).submitReflection(text);
                  _reflectionController.clear();
                  ref.read(hapticServiceProvider).success();
                }
              },
              icon: const Icon(Icons.check_rounded, size: 14),
              label: const Text(
                "Save Reflection",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.primary,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(String stage, int streak, bool hasMessages, CoachState state, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        children: [
          if (hasMessages) ...[
            HealingOrb(
              size: 48.0,
              isTyping: state.isLoading,
              isSos: state.activeSession?.mode == 'SOS',
            ),
            const SizedBox(width: 12),
          ],
          Text(
            "Break Coach",
            style: (hasMessages ? theme.textTheme.titleLarge : theme.textTheme.headlineMedium)?.copyWith(
              fontWeight: FontWeight.w900,
              color: theme.colorScheme.primary,
              letterSpacing: -0.8,
            ),
          ),
          const Spacer(),
          // Recovery Stage Badge
          _buildBadge(
            text: stage,
            color: const Color(0xFFC76D8A),
            compact: hasMessages,
            theme: theme,
          ),
          const SizedBox(width: 8),
          // Days of Space Badge
          _buildBadge(
            text: "$streak Days of Space",
            color: theme.colorScheme.secondary,
            compact: hasMessages,
            theme: theme,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String quote, CoachState state, ThemeData theme) {
    // Scroll-safe: content is centered when it fits, and the whole area
    // (orb + quote + all quick-action chips) scrolls as one unit on shorter
    // screens so nothing gets clipped behind the input bar.
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 16),
                // Animated breathing orb (large size: 120.0)
                HealingOrb(
                  size: 120.0,
                  isTyping: state.isLoading,
                  isSos: state.activeSession?.mode == 'SOS',
                ),
                const SizedBox(height: 28),
                // Calming sentence
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32.0),
                  child: Text(
                    quote,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                // Quick actions (centered Wrap)
                _buildEmptyStateActions(theme),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBadge({required String text, required Color color, bool compact = false, required ThemeData theme}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 10, vertical: compact ? 3 : 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.15),
          width: 0.8,
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: compact ? 9 : 10,
          fontWeight: FontWeight.w800,
          color: color,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  Widget _buildEmptyStateActions(ThemeData theme) {
    // Just the chip cloud; the parent (_buildEmptyState) owns the scrolling.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        alignment: WrapAlignment.center,
        children: _buildQuickActionChips(theme, isEmptyState: true),
      ),
    );
  }

  List<Widget> _buildQuickActionChips(ThemeData theme, {required bool isEmptyState}) {
    final chips = [
      {
        'label': "❤️ I Miss Them",
        'icon': Icons.favorite_border_rounded,
        'prompt': "I miss them so much today. It feels heavy. How do I process this ache without breaking no contact?"
      },
      {
        'label': "📱 I Want To Text Them",
        'icon': Icons.chat_bubble_outline_rounded,
        'isSos': true
      },
      {
        'label': "😔 Feeling Lonely",
        'icon': Icons.sentiment_dissatisfied_rounded,
        'prompt': "I'm feeling very lonely and the silence is loud. Can you help me walk through this moment?"
      },
      {
        'label': "😡 Feeling Angry",
        'icon': Icons.sentiment_very_dissatisfied_rounded,
        'prompt': "I feel so angry about how things ended. How can I process and release this emotion safely?"
      },
      {
        'label': "🧠 Overthinking",
        'icon': Icons.psychology_outlined,
        'prompt': "My mind is racing and I keep replaying everything in my head. How can I stop overthinking?"
      },
      {
        'label': "🌱 How Do I Move On?",
        'icon': Icons.volunteer_activism_outlined,
        'prompt': "I want to start moving forward but I feel stuck. What are some small steps I can take today to rebuild?"
      }
    ];

    return chips.map((chip) {
      final isSos = chip['isSos'] == true;
      return _AnimatedActionChip(
        label: chip['label'] as String,
        icon: chip['icon'] as IconData?,
        isSos: isSos,
        onPressed: () {
          if (isSos) {
            ref.read(hapticServiceProvider).medium();
            ref.read(coachControllerProvider.notifier).startNewSession('SOS');
          } else {
            ref.read(hapticServiceProvider).selection();
            final promptText = chip['prompt'] as String;
            final currentMessages = ref.read(coachMessagesProvider).value ?? [];
            _sendMessageDirectly(promptText, currentMessages);
          }
        },
      );
    }).toList();
  }

  Widget _buildChatInputArea(CoachState state, List<CoachMessage> history, ThemeData theme) {
    final hasMessages = history.isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasMessages)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: _buildQuickActionChips(theme, isEmptyState: false)
                  .map((widget) => Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: widget,
                      ))
                  .toList(),
            ),
          ),
        _buildInputPanel(state, history, theme),
      ],
    );
  }

  // Emotional Reinforcement Footer
  Widget _buildEmotionalReinforcementFooter(ThemeData theme) {
    final dayOfYear = DateTime.now().difference(DateTime(DateTime.now().year, 1, 1)).inDays;
    final reinforcements = [
      "You showed up for yourself today.",
      "You resisted the urge. That matters.",
      "Progress isn't always visible.",
      "Small steps still count.",
      "Every moment of peace is a step forward.",
      "Be gentle with your healing heart."
    ];
    final text = reinforcements[dayOfYear % reinforcements.length];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      alignment: Alignment.center,
      child: Column(
        children: [
          Icon(
            Icons.spa_outlined,
            size: 16,
            color: theme.colorScheme.primary.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontStyle: FontStyle.italic,
              color: theme.colorScheme.secondary.withValues(alpha: 0.55),
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Premium Chat Message Guidance Card Layout
  Widget _buildMessageBubble(CoachMessage msg, ThemeData theme) {
    final isUser = msg.role == 'user';
    final isDark = theme.brightness == Brightness.dark;
    
    if (isUser) {
      // User bubble remains minimal and clean
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.12),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(4),
            ),
          ),
          child: Text(
            msg.content,
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.45,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
            ),
          ),
        ),
      );
    }

    // AI messages as elegant Guidance Cards
    final cardBgGradient = isDark
        ? const LinearGradient(
            colors: [Color(0xFF1E1720), Color(0xFF140F15)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
        : const LinearGradient(
            colors: [Color(0xFFFFFDFB), Color(0xFFFAF5FA)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.all(20),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
        decoration: BoxDecoration(
          gradient: cardBgGradient,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
            bottomLeft: Radius.circular(6),
            bottomRight: Radius.circular(24),
          ),
          border: Border.all(
            color: const Color(0xFFC76D8A).withValues(alpha: 0.18),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.03),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Guidance signature tag
            Row(
              children: [
                const Icon(Icons.spa_rounded, color: Color(0xFFC76D8A), size: 14),
                const SizedBox(width: 6),
                Text(
                  "MINDFUL COMPANION",
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFFC76D8A),
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              msg.content,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.55, // Larger line height for maximum readability
                color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
                letterSpacing: 0.15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Shimmering typing indicator
  Widget _buildTypingIndicator(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface.withValues(alpha: 0.5),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
            bottomLeft: Radius.circular(6),
            bottomRight: Radius.circular(20),
          ),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.2),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _BouncingDots(),
            const SizedBox(width: 12),
            Text(
              "Companion is reflecting...",
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.secondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Premium Custom Chat Input panel (floating pill design)
  Widget _buildInputPanel(CoachState state, List<CoachMessage> history, ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E1720).withAlpha(180)
            : const Color(0xFFFFFDFB).withAlpha(220),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(
          color: isDark ? Colors.white.withAlpha(12) : Colors.black.withAlpha(8),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 24 : 10),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Row(
          children: [
            // SOS Quick Shortcut
            GestureDetector(
              onTap: () {
                ref.read(hapticServiceProvider).medium();
                ref.read(coachControllerProvider.notifier).startNewSession('SOS');
              },
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFC76D6A).withValues(alpha: 0.12),
                ),
                child: const Icon(Icons.shield_outlined, color: Color(0xFFC76D6A), size: 20),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _messageController,
                textCapitalization: TextCapitalization.sentences,
                style: theme.textTheme.bodyMedium,
                decoration: InputDecoration(
                  hintText: _placeholders[_placeholderIndex],
                  hintStyle: TextStyle(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                    fontSize: 14,
                  ),
                  filled: true,
                  fillColor: Colors.transparent,
                  border: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
                onSubmitted: (text) => _sendMessage(text, history),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.primary,
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: IconButton(
                icon: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 20),
                onPressed: () => _sendMessage(_messageController.text, history),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _sendMessage(String text, List<CoachMessage> history) {
    if (text.trim().isEmpty) return;
    
    // Proactive intercept for SOS keywords
    if (_isSosPhrase(text)) {
      _showSosConfirmationDialog(context, text.trim(), history);
    } else {
      _sendMessageDirectly(text.trim(), history);
    }
  }

  void _sendMessageDirectly(String text, List<CoachMessage> history) {
    ref.read(hapticServiceProvider).light();
    ref.read(coachControllerProvider.notifier).sendMessage(text, history);
    _messageController.clear();
  }
}

// Bouncing Dots Widget for Typing/Thought state
class _BouncingDots extends StatefulWidget {
  const _BouncingDots();

  @override
  State<_BouncingDots> createState() => _BouncingDotsState();
}

class _BouncingDotsState extends State<_BouncingDots> with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _animations;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(3, (index) {
      return AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 600),
      );
    });

    _animations = _controllers.map((controller) {
      return Tween<double>(begin: 0.0, end: -6.0).animate(
        CurvedAnimation(parent: controller, curve: Curves.easeInOut),
      );
    }).toList();

    for (int i = 0; i < 3; i++) {
      Future.delayed(Duration(milliseconds: i * 180), () {
        if (mounted) {
          _controllers[i].repeat(reverse: true);
        }
      });
    }
  }

  @override
  void dispose() {
    for (var c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        return AnimatedBuilder(
          animation: _animations[index],
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(0, _animations[index].value),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.colorScheme.primary.withValues(alpha: 0.65),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}

// Animated Scale Action Chips
class _AnimatedActionChip extends StatefulWidget {
  final String label;
  final IconData? icon;
  final bool isSos;
  final VoidCallback onPressed;

  const _AnimatedActionChip({
    required this.label,
    this.icon,
    this.isSos = false,
    required this.onPressed,
  });

  @override
  State<_AnimatedActionChip> createState() => _AnimatedActionChipState();
}

class _AnimatedActionChipState extends State<_AnimatedActionChip> {
  double _scale = 1.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Widget chipContent = Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: widget.isSos
            ? const LinearGradient(
                colors: [Color(0xFFE57373), Color(0xFFC76D6A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: widget.isSos
            ? null
            : (isDark
                ? theme.colorScheme.surface.withValues(alpha: 0.3)
                : theme.colorScheme.surface.withValues(alpha: 0.65)),
        border: Border.all(
          color: widget.isSos
              ? Colors.transparent
              : theme.colorScheme.outline.withValues(alpha: isDark ? 20 : 40),
          width: 0.8,
        ),
        boxShadow: widget.isSos
            ? [
                BoxShadow(
                  color: const Color(0xFFC76D6A).withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                )
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.01),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                )
              ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.icon != null) ...[
            Icon(
              widget.icon,
              size: 16,
              color: widget.isSos ? Colors.white : theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
          ],
          Text(
            widget.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
              color: widget.isSos
                  ? Colors.white
                  : theme.colorScheme.onSurface.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );

    return GestureDetector(
      onTapDown: (_) {
        setState(() {
          _scale = 0.94;
        });
      },
      onTapUp: (_) {
        setState(() {
          _scale = 1.0;
        });
        widget.onPressed();
      },
      onTapCancel: () {
        setState(() {
          _scale = 1.0;
        });
      },
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOutCubic,
        child: chipContent,
      ),
    );
  }
}


// Slide-up fade-in animation for message bubbles
class _AnimatedMessageBubble extends StatelessWidget {
  final CoachMessage message;
  final bool isUser;
  final Widget child;

  const _AnimatedMessageBubble({
    required this.message,
    required this.isUser,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 15 * (1.0 - value)),
          child: Opacity(
            opacity: value,
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
