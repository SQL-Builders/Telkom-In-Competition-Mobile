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
    // Bottom Navigation
    'nav.home': 'Home',
    'nav.explore': 'Explore',
    'nav.tracked': 'Tracked',
    'nav.profile': 'Profile',

    // Home
    'home.hero': 'Your next big win\nstarts here.',
    'home.subtitle':
        'Discover competitions that match your interests and empower your ambitions.',
    'home.search_hint': 'Search competitions...',
    'home.featured': 'Featured Competition',
    'home.recommended': 'Recommended For You',
    'home.see_all': 'See All',

    // Explore
    'explore.title': 'Explore Competitions',
    'explore.subtitle': 'Find your next opportunity to grow.',
    'explore.search_hint': 'Search competitions, categories...',

    // Calendar
    'calendar.title': 'Competition Calendar',
    'calendar.schedule': 'Competition Schedule',
    'calendar.events': 'Events',
    'calendar.filter_title': 'Filter Competitions',
    'calendar.category': 'Category',
    'calendar.format': 'Format',
    'calendar.all_formats': 'All Formats',
    'calendar.saved_only': 'Saved competitions only',
    'calendar.saved_only_desc': 'Only show bookmarked deadlines on the calendar',
    'calendar.reset': 'Reset',
    'calendar.apply': 'Apply Filters',
    'calendar.reset_btn': 'Reset Filters',
    'calendar.empty_title': 'No competitions scheduled',
    'calendar.empty_desc': 'There are no deadlines on this date.',
    'calendar.empty_filtered_title': 'No matching competitions',
    'calendar.empty_filtered_desc': 'Try clearing or changing your active filters.',

    // My Competitions
    'my_comp.title': 'My Competitions',

    // Notifications
    'notif.title': 'Notifications',
    'notif.mark_all': 'Mark all read',

    // Profile
    'profile.title': 'Profile',
    'profile.language': 'Language',
    'profile.language_subtitle': 'Switch between English & Bahasa Indonesia',
    'profile.edit': 'Edit Profile',
    'profile.edit_sub': 'Update your personal information',
    'profile.interests': 'Interests & Skills',
    'profile.interests_sub': 'Personalize your recommendations',
    'profile.history': 'Competition History',
    'profile.history_sub': 'Review your participation journey',
    'profile.achievements': 'Achievements',
    'profile.achievements_sub': 'Awards and competition results',
    'profile.team_finder': 'Team Finder',
    'profile.team_finder_sub': 'Find teammates with complementary skills',
    'profile.settings': 'Settings',
    'profile.settings_sub': 'Account and app preferences',
    'profile.notif_settings': 'Notification Settings',
    'profile.notif_settings_sub': 'Manage deadline and reminder alerts',
    'profile.sign_out': 'Sign Out',

    // Team Finder
    'tf.title': 'Team Finder',
    'tf.create': 'Create',
    'tf.create_post': 'Create Team Post',
    'tf.publish_post': 'Publish Team Post',
    'tf.discover': 'Discover',
    'tf.incoming': 'Incoming',
    'tf.my_requests': 'My Requests',
    'tf.search_hint': 'Search teams, competitions, or roles...',
    'tf.view_profile': 'View Applicant Profile',
    'tf.accept': 'Accept',
    'tf.decline': 'Decline',
    'tf.apply_title': 'Apply to Join Team',
    'tf.send_request': 'Send Join Request',
    'tf.cancel_request': 'Cancel Request',
    'tf.wa_label': 'WhatsApp Number (optional)',
    'tf.wa_hint': 'e.g. 081234567890 or +6281234567890',
    'tf.no_teams': 'No teams yet',
    'tf.no_teams_desc': 'Be the first to publish a team post for your competition.',
    'tf.no_incoming': 'No incoming requests yet',
    'tf.no_incoming_desc': 'When other students apply to join your team, their pitch and portfolio links will appear here.',
    'tf.no_requests': 'No join requests sent',
    'tf.no_requests_desc': 'Apply to a team in Discover to track your status here.',

    // Competition Detail & Team/Proposal Flow
    'detail.track': 'Track Competition',
    'detail.manage_status': 'Manage Status',
    'detail.reg_open': 'Registration Open',
    'detail.reg_closed': 'Registration Closed',
    'detail.submit_proposal': 'Submit Proposal',
    'detail.wait_leader_submit': 'Waiting Leader to Submit',
    'detail.wait_leader_revise': 'Waiting Leader Revision',
    'detail.sub_pending': 'Submitted (Pending)',
    'detail.sub_approved': 'Registered (Approved)',
    'detail.sub_revision': 'Revise Submission',
    'detail.sub_rejected': 'Submission Rejected',
    'detail.register_title': 'Submit Proposal',
    'detail.revise_title': 'Revise Submission',
    'detail.team_name': 'Team / Participant Name',
    'detail.proposal_title': 'Proposal / Project Title',
    'detail.drive_link': 'Google Drive Proposal Link *',
    'detail.extra_link': 'Additional Link (optional)',
    'detail.add_link': '+ Link',
    'detail.stage': 'Campus Branch',
    'detail.submit_reg': 'Submit Proposal',
    'detail.submit_rev': 'Submit Revision',
    'detail.revise_btn': 'Revise & Resubmit',
    'detail.admin_note': 'Admin Note',
    'detail.waiting_review': 'Your registration is waiting for admin review.',
    'detail.approved_desc': 'Congratulations! Your registration has been approved.',
    'detail.revision_desc': 'Admin requested a revision before approval.',
    'detail.rejected_desc': 'Your submission was not approved by the admin.',

    // Team Registration Sheet & Card
    'team.register_title': 'Register Team',
    'team.create_tab': 'Create Team',
    'team.join_tab': 'Join with Code',
    'team.name_label': 'Team Name',
    'team.also_post': 'Also post to Team Finder',
    'team.also_post_sub': 'Let other students discover your team and request to join',
    'team.needed_roles': 'Needed Roles (comma separated)',
    'team.short_desc': 'Short Team Description',
    'team.create_btn': 'Create Team & Get Invite Code',
    'team.code_label': 'Team Invite Code',
    'team.join_btn': 'Join Team Now',
    'team.leader': 'Leader',
    'team.member': 'Member',
    'team.invite_code': 'Invite Code',
    'team.copy': 'Copy',
    'team.members': 'Members',
    'team.find_members': 'Find Members (Post to Team Finder)',
    'team.recruiting_active': 'Recruiting Active · View Requests',
    'team.publish_title': 'Find Members on Team Finder',
    'team.publish_btn': 'Publish to Team Finder',

    // Find Your Team section (Competition Detail)
    'fyt.title': 'Find Your Team',
    'fyt.subtitle':
        'Find participants with complementary skills or join a team that is recruiting.',
    'fyt.find_teammates': 'Find Teammates',
    'fyt.create_team': 'Create Team',
    'fyt.empty': 'No team previews available yet.',
    'fyt.led_by': 'Led by',
    'fyt.open': 'Open',
    'fyt.full': 'Full',
    'fyt.needs': 'Needs',
    'fyt.complete': 'Team complete',
    'fyt.view_team': 'View Team',
    'fyt.request_join': 'Request to Join',

    // Competition Detail Sections
    'cd.organized_by': 'Organized by ',
    'cd.mode': 'Mode',
    'cd.format': 'Format',
    'cd.team_size': 'Team size',
    'cd.individual': 'Individual',
    'cd.team': 'Team',
    'cd.prize_pool': 'Total Prize Pool',
    'cd.prize_unannounced': 'Prize details not announced',
    'cd.prize_no_breakdown':
        'Award breakdown has not been provided by the organizer.',
    'cd.reg_deadline_section': 'Registration & deadline',
    'cd.reg_deadline': 'Registration deadline',
    'cd.time_remaining': 'Time remaining',
    'cd.final_submission': 'Final submission',
    'cd.competition_date': 'Competition date',
    'cd.about_title': 'About the competition',
    'cd.theme': 'Theme / challenge',
    'cd.objectives': 'Objectives',
    'cd.fields': 'Fields',
    'cd.deliverables': 'Required deliverables',
    'cd.eligibility_title': 'Eligibility & requirements',
    'cd.eligibility_empty': 'No eligibility requirements provided.',
    'cd.timeline_title': 'Important timeline',
    'cd.timeline_empty': 'Timeline has not been provided.',
    'cd.reminder_title': 'Deadline reminder',
    'cd.reminder_card_title': 'Remind me before deadline',
    'cd.reminder_card_sub': 'Set a reminder before the deadline.',
    'cd.view_saved': 'View Saved Competitions',
    'cd.organizer_title': 'Organizer',
    'cd.organizer_fallback':
        'Organizer details will be provided with the competition data source.',
    'cd.reg_info_title': 'Registration information',
    'cd.reg_fee': 'Registration fee',
    'cd.not_provided': 'Not provided',
    'cd.reg_method_empty': 'Official registration method not provided',
    'cd.reg_method_note':
        'Registration instructions are not available in the prototype data.',
    'cd.reg_link_empty': 'Official registration link not available.',

    // Status & Metadata chips
    'status.open': 'Open',
    'status.closed': 'Closed',
    'status.planned': 'Planned',
    'status.preparing': 'Preparing',
    'status.registered': 'Registered',
    'status.completed': 'Completed',
    'level.regional': 'Regional',
    'level.national': 'National',
    'level.international': 'International',

    // OTP Verification & Complete Profile Onboarding
    'otp.title': 'Verify Your Email',
    'otp.subtitle': 'Enter the 6-digit verification code sent to',
    'otp.code_label': '6-Digit Verification Code',
    'otp.verify_btn': 'Verify & Continue',
    'otp.resend_btn': 'Resend Code',
    'otp.resend_wait': 'Resend in',
    'otp.didnt_receive': "Didn't receive the code?",
    'otp.back_login': 'Back to Sign In',
    'onboard.title': 'Complete Your Profile',
    'onboard.subtitle':
        'Help us personalize competition recommendations and make your Team Finder profile stand out.',
    'onboard.campus': 'Campus Branch',
    'onboard.major': 'Study Program / Major',
    'onboard.major_hint': 'e.g. Informatics / Software Engineering',
    'onboard.bio': 'Short Bio (optional)',
    'onboard.bio_hint': 'Tell teammates about your experience or goals...',
    'onboard.interests': 'Competition Interests',
    'onboard.skills': 'Your Skills',
    'onboard.save_btn': 'Save & Start Exploring',
    'onboard.skip_btn': 'Skip for now',
  };

  static const Map<String, String> _id = {
    // Bottom Navigation
    'nav.home': 'Beranda',
    'nav.explore': 'Jelajah',
    'nav.tracked': 'Lombaku',
    'nav.profile': 'Profil',

    // Home
    'home.hero': 'Kemenangan besarmu\ndimulai dari sini.',
    'home.subtitle':
        'Temukan kompetisi yang sesuai minatmu dan wujudkan potensimu.',
    'home.search_hint': 'Cari kompetisi...',
    'home.featured': 'Kompetisi Unggulan',
    'home.recommended': 'Rekomendasi Untukmu',
    'home.see_all': 'Lihat Semua',

    // Explore
    'explore.title': 'Jelajah Kompetisi',
    'explore.subtitle': 'Temukan peluang terbaik untuk berkembang.',
    'explore.search_hint': 'Cari kompetisi, kategori...',

    // Calendar
    'calendar.title': 'Kalender Kompetisi',
    'calendar.schedule': 'Jadwal Kompetisi',
    'calendar.events': 'Agenda',
    'calendar.filter_title': 'Filter Kompetisi',
    'calendar.category': 'Kategori',
    'calendar.format': 'Format',
    'calendar.all_formats': 'Semua Format',
    'calendar.saved_only': 'Hanya kompetisi tersimpan',
    'calendar.saved_only_desc': 'Hanya tampilkan deadline yang di-bookmark di kalender',
    'calendar.reset': 'Reset',
    'calendar.apply': 'Terapkan Filter',
    'calendar.reset_btn': 'Reset Filter',
    'calendar.empty_title': 'Tidak ada kompetisi terjadwal',
    'calendar.empty_desc': 'Tidak ada deadline pada tanggal ini.',
    'calendar.empty_filtered_title': 'Tidak ada kompetisi yang cocok',
    'calendar.empty_filtered_desc': 'Coba hapus atau ubah filter yang aktif.',

    // My Competitions
    'my_comp.title': 'Kompetisi Saya',

    // Notifications
    'notif.title': 'Notifikasi',
    'notif.mark_all': 'Tandai semua dibaca',

    // Profile
    'profile.title': 'Profil',
    'profile.language': 'Bahasa',
    'profile.language_subtitle': 'Pilih bahasa Inggris atau Bahasa Indonesia',
    'profile.edit': 'Edit Profil',
    'profile.edit_sub': 'Perbarui informasi pribadimu',
    'profile.interests': 'Minat & Keahlian',
    'profile.interests_sub': 'Personalisasi rekomendasi lombamu',
    'profile.history': 'Riwayat Kompetisi',
    'profile.history_sub': 'Lihat perjalanan kompetisi yang pernah diikuti',
    'profile.achievements': 'Pencapaian',
    'profile.achievements_sub': 'Penghargaan dan hasil kompetisi',
    'profile.team_finder': 'Cari Tim',
    'profile.team_finder_sub': 'Temukan rekan tim dengan keahlian yang saling melengkapi',
    'profile.settings': 'Pengaturan',
    'profile.settings_sub': 'Preferensi akun dan aplikasi',
    'profile.notif_settings': 'Pengaturan Notifikasi',
    'profile.notif_settings_sub': 'Kelola pengingat deadline dan notifikasi',
    'profile.sign_out': 'Keluar',

    // Team Finder
    'tf.title': 'Cari Tim',
    'tf.create': 'Buat',
    'tf.create_post': 'Buat Postingan Tim',
    'tf.publish_post': 'Publikasikan Tim',
    'tf.discover': 'Jelajah',
    'tf.incoming': 'Masuk',
    'tf.my_requests': 'Pengajuanku',
    'tf.search_hint': 'Cari tim, kompetisi, atau peran...',
    'tf.view_profile': 'Lihat Profil Pelamar',
    'tf.accept': 'Terima',
    'tf.decline': 'Tolak',
    'tf.apply_title': 'Ajukan Gabung Tim',
    'tf.send_request': 'Kirim Pengajuan Gabung',
    'tf.cancel_request': 'Batalkan Pengajuan',
    'tf.wa_label': 'Nomor WhatsApp (opsional)',
    'tf.wa_hint': 'mis. 081234567890 atau +6281234567890',
    'tf.no_teams': 'Belum ada tim',
    'tf.no_teams_desc': 'Jadilah yang pertama membuat postingan tim untuk kompetisimu.',
    'tf.no_incoming': 'Belum ada pengajuan masuk',
    'tf.no_incoming_desc': 'Saat mahasiswa lain melamar ke timmu, profil dan link portofolio mereka akan muncul di sini.',
    'tf.no_requests': 'Belum ada pengajuan terkirim',
    'tf.no_requests_desc': 'Lamar tim di tab Jelajah untuk memantau statusmu di sini.',

    // Competition Detail & Team/Proposal Flow
    'detail.track': 'Ikuti Lomba',
    'detail.manage_status': 'Atur Status',
    'detail.reg_open': 'Pendaftaran Dibuka',
    'detail.reg_closed': 'Pendaftaran Ditutup',
    'detail.submit_proposal': 'Kirim Proposal',
    'detail.wait_leader_submit': 'Menunggu Ketua Kirim',
    'detail.wait_leader_revise': 'Menunggu Revisi Ketua',
    'detail.sub_pending': 'Terkirim (Menunggu)',
    'detail.sub_approved': 'Terdaftar (Disetujui)',
    'detail.sub_revision': 'Revisi Pengajuan',
    'detail.sub_rejected': 'Pengajuan Ditolak',
    'detail.register_title': 'Kirim Proposal',
    'detail.revise_title': 'Revisi Pengajuan',
    'detail.team_name': 'Nama Tim / Peserta',
    'detail.proposal_title': 'Judul Proposal / Proyek',
    'detail.drive_link': 'Link Proposal Google Drive *',
    'detail.extra_link': 'Link Tambahan (opsional)',
    'detail.add_link': '+ Link',
    'detail.stage': 'Cabang Kampus',
    'detail.submit_reg': 'Kirim Proposal',
    'detail.submit_rev': 'Kirim Revisi',
    'detail.revise_btn': 'Revisi & Kirim Ulang',
    'detail.admin_note': 'Catatan Admin',
    'detail.waiting_review': 'Pendaftaranmu sedang menunggu review admin.',
    'detail.approved_desc': 'Selamat! Pendaftaranmu telah disetujui admin.',
    'detail.revision_desc': 'Admin meminta revisi sebelum pendaftaran disetujui.',
    'detail.rejected_desc': 'Maaf, pengajuanmu belum dapat disetujui admin.',

    // Team Registration Sheet & Card
    'team.register_title': 'Daftar Tim',
    'team.create_tab': 'Buat Tim',
    'team.join_tab': 'Gabung Pakai Kode',
    'team.name_label': 'Nama Tim',
    'team.also_post': 'Posting juga ke Cari Tim',
    'team.also_post_sub': 'Agar mahasiswa lain bisa melihat timmu dan melamar',
    'team.needed_roles': 'Peran yang Dibutuhkan (pisah koma)',
    'team.short_desc': 'Deskripsi Singkat Tim',
    'team.create_btn': 'Buat Tim & Dapatkan Kode',
    'team.code_label': 'Kode Undangan Tim',
    'team.join_btn': 'Gabung Tim Sekarang',
    'team.leader': 'Ketua',
    'team.member': 'Anggota',
    'team.invite_code': 'Kode Undangan',
    'team.copy': 'Salin',
    'team.members': 'Anggota',
    'team.find_members': 'Cari Anggota (Post ke Cari Tim)',
    'team.recruiting_active': 'Rekrutmen Aktif · Lihat Pengajuan',
    'team.publish_title': 'Cari Anggota di Cari Tim',
    'team.publish_btn': 'Publikasikan ke Cari Tim',

    // Find Your Team section (Competition Detail)
    'fyt.title': 'Cari Tim',
    'fyt.subtitle':
        'Temukan peserta dengan keahlian yang saling melengkapi atau bergabung dengan tim yang sedang mencari anggota.',
    'fyt.find_teammates': 'Cari Rekan Tim',
    'fyt.create_team': 'Buat Tim',
    'fyt.empty': 'Belum ada pratinjau tim yang tersedia.',
    'fyt.led_by': 'Ketua:',
    'fyt.open': 'Terbuka',
    'fyt.full': 'Penuh',
    'fyt.needs': 'Butuh',
    'fyt.complete': 'Tim penuh',
    'fyt.view_team': 'Lihat Tim',
    'fyt.request_join': 'Ajukan Gabung',

    // Competition Detail Sections
    'cd.organized_by': 'Diselenggarakan oleh ',
    'cd.mode': 'Mode',
    'cd.format': 'Format',
    'cd.team_size': 'Ukuran tim',
    'cd.individual': 'Individu',
    'cd.team': 'Tim',
    'cd.prize_pool': 'Total Hadiah',
    'cd.prize_unannounced': 'Rincian hadiah belum diumumkan',
    'cd.prize_no_breakdown':
        'Rincian pembagian hadiah belum disediakan oleh penyelenggara.',
    'cd.reg_deadline_section': 'Pendaftaran & tenggat',
    'cd.reg_deadline': 'Batas pendaftaran',
    'cd.time_remaining': 'Sisa waktu',
    'cd.final_submission': 'Batas pengumpulan akhir',
    'cd.competition_date': 'Tanggal kompetisi',
    'cd.about_title': 'Tentang kompetisi',
    'cd.theme': 'Tema / tantangan',
    'cd.objectives': 'Tujuan',
    'cd.fields': 'Bidang lomba',
    'cd.deliverables': 'Karya yang dikumpulkan',
    'cd.eligibility_title': 'Syarat & ketentuan',
    'cd.eligibility_empty': 'Belum ada syarat & ketentuan yang dicantumkan.',
    'cd.timeline_title': 'Linimasa penting',
    'cd.timeline_empty': 'Linimasa belum disediakan.',
    'cd.reminder_title': 'Pengingat tenggat',
    'cd.reminder_card_title': 'Ingatkan saya sebelum tenggat',
    'cd.reminder_card_sub': 'Atur pengingat sebelum batas waktu pendaftaran.',
    'cd.view_saved': 'Lihat Kompetisi Tersimpan',
    'cd.organizer_title': 'Penyelenggara',
    'cd.organizer_fallback':
        'Detail penyelenggara akan tersedia sesuai data kompetisi.',
    'cd.reg_info_title': 'Informasi pendaftaran',
    'cd.reg_fee': 'Biaya pendaftaran',
    'cd.not_provided': 'Belum tersedia',
    'cd.reg_method_empty': 'Metode pendaftaran resmi belum tersedia',
    'cd.reg_method_note':
        'Petunjuk pendaftaran resmi belum dicantumkan penyelenggara.',
    'cd.reg_link_empty': 'Tautan pendaftaran resmi tidak tersedia.',

    // Status & Metadata chips
    'status.open': 'Dibuka',
    'status.closed': 'Ditutup',
    'status.planned': 'Direncanakan',
    'status.preparing': 'Persiapan',
    'status.registered': 'Terdaftar',
    'status.completed': 'Selesai',
    'level.regional': 'Regional',
    'level.national': 'Nasional',
    'level.international': 'Internasional',

    // OTP Verification & Complete Profile Onboarding
    'otp.title': 'Verifikasi Email Kamu',
    'otp.subtitle': 'Masukkan 6 digit kode OTP yang telah dikirim ke',
    'otp.code_label': 'Kode Verifikasi 6 Digit',
    'otp.verify_btn': 'Verifikasi & Lanjutkan',
    'otp.resend_btn': 'Kirim Ulang',
    'otp.resend_wait': 'Kirim ulang dalam',
    'otp.didnt_receive': 'Belum menerima kode?',
    'otp.back_login': 'Kembali ke Masuk',
    'onboard.title': 'Lengkapi Profilmu',
    'onboard.subtitle':
        'Bantu kami menyesuaikan rekomendasi lomba dan membuat profilmu di Cari Tim lebih meyakinkan.',
    'onboard.campus': 'Cabang Kampus',
    'onboard.major': 'Program Studi / Jurusan',
    'onboard.major_hint': 'mis. Informatika / Rekayasa Perangkat Lunak',
    'onboard.bio': 'Bio Singkat (opsional)',
    'onboard.bio_hint': 'Ceritakan pengalaman lomba atau keahlian utamamu...',
    'onboard.interests': 'Minat Kompetisi',
    'onboard.skills': 'Keahlianmu',
    'onboard.save_btn': 'Simpan & Mulai Jelajah',
    'onboard.skip_btn': 'Lewati dulu',
  };
}
