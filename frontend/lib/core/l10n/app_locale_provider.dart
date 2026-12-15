import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum AppLanguage { en, id }

extension AppLanguageX on AppLanguage {
  String get code => this == AppLanguage.id ? 'id' : 'en';
  String get label => this == AppLanguage.id ? 'Bahasa Indonesia' : 'English';
  String get shortLabel => this == AppLanguage.id ? 'ID' : 'EN';
}

const _kLangKey = 'app_language_v1';

class AppLocaleNotifier extends StateNotifier<AppLanguage> {
  AppLocaleNotifier() : super(AppLanguage.en) {
    _load();
  }

  static const _storage = FlutterSecureStorage();

  Future<void> _load() async {
    try {
      final saved = await _storage.read(key: _kLangKey);
      if (saved == 'id' && mounted) {
        state = AppLanguage.id;
      }
    } catch (_) {
      // Ignore storage errors in widget tests.
    }
  }

  Future<void> setLanguage(AppLanguage lang) async {
    state = lang;
    try {
      await _storage.write(key: _kLangKey, value: lang.code);
    } catch (_) {
      // Ignore storage errors in widget tests.
    }
  }
}

final appLocaleProvider =
    StateNotifierProvider<AppLocaleNotifier, AppLanguage>(
      (ref) => AppLocaleNotifier(),
    );

class AppStrings {
  static String t(AppLanguage lang, String key) {
    final map = lang == AppLanguage.id ? _id : _en;
    return map[key] ?? _en[key] ?? key;
  }

  static const Map<String, String> _en = {
    'nav.home': 'Home',
    'nav.explore': 'Explore',
    'nav.tracked': 'Tracked',
    'nav.profile': 'Profile',
    'home.hero': 'Your next big win\nstarts here.',
    'home.subtitle':
        'Discover competitions that match your interests and empower your ambitions.',
    'home.search_hint': 'Search competitions...',
    'home.featured': 'Featured Competition',
    'home.recommended': 'Recommended For You',
    'explore.title': 'Explore Competitions',
    'explore.subtitle': 'Find your next opportunity to grow.',
    'profile.language': 'Language',
    'profile.language_subtitle': 'Switch between English & Bahasa Indonesia',
    'detail.track': 'Track Competition',
    'detail.manage_status': 'Manage Status',
    'detail.reg_open': 'Registration Open',
    'detail.reg_closed': 'Registration Closed',
    'detail.sub_pending': 'Submitted (Pending)',
    'detail.sub_approved': 'Registered (Approved)',
    'detail.sub_revision': 'Revise Submission',
    'detail.sub_rejected': 'Submission Rejected',
    'detail.register_title': 'Register for Competition',
    'detail.revise_title': 'Revise Submission',
    'detail.team_name': 'Team / Participant Name',
    'detail.proposal_title': 'Proposal / Project Title',
    'detail.proposal_link': 'Proposal / Pitch Deck Link (optional)',
    'detail.stage': 'Selection Stage',
    'detail.members_label': 'Additional Team Members',
    'detail.member_hint': 'Member full name',
    'detail.add_member': 'Add',
    'detail.max_reached': 'Maximum team size reached.',
    'detail.individual_only': 'This competition is for individual participants only (max 1 member).',
    'detail.submit_reg': 'Submit Registration',
    'detail.submit_rev': 'Submit Revision',
    'detail.revise_btn': 'Revise & Resubmit',
    'detail.admin_note': 'Admin Note',
    'detail.waiting_review': 'Your registration is waiting for admin review.',
    'detail.approved_desc': 'Congratulations! Your registration has been approved.',
    'detail.revision_desc': 'Admin requested a revision before approval.',
    'detail.rejected_desc': 'Your submission was not approved by the admin.',
  };

  static const Map<String, String> _id = {
    'nav.home': 'Beranda',
    'nav.explore': 'Jelajah',
    'nav.tracked': 'Lombaku',
    'nav.profile': 'Profil',
    'home.hero': 'Kemenangan besarmu\ndimulai dari sini.',
    'home.subtitle':
        'Temukan kompetisi yang sesuai minatmu dan wujudkan potensimu.',
    'home.search_hint': 'Cari kompetisi...',
    'home.featured': 'Kompetisi Unggulan',
    'home.recommended': 'Rekomendasi Untukmu',
    'explore.title': 'Jelajah Kompetisi',
    'explore.subtitle': 'Temukan peluang terbaik untuk berkembang.',
    'profile.language': 'Bahasa',
    'profile.language_subtitle': 'Pilih bahasa Inggris atau Bahasa Indonesia',
    'detail.track': 'Ikuti Lomba',
    'detail.manage_status': 'Atur Status',
    'detail.reg_open': 'Pendaftaran Dibuka',
    'detail.reg_closed': 'Pendaftaran Ditutup',
    'detail.sub_pending': 'Terkirim (Menunggu)',
    'detail.sub_approved': 'Terdaftar (Disetujui)',
    'detail.sub_revision': 'Revisi Pengajuan',
    'detail.sub_rejected': 'Pengajuan Ditolak',
    'detail.register_title': 'Daftar Kompetisi',
    'detail.revise_title': 'Revisi Pengajuan',
    'detail.team_name': 'Nama Tim / Peserta',
    'detail.proposal_title': 'Judul Proposal / Proyek',
    'detail.proposal_link': 'Link Proposal / Pitch Deck (opsional)',
    'detail.stage': 'Tahap Seleksi',
    'detail.members_label': 'Anggota Tim Tambahan',
    'detail.member_hint': 'Nama lengkap anggota',
    'detail.add_member': 'Tambah',
    'detail.max_reached': 'Batas maksimal anggota tim sudah tercapai.',
    'detail.individual_only': 'Kompetisi ini khusus individu (maksimal 1 peserta).',
    'detail.submit_reg': 'Kirim Pendaftaran',
    'detail.submit_rev': 'Kirim Revisi',
    'detail.revise_btn': 'Revisi & Kirim Ulang',
    'detail.admin_note': 'Catatan Admin',
    'detail.waiting_review': 'Pendaftaranmu sedang menunggu review admin.',
    'detail.approved_desc': 'Selamat! Pendaftaranmu telah disetujui admin.',
    'detail.revision_desc': 'Admin meminta revisi sebelum pendaftaran disetujui.',
    'detail.rejected_desc': 'Maaf, pengajuanmu belum dapat disetujui admin.',
  };
}
