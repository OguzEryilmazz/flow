class AppStrings {
  static bool _isTurkish = true;

  static void setLanguage(String langCode) {
    _isTurkish = langCode == 'tr';
  }

  static bool get isTurkish => _isTurkish;
  static String get currentLang => _isTurkish ? 'tr' : 'en';

  // Onboarding
  static String get welcomeTitle =>
      _isTurkish ? 'Gezegenin seni bekliyor' : 'Your planet is waiting';
  static String get welcomeSubtitle => _isTurkish
      ? 'Her yudum, gezegeninizi biraz daha canlandırır.'
      : 'Every sip brings your planet more to life.';
  static String get yourName => _isTurkish ? 'Adın ne?' : 'What\'s your name?';
  static String get continueBtn => _isTurkish ? 'Devam Et' : 'Continue';
  static String get createPlanet =>
      _isTurkish ? 'Gezegenimi Oluştur 🌍' : 'Create My Planet 🌍';
  static String get dailyGoalTitle =>
      _isTurkish ? 'Günlük hedefin' : 'Your daily goal';
  static String get remindersTitle =>
      _isTurkish ? 'Seni hatırlatalım' : 'Let us remind you';
  static String get remindersSubtitle => _isTurkish
      ? 'Gezegenin kurumadan önce haber verelim.'
      : 'We\'ll notify you before your planet dries up.';

  // Zaman
  static String get morning => _isTurkish ? '☀️ Sabah' : '☀️ Morning';
  static String get noon => _isTurkish ? '🌤️ Öğlen' : '🌤️ Noon';
  static String get evening => _isTurkish ? '🌙 Akşam' : '🌙 Evening';

  // Home
  static String get todayGoal =>
      _isTurkish ? 'Bugünkü hedef' : 'Today\'s goal';
  static String get drinkWater => _isTurkish ? 'Su İç' : 'Drink';
  static String get remaining => _isTurkish ? 'kaldı' : 'remaining';
  static String get completed => _isTurkish ? 'Tamamlandı!' : 'Completed!';
  static String get streakDays => _isTurkish ? 'günlük seri' : 'day streak';
  static String get hello => _isTurkish ? 'Merhaba' : 'Hello';

  // Gezegen durumları
  static String planetStatus(double progress) {
    if (_isTurkish) {
      if (progress < 0.25) return '🏜️ Gezegenin susuz...';
      if (progress < 0.50) return '🌱 Yeşillenmeye başlıyor!';
      if (progress < 0.75) return '🌊 Nehirler akıyor!';
      return '🌍 Gezegen tamamen canlı!';
    } else {
      if (progress < 0.25) return '🏜️ Your planet is dry...';
      if (progress < 0.50) return '🌱 Starting to grow!';
      if (progress < 0.75) return '🌊 Rivers flowing!';
      return '🌍 Planet fully alive!';
    }
  }

  // Water sheet
  static String get howMuch =>
      _isTurkish ? 'Ne kadar içtin?' : 'How much did you drink?';
  static String get customAmount =>
      _isTurkish ? 'Özel miktar' : 'Custom amount';
  static String get confirm => _isTurkish ? 'Kaydet' : 'Save';
  static String get cancel => _isTurkish ? 'İptal' : 'Cancel';

  // Aqua
  static String get aquaName => 'Aqua';
  static String get aquaChat =>
      _isTurkish ? 'Aqua ile konuş' : 'Chat with Aqua';
  static String get aquaCoach =>
      _isTurkish ? 'Su Koçun 🌊' : 'Your Water Coach 🌊';

  // Settings
  static String get settings => _isTurkish ? 'Ayarlar' : 'Settings';
  static String get language => _isTurkish ? 'Dil' : 'Language';
  static String get turkish => 'Türkçe';
  static String get english => 'English';
  static String get darkMode => _isTurkish ? 'Karanlık Mod' : 'Dark Mode';
  static String get goalLabel => _isTurkish ? 'Hedef' : 'Goal';
  static String get savedMsg => _isTurkish ? 'Kaydedildi ✓' : 'Saved ✓';
  static String get appearanceSection =>
      _isTurkish ? '🎨 Görünüm' : '🎨 Appearance';
  static String get languageSection =>
      _isTurkish ? '🌐 Dil' : '🌐 Language';
  static String get goalSection =>
      _isTurkish ? '💧 Günlük Hedef' : '💧 Daily Goal';
  static String get remindersSection =>
      _isTurkish ? '🔔 Hatırlatıcılar' : '🔔 Reminders';

  // History — YENİ
  static String get history => _isTurkish ? 'Geçmiş' : 'History';
  static String get last7Days => _isTurkish ? 'Son 7 Gün' : 'Last 7 Days';
  static String get streak => _isTurkish ? 'Seri' : 'Streak';
  static String get days => _isTurkish ? 'gün' : 'days';
  static String get today => _isTurkish ? 'Bugün' : 'Today';
  static String get goal => _isTurkish ? 'Hedef' : 'Goal';

  // Genel
  static String get errorGeneral => _isTurkish
      ? 'Bir hata oluştu, tekrar dene.'
      : 'Something went wrong, try again.';

  // AquaScreen strings
  static String get aquaSubtitle =>
      _isTurkish ? 'Su Koçun 🌊' : 'Your Water Coach 🌊';
  static String get aquaHint =>
      _isTurkish ? 'Aqua\'ya bir şey sor...' : 'Ask Aqua something...';
  static String get aquaLimitReached =>
      _isTurkish ? 'Günlük mesaj hakkın doldu. Yarın görüşürüz!' : 'Daily message limit reached. See you tomorrow!';
  static String get aquaTomorrow =>
      _isTurkish ? 'Yarın görüşürüz! 🌊' : 'See you tomorrow! 🌊';
  static String aquaRemainingHint(int r) =>
      _isTurkish ? 'Aqua\'ya bir şey sor... ($r hak)' : 'Ask Aqua something... ($r left)';
  static String aquaRemainingWarn(int r) =>
      _isTurkish ? '💧 $r mesaj hakkın kaldı' : '💧 $r messages remaining';

// WaterBottomSheet strings
  static String get customAmountHint =>
      _isTurkish ? 'örn. 400' : 'e.g. 400';
  static String get invalidAmount =>
      _isTurkish ? 'Geçerli bir miktar gir (1-2000 ml)' : 'Enter a valid amount (1-2000 ml)';

  // Profile
  static String get profile => _isTurkish ? 'Profil' : 'Profile';
  static String get dailyGoal => _isTurkish ? 'Günlük Hedef' : 'Daily Goal';
  static String get friends => _isTurkish ? 'Arkadaşlar' : 'Friends';
  static String get friendsSubtitle => _isTurkish
      ? 'Arkadaş ekle, ilerlemeni paylaş'
      : 'Add friends, share your progress';
  static String get signOut => _isTurkish ? 'Çıkış Yap' : 'Sign Out';
  static String get signOutConfirmTitle =>
      _isTurkish ? 'Çıkış yap' : 'Sign out';
  static String get signOutConfirmBody => _isTurkish
      ? 'Hesabından çıkmak istiyor musun?'
      : 'Do you want to sign out?';
  static String get codeCopied =>
      _isTurkish ? 'Kod kopyalandı!' : 'Code copied!';

// Friends
  static String get friendsTitle =>
      _isTurkish ? 'Arkadaşlar' : 'Friends';
  static String get myFriends =>
      _isTurkish ? 'Arkadaşlarım' : 'My Friends';
  static String get requests =>
      _isTurkish ? 'İstekler' : 'Requests';
  static String get searchCode =>
      _isTurkish ? 'FLOW-XXXX kodu gir' : 'Enter FLOW-XXXX code';
  static String get userNotFound =>
      _isTurkish ? 'Kullanıcı bulunamadı' : 'User not found';
  static String get requestSent =>
      _isTurkish ? 'Arkadaşlık isteği gönderildi!' : 'Friend request sent!';
  static String get noFriends => _isTurkish
      ? 'Henüz arkadaşın yok'
      : 'You have no friends yet';
  static String get shareCode =>
      _isTurkish ? 'FLOW kodunu paylaş!' : 'Share your FLOW code!';
  static String get noPendingRequests =>
      _isTurkish ? 'Bekleyen istek yok' : 'No pending requests';
  static String get addFriend => _isTurkish ? 'Ekle' : 'Add';
  static String get errorOccurred =>
      _isTurkish ? 'Bir hata oluştu' : 'An error occurred';

  // Friends - dialog & hardcoded strings
  static String get removeFriendTitle =>
      _isTurkish ? 'Arkadaşı Çıkar' : 'Remove Friend';
  static String removeFriendBody(String name) => _isTurkish
      ? '$name kişisini arkadaş listenizden çıkarmak istiyor musunuz?'
      : 'Do you want to remove $name from your friends list?';
  static String get cancel2 => _isTurkish ? 'Vazgeç' : 'Cancel';
  static String get remove => _isTurkish ? 'Çıkar' : 'Remove';
  static String get searchByCode =>
      _isTurkish ? 'Profil koduyla ara' : 'Search by profile code';

  // Permissions page
  static String get permissionsTitle =>
      _isTurkish ? 'Son bir adım 🎉' : 'One last step 🎉';
  static String get permissionsSubtitle => _isTurkish
      ? 'FLOW en iyi deneyimi sunmak için iki izne ihtiyaç duyuyor.'
      : 'FLOW needs two permissions for the best experience.';
  static String get permNotifTitle =>
      _isTurkish ? '🔔 Bildirimler' : '🔔 Notifications';
  static String get permNotifDesc => _isTurkish
      ? 'Su içme zamanı geldiğinde seni haberdar edelim.'
      : 'We\'ll remind you when it\'s time to hydrate.';
  static String get permLocTitle =>
      _isTurkish ? '📍 Konum' : '📍 Location';
  static String get permLocDesc => _isTurkish
      ? 'Aqua, bulunduğun yerin hava durumuna göre kişiselleştirilmiş su tavsiyeleri verir.'
      : 'Aqua gives personalized water tips based on your local weather.';
  static String get permLocNote => _isTurkish
      ? 'Konumun yalnızca hava durumu için kullanılır, saklanmaz.'
      : 'Your location is only used for weather, never stored.';
}

