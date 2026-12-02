import '../domain/chat_models.dart';

/// Shown in the conversation only. It is not stored and does not push.
const String liveSupportWelcome = 'مرحبا ، شلون اقدر اساعدك ؟';

const List<String> liveSupportOptions = [
  'شلون أنزل إعلان ؟',
  'شلون أجدد إعلاني ؟',
  'شلون أعدل الإعلان ؟',
  'شلون أتواصل مع البائع ؟',
  'شلون أوثق حسابي ؟',
  'عندي استفسار عن خدمات التطبيق .',
  'أحتاج مساعدة في استخدام التطبيق .',
  'عندي مشكلة وأبي أحد يساعدني في حلها ..',
];

const String liveSupportSolved = 'تم حل المشكلة';

const String liveSupportEscalate = 'ما انحلت المشكلة، أبي أكلم الدعم المباشر';

const String liveSupportSolvedReply =
    'الحمد لله. إذا احتجت شي ثاني، ارجع واختار من البداية.';

/// Stored by the support agent when the session is closed. Same text as the SQL notice.
const String liveSupportResolvedNotice =
    'تم حل المشكلة. أغلق فريق الدعم هذه المحادثة، والسجل يبقى محفوظاً.';

const String liveSupportDescribePrompt =
    'اكتب المشكلة اللي باقية، وبعد ما ترسلها أحول كلامك للدعم المباشر.';

/// Trusted origin for bubbles that stay on the device.
enum LiveAssistOrigin { system, automatedSolution, user }

enum LiveAssistStep { choose, answer, solved, describe, human }

/// Local assistant state. Nothing here is sent until [handoffBody].
class LiveAssistSession {
  const LiveAssistSession({
    required this.step,
    required this.bubbles,
    this.topic,
    this.languageCode = 'ar',
    int nextId = 1,
  }) : _nextId = nextId;

  factory LiveAssistSession.start({String languageCode = 'ar'}) {
    final english = languageCode == 'en';
    return LiveAssistSession(
      step: LiveAssistStep.choose,
      languageCode: english ? 'en' : 'ar',
      bubbles: [
        _local(
          id: 'assist-0',
          text: english ? liveSupportWelcomeEn : liveSupportWelcome,
          mine: false,
          origin: LiveAssistOrigin.system,
        ),
      ],
    );
  }

  /// An existing support thread. The saved messages are the conversation.
  factory LiveAssistSession.resumed() {
    return const LiveAssistSession(step: LiveAssistStep.human, bubbles: []);
  }

  final LiveAssistStep step;
  final String? topic;
  final String languageCode;
  final List<ChatMessage> bubbles;
  final int _nextId;

  bool get _english => languageCode == 'en';

  List<String> get choices {
    return switch (step) {
      LiveAssistStep.choose =>
        _english ? liveSupportOptionsEn : liveSupportOptions,
      LiveAssistStep.answer =>
        _english
            ? const [liveSupportSolvedEn, liveSupportEscalateEn]
            : const [liveSupportSolved, liveSupportEscalate],
      LiveAssistStep.solved ||
      LiveAssistStep.describe ||
      LiveAssistStep.human => const <String>[],
    };
  }

  bool get acceptsText =>
      step == LiveAssistStep.describe || step == LiveAssistStep.human;

  LiveAssistSession select(String choice) {
    final text = choice.trim();
    final options = _english ? liveSupportOptionsEn : liveSupportOptions;
    final solutions = _english ? liveSupportSolutionsEn : liveSupportSolutions;
    if (step == LiveAssistStep.choose && options.contains(text)) {
      final solution = solutions[text];
      if (solution == null) return this;
      return _copy(
        step: LiveAssistStep.answer,
        topic: text,
        extra: [
          _bubble(text, mine: true, origin: LiveAssistOrigin.user),
          _bubble(
            solution,
            mine: false,
            origin: LiveAssistOrigin.automatedSolution,
            offset: 1,
          ),
        ],
      );
    }
    if (step == LiveAssistStep.answer &&
        text == (_english ? liveSupportSolvedEn : liveSupportSolved)) {
      return _copy(
        step: LiveAssistStep.solved,
        extra: [
          _bubble(text, mine: true, origin: LiveAssistOrigin.user),
          _bubble(
            _english ? liveSupportSolvedReplyEn : liveSupportSolvedReply,
            mine: false,
            origin: LiveAssistOrigin.system,
            offset: 1,
          ),
        ],
      );
    }
    if (step == LiveAssistStep.answer &&
        text == (_english ? liveSupportEscalateEn : liveSupportEscalate)) {
      return _copy(
        step: LiveAssistStep.describe,
        extra: [
          _bubble(text, mine: true, origin: LiveAssistOrigin.user),
          _bubble(
            _english ? liveSupportDescribePromptEn : liveSupportDescribePrompt,
            mine: false,
            origin: LiveAssistOrigin.system,
            offset: 1,
          ),
        ],
      );
    }
    return this;
  }

  /// The only message that may be stored and delivered to support staff.
  String? handoffBody(String problem) {
    final selected = topic;
    if (step != LiveAssistStep.describe || selected == null) return null;
    final remaining = problem.trim();
    if (remaining.isEmpty) return null;
    final solution =
        (_english ? liveSupportSolutionsEn : liveSupportSolutions)[selected] ??
        '';
    return 'طلب تحويل للدعم المباشر\n'
        'الموضوع: $selected\n'
        'الحل التلقائي:\n'
        '$solution\n'
        'المشكلة المتبقية:\n'
        '$remaining';
  }

  LiveAssistSession markHandedOff() {
    if (step != LiveAssistStep.describe) return this;
    return _copy(step: LiveAssistStep.human);
  }

  LiveAssistSession _copy({
    required LiveAssistStep step,
    String? topic,
    List<ChatMessage> extra = const [],
  }) {
    return LiveAssistSession(
      step: step,
      topic: topic ?? this.topic,
      languageCode: languageCode,
      bubbles: [...bubbles, ...extra],
      nextId: _nextId + extra.length,
    );
  }

  ChatMessage _bubble(
    String text, {
    required bool mine,
    required LiveAssistOrigin origin,
    int offset = 0,
  }) {
    return _local(
      id: 'assist-${_nextId + offset}',
      text: text,
      mine: mine,
      origin: origin,
    );
  }
}

/// True when the thread already contains a saved message other than the welcome.
bool liveSupportHasHistory(Iterable<ChatMessage> messages) {
  return messages.any((message) => message.body.trim() != liveSupportWelcome);
}

/// Stored messages stay in the order they were saved. The local welcome and
/// its follow-ups are drawn after them, at the bottom of the reversed chat,
/// while the user is choosing a support option. A handed-off thread keeps
/// only the saved messages, so the latest stored message stays at the bottom.
/// A stored copy of the welcome is omitted while the local welcome is shown.
List<ChatMessage> liveSupportThread({
  required bool liveSupport,
  required LiveAssistStep step,
  required List<ChatMessage> stored,
  required List<ChatMessage> bubbles,
}) {
  final showingLocal =
      liveSupport && step != LiveAssistStep.human && bubbles.isNotEmpty;
  final localWelcome =
      showingLocal &&
      bubbles.any((message) => message.body.trim() == liveSupportWelcome);
  final visible = <ChatMessage>[
    for (final message in stored)
      if (!localWelcome || message.body.trim() != liveSupportWelcome) message,
  ];
  if (!showingLocal) return visible;
  return [...visible, ...bubbles];
}

ChatMessage _local({
  required String id,
  required String text,
  required bool mine,
  required LiveAssistOrigin origin,
}) {
  return ChatMessage(
    id: id,
    senderId: null,
    body: text,
    createdAt: DateTime.now(),
    mine: mine,
    kind: origin == LiveAssistOrigin.user ? 'text' : 'system',
  );
}

const Map<String, String> liveSupportSolutions = {
  'شلون أنزل إعلان ؟':
      'عشان تنزل إعلان:\n'
      '1. من الشريط تحت اضغط «أضف إعلان».\n'
      '2. اختر القسم، وإذا فيه أقسام داخلية اختر القسم المناسب.\n'
      '3. اكتب عنوان الإعلان أول، وبعدين الوصف.\n'
      '4. عبّ الحقول المطلوبة. رقم الجوال اختياري، وإذا كتبته لازم توافق على نشره.\n'
      '5. أضف من صورة إلى 5 صور. الفيديو اختياري ولا يزيد عن 30 ثانية.\n'
      '6. اكتب السعر، أو اختر «على السوم» واكتب سعر السومة.\n'
      '7. اختر الدولة والمدينة، وبعدين انشر.\n'
      'الإعلان يبقى منشورًا ولا ينتهي بسبب عمره.',
  'شلون أجدد إعلاني ؟':
      'الإعلان ما ينتهي بسبب عمره، ويبقى منشورًا إلى أن يحذفه صاحبه أو تخفيه الإدارة أو يُعلَّم مباعًا.\n'
      'ما يحتاج تجديد بعد مدة. النشر مجاني، ويبقى نفس الإعلان مع تاريخ نشره الأصلي.',
  'شلون أعدل الإعلان ؟':
      'تعديل الإعلان من إعلاناتك:\n'
      '1. افتح «حسابي» وبعدين «إعلاناتي».\n'
      '2. عند الإعلان اضغط «تعديل».\n'
      '3. تقدر تعدّل العنوان والوصف والسعر والصور والمدينة.\n'
      '4. احفظ التعديل.\n'
      'بعد النشر ما يتغير القسم ولا الدولة.',
  'شلون أتواصل مع البائع ؟':
      'التواصل يكون من صفحة الإعلان:\n'
      '1. افتح الإعلان.\n'
      '2. اضغط «محادثة» عشان تراسل البائع داخل التطبيق. لازم تكون مسجّل دخول.\n'
      '3. إذا البائع نشر رقمه، تلقى «اتصال» و«واتساب».\n'
      'إذا ما نشر رقم، الاتصال وواتساب ما يطلعون.',
  'شلون أوثق حسابي ؟':
      'طلب التوثيق من حسابك:\n'
      '1. افتح «حسابي».\n'
      '2. إذا إيميلك مو مؤكد، أكّده أول. رقم الهاتف مو مطلوب للتوثيق.\n'
      '3. اضغط «وثّق حسابك».\n'
      '4. وافق على شروط التوثيق.\n'
      '5. ارفع صورة وثيقة الهوية، وصوّر سيلفي بالكاميرا الأمامية.\n'
      '6. أرسل الطلب. الإدارة تراجعه، والشارة ما تطلع إلا بعد الموافقة.',
  'عندي استفسار عن خدمات التطبيق .':
      'خدمات التطبيق الموجودة:\n'
      '1. نشر الإعلان مجاني من «أضف إعلان»، ولا ينتهي بسبب عمره.\n'
      '2. إعلان الصفحة الرئيسية: من القائمة اضغط «تواصل مع الإدارة».\n'
      '3. توثيق الحساب: من «حسابي» اضغط «وثّق حسابك».\n'
      '4. من القائمة تلقى «الدعم الفني» و«الدعم المباشر» و«تواصل مع الإدارة».\n'
      'إذا تبي تفصيل عن خدمة معيّنة، حوّل للدعم المباشر واكتبها.',
  'أحتاج مساعدة في استخدام التطبيق .':
      'استخدام التطبيق:\n'
      '1. «الرئيسية» تعرض الإعلانات والستوريات.\n'
      '2. «الأقسام» تفتح القسم، ومن هناك تقدر تبحث وتصفّي.\n'
      '3. «أضف إعلان» ينشر إعلانك.\n'
      '4. «المحادثات» فيها رسائلك.\n'
      '5. «حسابي» فيه إعلاناتك، وتعديل الحساب، وطلب التوثيق.\n'
      '6. القائمة فيها الدعم الفني والدعم المباشر وتواصل مع الإدارة.',
  'عندي مشكلة وأبي أحد يساعدني في حلها ..':
      'جرّب هالخطوات قبل التحويل:\n'
      '1. تأكد إن النت شغال، وبعدين أغلق التطبيق وافتحه.\n'
      '2. تأكد إنك مسجّل دخول. إذا الإيميل مو مؤكد، أكّده من «حسابي».\n'
      '3. إذا الصورة ما ترفع، اسمح للتطبيق بالصور من إعدادات الجهاز.\n'
      '4. إذا إعلانك مو ظاهر، افتح «إعلاناتي» وتأكد إنه منشور ومو منتهي.\n'
      '5. إذا لسه في مشكلة، اكتبها بعد التحويل للدعم المباشر.',
};

const String liveSupportWelcomeEn = 'Hello, how can I help?';

const List<String> liveSupportOptionsEn = [
  'How do I post an ad?',
  'How do I renew my ad?',
  'How do I edit an ad?',
  'How do I contact the seller?',
  'How do I verify my account?',
  'I have a question about the app services.',
  'I need help using the app.',
  'I have a problem and need someone to help.',
];

const String liveSupportSolvedEn = 'The problem is solved';

const String liveSupportEscalateEn =
    'It is not solved. I want to talk to direct support';

const String liveSupportSolvedReplyEn =
    'Glad that helped. If you need something else, start again.';

const String liveSupportDescribePromptEn =
    'Write the problem that is still there, and after you send it I will pass your message to direct support.';

const Map<String, String> liveSupportSolutionsEn = {
  'How do I post an ad?':
      'To post an ad:\n'
      '1. Tap Add an ad in the bottom bar.\n'
      '2. Choose the category, and a subcategory when there is one.\n'
      '3. Enter the title first, then the description.\n'
      '4. Fill the required fields. The phone number is optional, and publishing it needs your consent.\n'
      '5. Add 1 to 5 photos. Video is optional and must be 30 seconds or less.\n'
      '6. Enter the price, or choose On bid and enter the bid price.\n'
      '7. Choose the country and city, then publish.\n'
      'The ad stays published and does not expire because of its age.',
  'How do I renew my ad?':
      'An ad does not expire because of its age. It stays published until its owner removes it, an administrator hides it, or it is marked sold.\n'
      'It does not need renewal after a period. Posting is free, and the same ad keeps its original publication date.',
  'How do I edit an ad?':
      'Edit an ad from your ads:\n'
      '1. Open Account, then My ads.\n'
      '2. Tap Edit on the ad.\n'
      '3. You can change the title, description, price, photos, and city.\n'
      '4. Save the change.\n'
      'The category and country stay as they were after publishing.',
  'How do I contact the seller?':
      'Contact starts on the ad page:\n'
      '1. Open the ad.\n'
      '2. Tap Chat to message the seller in the app. You need to be signed in.\n'
      '3. If the seller published a number, Call and WhatsApp are shown.\n'
      'If no number was published, Call and WhatsApp stay hidden.',
  'How do I verify my account?':
      'Request verification from your account:\n'
      '1. Open Account.\n'
      '2. Confirm your email first if it is not confirmed. A phone number is not required.\n'
      '3. Tap Verify your account.\n'
      '4. Accept the verification terms.\n'
      '5. Upload an identity document and take a selfie with the front camera.\n'
      '6. Send the request. An administrator reviews it, and the badge appears only after approval.',
  'I have a question about the app services.':
      'The app services are:\n'
      '1. Posting an ad is free from Add an ad, and it does not expire because of its age.\n'
      '2. A home-page ad: on Home, under the advertising prompt, tap Contact the administration.\n'
      '3. Account verification: in Account, tap Verify your account.\n'
      '4. The menu has Technical support, Direct support, and Contact the administration.\n'
      'For a specific service, switch to direct support and write it there.',
  'I need help using the app.':
      'Using the app:\n'
      '1. Home shows ads and stories.\n'
      '2. Categories opens a category, where you can search and filter.\n'
      '3. Add an ad publishes your ad.\n'
      '4. Chats holds your messages.\n'
      '5. Account holds your ads, profile editing, and verification.\n'
      '6. The menu holds technical support, direct support, and contact the administration.',
  'I have a problem and need someone to help.':
      'Try these steps before handing off:\n'
      '1. Check the connection, then close the app and open it again.\n'
      '2. Make sure you are signed in. Confirm your email from Account if it is not confirmed.\n'
      '3. If a photo will not upload, allow photo access in the device settings.\n'
      '4. If your ad is not visible, open My ads and check that it is published and not expired.\n'
      '5. If the problem remains, write it after switching to direct support.',
};
