import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/chats/domain/chat_models.dart';
import 'package:foursale_pro/features/chats/presentation/live_support_prompts.dart';

void main() {
  test('welcome and options stay local until a human handoff', () {
    final start = LiveAssistSession.start();
    expect(start.bubbles.single.body, liveSupportWelcome);
    expect(start.bubbles.single.kind, 'system');
    expect(start.choices, liveSupportOptions);
    expect(start.acceptsText, isFalse);
    expect(start.handoffBody('ما زالت المشكلة'), isNull);

    final answered = start.select(liveSupportOptions.first);
    expect(answered.step, LiveAssistStep.answer);
    expect(answered.choices, [liveSupportSolved, liveSupportEscalate]);
    expect(answered.bubbles.last.kind, 'system');
    expect(answered.handoffBody('اشرح'), isNull);

    final solved = answered.select(liveSupportSolved);
    expect(solved.step, LiveAssistStep.solved);
    expect(solved.choices, isEmpty);
    expect(solved.acceptsText, isFalse);
    expect(solved.handoffBody('اشرح'), isNull);
    expect(solved.bubbles.last.body, liveSupportSolvedReply);
  });

  test('human handoff keeps the topic and the shown solution', () {
    final topic = liveSupportOptions[3];
    final describe = LiveAssistSession.start()
        .select(topic)
        .select(liveSupportEscalate);
    expect(describe.step, LiveAssistStep.describe);
    expect(describe.acceptsText, isTrue);
    expect(describe.choices, isEmpty);

    final body = describe.handoffBody('  البائع ما يرد  ');
    expect(body, isNotNull);
    expect(body!, contains('الموضوع: $topic'));
    expect(body, contains(liveSupportSolutions[topic]!));
    expect(body, contains('البائع ما يرد'));
    expect(describe.markHandedOff().step, LiveAssistStep.human);
  });

  test('unknown choices do not change the assistant', () {
    final start = LiveAssistSession.start();
    expect(start.select('رسالة حرّة'), same(start));
  });

  test('renewal answers say an ad does not expire by age', () {
    const arabic = 'شلون أجدد إعلاني ؟';
    const english = 'How do I renew my ad?';
    final arabicAnswer = LiveAssistSession.start().select(arabic);
    final englishAnswer = LiveAssistSession.start(
      languageCode: 'en',
    ).select(english);
    expect(arabicAnswer.bubbles.last.body, contains('ما ينتهي'));
    expect(arabicAnswer.bubbles.last.body, contains('مجاني'));
    expect(englishAnswer.bubbles.last.body, contains('does not expire'));
    expect(englishAnswer.bubbles.last.body, contains('free'));
    expect(arabicAnswer.bubbles.last.body, isNot(contains('30')));
    expect(englishAnswer.bubbles.last.body, isNot(contains('30')));
  });

  test('a saved support message stays at the bottom of the thread', () {
    final saved = ChatMessage(
      id: 'saved',
      senderId: 'user-1',
      body: 'البائع ما يرد',
      createdAt: DateTime.utc(2026, 11, 13),
      mine: true,
    );
    final describe = LiveAssistSession.start()
        .select(liveSupportOptions.first)
        .select(liveSupportEscalate);
    final beforeSend = liveSupportThread(
      liveSupport: true,
      step: describe.step,
      stored: const [],
      bubbles: describe.bubbles,
    );
    expect(beforeSend.last.body, liveSupportDescribePrompt);

    final handedOff = liveSupportThread(
      liveSupport: true,
      step: LiveAssistStep.human,
      stored: [saved],
      bubbles: describe.bubbles,
    );
    expect(handedOff, [saved]);
    expect(handedOff.last.body, saved.body);
  });

  test('reopening a saved thread keeps history and shows the welcome once', () {
    final saved = ChatMessage(
      id: 'saved',
      senderId: 'user-1',
      body: 'البائع ما يرد',
      createdAt: DateTime.utc(2026, 11, 13),
      mine: true,
    );
    final storedWelcome = ChatMessage(
      id: 'stored-welcome',
      senderId: null,
      body: liveSupportWelcome,
      createdAt: DateTime.utc(2026, 11, 12),
      mine: false,
      kind: 'system',
    );
    final start = LiveAssistSession.start();
    final thread = liveSupportThread(
      liveSupport: true,
      step: start.step,
      stored: [storedWelcome, saved],
      bubbles: start.bubbles,
    );
    expect(thread.map((message) => message.body), [
      saved.body,
      liveSupportWelcome,
    ]);
    expect(start.choices, liveSupportOptions);
    expect(liveSupportHasHistory([saved]), isTrue);
  });
}
