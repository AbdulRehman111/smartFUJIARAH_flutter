bool isYesAnswer(String value) {
  return {
    'yes',
    'y',
    'yeah',
    'yep',
    'correct',
    'sure',
    'ok',
    'okay',
    'نعم',
    'اي',
    'أجل',
    'ايوه',
    'أيوه',
    'صحيح',
    'موافق',
  }.contains(value);
}

bool isNoAnswer(String value) {
  return {
    'no',
    'n',
    'nope',
    'cancel',
    'wrong',
    'لا',
    'كلا',
    'الغاء',
    'إلغاء',
    'مو',
    'ليس',
  }.contains(value);
}
