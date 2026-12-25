class AppConstants {
  static const List<String> videoTopics = [
    'Student Help',
    'Tech Tips',
    'Data Analytics',
    'Business',
    'Funny',
    'Motivational',
  ];

  static const List<String> videoTypes = [
    'Faceless',
    'Animated',
    'Screen Recording',
    'Text Only',
  ];

  static const List<String> voiceTypes = [
    'AI Voice',
    'My Clone Voice',
    'Voiceover',
    'Voiceless / Music Only',
  ];

  static const List<String> videoLengths = ['15 sec', '30 sec', '60 sec'];
  static const List<String> languages = ['Roman Urdu', 'Urdu', 'English'];

  static const Map<String, String> defaultSchedule = {
    'research': '16:00',
    'approval': '19:30',
    'discussion': '22:00',
    'post_from': '00:00',
    'post_to': '02:00',
    'timezone': 'Asia/Karachi',
  };

  static const List<Map<String, String>> keyDefinitions = [
    {'id': 'gemini', 'label': 'Gemini API Key (Free)', 'hint': 'AIza... from aistudio.google.com'},
    {'id': 'pexels', 'label': 'Pexels API Key (Free Videos)', 'hint': 'For faceless stock video clips'},
    {'id': 'instagram', 'label': 'Instagram Access Token', 'hint': 'Meta Graph API token'},
    {'id': 'facebook', 'label': 'Facebook Page Token', 'hint': 'Page access token'},
    {'id': 'tiktok', 'label': 'TikTok Access Token', 'hint': 'Content Posting API (draft/private)'},
    {'id': 'linkedin', 'label': 'LinkedIn Access Token', 'hint': 'Share on LinkedIn OAuth token'},
    {'id': 'github', 'label': 'GitHub Token', 'hint': 'Fine-grained token for Actions'},
    {'id': 'telegram', 'label': 'Telegram Bot Token', 'hint': 'From @BotFather'},
    {'id': 'telegram_chat_id', 'label': 'Telegram Chat ID', 'hint': 'Numeric chat ID for instant alerts'},
  ];

  static const List<Map<String, String>> guideSteps = [
    {
      'title': '1. Gemini API Key (FREE)',
      'desc': 'Google AI Studio open karein, sign in karein, "Get API Key" click karke key copy karein aur My Keys me paste karein.',
      'link': 'https://aistudio.google.com/apikey',
    },
    {
      'title': '2. Supabase Free Database',
      'desc': 'New project banayein, SQL Editor me database/schema.sql run karein, phir Settings > API se URL aur anon key copy karein.',
      'link': 'https://supabase.com/dashboard',
    },
    {
      'title': '3. Pexels Free Stock Videos',
      'desc': 'Account banayein aur free API key lein taake faceless reels me HD vertical stock clips automatic lagein.',
      'link': 'https://www.pexels.com/api/',
    },
    {
      'title': '4. Instagram & Facebook Token',
      'desc': 'Instagram ko Business/Creator account bana kar FB Page se link karein. Meta Developers me app bana kar token generate karein.',
      'link': 'https://developers.facebook.com',
    },
    {
      'title': '5. TikTok Developer Token',
      'desc': 'App banayein aur Content Posting access apply karein. Unreviewed app se videos private/draft mode me post hoti hain.',
      'link': 'https://developers.tiktok.com',
    },
    {
      'title': '6. LinkedIn Token',
      'desc': 'Developer app banayein, "Share on LinkedIn" enable karein aur OAuth access token copy karein.',
      'link': 'https://www.linkedin.com/developers',
    },
    {
      'title': '7. GitHub Token (Free Actions)',
      'desc': 'Settings > Tokens > Fine-grained token generate karein taake scheduler aur free video rendering Actions run ho sakein.',
      'link': 'https://github.com/settings/tokens',
    },
    {
      'title': '8. Telegram Bot + Chat ID (Instant Alerts)',
      'desc': '@BotFather ko /newbot bhejein, token copy karein. Apne bot ko "hi" bhej kar getUpdates URL se chat_id lein.',
      'link': 'https://t.me/BotFather',
    },
  ];
}
