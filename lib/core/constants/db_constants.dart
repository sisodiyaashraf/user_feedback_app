abstract final class DbConstants {
  static const String databaseName = 'user_feedback.db';
  static const int databaseVersion = 3;

  static const String feedbackTable = 'feedback';
  static const String mediaTable = 'media';

  static const String colId = 'id';
  static const String colOwnerEmail = 'owner_email';
  static const String colUserName = 'user_name';
  static const String colUserEmail = 'user_email';
  static const String colUserContact = 'user_contact';
  static const String colCategory = 'category';
  static const String colBugTitle = 'bug_title';
  static const String colDescription = 'description';
  static const String colDeviceModel = 'device_model';
  static const String colCreatedAt = 'created_at';

  static const String colFeedbackId = 'feedback_id';
  static const String colUri = 'uri';
  static const String colType = 'type';
  static const String colDisplayPath = 'display_path';

  static const String createFeedbackTableSql =
      '''
    CREATE TABLE $feedbackTable (
      $colId INTEGER PRIMARY KEY AUTOINCREMENT,
      $colOwnerEmail TEXT NOT NULL,
      $colUserName TEXT NOT NULL,
      $colUserEmail TEXT NOT NULL,
      $colUserContact TEXT NOT NULL,
      $colCategory TEXT,
      $colBugTitle TEXT NOT NULL,
      $colDescription TEXT NOT NULL,
      $colDeviceModel TEXT NOT NULL,
      $colCreatedAt TEXT NOT NULL
    )
  ''';

  static const String createMediaTableSql =
      '''
    CREATE TABLE $mediaTable (
      $colId INTEGER PRIMARY KEY AUTOINCREMENT,
      $colFeedbackId INTEGER NOT NULL,
      $colUri TEXT NOT NULL,
      $colType TEXT NOT NULL,
      $colDisplayPath TEXT,
      FOREIGN KEY ($colFeedbackId) REFERENCES $feedbackTable ($colId) ON DELETE CASCADE
    )
  ''';
}
