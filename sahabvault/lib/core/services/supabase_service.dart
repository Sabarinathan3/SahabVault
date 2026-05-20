import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static Future<void> init() async {
    await Supabase.initialize(
      url: 'https://iqkxgmhsnucpymlydkzf.supabase.co',
      anonKey:
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imlxa3hnbWhzbnVjcHltbHlka3pmIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzc3ODUyMDMsImV4cCI6MjA5MzM2MTIwM30.Uuk6dJwxGEsjnFbx3dAT19VKvxjtsXd1iEHaD0dC1d4',
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}