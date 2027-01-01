// Curated offline snapshot of https://www.studentoffers.co/ offers.
// Loaded instantaneously on Web, macOS, and Android without CORS issues.

enum StudentOfferVerification { studentId, collegeEmail, both }

class StudentOfferItem {
  final String id;
  final String name;
  final String category;
  final String benefitSummary;
  final String description;
  final String claimUrl;
  final String location;
  final bool isGithubPack;
  final StudentOfferVerification verificationType;
  final List<String> howToClaimSteps;
  final String? verificationNote;

  const StudentOfferItem({
    required this.id,
    required this.name,
    required this.category,
    required this.benefitSummary,
    required this.description,
    required this.claimUrl,
    this.location = 'Global',
    this.isGithubPack = false,
    this.verificationType = StudentOfferVerification.collegeEmail,
    this.howToClaimSteps = const [],
    this.verificationNote,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'benefitSummary': benefitSummary,
    'description': description,
    'claimUrl': claimUrl,
    'location': location,
    'isGithubPack': isGithubPack,
    'verificationType': verificationType.name,
    'howToClaimSteps': howToClaimSteps,
    'verificationNote': verificationNote,
  };

  factory StudentOfferItem.fromJson(Map<String, dynamic> json) {
    final vtRaw = (json['verificationType']?.toString() ?? 'collegeEmail')
        .toLowerCase();
    final vt = switch (vtRaw) {
      'studentid' || 'student_id' || 'id' => StudentOfferVerification.studentId,
      'both' => StudentOfferVerification.both,
      _ => StudentOfferVerification.collegeEmail,
    };
    final stepsRaw = json['howToClaimSteps'];
    final steps = stepsRaw is List
        ? stepsRaw
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList()
        : const <String>[];
    return StudentOfferItem(
      id: (json['id'] ?? json['name'] ?? '').toString(),
      name: (json['name'] ?? 'Student Offer').toString(),
      category: (json['category'] ?? 'Productivity').toString(),
      benefitSummary: (json['benefitSummary'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      claimUrl: (json['claimUrl'] ?? studentOffersSourceUrl).toString(),
      location: (json['location'] ?? 'Global').toString(),
      isGithubPack: json['isGithubPack'] == true,
      verificationType: vt,
      howToClaimSteps: steps,
      verificationNote: json['verificationNote']?.toString(),
    );
  }

  /// High-level filter group shown as primary category chips in the UI.
  String get perkGroup {
    switch (category) {
      case 'Travel & Railways':
      case 'Travel & Finance':
        return 'Travel & Railways';
      case 'AI & Machine Learning':
      case 'Development Tools':
      case 'Developer Tools':
      case 'Cloud & Hosting':
      case 'Security & Privacy':
        return 'Tech & Developer';
      case 'Productivity':
      case 'Learning & Education':
      case 'Design & Creative':
      case 'Design & Creativity':
      case 'Science & Research':
        return 'Productivity & Learning';
      case 'Media & Entertainment':
      case 'Food & Entertainment':
        return 'Food & Entertainment';
      case 'Shopping & Lifestyle':
      case 'Lifestyle & Shopping':
      case 'Student Memberships':
      default:
        return 'Lifestyle & Shopping';
    }
  }
}

const List<String> kStudentOfferGroups = [
  'Travel & Railways',
  'Tech & Developer',
  'Productivity & Learning',
  'Lifestyle & Shopping',
  'Food & Entertainment',
];

const String studentOffersSourceUrl = 'https://www.studentoffers.co/';
const String studentOffersSnapshotDate = '2027-01-01';

const List<StudentOfferItem> kStudentOffers = [
  StudentOfferItem(
    id: '492',
    name: 'Aerolink',
    category: 'AI & Machine Learning',
    benefitSummary: 'Free \$35 credits for 1 week — Claude & OpenAI via API',
    description: 'One API key for Claude & OpenAI — plug into Claude Code or any client',
    claimUrl: 'https://aerolink.lat/register?ref=YV7EIES',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '670',
    name: 'AMD AI Developer Program',
    category: 'AI & Machine Learning',
    benefitSummary: 'Free \$100 GPU credits or \$50 Fireworks AI credits',
    description: 'Developer program for AI builders on AMD hardware with community perks',
    claimUrl: 'https://developer.amd.com/ai-developer-program/',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '671',
    name: 'Amp Code',
    category: 'AI & Machine Learning',
    benefitSummary: '50% off Megawatt plan (\$10/mo, reg. \$20)',
    description: 'AI coding agent that runs autonomously with remote execution',
    claimUrl: 'https://ampcode.com/edu',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '665',
    name: 'Base44',
    category: 'AI & Machine Learning',
    benefitSummary: '50% off Starter & Builder for 12 months',
    description: 'All-in-one AI app builder that turns prompts into full-stack working apps',
    claimUrl: 'https://app.base44.com/register?ref=QX04U4D85LLGFPCN&source=referral_program',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '58',
    name: 'ChatGPT Go',
    category: 'AI & Machine Learning',
    benefitSummary: 'Free ChatGPT Go access for 1 year in India',
    description: 'Lightweight ChatGPT plan for quick everyday AI help',
    claimUrl: 'https://chat.openai.com',
    location: 'India',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '433',
    name: 'Command Code',
    category: 'AI & Machine Learning',
    benefitSummary: 'Go plan for \$1/month with \$10 in credits included',
    description: 'Terminal AI coding agent that builds, edits, and reviews codebases while learning your coding taste',
    claimUrl: 'https://commandcode.ai/pricing',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '673',
    name: 'Dotlane',
    category: 'AI & Machine Learning',
    benefitSummary: '10% off all paid plans',
    description: 'Multi-model AI platform with OpenAI, Claude, Gemini, Deepseek, Grok & image generation',
    claimUrl: 'https://dotlane.ai/blog/dotlane-student-discount-2026',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '703',
    name: 'ElevenLabs',
    category: 'AI & Machine Learning',
    benefitSummary: '3 months of Creator plan free (\$66 value)',
    description: 'AI voice platform for speech, music, voice cloning, agents and dubbing',
    claimUrl: 'https://elevenlabs.io/students',
    location: 'Limited Countries',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '94',
    name: 'Exa AI',
    category: 'AI & Machine Learning',
    benefitSummary: '\$\$20 credit on signup + \$10/month + \$1,000 edu grant',
    description: 'AI search engine built for agents and developers',
    claimUrl: 'https://exa.ai/pricing',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '436',
    name: 'Firecrawl',
    category: 'AI & Machine Learning',
    benefitSummary: '10,000 free credits for students',
    description: 'Web search & scrape API that turns any site into clean, LLM-ready data',
    claimUrl: 'https://www.firecrawl.dev/student-program',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '662',
    name: 'Fish Audio',
    category: 'AI & Machine Learning',
    benefitSummary: 'Free unlimited S2.1 Pro TTS API',
    description: 'Text-to-speech and voice cloning API with 83 languages and ~70ms latency',
    claimUrl: 'https://fish.audio/',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '480',
    name: 'Freebuff',
    category: 'AI & Machine Learning',
    benefitSummary: 'Free forever — DeepSeek V4 Flash, GPT-5.6 Luna & 4 more',
    description: 'Free AI coding agent with multiple frontier models — write, edit & run code',
    claimUrl: 'https://freebuff.com/',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '682',
    name: 'Google AI Plus',
    category: 'AI & Machine Learning',
    benefitSummary: 'Free 1 year of Google AI Plus',
    description: 'Google\'s AI assistant with Gemini, 400 GB storage and higher limits',
    claimUrl: 'https://gemini.google/students/',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '659',
    name: 'Google AI Plus x Internshala',
    category: 'AI & Machine Learning',
    benefitSummary: 'Free 12 months of AI Plus (then ₹399/mo)',
    description: 'Gemini app with Pro access, image and video generation, and 400 GB storage',
    claimUrl: 'https://internshala.com/',
    location: 'India',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '681',
    name: 'Google AI Pro',
    category: 'AI & Machine Learning',
    benefitSummary: 'Free 1 year of Google AI Pro',
    description: 'Google\'s AI assistant with Gemini, 5 TB storage and Workspace AI tools',
    claimUrl: 'https://gemini.google/students/',
    location: 'US',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '683',
    name: 'Google AI Pro + YT bundle',
    category: 'AI & Machine Learning',
    benefitSummary: 'Up to 75% off AI Pro + YouTube Premium bundle',
    description: 'Bundle of Google AI Pro and ad-free YouTube Premium for students',
    claimUrl: 'https://gemini.google/students/',
    location: 'Limited Countries',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '122',
    name: 'Google Gemini Pro × Jio',
    category: 'AI & Machine Learning',
    benefitSummary: 'Free 18-month Gemini Pro access for Jio 5G users',
    description: 'Gemini Pro bundled with select Jio 5G plans',
    claimUrl: 'https://jio.com/google-gemini-offer',
    location: 'India',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '696',
    name: 'Hoplite',
    category: 'AI & Machine Learning',
    benefitSummary: 'Free monthly usage allowance + 14-day Pro trial',
    description: 'Cloud coding agents that build, test and verify changes in sandboxes',
    claimUrl: 'https://hoplite.sh/pricing',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '157',
    name: 'Kiro',
    category: 'AI & Machine Learning',
    benefitSummary: 'Free 1st month Pro + 50 free credits/mo on free tier',
    description: 'Agentic AI code editor with spec-driven development and vibe coding',
    claimUrl: 'https://kiro.dev/pricing/',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '680',
    name: 'Krater.ai',
    category: 'AI & Machine Learning',
    benefitSummary: '15% off any plan for 1 year',
    description: 'All-in-one AI workspace with 350+ models for chat, images, video and code',
    claimUrl: 'https://krater.ai/students',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '702',
    name: 'Langfuse',
    category: 'AI & Machine Learning',
    benefitSummary: 'Up to \$199/mo off Core or Pro Cloud plans',
    description: 'Open-source platform to trace, evaluate and debug LLM apps and AI agents',
    claimUrl: 'https://langfuse.com/research#selfserve-academic-credit-langfuse-fast-grant',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '172',
    name: 'Lovable',
    category: 'AI & Machine Learning',
    benefitSummary: '50% off Pro (\$12.50/mo)',
    description: 'AI app builder for creating full-stack applications instantly',
    claimUrl: 'https://lovable.dev/students',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '695',
    name: 'Lovable',
    category: 'AI & Machine Learning',
    benefitSummary: 'Free Pro through Dec 31, then 50% off Pro',
    description: 'AI app builder that turns ideas into full-stack web apps',
    claimUrl: 'https://lovable.dev/bts-sweden-2026',
    location: 'Sweden',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '657',
    name: 'Merge Gateway',
    category: 'AI & Machine Learning',
    benefitSummary: '\$\$10/mo in free LLM credits, any major model',
    description: 'One API for every major LLM with smart routing, fallback and cost controls',
    claimUrl: 'https://gateway.merge.dev/signup',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '667',
    name: 'Nebius Builder Program',
    category: 'AI & Machine Learning',
    benefitSummary: '\$\$25–\$50 AI credits + \$25 Tavily credits',
    description: 'Run DeepSeek, Kimi and MiniMax models through one OpenAI-compatible API',
    claimUrl: 'https://dev.nebius.com/builders',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '212',
    name: 'OpenCode Go',
    category: 'AI & Machine Learning',
    benefitSummary: '\$\$10/month for ~\$60 worth of AI usage',
    description: 'Open-source AI coding API — Kimi K2.5, MiniMax M2.5/M2.7 & GLM-5 models.',
    claimUrl: 'https://opencode.ai/go',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '700',
    name: 'OpenScience',
    category: 'AI & Machine Learning',
    benefitSummary: '\$\$5 Ace credit with a .edu email',
    description: 'AI workbench for scientific research, papers, and experiments',
    claimUrl: 'https://www.openscience.sh/',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '216',
    name: 'Otter.ai',
    category: 'AI & Machine Learning',
    benefitSummary: '20% off on Otter Pro Monthly and Annual plans',
    description: 'AI transcription and meeting notes tool with real-time collaboration',
    claimUrl: 'https://otter.ai/pricing',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '684',
    name: 'Ramp Router',
    category: 'AI & Machine Learning',
    benefitSummary: 'Free \$26 AI API credits',
    description: 'One API key that routes across 26+ LLMs to the cheapest model',
    claimUrl: 'https://router.com/',
    location: 'US',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '242',
    name: 'Replit',
    category: 'AI & Machine Learning',
    benefitSummary: '50% off Replit Core (\$10/month)',
    description: 'AI app-building workspace for coding, deploying, and collaboration',
    claimUrl: 'https://replit.com/edu/students',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '435',
    name: 'Reve',
    category: 'AI & Machine Learning',
    benefitSummary: 'Free Student Tier for 1 year',
    description: 'Generate and edit 4K images with prompts, layers, references and templates',
    claimUrl: 'https://app.reve.com/community/students',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '248',
    name: 'Scira',
    category: 'AI & Machine Learning',
    benefitSummary: 'Scira Pro at \$5/month',
    description: 'AI assistant for research, writing, and workflow automation',
    claimUrl: 'https://scira.ai/pricing',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '661',
    name: 'TokenRouter',
    category: 'AI & Machine Learning',
    benefitSummary: 'Free API access to DeepSeek, Qwen & NVIDIA models',
    description: 'Unified AI model hub with OpenAI-compatible APIs for top LLMs',
    claimUrl: 'https://www.tokenrouter.com/models',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '322',
    name: 'Wispr Flow',
    category: 'AI & Machine Learning',
    benefitSummary: '3 months free Pro Plan then 50% off',
    description: 'High-speed AI dictation with smart formatting, auto-edits, and instant transcription',
    claimUrl: 'https://wisprflow.ai/students',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '685',
    name: 'You.com',
    category: 'AI & Machine Learning',
    benefitSummary: 'Up to \$200 free API credits',
    description: 'Real-time web search and research APIs for AI agents',
    claimUrl: 'https://you.com/',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '664',
    name: 'Sevalla',
    category: 'Cloud & Hosting',
    benefitSummary: '\$\$20 free credits + free static site hosting',
    description: 'Deploy apps, databases and static sites without managing infrastructure',
    claimUrl: 'https://sevalla.com/signup/',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '656',
    name: 'Tencent Cloud',
    category: 'Cloud & Hosting',
    benefitSummary: 'Free 3-month VPS + free tier on 30+ cloud products',
    description: 'Global cloud platform with compute, storage, CDN and AI services',
    claimUrl: 'https://www.tencentcloud.com/act/pro/FreeTier',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '699',
    name: 'Thunder Compute',
    category: 'Cloud & Hosting',
    benefitSummary: '\$\$20 free GPU credit (up to ~57 A6000 hrs)',
    description: 'On-demand GPU cloud for AI, ML, research, and development workloads',
    claimUrl: 'https://www.thundercompute.com/students',
    location: 'US',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '697',
    name: 'Zoho Catalyst',
    category: 'Cloud & Hosting',
    benefitSummary: 'Free tier + \$250 credit for 6 months',
    description: 'Cloud platform for hosting apps, functions, data and AI tools',
    claimUrl: 'https://catalyst.zoho.com/',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '701',
    name: 'Adobe Photoshop',
    category: 'Design & Creative',
    benefitSummary: 'Free 1 year of Photoshop (reg. ₹1,999/yr)',
    description: 'Industry-standard app for photo editing, retouching and graphic design',
    claimUrl: 'https://commerce.adobe.com/store/checkout?items%5B0%5D%5Bid%5D=2F6596D9FF31570C59A86E23BF49F9A2&co=IN&lang=en_in&promoid=1XGJCN5D&apc=GEN_IN_PSSTUDENT&cli=nongen&ctx=fp',
    location: 'India',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '666',
    name: 'Apple Creator Studio',
    category: 'Design & Creative',
    benefitSummary: 'Up to 77% off + 1 month free — \$2.99/mo (₹199 India)',
    description: 'Apple\'s pro creative suite — Final Cut Pro, Logic Pro, Pixelmator and more',
    claimUrl: 'https://creatorstudio.apple.com/info/student',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '678',
    name: 'Bambu Lab',
    category: 'Design & Creative',
    benefitSummary: '6% off filaments + \$10 off larger filament orders',
    description: 'High-speed 3D printers, filaments & accessories for makers and creators',
    claimUrl: 'https://student-redirect.studentoffersteam.workers.dev/studentbeans/bambu-lab',
    location: 'Limited Countries',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '698',
    name: 'Excalidraw',
    category: 'Design & Creative',
    benefitSummary: 'Save 33% monthly or ~42% yearly on Plus (\$4/mo or \$36/yr)',
    description: 'Collaborative hand-drawn whiteboard for diagrams, notes and presentations',
    claimUrl: 'https://plus.excalidraw.com/education#students',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '95',
    name: 'Figma',
    category: 'Design & Creative',
    benefitSummary: 'Free Pro plan (\$20/mo value)',
    description: 'Collaborative design platform for prototyping and interface design',
    claimUrl: 'https://www.figma.com/education/',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '102',
    name: 'Framer',
    category: 'Design & Creative',
    benefitSummary: 'Free Basic plan (\$120/yr) + 1,000 AI credits/month',
    description: 'Interactive design and prototyping platform with code export',
    claimUrl: 'https://www.framer.com/education/students',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '663',
    name: 'Interface Craft',
    category: 'Design & Creative',
    benefitSummary: 'Discounted lifetime membership (reg. \$249)',
    description: 'Interface design library by Josh Puckett — articles, videos, walkthroughs',
    claimUrl: 'https://www.interfacecraft.dev/',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '556',
    name: 'Clerk',
    category: 'Development Tools',
    benefitSummary: 'Free Pro plan (\$240/yr) for your student years',
    description: 'Complete auth and user management platform with prebuilt UI components',
    claimUrl: 'https://clerk.com/github-student-developer-pack',
    location: 'Global',
    isGithubPack: true,
  ),
  StudentOfferItem(
    id: '431',
    name: 'Cryptolens',
    category: 'Development Tools',
    benefitSummary: '10 free software licenses for student developers',
    description: 'Software licensing system for developers to manage license keys.',
    claimUrl: 'https://app.cryptolens.io/user/githubstudent',
    location: 'Global',
    isGithubPack: true,
  ),
  StudentOfferItem(
    id: '153',
    name: 'JetBrains',
    category: 'Development Tools',
    benefitSummary: 'Free all IDEs + AI credits (worth \$299/yr)',
    description: 'Professional IDEs for Java, Python, and more.',
    claimUrl: 'https://www.jetbrains.com/community/education/#students',
    location: 'Global',
    isGithubPack: true,
  ),
  StudentOfferItem(
    id: '300',
    name: 'Tower',
    category: 'Development Tools',
    benefitSummary: 'Free Pro license while student',
    description: 'Git client with a powerful visual interface for developers',
    claimUrl: 'https://www.git-tower.com/students',
    location: 'Global',
    isGithubPack: true,
  ),
  StudentOfferItem(
    id: '355',
    name: 'Transloadit',
    category: 'Development Tools',
    benefitSummary: 'Free 5 GB/month via GitHub Student Pack',
    description: 'File uploading and encoding service for handling uploads, image processing, video transcoding, and document conversion. Integrate via REST API or SDKs.',
    claimUrl: 'https://transloadit.com/github-students/',
    location: 'Global',
    isGithubPack: true,
  ),
  StudentOfferItem(
    id: '301',
    name: 'Travis CI',
    category: 'Development Tools',
    benefitSummary: 'Free Private builds for students',
    description: 'Continuous integration and testing platform for developers',
    claimUrl: 'https://www.travis-ci.com/education',
    location: 'Global',
    isGithubPack: true,
  ),
  StudentOfferItem(
    id: '311',
    name: 'Vaadin',
    category: 'Development Tools',
    benefitSummary: 'Free Pro subscription license',
    description: 'Java framework for building modern web and enterprise applications',
    claimUrl: 'https://vaadin.com/student-program',
    location: 'Global',
    isGithubPack: true,
  ),
  StudentOfferItem(
    id: '313',
    name: 'Visual Studio Code',
    category: 'Development Tools',
    benefitSummary: 'Free coding packs via GitHub Education',
    description: 'Code editor with packs for Java, Python, .NET and more',
    claimUrl: 'https://education.github.com/pack/',
    location: 'Global',
    isGithubPack: true,
  ),
  StudentOfferItem(
    id: '324',
    name: 'WorkingCopy',
    category: 'Development Tools',
    benefitSummary: 'Free Pro while student',
    description: 'Full-featured Git client for iPhone and iPad developers',
    claimUrl: 'https://workingcopy.app/education/',
    location: 'Global',
    isGithubPack: true,
  ),
  StudentOfferItem(
    id: '327',
    name: 'Xojo',
    category: 'Development Tools',
    benefitSummary: 'Free Pro license while student',
    description: 'Build cross-platform apps for desktop, web, and mobile easily',
    claimUrl: 'https://www.xojo.com/githubstudent/',
    location: 'Global',
    isGithubPack: true,
  ),
  StudentOfferItem(
    id: '331',
    name: 'Zed',
    category: 'Development Tools',
    benefitSummary: 'Free Zed Pro for 1 year',
    description: 'AI-powered code editor with real-time collaboration, edit predictions, and \$10/month in AI token credits',
    claimUrl: 'https://zed.dev/education',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '333',
    name: 'Zyte',
    category: 'Development Tools',
    benefitSummary: '1 Free Scrapy Cloud Unit (\$9/mo value)',
    description: 'Cloud-based web scraping and crawler management platform',
    claimUrl: 'https://www.zyte.com/scrapy-cloud-student-backpack/',
    location: 'Global',
    isGithubPack: true,
  ),
  StudentOfferItem(
    id: '687',
    name: 'AWS Builder Center',
    category: 'Learning & Education',
    benefitSummary: 'Up to \$579 in Skill Builder, credits, and exam voucher',
    description: 'Community platform for students to build cloud skills and unlock learning rewards',
    claimUrl: 'https://builder.aws.com/',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '555',
    name: 'Boot.dev',
    category: 'Learning & Education',
    benefitSummary: '3 months free full membership (worth \$177)',
    description: 'Gamified backend coding courses in Python, Go, SQL, Docker and more',
    claimUrl: 'https://www.boot.dev/try/github-education-pack',
    location: 'Global',
    isGithubPack: true,
  ),
  StudentOfferItem(
    id: '692',
    name: 'Wolfram Alpha Pro',
    category: 'Learning & Education',
    benefitSummary: 'From \$5.46/mo with 6-month student billing',
    description: 'Step-by-step math and science solver for homework and study',
    claimUrl: 'https://www.wolframalpha.com/pro/pricing/students',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '689',
    name: 'Discord Nitro',
    category: 'Media & Entertainment',
    benefitSummary: '1 month free via UNiDAYS',
    description: 'Voice and chat app for communities with HD streaming and custom emojis',
    claimUrl: 'https://www.unidays.com/partners/discord/view',
    location: 'Limited Countries',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '668',
    name: 'Netflix',
    category: 'Media & Entertainment',
    benefitSummary: 'Up to 30 days free trial (varies by country)',
    description: 'Stream award-winning TV shows, movies, anime and documentaries',
    claimUrl: 'https://www.netflix.com',
    location: 'Limited Countries',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '679',
    name: 'NFL Sunday Ticket',
    category: 'Media & Entertainment',
    benefitSummary: '\$\$119 for entire season',
    description: 'Stream all out-of-market NFL Sunday games via YouTube & YouTube TV',
    claimUrl: 'https://tv.youtube.com/learn/nflsundayticket/studentplan/',
    location: 'US',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '268',
    name: 'Spotify Premium Student',
    category: 'Media & Entertainment',
    benefitSummary: 'Up to 50% off Premium (+ free Hulu in US)',
    description: 'Stream millions of ad-free songs with offline downloads for students',
    claimUrl: 'https://www.spotify.com/student/',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '677',
    name: 'Xfer Records',
    category: 'Media & Entertainment',
    benefitSummary: '30% off all products',
    description: 'Professional VST plug-ins including Serum 2 wavetable synthesizer for music production',
    claimUrl: 'https://support.xferrecords.com/article/21-do-you-offer-discounts-to-students-educators',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '329',
    name: 'YouTube Premium',
    category: 'Media & Entertainment',
    benefitSummary: '1 month free, then up to 44% off for 4 years',
    description: 'Ad-free YouTube with background play and YouTube Music access',
    claimUrl: 'https://www.youtube.com/premium/student',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '674',
    name: 'Glasp',
    category: 'Productivity',
    benefitSummary: 'Free Student plan for 12 months + 40% off Pro yearly',
    description: 'Web, PDF and YouTube highlighter with AI summaries, chat and transcripts',
    claimUrl: 'https://glasp.co/students',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '693',
    name: 'Microsoft 365 Personal',
    category: 'Productivity',
    benefitSummary: '50% off Office apps + 1 TB storage',
    description: 'Premium productivity apps with AI, cloud storage and security',
    claimUrl: 'https://www.microsoft.com/microsoft-365/college-student-pricing',
    location: 'Limited Countries',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '312',
    name: 'Visme',
    category: 'Productivity',
    benefitSummary: '3 months free Starter (\$87 value)',
    description: 'Create presentations, infographics, visual docs, and short videos',
    claimUrl: 'https://education.github.com/pack#:~:text=About%20Visme',
    location: 'Global',
    isGithubPack: true,
  ),
  StudentOfferItem(
    id: '676',
    name: 'XMind',
    category: 'Productivity',
    benefitSummary: 'Up to 60% off all plans',
    description: 'AI-powered mind mapping & brainstorming tool with real-time collaboration',
    claimUrl: 'https://xmind.com/pricing/education',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '249',
    name: 'SciSpace',
    category: 'Science & Research',
    benefitSummary: 'Up to 40% off plans and add-on credits via Discount Codes',
    description: 'AI research assistant for reading, annotating, and summarizing papers',
    claimUrl: 'https://scispace.com/',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '675',
    name: 'Caido',
    category: 'Security & Privacy',
    benefitSummary: 'Free 1-year Education plan',
    description: 'Web security toolkit for intercepting traffic, replaying and testing requests',
    claimUrl: 'https://www.caido.io/student-plan/',
    location: 'Limited Countries',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '688',
    name: 'VPN Super',
    category: 'Security & Privacy',
    benefitSummary: '50% off all Premium plans',
    description: 'VPN for private browsing, streaming, and campus Wi-Fi on up to 10 devices',
    claimUrl: 'https://vpnsuper.com/student-discount',
    location: 'Global',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '694',
    name: 'Back Market',
    category: 'Shopping & Lifestyle',
    benefitSummary: '\$\$20 off qualifying orders of \$250+',
    description: 'Refurbished tech marketplace for phones, laptops, tablets, and more',
    claimUrl: 'https://www.backmarket.com/en-us/student-discount',
    location: 'US',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '653',
    name: 'India Post',
    category: 'Shopping & Lifestyle',
    benefitSummary: '10% off Speed Post for students',
    description: 'India\'s postal service for fast, tracked document & parcel delivery',
    claimUrl: 'https://www.fnpo.org/files/Special%20discount%20scheme%20for%20Students.pdf',
    location: 'India',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '690',
    name: 'Panda Mobile',
    category: 'Shopping & Lifestyle',
    benefitSummary: 'Plans from \$15/mo with EDU email',
    description: 'Prepaid U.S. phone plans with China data sharing for international students',
    claimUrl: 'https://pandamobile.com/student-plans',
    location: 'US',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '691',
    name: 'YC AI Stack',
    category: 'Student Memberships',
    benefitSummary: 'Over \$25K in free credits + YC devtool deals',
    description: 'Event-gated bundle of cloud, AI API and developer-tool deals',
    claimUrl: 'https://deals.ycombinator.com/students',
    location: 'Limited Universities',
    isGithubPack: false,
  ),
  StudentOfferItem(
    id: '654',
    name: 'National Express',
    category: 'Travel & Finance',
    benefitSummary: '20% off coach travel for students',
    description: 'UK-wide intercity coach network with direct routes to uni campuses',
    claimUrl: 'https://www.nationalexpress.com/en/students',
    location: 'UK',
    isGithubPack: false,
  ),
  // --- Expanded Travel & Railways (Hometown / Semester Trips) ---
  StudentOfferItem(
    id: 'mm-ir-concession',
    name: 'Indian Railways — Student Concession (Hometown & Vacation)',
    category: 'Travel & Railways',
    benefitSummary:
        'Student concession rules for travel between hometown and institute during vacations & approved trips',
    description:
        'Eligible students can apply for standard class (Second / Sleeper Class) fare concessions on home-to-college and approved academic journeys using an institute-signed concession form.',
    claimUrl: 'https://www.indianrailways.gov.in/',
    location: 'India',
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'Obtain the prescribed Indian Railways student concession form from your college/university office or station PRS counter.',
      'Get the form signed and stamped by the Principal, Head of Department, or authorized Registrar for the hometown-to-institute route.',
      'Present the signed form along with your original valid College ID Card at the railway reservation (PRS) counter while booking.',
      'Carry both your original College ID Card and concession documentation during the entire journey for ticket inspection.',
    ],
    verificationNote:
        'Concession percentages, eligible classes, age limits, and online vs. counter booking rules change periodically under Railway Board circulars. Always verify active rules on indianrailways.gov.in or at your local PRS counter before booking semester trips.',
  ),
  StudentOfferItem(
    id: 'mm-ir-uts-pass',
    name: 'IRCTC / UTS — Student Suburban Season Ticket (MST/QST)',
    category: 'Travel & Railways',
    benefitSummary:
        'Concessional Monthly/Quarterly Season Tickets for daily suburban rail commute to college',
    description:
        'Save substantially on daily local train commutes between your residence and college station using student-concessional MST/QST passes issued by Zonal Railways.',
    claimUrl: 'https://www.utsonmobile.indianrail.gov.in/',
    location: 'India',
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'Request a student season-ticket concession certificate/form stamped by your institute.',
      'Submit the form with your College ID Card and passport-size photo at the suburban station booking counter for your first pass.',
      'Keep your College ID Card ready while commuting and renew before expiry (check UTS app eligibility in your zone).',
    ],
    verificationNote:
        'Eligible zones, renewal options on UTS, and pass discounts vary by Zonal Railway (Central, Western, Southern, Eastern, etc.). Confirm current rules at your nearest station.',
  ),
  StudentOfferItem(
    id: 'mm-indigo-student',
    name: 'IndiGo — Student Fare Discount & Extra Baggage',
    category: 'Travel & Railways',
    benefitSummary:
        'Up to 6% off base fare + extra checked baggage allowance on eligible domestic flights',
    description:
        'Great for semester-break hometown flights when carrying books and luggage across Indian cities.',
    claimUrl: 'https://www.goindigo.in/add-on-services/student-discount.html',
    location: 'India',
    verificationType: StudentOfferVerification.studentId,
    howToClaimSteps: [
      'Select "Student" as the passenger type while searching on goindigo.in or the IndiGo mobile app.',
      'Enter your college/school ID number during booking if prompted.',
      'Carry your original valid College / School ID card for mandatory verification at airport check-in.',
    ],
    verificationNote:
        'Discount percentage, extra baggage kg limit, blackout dates, and change/cancellation fees can change. Verify current terms on goindigo.in before payment.',
  ),
  StudentOfferItem(
    id: 'mm-air-india-student',
    name: 'Air India — Student Concession Fare',
    category: 'Travel & Railways',
    benefitSummary:
        'Discounted base fare + additional baggage allowance on domestic & select international routes',
    description:
        'Flexible student airfares for enrolled students traveling home or abroad for university semesters.',
    claimUrl:
        'https://www.airindia.com/in/en/book/special-offers/student-concession.html',
    location: 'India',
    verificationType: StudentOfferVerification.studentId,
    howToClaimSteps: [
      'Choose "Student" under Concession Type on airindia.com or the Air India app.',
      'Complete booking with the student\'s exact name matching government ID and college ID.',
      'Show your valid original photo College ID card (and age proof if requested) at airport check-in.',
    ],
    verificationNote:
        'Check eligible age bracket, route availability, and exact baggage allowance on airindia.com prior to booking.',
  ),
  StudentOfferItem(
    id: 'mm-air-india-express-student',
    name: 'Air India Express / Akasa Air — Student Special Fares',
    category: 'Travel & Railways',
    benefitSummary:
        'Special student base fare discounts and extra baggage perks on participating domestic routes',
    description:
        'Compare low-cost carriers offering dedicated student fare buckets for intercity and hometown flights.',
    claimUrl: 'https://www.airindiaexpress.com/',
    location: 'India',
    verificationType: StudentOfferVerification.studentId,
    howToClaimSteps: [
      'Toggle the "Student" special fare option while searching flights on the airline\'s official website or app.',
      'Verify fare inclusions (checked baggage, seat, date-change fees) against standard saver fares.',
      'Carry your original College ID card to the airport counter for verification.',
    ],
    verificationNote:
        'Availability and baggage rules differ by airline, route, and season. Always confirm directly on the official airline site.',
  ),
  StudentOfferItem(
    id: 'mm-redbus-student',
    name: 'redBus / AbhiBus — Student Intercity Bus Offers',
    category: 'Travel & Railways',
    benefitSummary:
        'Seasonal student coupon codes & operator discounts on intercity buses to hometowns',
    description:
        'Useful backup for hometown and hostel trips when train seats are waitlisted during semester breaks.',
    claimUrl: 'https://www.redbus.in/offers',
    location: 'India',
    verificationType: StudentOfferVerification.studentId,
    howToClaimSteps: [
      'Browse the official Offers section on redBus or AbhiBus before paying for tickets.',
      'Check individual bus operator policies for walk-in or counter student discounts.',
      'Keep a physical or digital College ID card ready when boarding.',
    ],
    verificationNote:
        'Promo codes rotate frequently with minimum fare rules and cancellation restrictions—verify terms before checkout.',
  ),
  StudentOfferItem(
    id: 'mm-state-bus-pass',
    name: 'State Transport (MSRTC / KSRTC / TSRTC / DTC) — Student Pass',
    category: 'Travel & Railways',
    benefitSummary:
        'Subsidized monthly/semester concessional bus passes for daily college commutes',
    description:
        'State road transport corporations offer heavily subsidized passes for students traveling between home/hostel and campus.',
    claimUrl: 'https://msrtc.maharashtra.gov.in/',
    location: 'India',
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'Apply on your state transport portal (where available) or visit the nearest bus depot pass counter.',
      'Submit your College ID Card, bonafide/fee receipt, passport-size photo, and residential address proof.',
      'Collect your issued student pass and carry it alongside your College ID Card while traveling.',
    ],
    verificationNote:
        'Subsidy rates, route distances, and semester validity rules depend on your specific state transport corporation.',
  ),
  StudentOfferItem(
    id: 'mm-metro-student-pass',
    name: 'City Metro Rail — Student Smart Card & Commute Discounts',
    category: 'Travel & Railways',
    benefitSummary:
        'Discounted metro smart-card fares, off-peak savings, or student passes in supported cities',
    description:
        'Many Indian metro networks provide smart-card discounts or dedicated student pass programs for daily campus commutes.',
    claimUrl: 'https://www.delhimetrorail.com/',
    location: 'India',
    verificationType: StudentOfferVerification.studentId,
    howToClaimSteps: [
      'Visit your city metro\'s official website (Delhi, Mumbai, Pune, Bengaluru, Chennai, Hyderabad, etc.) to check active student pass rules.',
      'Apply with your valid College ID Card and bonafide certificate if a student-specific card is offered.',
      'Use contactless smart cards / QR passes for any automatic trip or off-peak discounts.',
    ],
    verificationNote:
        'Student pass availability and fare discounts vary by city metro authority—confirm current rules on your local metro portal.',
  ),
  StudentOfferItem(
    id: 'mm-isic-card',
    name: 'ISIC — International Student Identity Card',
    category: 'Travel & Railways',
    benefitSummary:
        'Globally recognized student ID for discounts on flights, hostels, trains, museums & software',
    description:
        'Accepted across 130+ countries when your domestic college ID card is not recognized abroad or online.',
    claimUrl: 'https://www.isic.org/',
    location: 'Global',
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'Apply online via the official ISIC website for your country.',
      'Upload proof of full-time enrollment (College ID card, enrollment letter, or .edu email verification).',
      'Use the digital/physical ISIC card on partner airlines, Eurail/hostels, attractions, and software stores.',
    ],
    verificationNote:
        'Card issuance typically has a small annual fee; verify current fee and active partner discounts before applying.',
  ),
  // --- Expanded Tech & Developer (.edu / GitHub Pack) ---
  StudentOfferItem(
    id: 'mm-github-pack',
    name: 'GitHub Student Developer Pack',
    category: 'Development Tools',
    benefitSummary:
        'Bundle of 70+ free developer tools, cloud credits, domains, IDEs, CI/CD & learning platforms',
    description:
        'The single highest-value student tech pack covering GitHub Copilot, DigitalOcean, Namecheap, JetBrains, Notion, and more.',
    claimUrl: 'https://education.github.com/pack',
    location: 'Global',
    isGithubPack: true,
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'Sign in to GitHub and open education.github.com/pack.',
      'Verify using your accredited .edu / .ac.in email or upload a clear photo of your valid College ID Card / enrollment letter.',
      'Once approved, redeem partner offers individually from the Student Developer Pack dashboard.',
    ],
    verificationNote:
        'Re-verification is required periodically while enrolled. Check individual partner credit expiry and renewal terms.',
  ),
  StudentOfferItem(
    id: 'mm-jetbrains-edu',
    name: 'JetBrains Educational License',
    category: 'Development Tools',
    benefitSummary:
        'Free full access to IntelliJ IDEA Ultimate, PyCharm Pro, WebStorm, CLion, GoLand & more',
    description:
        'Complete professional IDE suite free for students, instructors, and academic classrooms.',
    claimUrl: 'https://www.jetbrains.com/community/education/',
    location: 'Global',
    verificationType: StudentOfferVerification.collegeEmail,
    howToClaimSteps: [
      'Apply using your institutional email (.edu / .ac.in), GitHub Student Pack, or ISIC card.',
      'Confirm the verification email sent to your college inbox.',
      'Sign in to any JetBrains IDE with your account and renew annually while enrolled.',
    ],
    verificationNote:
        'Licensed strictly for non-commercial educational use; review JetBrains license terms before commercial projects.',
  ),
  StudentOfferItem(
    id: 'mm-azure-students',
    name: 'Microsoft Azure for Students',
    category: 'Cloud & Hosting',
    benefitSummary:
        '\$100 free cloud credits (no credit card required) + 25+ always-free cloud services',
    description:
        'Deploy student projects, databases, VMs, and AI APIs on Azure without entering a payment card.',
    claimUrl: 'https://azure.microsoft.com/en-us/free/students/',
    location: 'Global',
    verificationType: StudentOfferVerification.collegeEmail,
    howToClaimSteps: [
      'Visit azure.microsoft.com/free/students and click "Start free".',
      'Verify academic status using your accredited college/university email address (.edu / .ac.in).',
      'Monitor your credit balance and set budget alerts inside the Azure portal.',
    ],
    verificationNote:
        'Credits expire after 12 months unless renewed while eligible. Check service quotas before deploying heavy workloads.',
  ),
  StudentOfferItem(
    id: 'mm-namecheap-me',
    name: 'Namecheap (.me Student Domain + SSL)',
    category: 'Development Tools',
    benefitSummary:
        'Free 1-year .me domain registration + SSL certificate for portfolios and hackathons',
    description:
        'Launch your personal website, resume site, or college project on a custom domain at zero first-year cost.',
    claimUrl: 'https://nc.me/',
    location: 'Global',
    isGithubPack: true,
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'Verify your student status through GitHub Student Developer Pack or your .edu email at nc.me.',
      'Search and claim an available .me domain along with the included SSL certificate.',
      'Turn off auto-renew if you do not want to pay regular renewal pricing after year 1.',
    ],
    verificationNote:
        'Free tier covers the first year only—verify renewal pricing before attaching a payment method.',
  ),
  // --- Expanded Productivity & Learning ---
  StudentOfferItem(
    id: 'mm-notion-edu',
    name: 'Notion Education Plus Plan',
    category: 'Productivity',
    benefitSummary:
        'Free Notion Plus plan features for students (unlimited blocks, uploads & 30-day history)',
    description:
        'Organize lecture notes, exam schedules, lab reports, and project trackers in one workspace.',
    claimUrl: 'https://www.notion.so/product/notion-for-education',
    location: 'Global',
    verificationType: StudentOfferVerification.collegeEmail,
    howToClaimSteps: [
      'Sign up or change your Notion account email to your accredited .edu / .ac.in email.',
      'Open Settings & Members → Plans and select "Get free education plan".',
      'Verify the confirmation email sent to your institutional inbox.',
    ],
    verificationNote:
        'Applies to individual student accounts at accredited colleges; team/multi-member workspaces may have separate pricing.',
  ),
  StudentOfferItem(
    id: 'mm-canva-edu',
    name: 'Canva for Education / Campus',
    category: 'Design & Creative',
    benefitSummary:
        'Free premium templates, graphics, and collaborative design tools for eligible students',
    description:
        'Build presentations, posters, resumes, and society event creatives at no cost if your institute participates.',
    claimUrl: 'https://www.canva.com/education/',
    location: 'Global',
    verificationType: StudentOfferVerification.collegeEmail,
    howToClaimSteps: [
      'Check eligibility with your school/college email address on Canva for Education.',
      'For university students, confirm whether your institute offers a Canva for Campus license or join via a classroom invite.',
      'Log in with your institutional email to unlock shared templates and brand kits.',
    ],
    verificationNote:
        'Higher-education access depends on whether your college has an active Canva for Campus agreement.',
  ),
  StudentOfferItem(
    id: 'mm-autodesk-edu',
    name: 'Autodesk Education Plan (AutoCAD, Fusion, Revit)',
    category: 'Design & Creative',
    benefitSummary:
        'Free 1-year renewable educational license to AutoCAD, Fusion, Revit, Maya & 3ds Max',
    description:
        'Essential CAD, 3D modeling, and architecture software for engineering and design students.',
    claimUrl: 'https://www.autodesk.com/education/edu-software/overview',
    location: 'Global',
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'Create an Autodesk account and click "Get Started" on the Education portal.',
      'Verify student enrollment via SheerID using your college email, College ID Card, or enrollment letter.',
      'Renew eligibility annually while enrolled to keep access active.',
    ],
    verificationNote:
        'Educational licenses are strictly for learning/non-commercial projects; re-verify each academic year.',
  ),
  StudentOfferItem(
    id: 'mm-overleaf-academic',
    name: 'Overleaf & Academic Research Libraries (IEEE/ACM/JSTOR)',
    category: 'Science & Research',
    benefitSummary:
        'Campus SSO access to collaborative LaTeX tools and peer-reviewed research journals',
    description:
        'Use your .edu / .ac.in email or campus Wi-Fi to access paywalled papers, thesis templates, and reference managers.',
    claimUrl: 'https://www.overleaf.com/edu',
    location: 'Global',
    verificationType: StudentOfferVerification.collegeEmail,
    howToClaimSteps: [
      'Link your institutional (.edu / .ac.in) email in Overleaf settings to check for a campus-wide Pro license.',
      'Check your university library portal for institutional SSO access to IEEE Xplore, ACM, Springer, or JSTOR.',
      'Use official VPN/remote access provided by your library when researching off-campus.',
    ],
    verificationNote:
        'Included journals and LaTeX add-ons depend on your institution\'s active library subscriptions.',
  ),
  // --- Expanded Lifestyle & Shopping (College ID Card & Student Portals) ---
  StudentOfferItem(
    id: 'mm-apple-edu',
    name: 'Apple Education Store',
    category: 'Shopping & Lifestyle',
    benefitSummary:
        'Education pricing discounts on Mac, iPad & accessories (plus seasonal Back-to-School perks)',
    description:
        'Lower student pricing online via UNiDAYS or in-store with a valid College ID card.',
    claimUrl: 'https://www.apple.com/in-edu/store',
    location: 'Global',
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'Visit the Apple Education Store online and verify via UNiDAYS using your college email or ID upload.',
      'Or visit an Apple Store / authorized reseller carrying your valid College ID Card + government photo ID.',
      'Compare the education price against seasonal bank/card cashback offers before checking out.',
    ],
    verificationNote:
        'Annual purchase quantity limits apply. Check current eligible models and return terms on apple.com.',
  ),
  StudentOfferItem(
    id: 'mm-samsung-student',
    name: 'Samsung Student Advantage Program',
    category: 'Shopping & Lifestyle',
    benefitSummary:
        'Up to 10–30% student discounts on Galaxy laptops, tablets, phones & monitors',
    description:
        'Direct OEM discounts and occasional accessory bundles for verified Indian college students.',
    claimUrl: 'https://www.samsung.com/in/microsite/student-advantage/',
    location: 'India',
    verificationType: StudentOfferVerification.collegeEmail,
    howToClaimSteps: [
      'Open the Samsung Student Advantage portal and sign in using your .edu / .ac.in email address.',
      'Complete OTP verification sent to your college inbox (or upload alternate student proof if supported).',
      'Review exchange bonus, warranty, and card offers before completing checkout.',
    ],
    verificationNote:
        'Discount rates and stock vary by model and promotion window; verify terms directly on samsung.com/in.',
  ),
  StudentOfferItem(
    id: 'mm-laptop-student-stores',
    name: 'Dell / Lenovo / HP Student Stores',
    category: 'Shopping & Lifestyle',
    benefitSummary:
        'Student-only laptop discounts, warranty bundles & cashback offers on campus hardware',
    description:
        'Official OEM education stores often bundle discounted accidental-damage protection and bags.',
    claimUrl: 'https://www.dell.com/en-in/lp/students',
    location: 'India',
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'Visit the official student store page for Dell, Lenovo, or HP India.',
      'Register with your college email or verify via SheerID / UNiDAYS with your College ID Card.',
      'Check whether bank card/UPI cashback stacks with student coupon codes.',
    ],
    verificationNote:
        'Compare final effective price (including warranty and bank offers) before placing an order.',
  ),
  StudentOfferItem(
    id: 'mm-unidays-beans',
    name: 'UNiDAYS & Student Beans (Apparel, Tech & Lifestyle)',
    category: 'Shopping & Lifestyle',
    benefitSummary:
        'Verified student coupon portal for fashion, footwear, electronics, bookstores & more',
    description:
        'Single verification unlocks rotating discount codes across brands like Nike, Adidas, H&M, Levi\'s, and electronics stores.',
    claimUrl: 'https://www.myunidays.com/',
    location: 'Global',
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'Create a free account on UNiDAYS or Student Beans.',
      'Verify once with your .edu / .ac.in email or upload a clear photo of your College ID Card.',
      'Copy active online coupon codes or show your digital student ID at participating stores.',
    ],
    verificationNote:
        'Partner brands, minimum order values, and discount percentages rotate regularly—verify terms per offer.',
  ),
  StudentOfferItem(
    id: 'mm-bookstores-museums',
    name: 'Museums, Monuments & Campus Bookstores (ID Card Perks)',
    category: 'Shopping & Lifestyle',
    benefitSummary:
        'Concessional entry tickets at government museums/monuments & discounts at select bookstores',
    description:
        'Offline student savings available directly at ticket counters and independent bookstores with a valid College ID.',
    claimUrl: 'https://asi.nic.in/',
    location: 'India',
    verificationType: StudentOfferVerification.studentId,
    howToClaimSteps: [
      'Carry your original physical College ID Card showing the current valid academic year.',
      'Ask explicitly for student or concession pricing at the ticket or billing counter before paying.',
      'Keep your ID handy during entry or verification checks.',
    ],
    verificationNote:
        'Concessions depend on venue, state policy, and ID validity—always confirm at the counter before purchasing.',
  ),
  StudentOfferItem(
    id: 'mm-amazon-student',
    name: 'Amazon Prime Student / Youth Offer',
    category: 'Shopping & Lifestyle',
    benefitSummary:
        'Discounted Prime membership (or Youth Offer cashback in India) with fast delivery & Prime Video',
    description:
        'Useful for hostel essentials, textbooks, electronics delivery, and entertainment.',
    claimUrl: 'https://www.amazon.in/prime',
    location: 'Global',
    verificationType: StudentOfferVerification.collegeEmail,
    howToClaimSteps: [
      'Open Amazon Prime and look for the Student (global) or Youth Offer (India, ages 18–24) banner.',
      'Verify student email (.edu) or age/ID proof as required for your region.',
      'Check renewal pricing and set a reminder before the discounted term ends.',
    ],
    verificationNote:
        'Eligibility differs by country—in India, Amazon typically offers Youth Offer cashback instead of a .edu trial.',
  ),
  // --- Expanded Food & Entertainment ---
  StudentOfferItem(
    id: 'mm-spotify-student',
    name: 'Spotify Premium Student',
    category: 'Food & Entertainment',
    benefitSummary:
        '~50% off Spotify Premium individual plan for verified higher-education students',
    description:
        'Ad-free music, offline downloads, and unlimited skips at a student-friendly monthly price.',
    claimUrl: 'https://www.spotify.com/in-en/student/',
    location: 'Global',
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'Select the Premium Student plan on spotify.com/student.',
      'Verify your enrollment through SheerID using your college email or by uploading your College ID Card.',
      'Re-verify every 12 months (typically up to 4 years total).',
    ],
    verificationNote:
        'Confirm your college appears on SheerID and set a reminder before auto-renewal if you graduate.',
  ),
  StudentOfferItem(
    id: 'mm-youtube-student',
    name: 'YouTube Premium Student',
    category: 'Food & Entertainment',
    benefitSummary:
        'Discounted ad-free YouTube + YouTube Music Premium for eligible college students',
    description:
        'Watch lectures and tutorials ad-free with background play and offline video downloads.',
    claimUrl: 'https://www.youtube.com/premium/student',
    location: 'Global',
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'Open youtube.com/premium/student while signed in to your Google account.',
      'Complete SheerID verification using your institutional email or College ID Card upload.',
      'Complete annual re-verification to retain the student rate.',
    ],
    verificationNote:
        'Availability depends on eligible institutions listed in SheerID and your country\'s current pricing.',
  ),
  StudentOfferItem(
    id: 'mm-apple-music-student',
    name: 'Apple Music Student Plan',
    category: 'Food & Entertainment',
    benefitSummary:
        'Discounted monthly student subscription (select regions bundle limited-time Apple TV+)',
    description:
        'High-audio-quality music streaming with student pricing verified via UNiDAYS.',
    claimUrl: 'https://www.apple.com/in/apple-music/',
    location: 'Global',
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'Choose the Student plan inside the Apple Music app or on apple.com.',
      'Verify your enrollment status via UNiDAYS with your college email or ID card.',
      'Confirm your monthly renewal rate before subscribing.',
    ],
    verificationNote:
        'Bundle inclusions (like Apple TV+) vary by region and promotion period—verify current terms before checkout.',
  ),
  StudentOfferItem(
    id: 'mm-campus-food-movies',
    name: 'Campus Cafes, Food Outlets & Movie Theatres',
    category: 'Food & Entertainment',
    benefitSummary:
        'Walk-in student combos, weekday cafe discounts & reduced movie/event tickets with ID card',
    description:
        'Local cafes near colleges, food courts, and multiplex chains frequently run weekday or student-night offers.',
    claimUrl: 'https://in.bookmyshow.com/offers',
    location: 'India',
    verificationType: StudentOfferVerification.studentId,
    howToClaimSteps: [
      'Carry your original valid College ID Card when visiting cafes, restaurants, or cinema box offices.',
      'Ask at the counter before ordering whether weekday student combos or ID-card discounts apply.',
      'Check BookMyShow / District offers before booking movie tickets online.',
    ],
    verificationNote:
        'Discounts are strictly outlet- and location-specific—verify availability and minimum bill rules before ordering.',
  ),
  StudentOfferItem(
    id: 'mm-hackathons-events',
    name: 'Campus Events, Hackathons & Tech Conferences',
    category: 'Food & Entertainment',
    benefitSummary:
        'Free/discounted student passes, travel grants & meals at hackathons, meetups & fests',
    description:
        'Attend technical conferences, college fests, and hackathons at heavily reduced student ticket tiers.',
    claimUrl: 'https://devfolio.co/hackathons',
    location: 'Global',
    verificationType: StudentOfferVerification.studentId,
    howToClaimSteps: [
      'Register using your college email address and select the Student ticket tier when available.',
      'Bring your original College ID Card to event check-in for badge pickup.',
      'Apply early if the hackathon or conference offers student travel reimbursements.',
    ],
    verificationNote:
        'Check eligibility, refund policies, and travel-grant deadlines on each event\'s official registration page.',
  ),
  // --- Verified 2026–2027 Official Student Offers ---
  StudentOfferItem(
    id: 'mm-m365-edu-2027',
    name: 'Microsoft 365 Education (Office + OneDrive)',
    category: 'Productivity',
    benefitSummary:
        'Free Word, Excel, PowerPoint, OneNote & 1 TB OneDrive for eligible colleges (or ~50% off Personal)',
    description:
        'Full Microsoft productivity suite for academic coursework, spreadsheets, presentations, and cloud backup.',
    claimUrl: 'https://www.microsoft.com/en-in/education/products/office',
    location: 'India',
    verificationType: StudentOfferVerification.collegeEmail,
    howToClaimSteps: [
      'Visit the official Microsoft 365 Education page linked below.',
      'Enter your valid school or college email address (.edu / .ac.in) and click "Get started".',
      'If your institution has a license, download desktop apps immediately; otherwise check student Personal pricing.',
    ],
    verificationNote:
        'Desktop app access depends on your institution\'s Microsoft license tier. Verified January 2027.',
  ),
  StudentOfferItem(
    id: 'mm-adobe-cc-india-2027',
    name: 'Adobe Creative Cloud All Apps (Student India)',
    category: 'Design & Creative',
    benefitSummary:
        'Heavily discounted Photoshop, Illustrator, Premiere Pro, After Effects & 100 GB cloud storage',
    description:
        'Industry-standard creative suite offered at special first-year student pricing in India (check current ₹/month rate at checkout).',
    claimUrl: 'https://www.adobe.com/in/creativecloud/buy/students.html',
    location: 'India',
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'Open Adobe India\'s official Students & Teachers pricing page.',
      'Select Creative Cloud All Apps and enter your college name, institutional email, or upload proof of enrollment.',
      'Review the first-year promotional rate and renewal price before completing payment.',
    ],
    verificationNote:
        'Renewal pricing increases after year 1 — set a calendar/autopay reminder before renewal. Verified January 2027.',
  ),
  StudentOfferItem(
    id: 'mm-figma-edu-2027',
    name: 'Figma for Education (Free Professional Plan)',
    category: 'Design & Creative',
    benefitSummary:
        'Free Figma Professional team workspace, FigJam whiteboards & Dev Mode for verified students',
    description:
        'Design UI/UX prototypes, wireframes, and collaborative class projects with unlimited files and team libraries.',
    claimUrl: 'https://www.figma.com/education/',
    location: 'Global',
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'Sign in to Figma with your school email or apply at figma.com/education.',
      'Select "Verify your account" and choose Student status with your institution details.',
      'Once approved, upgrade your class/project team to the free Education Professional tier.',
    ],
    verificationNote:
        'Requires annual student status re-verification to maintain free Professional access. Verified January 2027.',
  ),
  StudentOfferItem(
    id: 'mm-digitalocean-student-2027',
    name: 'DigitalOcean Student Cloud Credits',
    category: 'Cloud & Hosting',
    benefitSummary:
        'Free cloud hosting credits (typically \$200 for 1 year via GitHub Student Developer Pack)',
    description:
        'Deploy student APIs, Docker containers, PostgreSQL databases, and side projects on DigitalOcean droplets.',
    claimUrl: 'https://www.digitalocean.com/github-students',
    location: 'Global',
    isGithubPack: true,
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'First verify your enrollment in the GitHub Student Developer Pack (education.github.com/pack).',
      'Open the DigitalOcean student page and sign in with GitHub to redeem your promo credit.',
      'Set a billing alert so your project never incurs unexpected charges after credits expire.',
    ],
    verificationNote:
        'Credits apply to new accounts only and expire after 12 months. Verified January 2027.',
  ),
  StudentOfferItem(
    id: 'mm-gemini-student-hub-2027',
    name: 'Google Gemini Student Hub & AI Plus Offer',
    category: 'AI & Machine Learning',
    benefitSummary:
        'Student AI hub with study guides, quiz tools & promotional Google AI Plus + cloud storage offers',
    description:
        'Official Google student portal bundling Gemini study tools and eligible promotional Google One storage benefits.',
    claimUrl: 'https://gemini.google/students/',
    location: 'Global',
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'Visit gemini.google/students while signed into your personal Google account.',
      'Check if your country and university are eligible for the current promotional AI Plus/Pro trial.',
      'Complete SheerID verification using your institutional email or College ID Card, and track the renewal date.',
    ],
    verificationNote:
        'Promotional duration and storage quotas vary by country (e.g. India vs US). Always verify checkout renewal terms. Verified January 2027.',
  ),
  StudentOfferItem(
    id: 'mm-apple-edu-india-2027',
    name: 'Apple Education Pricing India (UNiDAYS)',
    category: 'Shopping & Lifestyle',
    benefitSummary:
        'Year-round student discounts on MacBook, iPad & AppleCare+ plus seasonal Back-to-School perks',
    description:
        'Official discounted hardware store for university students, newly accepted students, and educators across India.',
    claimUrl: 'https://www.apple.com/in-edu/store',
    location: 'India',
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'Open the official Apple Store for Education India (apple.com/in-edu/store).',
      'Verify your university enrollment digitally using UNiDAYS or institutional credentials.',
      'Compare year-round education pricing and seasonal accessories bundles before checkout.',
    ],
    verificationNote:
        'Valid for current and newly accepted higher-education students; purchase quantity limits apply per year. Verified January 2027.',
  ),
  StudentOfferItem(
    id: 'mm-indian-railways-student-2027',
    name: 'Indian Railways Student Concession Rules (Official)',
    category: 'Travel & Railways',
    benefitSummary:
        'Official guidance on active institutional/exam-specific rail concessions & seasonal passes',
    description:
        'Check which student concession categories remain active (e.g., eligible hometown vacation passes or SC/ST/exam categories) directly through official channels.',
    claimUrl: 'https://www.irctc.co.in/',
    location: 'India',
    verificationType: StudentOfferVerification.studentId,
    howToClaimSteps: [
      'Confirm eligibility through your school/college principal\'s office for the official railway concession form.',
      'Submit the stamped institutional form and valid Student ID to the nearest railway reservation counter.',
      'Verify current concession circulars before planning travel, as general post-pandemic concessions remain restricted.',
    ],
    verificationNote:
        'General public student rail concessions remain largely restricted; only select notified categories qualify. Verified January 2027.',
  ),
  StudentOfferItem(
    id: 'mm-postman-student-2027',
    name: 'Postman Student Expert & API Credits',
    category: 'Development Tools',
    benefitSummary:
        'Free Postman Student Expert certification, learning labs & team workspace collaboration perks',
    description:
        'Hands-on API testing, documentation, and Postman certification badge recognized in developer internships.',
    claimUrl: 'https://www.postman.com/student-program/',
    location: 'Global',
    verificationType: StudentOfferVerification.collegeEmail,
    howToClaimSteps: [
      'Open postman.com/student-program and enroll in the Postman Student Expert training track.',
      'Complete the interactive API collection exercises using your student account.',
      'Claim your verified digital badge and share it on GitHub / LinkedIn.',
    ],
    verificationNote:
        'Free self-paced certification program; verify current classroom/team workspace tiers on Postman\'s site. Verified January 2027.',
  ),
  StudentOfferItem(
    id: 'mm-github-copilot-student-2027',
    name: 'GitHub Copilot Student (Free Pro Access)',
    category: 'AI & Machine Learning',
    benefitSummary:
        'Free GitHub Copilot AI coding assistant in VS Code, JetBrains & Neovim for verified students',
    description:
        'Includes code completions, chat, and workspace assistance included automatically with the GitHub Student Developer Pack.',
    claimUrl: 'https://github.com/features/copilot',
    location: 'Global',
    isGithubPack: true,
    verificationType: StudentOfferVerification.both,
    howToClaimSteps: [
      'Ensure your GitHub Education / Student Developer Pack application is approved.',
      'Go to GitHub Settings → Copilot and activate your complimentary student subscription.',
      'Install the GitHub Copilot extension in VS Code or JetBrains and sign in with GitHub.',
    ],
    verificationNote:
        'Requires active GitHub Education verification; renews annually while you remain enrolled. Verified January 2027.',
  ),
];

List<String> get kStudentOfferCategories {
  final seen = <String>{};
  final out = <String>[];
  for (final item in kStudentOffers) {
    if (seen.add(item.category)) out.add(item.category);
  }
  out.sort();
  return out;
}
