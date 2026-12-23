import 'package:material_ui/material_ui.dart';
import '../models/procedure.dart';
import '../providers/urbania_controller.dart';
import '../widgets/common_widgets.dart';

class _QuizQuestion {
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final String categoryLabel;

  const _QuizQuestion({
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.categoryLabel,
  });
}

class QuizScreen extends StatefulWidget {
  final UrbaniaController controller;
  final VoidCallback? onMenuPressed;

  const QuizScreen({
    super.key,
    required this.controller,
    this.onMenuPressed,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late final List<_QuizQuestion> _questions;
  int _currentIndex = 0;
  int _score = 0;
  int? _selectedOption;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _questions = _buildQuestions(widget.controller.procedures);
  }

  List<_QuizQuestion> _buildQuestions(List<Procedure> procedures) {
    final questions = <_QuizQuestion>[];
    final pool = procedures.take(6).toList();

    for (var i = 0; i < pool.length; i++) {
      final proc = pool[i];
      if (i % 2 == 0) {
        final correctTimeline = proc.timelineLabel;
        final distractors = procedures
            .map((p) => p.timelineLabel)
            .where((t) => t != correctTimeline)
            .toSet()
            .take(3)
            .toList();
        while (distractors.length < 3) {
          distractors.add('${(distractors.length + 2) * 5} working days');
        }
        final options = <String>[correctTimeline, ...distractors];
        options.sort();
        questions.add(
          _QuizQuestion(
            categoryLabel: proc.department,
            prompt: 'What is the typical timeline for "${proc.title}"?',
            options: options,
            correctIndex: options.indexOf(correctTimeline),
            explanation:
                '${proc.title} typically takes ${proc.timelineLabel} (${proc.mode}).',
          ),
        );
      } else {
        final correctMode = proc.mode;
        const options = ['Online', 'In-Person', 'Hybrid'];
        questions.add(
          _QuizQuestion(
            categoryLabel: proc.department,
            prompt: 'How can residents apply for "${proc.title}"?',
            options: options,
            correctIndex: options.indexOf(correctMode),
            explanation:
                '${proc.title} is offered in $correctMode mode. Fee: ${proc.feeSummary}.',
          ),
        );
      }
    }

    if (questions.isEmpty) {
      questions.add(
        const _QuizQuestion(
          categoryLabel: 'Urbania Basics',
          prompt: 'How does Urbania store your checklists and bookmarks?',
          options: [
            'Locally on your device (offline-first)',
            'Only on printed paper forms',
            'Lost whenever you close the app',
          ],
          correctIndex: 0,
          explanation:
              'Urbania saves checklists, bookmarks, and notes locally so they remain available offline.',
        ),
      );
    }

    return questions;
  }

  void _selectOption(int index) {
    if (_selectedOption != null) return;
    setState(() {
      _selectedOption = index;
      if (index == _questions[_currentIndex].correctIndex) {
        _score++;
      }
    });
  }

  void _nextQuestion() {
    if (_currentIndex < _questions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedOption = null;
      });
    } else {
      setState(() => _finished = true);
    }
  }

  void _restart() {
    setState(() {
      _currentIndex = 0;
      _score = 0;
      _selectedOption = null;
      _finished = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final question = _questions[_currentIndex];

    return Scaffold(
      appBar: AppBar(
        leading: menuLeadingButton(widget.onMenuPressed),
        title: const Text('Civic Knowledge Quiz'),
        actions: [
          if (_finished || _currentIndex > 0 || _selectedOption != null)
            IconButton(
              tooltip: 'Restart quiz',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _restart,
            ),
        ],
      ),
      body: SafeArea(
        child: _finished
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: UrbaniaCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.emoji_events_outlined,
                              size: 42,
                              color: scheme.primary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Quiz Complete!',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'You scored $_score out of ${_questions.length}',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _score == _questions.length
                                ? 'Excellent! You know your municipal procedures inside out.'
                                : 'Great practice! Review any procedure in Guides to prepare documents and timelines.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                          const SizedBox(height: 20),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            alignment: WrapAlignment.center,
                            children: [
                              FilledButton.icon(
                                onPressed: _restart,
                                icon: const Icon(Icons.replay_rounded),
                                label: const Text('Retake Quiz'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => widget.controller
                                    .setTab(UrbaniaController.tabGuides),
                                icon: const Icon(Icons.menu_book_outlined),
                                label: const Text('Browse Guides'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Question ${_currentIndex + 1} of ${_questions.length}',
                          style:
                              Theme.of(context).textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ),
                      MetaPill(
                        icon: Icons.star_outline_rounded,
                        label: 'Score: $_score',
                        backgroundColor: scheme.primaryContainer,
                        foregroundColor: scheme.onPrimaryContainer,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: (_currentIndex + 1) / _questions.length,
                      minHeight: 7,
                    ),
                  ),
                  const SizedBox(height: 18),
                  UrbaniaCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MetaPill(
                          icon: Icons.account_balance_outlined,
                          label: question.categoryLabel,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          question.prompt,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 16),
                        ...List.generate(question.options.length, (idx) {
                          final option = question.options[idx];
                          final isSelected = _selectedOption == idx;
                          final isCorrect = idx == question.correctIndex;
                          final answered = _selectedOption != null;

                          Color? bgColor;
                          Color borderColor =
                              scheme.outlineVariant.withAlpha(130);
                          IconData leadingIcon = Icons.circle_outlined;
                          Color iconColor = scheme.onSurfaceVariant;

                          if (answered && isCorrect) {
                            bgColor = const Color(0xFF1E7E4B).withAlpha(28);
                            borderColor = const Color(0xFF1E7E4B);
                            leadingIcon = Icons.check_circle_rounded;
                            iconColor = const Color(0xFF1E7E4B);
                          } else if (answered && isSelected && !isCorrect) {
                            bgColor = scheme.errorContainer.withAlpha(140);
                            borderColor = scheme.error;
                            leadingIcon = Icons.cancel_rounded;
                            iconColor = scheme.error;
                          }

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Material(
                              color: bgColor ?? scheme.surface,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap:
                                    answered ? null : () => _selectOption(idx),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: borderColor,
                                      width: (answered &&
                                              (isCorrect || isSelected))
                                          ? 1.5
                                          : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        leadingIcon,
                                        size: 20,
                                        color: iconColor,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          option,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(
                                                fontWeight: isSelected ||
                                                        (answered && isCorrect)
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                        if (_selectedOption != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: scheme.secondaryContainer.withAlpha(120),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.lightbulb_outline_rounded,
                                  size: 18,
                                  color: scheme.onSecondaryContainer,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    question.explanation,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: scheme.onSecondaryContainer,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: _nextQuestion,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                              ),
                              child: Text(
                                _currentIndex == _questions.length - 1
                                    ? 'View Results'
                                    : 'Next Question',
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
