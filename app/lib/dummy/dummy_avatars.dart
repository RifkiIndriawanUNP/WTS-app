/// Foto profil akun contoh: `username` -> URL gambar.
///
/// - Tokoh perorangan: potret tokoh sejarah (domain publik) dari Wikimedia
///   Commons lewat `Special:FilePath` (otomatis dialihkan ke berkas aslinya,
///   lebar 256 px).
/// - Akun organisasi: gambar bebas lisensi dari picsum.photos (non-wajah).
///
/// Akun yang sengaja TIDAK dicantumkan di sini (`admin`, `preview_user`) adalah
/// akun yang dipakai masuk; foto profilnya dipilih sendiri lewat Edit Profil.
/// Diambil lewat `DummyAccount.avatarUrl`.
const Map<String, String> kDummyAvatarUrls = {
  // ---- Organisasi (gambar non-wajah) -------------------------------------
  'wts_resmi': 'https://picsum.photos/seed/wts-org-resmi/256/256',
  'bem_nusaputra': 'https://picsum.photos/seed/wts-org-bem/256/256',
  'himpunan_ti': 'https://picsum.photos/seed/wts-org-himti/256/256',
  'ukm_fotografi': 'https://picsum.photos/seed/wts-org-foto/256/256',
  'kopma_np': 'https://picsum.photos/seed/wts-org-kopma/256/256',
  // ---- Perorangan (tokoh sejarah, domain publik) -------------------------
  // Isaac Newton
  'mod_np':
      'https://commons.wikimedia.org/wiki/Special:FilePath/GodfreyKnellerIsaacNewton1689.jpg?width=256',
  // Marie Curie
  'nadia_putri':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Marie_Curie_c._1920.jpg?width=256',
  // Charles Darwin
  'rian_pratama':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Charles_Darwin_by_G._Richmond.jpg?width=256',
  // Florence Nightingale
  'siti_aisyah':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Florence_Nightingale_%28H_Hering_NPG_x82368%29.jpg?width=256',
  // Ada Lovelace
  'dina_kamila':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Ada_Lovelace_portrait.jpg?width=256',
  // Nikola Tesla
  'fajar_k':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Tesla_circa_1890.jpeg?width=256',
  // Thomas Edison
  'budi_santoso':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Thomas_Edison2.jpg?width=256',
  // Virginia Woolf
  'maya_lestari':
      'https://commons.wikimedia.org/wiki/Special:FilePath/George_Charles_Beresford_-_Virginia_Woolf_in_1902_-_Restoration.jpg?width=256',
  // Galileo Galilei
  'ilham_r':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Justus_Sustermans_-_Portrait_of_Galileo_Galilei,_1636.jpg?width=256',
  // Jane Austen
  'rina_putri':
      'https://commons.wikimedia.org/wiki/Special:FilePath/CassandraAusten-JaneAusten%28c.1810%29_hires.jpg?width=256',
  // Charles Dickens
  'akun_diblokir':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Dickens_Gurney_head.jpg?width=256',
  // Mark Twain
  'akun_ditangguhkan':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Mark_Twain_by_AF_Bradley.jpg?width=256',
  // Sigmund Freud
  'promo_kilat':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Sigmund_Freud_LIFE.jpg?width=256',
  // William Shakespeare
  'komentator_x':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Shakespeare.jpg?width=256',
  // J.S. Bach
  'jualcepat88':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Johann_Sebastian_Bach.jpg?width=256',
  // Nikolaus Copernicus
  'pengirim_dm':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Nikolaus_Kopernikus.jpg?width=256',
  // Ludwig van Beethoven
  'bem_resmi_np':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Beethoven.jpg?width=256',
  // Karl Marx
  'akun_lama':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Karl_Marx_001.jpg?width=256',
  // Albert Einstein
  'galih_wicaksono':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Albert_Einstein_Head.jpg?width=256',
  // Harriet Tubman
  'anisa_rahma':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Harriet_Tubman_by_Squyer,_NPG,_c1885.jpg?width=256',
  // Abraham Lincoln
  'reza_firmansyah':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Abraham_Lincoln_O-77_matte_collodion_print.jpg?width=256',
  // Emily Dickinson
  'putri_ayu':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Emily_Dickinson_daguerreotype_%28cropped%29.jpg?width=256',
  // Mahatma Gandhi
  'dimas_aji':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Mahatma-Gandhi,_studio,_1931.jpg?width=256',
  // Leonardo da Vinci
  'yoga_pratama':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Leonardo_da_Vinci_-_presumed_self-portrait_-_WGA12798.jpg?width=256',
  // W.A. Mozart
  'hendra_gunawan':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Wolfgang-amadeus-mozart_1.jpg?width=256',
  // Frederick Douglass
  'bagas_nugroho':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Frederick_Douglass_%28circa_1879%29.jpg?width=256',
  // Vincent van Gogh
  'kevin_alamsyah':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Self-Portrait_-_Google_Art_Project.jpg?width=256',
  // Rembrandt
  'arif_hidayat':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Rembrandt_van_Rijn_-_Self-Portrait_-_Google_Art_Project.jpg?width=256',
  // Louis Pasteur
  'fikri_maulana':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Albert_Edelfelt_-_Louis_Pasteur_-_1885.jpg?width=256',
  // Rabindranath Tagore
  'raka_adiputra':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Rabindranath_Tagore_in_1909.jpg?width=256',
  // Sukarno
  'bayu_setiawan':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Presiden_Sukarno.jpg?width=256',
  // R.M. Soerjopranoto
  'surya_pranata':
      'https://commons.wikimedia.org/wiki/Special:FilePath/Soerjopranoto.jpg?width=256',
};
