import '../models/streak_models.dart';

class StreakBonusGuide {
  final String id;
  final String titleEn;
  final String titleHi;
  final String contentEn;
  final String contentHi;

  const StreakBonusGuide({
    required this.id,
    required this.titleEn,
    required this.titleHi,
    required this.contentEn,
    required this.contentHi,
  });
}

class StreakCurriculum {
  static const List<StreakBonusGuide> bonusGuides = [
    StreakBonusGuide(
      id: 'bonus_apk_signing_guide',
      titleEn: 'Deep Dive: How Android APK Signing Keys Prevent Tampering',
      titleHi: 'Deep Dive: Android APK Signing Keys App Safety Kaise Bachate Hain',
      contentEn:
          'Every Android release APK is signed with a private key (v2/v3 APK Signature Scheme). If anyone injects malware into an APK without the developer\'s private key, Android rejects the update immediately with an INSTALL_FAILED_UPDATE_INCOMPATIBLE error. Always compare SHA-256 digests published on the official GitHub release.',
      contentHi:
          'Har authentic Android APK developer ki private key se signed hota hai (APK Signature Scheme v2/v3). Agar koi bina private key ke APK modify kare to Android update reject kar deta hai. Install karne se pehle GitHub release par SHA-256 checksum zaroor match karein.',
    ),
    StreakBonusGuide(
      id: 'bonus_local_ai_quantization',
      titleEn: 'Insider Guide: Running LLMs Offline on Android (GGUF & INT4)',
      titleHi: 'Insider Guide: Phone Par Offline AI Models (GGUF & INT4) Kaise Chalte Hain',
      contentEn:
          '4-bit quantization (Q4_K_M) compresses 7B/3B parameter weights from FP16 down by ~70% so models fit inside smartphone RAM (4-8 GB). Combined with Vulkan/OpenCL GPU acceleration or ARM NEON intrinsics, modern mid-range phones reach 10-25 tokens/sec completely offline.',
      contentHi:
          '4-bit quantization (Q4_K_M) AI model ka size lagbhag 70% kam kar deta hai jisse 3B-7B models phone ki RAM mein hi chal paate hain. ARM NEON aur Vulkan acceleration ke saath modern phones bina internet ke bhi fast tokens generate karte hain.',
    ),
  ];

  static const List<DailyLesson> lessons = [
    // 1. Android Tips & Tricks
    DailyLesson(
      id: 'lesson_android_private_dns',
      category: DailyLearningCategory.androidTips,
      activityType: QualifyingActivityType.tip,
      readMinutes: 2,
      titleEn: 'Stop Trackers System-Wide with Android Private DNS',
      titleHi: 'Android Private DNS Se Trackers Aur Malicious Domains Block Karein',
      summaryEn:
          'Android 9+ includes encrypted DNS-over-TLS natively in Network Settings — zero VPN battery drain required. By setting a trusted privacy resolver, DNS queries across every app are encrypted and known adware/phishing domains are filtered automatically.',
      summaryHi:
          'Android 9+ ke Network Settings mein built-in encrypted DNS-over-TLS milta hai jisme alag VPN chalane ki zaroorat nahi hoti. Trusted Private DNS set karne par saare apps ki DNS requests encrypt ho jaati hain aur phishing/trackers block hote hain.',
      takeawayEn: 'Settings -> Network & Internet -> Private DNS -> Private DNS provider hostname.',
      takeawayHi: 'Settings -> Network & Internet -> Private DNS mein jakar verified hostname set karein.',
      stepsEn: [
        'Open Android Settings -> Network & Internet (or Connection & Sharing).',
        'Tap Private DNS and select "Private DNS provider hostname".',
        'Enter a trusted privacy resolver such as dns.adguard-dns.com or one.one.one.one and tap Save.',
      ],
      stepsHi: [
        'Phone ki Settings -> Network & Internet (ya Connection & Sharing) kholein.',
        'Private DNS par tap karke "Private DNS provider hostname" select karein.',
        'Trusted hostname jaise dns.adguard-dns.com ya one.one.one.one likhkar Save karein.',
      ],
      quiz: [
        QuizQuestion(
          questionEn: 'Which protocol does Android Private DNS use by default?',
          questionHi: 'Android Private DNS by default kaun sa protocol use karta hai?',
          optionsEn: ['DNS-over-TLS (DoT)', 'FTP Plaintext', 'Bluetooth RFCOMM', 'POP3'],
          optionsHi: ['DNS-over-TLS (DoT)', 'FTP Plaintext', 'Bluetooth RFCOMM', 'POP3'],
          correctIndex: 0,
          explanationEn: 'Android Private DNS encrypts hostname lookups using DNS-over-TLS on port 853.',
          explanationHi: 'Android Private DNS port 853 par DNS-over-TLS use karke queries encrypt karta hai.',
        ),
        QuizQuestion(
          questionEn: 'Does Private DNS require running a full VPN tunnel icon?',
          questionHi: 'Kya Private DNS ke liye constant VPN chalana padta hai?',
          optionsEn: ['No, it works natively in the OS network stack', 'Yes, always needs an active VPN app', 'Only on rooted phones'],
          optionsHi: ['Nahi, yeh OS ke network stack mein natively kaam karta hai', 'Haan, VPN zaroori hai', 'Sirf rooted phone par'],
          correctIndex: 0,
          explanationEn: 'Android Private DNS runs inside system networking without occupying the VPN slot.',
          explanationHi: 'Private DNS bina VPN slot occupy kiye system level par work karta hai.',
        ),
      ],
    ),
    DailyLesson(
      id: 'lesson_android_predictive_back',
      category: DailyLearningCategory.hiddenAndroid,
      activityType: QualifyingActivityType.tutorial,
      readMinutes: 3,
      titleEn: 'Inspect App Permissions Monthly Using Privacy Dashboard',
      titleHi: 'Android Privacy Dashboard Se Kaun Sa App Mic/Camera Use Kar Raha Hai Check Karein',
      summaryEn:
          'Android 12–16 logs every time an app reads your Location, Microphone, or Camera over the past 24 hours/7 days inside Privacy Dashboard. Reviewing this timeline catches noisy background SDKs fast.',
      summaryHi:
          'Android 12 se 16 tak Privacy Dashboard pichle 24 ghante ya 7 din mein kis app ne Mic, Camera ya Location access ki uska exact timeline dikhata hai. Isse background mein chupke data lene wale apps turant pakde jaate hain.',
      takeawayEn: 'Audit Settings -> Security & Privacy -> Privacy Dashboard once a week.',
      takeawayHi: 'Hafte mein ek baar Privacy Dashboard check karke unnecessary background access band karein.',
      stepsEn: [
        'Open Settings -> Security & Privacy -> Privacy -> Privacy Dashboard.',
        'Tap Microphone, Camera, or Location to see exact timestamps per package.',
        'Switch unused apps to "Only while using the app" or revoke permission.',
      ],
      stepsHi: [
        'Settings -> Security & Privacy -> Privacy Dashboard par jayein.',
        'Microphone, Camera ya Location par tap karke har app ka exact time log dekhein.',
        'Jo apps background mein zaroori nahi hain unka permission "Only while using app" ya Deny karein.',
      ],
      quiz: [
        QuizQuestion(
          questionEn: 'Which green dot appears in Android status bar when mic/camera is active?',
          questionHi: 'Jab mic ya camera active hota hai to Android status bar mein kya dikhta hai?',
          optionsEn: ['Green privacy indicator dot/pill', 'Red Wi-Fi icon', 'Blue NFC badge'],
          optionsHi: ['Green privacy indicator dot/pill', 'Red Wi-Fi icon', 'Blue NFC badge'],
          correctIndex: 0,
          explanationEn: 'Android displays a green microphone/camera indicator in the top-right status bar whenever hardware sensors are active.',
          explanationHi: 'Android top-right corner mein green indicator dikhata hai jab bhi mic ya camera active ho.',
        ),
        QuizQuestion(
          questionEn: 'What does "Approximate Location" protect against?',
          questionHi: '"Approximate Location" option kis cheez se privacy bachata hai?',
          optionsEn: ['Hiding exact street/building coordinates from apps that only need city-level weather', 'Blocking Wi-Fi passwords', 'Speeding up charging'],
          optionsHi: ['Sirf city-level apps (jaise weather) se exact ghar ki location chupata hai', 'Wi-Fi password lock karta hai', 'Battery charging fast karta hai'],
          correctIndex: 0,
          explanationEn: 'Weather and news apps work great with Approximate Location instead of GPS pinpoint precision.',
          explanationHi: 'Weather ya news apps ko exact GPS ki zaroorat nahi hoti, Approximate Location safe aur kaafi hai.',
        ),
      ],
    ),
    // 2. Open Source Apps
    DailyLesson(
      id: 'lesson_oss_localsend',
      category: DailyLearningCategory.openSource,
      activityType: QualifyingActivityType.appGuide,
      readMinutes: 2,
      relatedAppRepo: 'localsend/localsend',
      titleEn: 'LocalSend: Encrypted Offline AirDrop Alternative Over Wi-Fi',
      titleHi: 'LocalSend Guide: Bina Internet Wi-Fi Se Fast & Encrypted File Transfer',
      summaryEn:
          'LocalSend is a cross-platform open-source app (Android, iOS, Windows, macOS, Linux) that transfers gigabytes of photos, APKs, and folders directly over local Wi-Fi using TLS encryption — zero cloud uploads, ads, or cables.',
      summaryHi:
          'LocalSend ek free open-source cross-platform tool hai jo Android, iPhone, Windows aur Mac ke beech local Wi-Fi par bina internet ke full speed aur TLS security ke saath files bhejta hai.',
      takeawayEn: 'Always enable Quick Save Favorites only for trusted personal laptops.',
      takeawayHi: 'Apne personal PC ke liye Favorites allow karein taaki 1-tap instant receive ho sake.',
      stepsEn: [
        'Connect both devices to the same Wi-Fi network or mobile hotspot.',
        'Open LocalSend on both devices; pick files or folders under Send.',
        'Tap the target device nickname to transfer securely at local LAN speed.',
      ],
      stepsHi: [
        'Dono devices ko same Wi-Fi ya phone hotspot se connect karein.',
        'Dono phones/PC mein LocalSend kholein aur Send tab se files select karein.',
        'Target device ke naam par tap karte hi local Wi-Fi speed par file transfer start ho jayega.',
      ],
      quiz: [
        QuizQuestion(
          questionEn: 'Does LocalSend upload your files to external internet servers?',
          questionHi: 'Kya LocalSend aapki files ko internet cloud server par upload karta hai?',
          optionsEn: ['No, everything stays strictly inside your local Wi-Fi LAN', 'Yes, compressed via email servers', 'Yes, stored for 7 days'],
          optionsHi: ['Nahi, saara data sirf local Wi-Fi LAN par direct transfer hota hai', 'Haan, cloud par jaata hai', 'Haan, 7 din save rehta hai'],
          correctIndex: 0,
          explanationEn: 'LocalSend transfers over local HTTPS directly between devices on your LAN.',
          explanationHi: 'LocalSend direct device-to-device local HTTPS transfer karta hai, koi cloud server involve nahi hota.',
        ),
        QuizQuestion(
          questionEn: 'Which KadakStore feature solves offline APK sharing right inside the store?',
          questionHi: 'KadakStore ke andar offline APK share karne ka kaun sa tool bana hai?',
          optionsEn: ['Offline LAN Beam + QR Server', 'Calculator Widget', 'Wallpaper Cropper'],
          optionsHi: ['Offline LAN Beam + QR Server', 'Calculator Widget', 'Wallpaper Cropper'],
          correctIndex: 0,
          explanationEn: 'You can beam downloaded APKs directly over local Wi-Fi from KadakStore Downloads.',
          explanationHi: 'KadakStore Downloads mein Wi-Fi P2P APK Beam + QR se aap direct APK share kar sakte hain.',
        ),
      ],
    ),
    // 3. New Android Apps & Open Source
    DailyLesson(
      id: 'lesson_oss_seal',
      category: DailyLearningCategory.newApps,
      activityType: QualifyingActivityType.appGuide,
      readMinutes: 2,
      relatedAppRepo: 'JunkFood02/Seal',
      titleEn: 'Seal & yt-dlp: Clean Material 3 Media Archiver for Creators',
      titleHi: 'Seal App Guide: Material 3 Open-Source Audio & Video Downloader',
      summaryEn:
          'Built on top of open-source yt-dlp, Seal lets students and creators save lectures, Creative Commons videos, or MP3 audio tracks with embedded metadata, SponsorBlock chapter skipping, and zero tracker ads.',
      summaryHi:
          'Open-source yt-dlp par bana Seal app lectures, tutorials aur Creative Commons audio/video ko crisp Material 3 UI mein bina ads aur trackers ke save karta hai.',
      takeawayEn: 'Supports playlist batch queues and custom yt-dlp command templates safely.',
      takeawayHi: 'Playlist batch download aur embedded thumbnails ke liye best open-source Android tool hai.',
      stepsEn: [
        'Install Seal from KadakStore (sourced directly from JunkFood02/Seal releases).',
        'Choose your default output format (MP4, WebM, MP3, or OPUS) in Settings -> Format.',
        'Share any public lecture URL straight to Seal for 1-tap offline study.',
      ],
      stepsHi: [
        'KadakStore se JunkFood02/Seal ka latest verified release install karein.',
        'Settings -> Format mein pasand ka audio/video format (MP3/OPUS/MP4) set karein.',
        'Kisi bhi lecture link ko Share -> Seal karke 1-tap offline download karein.',
      ],
      quiz: [
        QuizQuestion(
          questionEn: 'Which underlying open-source engine powers Seal under the hood?',
          questionHi: 'Seal app ke peeche kaun sa open-source engine kaam karta hai?',
          optionsEn: ['yt-dlp', 'FFmpeg-only webview', 'Adobe Flash'],
          optionsHi: ['yt-dlp', 'Sirf WebView', 'Adobe Flash'],
          correctIndex: 0,
          explanationEn: 'Seal wraps yt-dlp cleanly inside an intuitive Android Material 3 interface.',
          explanationHi: 'Seal yt-dlp CLI engine ko smooth Android Material 3 UI ke andar wrap karta hai.',
        ),
      ],
    ),
    // 4. Cybersecurity
    DailyLesson(
      id: 'lesson_cyber_2fa_aegis',
      category: DailyLearningCategory.cybersecurity,
      activityType: QualifyingActivityType.lesson,
      readMinutes: 3,
      relatedAppRepo: 'beemdevelopment/Aegis',
      titleEn: 'Why App-Based 2FA Beats SMS OTPs Against SIM Swapping',
      titleHi: 'SMS OTP Se Zyada Safe Kyun Hai App-Based 2FA (Aegis)?',
      summaryEn:
          'SMS OTPs travel over cellular networks vulnerable to SIM swap fraud and SS7 interception. TOTP authenticators like open-source Aegis generate 6-digit offline codes locally on your phone, encrypted inside your vault and backed up safely.',
      summaryHi:
          'SMS OTPs SIM swap scam ya network intercept ke risk mein rehte hain. Open-source Aegis Authenticator phone par hi offline encrypted 6-digit TOTP codes banata hai jo encrypted backup ke saath bilkul safe rehta hai.',
      takeawayEn: 'Enable TOTP 2FA + Encrypted Aegis Backup on GitHub, Google, and email accounts.',
      takeawayHi: 'GitHub, Gmail aur main accounts par App 2FA lagayein aur encrypted backup safe rakhein.',
      stepsEn: [
        'Install Aegis Authenticator and enable Biometric/Password vault lock.',
        'Scan QR codes in your account Security Settings -> Authenticator App.',
        'Turn on Automatic Encrypted Backups inside Settings -> Backups.',
      ],
      stepsHi: [
        'Aegis Authenticator install karke Fingerprint/PIN vault lock on karein.',
        'Apne Gmail/GitHub security settings mein jakar Authenticator QR scan karein.',
        'Settings -> Backups mein Automatic Encrypted Backup save rakhna na bhulein.',
      ],
      quiz: [
        QuizQuestion(
          questionEn: 'Why are authenticator TOTP codes safer than SMS OTP?',
          questionHi: 'Authenticator TOTP codes SMS OTP se safe kyun maane jaate hain?',
          optionsEn: ['They are generated locally using a shared secret without cellular SMS routing', 'They never change for 10 years', 'They work only when SIM card is removed'],
          optionsHi: ['Yeh cellular SMS network par travel nahi karte aur phone mein local secret key se bante hain', 'Yeh 10 saal tak same rehte hain', 'Yeh sirf bina SIM ke chalte hain'],
          correctIndex: 0,
          explanationEn: 'TOTP secrets stay inside your device vault, protecting against SIM swap attacks.',
          explanationHi: 'TOTP secret aapke phone vault mein safe rehta hai isliye SIM swap se account hack nahi hota.',
        ),
        QuizQuestion(
          questionEn: 'How often does a standard 6-digit TOTP code rotate?',
          questionHi: 'Standard 6-digit TOTP code kitni der mein badalta hai?',
          optionsEn: ['Every 30 seconds', 'Every 24 hours', 'Once per month'],
          optionsHi: ['Har 30 seconds mein', 'Har 24 ghante mein', 'Mahine mein ek baar'],
          correctIndex: 0,
          explanationEn: 'RFC 6238 TOTP defaults to a 30-second time step synced via device clock.',
          explanationHi: 'RFC 6238 TOTP standard har 30 seconds mein naya temporary code banata hai.',
        ),
      ],
    ),
    // 5. AI Tools & AI Technology
    DailyLesson(
      id: 'lesson_ai_tools_prompting',
      category: DailyLearningCategory.aiTools,
      activityType: QualifyingActivityType.aiChallenge,
      readMinutes: 3,
      titleEn: 'AI Challenge: Structure Prompts Using Role + Context + Constraints',
      titleHi: 'AI Challenge: Behtar Answers Ke Liye Role + Context + Format Formula Use Karein',
      summaryEn:
          'Vague prompts create generic AI answers. Specifying who the model acts as (Role), what background files or OS you run (Context), and exact output structure (Bullet steps / Code / Table) boosts precision dramatically.',
      summaryHi:
          'Adhoore sawaal par AI generic jawaab deta hai. Agar aap Role (jaise Senior Android Dev), Context (device/version) aur Output Format (bullets/table/code) batayein to answer ki accuracy kaafi badh jaati hai.',
      takeawayEn: 'Always check generated terminal commands or code before running them on device.',
      takeawayHi: 'Kisi bhi AI tool ka bataya command run karne se pehle ek baar verify zaroor karein.',
      stepsEn: [
        'State your exact goal in sentence 1 (e.g. "Compare SQLite vs Hive for offline notes").',
        'Include constraints: RAM limit, Android minSdk, offline requirement.',
        'Ask for verification steps alongside the answer.',
      ],
      stepsHi: [
        'Pehli line mein apna clear goal likhein.',
        'Constraints batayein (jaise low RAM, offline sync, Android SDK).',
        'Answer verify karne ke liye chhote test steps bhi maangein.',
      ],
      quiz: [
        QuizQuestion(
          questionEn: 'Which ingredient most improves technical AI answers?',
          questionHi: 'Technical AI answers ko sabse zyada accurate kya banata hai?',
          optionsEn: ['Clear constraints, target platform, and desired output format', 'Writing only 1 word', 'Adding random emojis'],
          optionsHi: ['Clear constraints, target platform aur desired output format dena', 'Sirf 1 shabd likhna', 'Random emojis daalna'],
          correctIndex: 0,
          explanationEn: 'Explicit constraints narrow the search space and prevent irrelevant boilerplate.',
          explanationHi: 'Constraints batane se model faltu guess lagane ke bajaye exact solution deta hai.',
        ),
      ],
    ),
    DailyLesson(
      id: 'lesson_ai_tech_rag',
      category: DailyLearningCategory.aiTech,
      activityType: QualifyingActivityType.knowledgeTask,
      readMinutes: 3,
      relatedAppRepo: 'a-ghorbani/pocketpal-ai',
      titleEn: 'How RAG Grounding Prevents AI Hallucinations in Study Notes',
      titleHi: 'RAG Technique Study Notes Mein AI Ki Galat Jankari (Hallucination) Kaise Rokti Hai',
      summaryEn:
          'Retrieval-Augmented Generation (RAG) first searches your verified PDF/notes chunks using vector embeddings and feeds only relevant paragraphs to the LLM — so answers cite real source facts instead of guessing from memory.',
      summaryHi:
          'RAG pehle aapke real notes ya documentation mein se matching paragraphs dhoondhta hai aur phir unhi ke basis par AI answer banata hai — jisse galat guess (hallucination) bahut kam ho jaata hai.',
      takeawayEn: 'Grounding AI with real local documents beats memorizing stale training data.',
      takeawayHi: 'Purani training memory par bharosa karne se behtar real documents se ground karna hai.',
      quiz: [
        QuizQuestion(
          questionEn: 'What does RAG stand for in modern AI engineering?',
          questionHi: 'Modern AI mein RAG ka full form kya hota hai?',
          optionsEn: ['Retrieval-Augmented Generation', 'Random Algorithm Generator', 'Rasterized Audio Graph'],
          optionsHi: ['Retrieval-Augmented Generation', 'Random Algorithm Generator', 'Rasterized Audio Graph'],
          correctIndex: 0,
          explanationEn: 'RAG retrieves grounded context snippets first, then generates a cited response.',
          explanationHi: 'RAG pehle accurate data retrieve karta hai aur uske base par answer generate karta hai.',
        ),
      ],
    ),
    // 6. GitHub Projects & Tech News & Useful Software & Productivity & Smartphone
    DailyLesson(
      id: 'lesson_github_stars_read',
      category: DailyLearningCategory.github,
      activityType: QualifyingActivityType.knowledgeTask,
      readMinutes: 2,
      relatedAppRepo: 'ImranR98/Obtainium',
      titleEn: 'How to Evaluate Any Open-Source GitHub Repo Before Installing',
      titleHi: 'GitHub Par Kisi Bhi Open-Source App Ko Install Se Pehle Kaise Check Karein',
      summaryEn:
          'Never judge safety by star count alone. Always inspect: recent commit activity, whether builds come from reproducible GitHub Actions workflows (not random prebuilt binaries), license type (GPL/MIT/Apache), and issue discussions.',
      summaryHi:
          'Sirf GitHub stars dekhkar app install na karein. Hamesha check karein: recent commits active hain ya nahi, APK CI workflow se build hua hai ya random zip hai, license kya hai, aur Issues tab mein koi security warning to nahi.',
      takeawayEn: 'Transparent CI workflows + verified SHA-256 checksums = high supply-chain trust.',
      takeawayHi: 'CI automated build + SHA-256 verification open-source apps ko safe banate hain.',
      quiz: [
        QuizQuestion(
          questionEn: 'Why are reproducible GitHub Actions releases safer than unsigned private binaries?',
          questionHi: 'Automated GitHub Actions releases zyada safe kyun hote hain?',
          optionsEn: ['Public build logs trace the exact source code commit inside the compiled APK', 'They are smaller in MB only', 'They disable Android permissions'],
          optionsHi: ['Public build logs prove karte hain ki APK usi clean source code se bana hai', 'Sirf file size chota hota hai', 'Permissions off ho jaati hain'],
          correctIndex: 0,
          explanationEn: 'Auditable CI pipelines prove binary-to-source provenance.',
          explanationHi: 'Automated build log dikhata hai ki exact kis source commit se APK compile hua.',
        ),
      ],
    ),
    DailyLesson(
      id: 'lesson_productivity_fossify',
      category: DailyLearningCategory.productivity,
      activityType: QualifyingActivityType.lesson,
      readMinutes: 2,
      relatedAppRepo: 'FossifyOrg/Gallery',
      titleEn: 'Declutter Your Phone Using Offline Open-Source Fossify Suite',
      titleHi: 'Ad-Free Offline Fossify Apps Se Phone Ko Fast Aur Clean Banayein',
      summaryEn:
          'Built by the community as a clean fork, Fossify Gallery, File Manager, Notes, and Calendar require zero Internet permission, contain zero analytics SDKs, and launch instantaneously even on budget Android phones.',
      summaryHi:
          'Fossify Gallery, Notes aur File Manager bilkul offline aur ad-free open-source apps hain jisme zero analytics SDK hota hai — isliye purane ya budget phones par bhi super fast chalte hain.',
      takeawayEn: 'Apps that do not request INTERNET permission physically cannot leak your photos online.',
      takeawayHi: 'Jis gallery app mein INTERNET permission hi nahi, wo aapki photos upload nahi kar sakti.',
      quiz: [
        QuizQuestion(
          questionEn: 'What makes an offline Gallery app without INTERNET permission safer?',
          questionHi: 'Bina INTERNET permission wale Gallery app ka sabse bada fayda kya hai?',
          optionsEn: ['Zero network exfiltration surface for private photos', 'Higher screen brightness', 'Unlimited cloud backup'],
          optionsHi: ['Aapki private photos kabhi network par leak hi nahi ho sakti', 'Screen brightness badhti hai', 'Unlimited cloud milta hai'],
          correctIndex: 0,
          explanationEn: 'Android enforces permission boundaries at the OS level: no INTERNET permission means zero outbound sockets.',
          explanationHi: 'Android OS permission level par network access rok deta hai.',
        ),
      ],
    ),
    DailyLesson(
      id: 'lesson_smartphone_battery_80',
      category: DailyLearningCategory.smartphone,
      activityType: QualifyingActivityType.tip,
      readMinutes: 2,
      titleEn: 'Extend Phone Battery Lifespan Using 80% Charge Limit & Cool Charging',
      titleHi: '80% Charge Cap Aur Cool Charging Se Battery Health Saalon Tak Safe Rakhein',
      summaryEn:
          'Lithium-ion cells experience the highest chemical stress above 4.2V (85-100%) and above 40°C heat. Using Android 14–16 Adaptive Charging / 80% Charge Limit reduces battery cycle wear significantly over 2 years.',
      summaryHi:
          'Lithium-ion battery par sabse zyada stress 85-100% voltage aur 40°C+ heat mein aata hai. Android ki 80% Charge Limit ya Adaptive Charging use karne se 2 saal baad bhi battery health zabardast rehti hai.',
      takeawayEn: 'Avoid gaming while fast charging; let overnight charging pause at 80% until wake time.',
      takeawayHi: 'Fast charging ke time heavy gaming avoid karein aur overnight Adaptive Charging on rakhein.',
      quiz: [
        QuizQuestion(
          questionEn: 'Which combination ages a smartphone Li-ion battery the fastest?',
          questionHi: 'Kaun sa combination smartphone battery ko sabse jaldi weak karta hai?',
          optionsEn: ['High temperature (>40°C) combined with holding 100% voltage', 'Using Dark Mode', 'Charging from 30% to 75%'],
          optionsHi: ['High heat (>40°C) ke saath 100% charge par lagatar rakhna', 'Dark Mode use karna', '30% se 75% charge karna'],
          correctIndex: 0,
          explanationEn: 'Heat + maximum cell voltage accelerates electrolyte degradation inside Li-ion packs.',
          explanationHi: 'Zyada garmi aur 100% full voltage battery ke andar chemical wear badhate hain.',
        ),
      ],
    ),
    DailyLesson(
      id: 'lesson_technews_android_16_photo',
      category: DailyLearningCategory.techNews,
      activityType: QualifyingActivityType.knowledgeTask,
      readMinutes: 2,
      titleEn: 'How Scoped Photo Picker on Android Protects Your Gallery Privacy',
      titleHi: 'Android Photo Picker: Ek Photo Bhejne Ke Liye Puri Gallery Access Kyun Na Dein',
      summaryEn:
          'Modern Android uses the system Photo Picker API: when an app asks for an avatar or upload, Android shows a system sheet where the app receives access ONLY to the single image you tapped — never your entire DCIM history.',
      summaryHi:
          'Naye Android mein system Photo Picker aata hai — jab koi app profile photo maangta hai to usko aapki puri gallery nahi balki sirf wahi 1 photo milti hai jo aap select karte hain.',
      takeawayEn: 'Choose "Allow limited access" whenever a social app asks for full media access.',
      takeawayHi: 'Social apps ko puri gallery dene ke bajaye "Limited Access" choose karein.',
      quiz: [
        QuizQuestion(
          questionEn: 'Why did Android introduce Selected Photos Access (API 34+)?',
          questionHi: 'Android 14+ ne Selected Photos Access feature kyun launch kiya?',
          optionsEn: ['So users grant per-photo access instead of exposing every photo/video on the phone', 'To increase photo megapixels', 'To delete screenshots'],
          optionsHi: ['Taaki user sirf chuni hui photos ka access de sake bina puri gallery expose kiye', 'Megapixel badhane ke liye', 'Screenshots delete karne ke liye'],
          correctIndex: 0,
          explanationEn: 'Least-privilege media selection prevents third-party SDKs from scanning unrelated gallery metadata.',
          explanationHi: 'Least-privilege selection third-party apps ko faltu gallery scan karne se rokta hai.',
        ),
      ],
    ),
    DailyLesson(
      id: 'lesson_useful_software_kde_connect',
      category: DailyLearningCategory.usefulSoftware,
      activityType: QualifyingActivityType.tutorial,
      readMinutes: 3,
      titleEn: 'Sync Clipboard, Notifications & Remote Touchpad with KDE Connect',
      titleHi: 'KDE Connect Setup: Phone Aur PC Ke Beech Shared Clipboard & Media Control',
      summaryEn:
          'KDE Connect is open-source magic connecting Android and Windows/Linux desktops over Wi-Fi: copy text on PC and paste on phone, pause YouTube during incoming calls automatically, or turn your phone into a presentation remote.',
      summaryHi:
          'KDE Connect open-source app Android aur Windows/Linux laptop ko Wi-Fi par jodta hai: PC se copy karke phone pe paste karein, call aate hi laptop video pause ho jaye, ya phone ko mouse remote banayein.',
      takeawayEn: 'Pair once over home Wi-Fi using cryptographic TLS certificates.',
      takeawayHi: 'Ek baar pair hone par local network mein seamless productivity milti hai.',
      quiz: [
        QuizQuestion(
          questionEn: 'What useful automation can KDE Connect run when your phone rings?',
          questionHi: 'Phone ring hone par KDE Connect laptop par kya smart action kar sakta hai?',
          optionsEn: ['Automatically pause or lower PC media volume', 'Format C drive', 'Uninstall Wi-Fi drivers'],
          optionsHi: ['PC ka music ya video apne aap pause / mute kar sakta hai', 'Drive format karta hai', 'Wi-Fi drivers hatata hai'],
          correctIndex: 0,
          explanationEn: 'The Pause Media on Call plugin makes desktop calls effortless.',
          explanationHi: 'Call aane par desktop media automatically pause ho jaata hai.',
        ),
      ],
    ),
    DailyLesson(
      id: 'lesson_hidden_android_dev_anim',
      category: DailyLearningCategory.hiddenAndroid,
      activityType: QualifyingActivityType.tip,
      readMinutes: 2,
      titleEn: 'Hidden Developer Trick: Make Any Phone Feel Snappier (0.5x Transitions)',
      titleHi: 'Hidden Android Setting: 0.5x Animation Scale Se Phone Interface Super Fast Banayein',
      summaryEn:
          'Developer Options exposes three hidden animation multipliers: Window animation scale, Transition animation scale, and Animator duration scale. Lowering them from 1x to 0.5x cuts screen transition wait times in half.',
      summaryHi:
          'Developer Options ke andar Window, Transition aur Animator scale ko 1x se 0.5x par set karne par screen transitions dugni tezi se complete hote hain aur phone buttery fast feel hota hai.',
      takeawayEn: 'Never set Animator Duration Scale to Off if you want Lottie/Flutter animations smooth; use 0.5x.',
      takeawayHi: 'Smoothness ke liye Off ke bajaye 0.5x select karein taaki UI animations tootne na payein.',
      quiz: [
        QuizQuestion(
          questionEn: 'How do you reveal Developer Options on stock Android?',
          questionHi: 'Android mein Developer Options unlock karne ka tareeka kya hai?',
          optionsEn: ['Tap Build Number 7 times inside Settings -> About Phone', 'Hold volume up for 20 seconds', 'Remove battery'],
          optionsHi: ['Settings -> About Phone mein Build Number par 7 baar tap karein', 'Volume button 20 sec dabayein', 'Battery nikaalein'],
          correctIndex: 0,
          explanationEn: 'Tapping Build Number 7 times unlocks Developer Options safely after PIN confirmation.',
          explanationHi: 'Build Number par 7 taps karne ke baad lockscreen PIN verify hote hi Developer Options khul jaata hai.',
        ),
      ],
    ),
    DailyLesson(
      id: 'lesson_android_split_apk_ab',
      category: DailyLearningCategory.androidTips,
      activityType: QualifyingActivityType.knowledgeTask,
      readMinutes: 2,
      titleEn: 'Understanding arm64-v8a vs armeabi-v7a: Pick the Right APK Every Time',
      titleHi: 'arm64-v8a vs armeabi-v7a: Apne Phone Ke Liye Sahi APK Variant Kaise Chunein',
      summaryEn:
          'Modern Android phones run 64-bit ARMv8 CPUs (arm64-v8a). Downloading a universal fat APK wastes ~40% extra storage shipping unused x86 or 32-bit libraries, whereas ABI-matched APKs install leaner and run faster.',
      summaryHi:
          'Aaj ke lagbhag sabhi smartphones 64-bit arm64-v8a processor par chalte hain. Universal APK mein bekaar 32-bit aur x86 libraries hoti hain jo extra MB leti hain — jabki exact arm64 APK halka aur fast hota hai.',
      takeawayEn: 'KadakStore Inspector automatically verifies your phone ABI compatibility before install.',
      takeawayHi: 'KadakStore ka Smart Compatibility Detector automatically sahi ABI APK pick karta hai.',
      quiz: [
        QuizQuestion(
          questionEn: 'Which ABI architecture do almost all modern Android smartphones use?',
          questionHi: 'Modern Android smartphones mainly kaun sa CPU ABI use karte hain?',
          optionsEn: ['arm64-v8a', 'MIPS32', 'SPARC-64'],
          optionsHi: ['arm64-v8a', 'MIPS32', 'SPARC-64'],
          correctIndex: 0,
          explanationEn: '64-bit ARM (`arm64-v8a`) is mandatory on modern Android SoCs.',
          explanationHi: 'Sabhi modern Snapdragon, Dimensity aur Exynos chips arm64-v8a use karte hain.',
        ),
      ],
    ),
    DailyLesson(
      id: 'lesson_oss_organic_maps',
      category: DailyLearningCategory.openSource,
      activityType: QualifyingActivityType.appGuide,
      readMinutes: 2,
      relatedAppRepo: 'organicmaps/organicmaps',
      titleEn: 'Organic Maps: 100% Offline Navigation Powered by OpenStreetMap',
      titleHi: 'Organic Maps: Zero Tracking Aur Full Offline GPS Maps Travel Ke Liye',
      summaryEn:
          'Built on community OpenStreetMap data, Organic Maps offers offline turn-by-turn driving, hiking contour trails, cycling routes, and EV chargers while sipping minimal battery and tracking zero location history.',
      summaryHi:
          'OpenStreetMap par bana Organic Maps bina internet offline voice navigation, cycling/hiking trails aur battery-saver dark mode deta hai — zero location tracking ke saath.',
      takeawayEn: 'Download your state/country map over Wi-Fi before mountain or highway travel.',
      takeawayHi: 'Travel se pehle Wi-Fi par apne state ka offline map download kar lein.',
      quiz: [
        QuizQuestion(
          questionEn: 'What map dataset powers Organic Maps offline routing?',
          questionHi: 'Organic Maps kis open map dataset ka use karta hai?',
          optionsEn: ['OpenStreetMap (OSM)', 'Proprietary ad networks', 'FTP topology sheets'],
          optionsHi: ['OpenStreetMap (OSM)', 'Ad networks', 'FTP topology sheets'],
          correctIndex: 0,
          explanationEn: 'OpenStreetMap is the free editable world map maintained by millions of contributors.',
          explanationHi: 'OpenStreetMap ek free community-driven world map database hai.',
        ),
      ],
    ),
  ];

  static DailyLesson dailySpotlightForDate(String dateYmd) {
    final dt = DateTime.tryParse(dateYmd) ?? DateTime.now();
    final dayOfYear = dt.difference(DateTime(dt.year, 1, 1)).inDays;
    return lessons[dayOfYear % lessons.length];
  }

  static List<QuizQuestion> dailyQuizQuestionsForDate(String dateYmd) {
    final dt = DateTime.tryParse(dateYmd) ?? DateTime.now();
    final dayOfYear = dt.difference(DateTime(dt.year, 1, 1)).inDays;
    final questions = <QuizQuestion>[];
    for (var i = 0; i < 4; i++) {
      final lesson = lessons[(dayOfYear + i * 3) % lessons.length];
      if (lesson.quiz.isNotEmpty) {
        questions.add(lesson.quiz.first);
      }
    }
    return questions;
  }
}
