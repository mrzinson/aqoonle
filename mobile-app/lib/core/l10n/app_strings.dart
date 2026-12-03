class AppStrings {
  final String language;

  const AppStrings(this.language);

  bool get isSo => language == 'so';

  // Chat & Navigation
  String get aiTitle => 'Aqoonle AI';
  String get allSubjects => isSo ? 'Dhammaan' : 'All Subjects';
  String get gradeWord => isSo ? 'Fasal' : 'Grade';
  String get newChat => isSo ? 'Wadahadal Cusub' : 'New Chat';
  String get searchChats => isSo ? 'Raadi Wadahadal' : 'Search Chats';
  String get searchChatsPlaceholder =>
      isSo ? 'Ka raadi wadahadallada...' : 'Search conversations...';
  String get explore => isSo ? 'Sahami' : 'Explore';
  String get recentChats => isSo ? 'WADAHADALLADII HORE' : 'RECENT CHATS';
  String get library => isSo ? 'Maktabadda Buugaagta' : 'Textbook Library';
  String get exams => isSo ? 'Imtixaanaadkii Hore' : 'Past Exams';
  String get settings => isSo ? 'Habaynta' : 'Settings';
  String get profile => isSo ? 'Profile-ka' : 'Profile';

  // Chat Welcome & Input
  String get welcomePrefix => isSo ? 'Ku soo dhowaw' : 'Welcome back';
  String get messagePlaceholder =>
      isSo ? 'Fariin u qor Aqoonle AI...' : 'Message Aqoonle AI...';

  // Overflow Menu
  String get usageToday => isSo ? 'Isticmaalka Maanta' : 'Daily Usage';
  String get questionsToday => isSo ? 'su\'aalood' : 'questions';
  String get usedLabel => isSo ? 'La adeegsaday' : 'Used';
  String get leftLabel => isSo ? 'hadhay' : 'left';
  String get darkMode => isSo ? 'Muuqaalka Habeenkii' : 'Dark Mode';
  String get lightMode => isSo ? 'Muuqaalka Maalintii' : 'Light Mode';
  String get appLanguage => isSo ? 'Luuqadda App-ka' : 'App Language';
  String get aiPreferences => isSo ? 'Habaynta AI-ga' : 'Study Preferences';
  String get clearChat => isSo ? 'Nadiifi Wadahadalka' : 'Clear Chat';

  // Toggle Sheet
  String get preferences => isSo ? 'Habaynta' : 'Preferences';
  String get textbooksOnly => isSo ? 'Buugaagta oo Qura' : 'Textbooks Only';
  String get curriculum => isSo ? 'Manhajka' : 'Curriculum';
  String get subject => isSo ? 'Maaddada' : 'Subject';

  // Feedback Sheet
  String get whatWentWrong => isSo ? 'Maxaa qaldamay?' : 'What went wrong?';
  String get feedbackHint =>
      isSo ? 'Faahfaahin dheeraad ah qor...' : 'Add optional details...';
  String get sendFeedback => isSo ? 'Dir Feedback' : 'Submit Feedback';
}
