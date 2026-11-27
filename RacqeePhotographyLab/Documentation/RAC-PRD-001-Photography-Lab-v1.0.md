# Racqee Photography Lab
## Product Requirements Document — v1.0

---

| Document Information | Detail |
|---|---|
| Product | Racqee |
| Project | Racqee Photography Lab |
| Document ID | RAC-PRD-001 |
| Version | 1.0 |
| Date | 27 November 2026 |
| Status | Approved for Prototype Development |
| Owner | Product Management |
| Platform | Native iOS |
| Project Type | Internal Functional Prototype |
| Product Milestone | Make It Share-worthy |
| Related Decision | RAC-PD-001 |

---

# 01. Product Overview

## 1.1 Product Background

Racqee merupakan aplikasi AI-powered sports photography yang telah dirilis di App Store dan saat ini berfokus pada fotografi tenis.

Racqee memungkinkan pengguna mendapatkan foto ketika bermain tenis tanpa membutuhkan bantuan teman atau fotografer profesional.

Current capabilities:

- Automatic photo capture.
- AI-based forehand detection.
- AI-based backhand detection.
- Stationary iPhone camera using a tripod.
- Tennis photography output.

Berbeda dengan aplikasi olahraga yang berfokus pada performance analytics, Racqee berfokus pada photography, entertainment, creative expression, dan sports lifestyle.

## 1.2 Product Vision

**Your game. Your style. Your story.**

Transform everyday sports moments into authentic, expressive, and share-worthy photography.

## 1.3 Current Development Direction

Racqee akan berkembang dari sebuah aplikasi yang membantu pengguna mendapatkan foto menjadi aplikasi yang membantu pengguna mendapatkan foto yang ingin mereka bagikan.

Current experience:

Capture → View Photo → External Editing → Share

Desired experience:

Capture → Intelligent Processing → Creative Expression → Share

## 1.4 Photography Lab

Racqee Photography Lab merupakan aplikasi internal yang dikembangkan secara independen dari production application.

Photography Lab digunakan untuk:

- Mengembangkan kemampuan image processing.
- Mengeksplorasi berbagai karakter fotografi.
- Menguji creative effects.
- Mengembangkan reusable photography components.
- Membandingkan hasil pengolahan foto dengan foto original.
- Memvalidasi technical feasibility.
- Menentukan fitur yang layak diintegrasikan ke Racqee.

Photography Lab bukan aplikasi photo editor yang ditujukan untuk end user dan tidak direncanakan untuk dirilis ke App Store.

---

# 02. Problem Statement

## 2.1 Primary Problem

Racqee telah mampu menangkap momen ketika pengguna bermain tenis, tetapi hasil fotografi saat ini belum secara konsisten memenuhi kebutuhan pengguna untuk membagikan foto ke social media.

Berdasarkan informasi dari tim Racqee, sebagian hasil foto masih membutuhkan external editing sebelum pengguna merasa siap membagikannya.

## 2.2 Observed Photography Problems

Berdasarkan observasi terhadap enam foto original Racqee:

| Problem | Observation |
|---|---|
| Composition | Pemain relatif kecil dan ruang kosong di bagian atas cukup besar. |
| Lighting | Pemain terkadang kurang menonjol dibandingkan lingkungan sekitar. |
| Background | Elemen lapangan dapat mengalihkan perhatian dari aksi pemain. |
| Color | Warna foto masih cenderung flat dan belum memiliki karakter fotografi. |
| Perspective | Variasi angle terbatas karena posisi kamera statis. |
| Motion | Beberapa bagian gerakan memiliki blur yang berasal dari capture. |
| Visual Identity | Belum terdapat karakter fotografi khas Racqee. |
| Share-readiness | Foto berpotensi membutuhkan pengolahan tambahan. |

Observasi tersebut masih terbatas pada benchmark awal dan belum mewakili seluruh kondisi penggunaan Racqee.

## 2.3 Product Opportunity

Racqee memiliki peluang untuk meningkatkan value dari setiap foto yang berhasil ditangkap melalui kombinasi:

- Intelligent photo enhancement.
- Smart composition.
- Signature color grading.
- Sports-specific creative effects.
- Editorial presentation.
- Personal storytelling.

---

# 03. Objectives

## 3.1 Primary Objective

Membuktikan bahwa Racqee dapat menghasilkan foto yang lebih menarik, ekspresif, dan siap dibagikan melalui native image processing menggunakan foto original Racqee.

## 3.2 Secondary Objectives

1. Menentukan visual style yang sesuai dengan identitas Racqee.
2. Mengembangkan reusable photography processing engine.
3. Memvalidasi kualitas Signature Looks.
4. Mengeksplorasi creative effects yang relevan dengan olahraga.
5. Menentukan batasan teknis setiap fitur.
6. Mempermudah proses design handoff dan production integration.
7. Mengurangi risiko development fitur yang belum terbukti memberikan value.

## 3.3 Key Product Question

Can Racqee transform an ordinary tennis capture into a photograph that users genuinely want to share?

Photography Lab harus membantu tim menjawab pertanyaan tersebut melalui hasil foto nyata, bukan sekadar visual mockup.

---

# 04. Product Principles

## 4.1 Authenticity First

Seluruh proses pengolahan harus mempertahankan keaslian momen.

Tidak diperbolehkan:

- Mengubah bentuk tubuh pemain.
- Mengubah identitas atau fitur wajah.
- Menghasilkan pose baru yang tidak terjadi.
- Memindahkan pemain ke lokasi fiktif.
- Mengganti bola atau raket dengan objek hasil generasi.

Creative effects yang menyimulasikan gerakan harus dibedakan dari efek yang menggunakan gerakan asli.

## 4.2 Photography First

Prioritaskan kualitas fotografi sebelum menambahkan frame, typography, dan embellishment.

Foto harus tetap menarik meskipun seluruh embellishment dihilangkan.

## 4.3 Non-destructive Processing

Foto original harus selalu dipertahankan.

Seluruh edit disimpan sebagai parameter atau processing configuration yang dapat diterapkan kembali, diubah, maupun dihapus.

## 4.4 One-tap Experience

Production Racqee nantinya harus mengutamakan hasil kreatif melalui satu tindakan sederhana.

Manual controls dalam Photography Lab merupakan experimental tools dan tidak otomatis menjadi requirement untuk production UI.

## 4.5 Modular Architecture

Setiap photography component harus dapat dikembangkan, diuji, dan digunakan secara independen.

## 4.6 Validate Before Integrating

Tidak ada experimental feature yang langsung diintegrasikan ke production Racqee tanpa visual validation, technical validation, dan product approval.

---

# 05. Scope & Non-Goals

## 5.1 In Scope

| Module | Priority |
|---|---|
| Benchmark Photo Library | P0 |
| Photo Import | P0 |
| Image Processing Engine | P0 |
| Basic Photo Adjustments | P0 |
| Auto Enhancement | P0 |
| Before & After Comparison | P0 |
| Manual Composition | P0 |
| Signature Looks | P1 |
| Preset Management | P1 |
| Batch Preview | P1 |
| Smart Composition | P1 |
| Spotlight | P1 |
| Film Grain | P1 |
| Gallery Frame | P1 |
| Film Frame | P1 |
| Image Export | P0 |
| Preset Configuration Export | P1 |
| Depth Blur | P2 |
| Speed Blur | P2 |
| Simulated Motion Trail | P2 |
| Motion Echo | P2 |
| Editorial Templates | P2 |
| Activity Overlays | P2 |

P0 merupakan fondasi yang wajib berfungsi terlebih dahulu. P1 merupakan creative capabilities utama. P2 merupakan eksperimen lanjutan yang dapat ditunda berdasarkan feasibility dan hasil validasi.

## 5.2 Out of Scope

- Production Racqee UI/UX redesign.
- Perubahan terhadap sistem camera capture Racqee.
- Pengembangan model AI forehand dan backhand baru.
- Apple Watch application.
- HealthKit integration.
- Advanced sports analytics.
- Best Shot Selection berbasis camera burst.
- User authentication.
- Cloud storage.
- Subscription dan monetization.
- Social networking.
- App Store release of Photography Lab.
- Generative AI photo manipulation.

---

# 06. Functional Requirements

## 6.1 Benchmark Photo Library

ID: LAB-LIB-001  
Priority: P0

Photography Lab harus menyediakan library berisi enam foto original Racqee sebagai benchmark awal.

Initial benchmark dataset:

| Asset ID | Source file |
|---|---|
| RAC-BEN-001 | Jessey 01.jpg |
| RAC-BEN-002 | Jessey 02.jpg |
| RAC-BEN-003 | Jessey 03.jpg |
| RAC-BEN-004 | Joy 01.jpg |
| RAC-BEN-005 | Joy 02.jpg |
| RAC-BEN-006 | Joy 03.jpg |

Requirements:

- Menampilkan seluruh sample photos.
- Memilih foto untuk diproses.
- Mengimpor foto tambahan dari iOS Photo Library.
- Menampilkan original image.
- Menampilkan informasi resolusi dan aspect ratio.
- Mempertahankan original file tanpa perubahan.
- Memungkinkan penambahan benchmark photos tanpa mengubah processing engine.

Acceptance criteria:

- Keenam foto dapat dibuka dan diproses.
- Photo orientation ditampilkan dengan benar.
- Foto hasil import dapat menggunakan seluruh processing capabilities.
- Original photo tidak tertimpa oleh hasil pengolahan.

Dataset tambahan diperlukan untuk menguji outdoor courts, night sessions, pencahayaan berbeda, beberapa pemain, variasi pakaian, dan jarak pemain dari kamera.

## 6.2 Basic Photo Adjustments

ID: LAB-ADJ-001  
Priority: P0

| Adjustment | Purpose |
|---|---|
| Exposure | Mengatur tingkat pencahayaan. |
| Brightness | Mengatur kecerahan gambar. |
| Contrast | Mengatur perbedaan tonal. |
| Highlights | Mengontrol area terang. |
| Shadows | Mengontrol area gelap. |
| Saturation | Mengatur intensitas warna. |
| Vibrance | Mengatur intensitas warna secara lebih selektif. |
| Temperature | Mengatur warm dan cool tones. |
| Tint | Mengatur color balance. |
| Sharpness | Mengatur ketajaman. |
| Vignette | Mengatur penggelapan area tepi. |

Requirements:

- Setiap adjustment memiliki slider.
- Nilai parameter ditampilkan secara numerik.
- Setiap parameter dapat dikembalikan ke default.
- Seluruh adjustment dapat di-reset sekaligus.
- Perubahan dapat dilihat melalui live preview.
- Parameter dapat disimpan sebagai bagian dari preset configuration.

Parameter range dan nilai default ditentukan dalam Technical Specification berdasarkan filter implementation yang dipilih.

## 6.3 Auto Enhancement

ID: LAB-ENH-001  
Priority: P0

Auto Enhancement memberikan basic photo correction tanpa membutuhkan manual adjustment.

Processing objectives:

- Improve exposure balance.
- Recover available shadow details.
- Control highlights.
- Improve white balance.
- Maintain natural skin tones.
- Improve overall tonal separation.

Requirements:

- Dapat diaktifkan dan dinonaktifkan.
- Hasil dapat dibandingkan dengan original.
- Tidak otomatis menambahkan creative color grading.
- Dapat digunakan sebelum Signature Looks.
- Tidak mengklaim dapat memulihkan detail yang tidak terekam pada original capture.

## 6.4 Before & After Comparison

ID: LAB-CMP-001  
Priority: P0

Comparison modes:

- Original only.
- Processed only.
- Side-by-side comparison.
- Press-and-hold to view original.
- Comparison dengan framing yang sama.

Original composition dan processed composition juga harus dapat dibandingkan secara terpisah ketika sedang menguji cropping.

Acceptance criteria:

- Pengguna dapat membandingkan hasil tanpa kehilangan edit configuration.
- Original dan processed menggunakan sumber foto yang sama.
- Perbandingan tidak terdistorsi akibat perbedaan preview scaling.

## 6.5 Preset Management

ID: LAB-PRE-001  
Priority: P1

Requirements:

- Apply built-in preset.
- Modify preset parameters.
- Adjust preset intensity.
- Save custom preset.
- Rename custom preset.
- Duplicate preset.
- Reset preset.
- Delete custom preset.
- Export preset configuration.
- Load compatible preset configuration.

Built-in presets tidak boleh tertimpa ketika pengguna melakukan modifikasi.

## 6.6 Batch Preview

ID: LAB-BAT-001  
Priority: P1

Photography Lab harus menyediakan kemampuan menerapkan satu preset pada beberapa benchmark photos secara bersamaan.

Requirements:

- Apply a selected preset to all benchmark images.
- Compare original and processed versions.
- Change selected preset.
- Display preset name and version.
- Export individual processed results.

Batch Preview digunakan untuk menguji konsistensi visual filter, bukan untuk menimpa atau mengedit seluruh original files.

## 6.7 Image Export

ID: LAB-EXP-001  
Priority: P0

Requirements:

- Export processed image.
- Save to Photo Library dengan izin yang sesuai.
- Native iOS Share Sheet.
- JPEG and PNG output.
- Export using available source resolution and selected crop.
- Export preview must match the rendered result.
- Preserve correct image orientation.
- Tidak melakukan upscaling secara otomatis.

Hasil export harus menyertakan seluruh adjustment, look, effect, composition, frame, dan overlay yang sedang aktif dan didukung.

Original photo harus tetap tersedia secara terpisah.

---

# 07. Photo Processing Pipeline

## 7.1 Proposed Processing Architecture

Original Image

↓ Input Normalization

↓ Scene & Subject Analysis (when required)

↓ Basic Correction / Auto Enhancement

↓ Manual Adjustments

↓ Signature Look

↓ Creative Effects

↓ Composition & Crop

↓ Frames & Activity Overlays

↓ Final Rendering

↓ Preview / Export

Pipeline ini merupakan logical processing order. Technical implementation dapat melakukan optimasi atau mengubah urutan internal apabila diperlukan untuk menjaga kualitas dan koordinat image masks.

## 7.2 Processing Requirements

- Original image merupakan immutable source.
- Setiap processing stage dapat diaktifkan atau dinonaktifkan.
- Processing configuration terpisah dari image source.
- Preview rendering menggunakan resolusi yang sesuai dengan perangkat.
- Export rendering menggunakan source image dan final configuration.
- Preview dan export menggunakan logical processing pipeline yang sama.
- Processing tidak boleh mengakumulasi quality loss akibat editing berulang.
- Rendering yang memakan waktu tidak boleh memblokir interaksi utama UI.
- Rendering request lama harus dapat diabaikan ketika parameter baru diberikan.

## 7.3 Processing Configuration

Setiap edit session harus memiliki konfigurasi yang mencakup:

- Schema version.
- Source asset identifier.
- Adjustment parameters.
- Selected look.
- Look version and intensity.
- Active effects and parameters.
- Crop and rotation.
- Frame configuration.
- Overlay configuration.
- Export settings.

Konfigurasi harus serializable agar eksperimen dapat direproduksi dan dipindahkan ke production Racqee.

---

# 08. Signature Looks

## 8.1 Proposed Art Direction

Cinematic Sports Editorial.

Visual characteristics:

- Authentic.
- Cinematic.
- Expressive.
- Analog-inspired.
- Athletic.
- Editorial.
- Minimal.

Signature Looks harus memberikan karakter fotografi yang berbeda tanpa mengubah isi asli foto.

## 8.2 Initial Look Library

| ID | Name | Visual Direction |
|---|---|---|
| LOOK-001 | Classic | Natural, clean, balanced. |
| LOOK-002 | Cinema | Cinematic contrast, cool shadows, warm highlights. |
| LOOK-003 | Vintage | Muted colors, warm tones, analog-inspired contrast. |
| LOOK-004 | Noir | Expressive black-and-white photography. |
| LOOK-005 | Summer | Airy, soft highlights, subtle pastel tones. |
| LOOK-006 | Impact | Bold contrast and modern sports editorial. |

Original merupakan bypass state, bukan Signature Look.

## 8.3 Look Requirements

Setiap Signature Look harus:

- Memiliki identitas visual yang dapat dibedakan.
- Memiliki parameter configuration.
- Mendukung intensity antara 0–100%.
- Dapat digunakan pada seluruh benchmark photos.
- Dapat dikombinasikan dengan composition dan effects.
- Dapat di-reset ke default.
- Memiliki unique identifier dan version.
- Tidak mengubah wajah, tubuh, atau geometri objek.

Intensity 0% harus menonaktifkan pengaruh Look tanpa menonaktifkan adjustment lain yang sedang aktif.

## 8.4 Initial Development Priority

First exploration:

1. Classic.
2. Cinema.
3. Vintage.
4. Noir.

Secondary exploration:

5. Summer.
6. Impact.

Classic, Cinema, Vintage, dan Noir diprioritaskan karena mewakili karakter visual yang cukup berbeda dan relevan dengan referensi awal.

Nilai color grading final harus ditentukan melalui eksperimen. PRD ini tidak menetapkan nilai filter yang belum diuji.

---

# 09. Creative Effects

## 9.1 Spotlight

ID: EFFECT-001  
Priority: P1

Purpose:

Mengarahkan perhatian visual pada pemain dengan selective lighting dan pengaturan area sekitar.

Proposed controls:

- Intensity.
- Spotlight position.
- Radius.
- Feather.
- Background exposure.

Acceptance criteria:

- Pemain tetap terlihat natural.
- Transisi pencahayaan tidak menghasilkan batas kasar.
- Detail penting tetap terlihat.
- Efek tidak menimbulkan pencahayaan yang berlebihan.

## 9.2 Film Grain

ID: EFFECT-002  
Priority: P1

Purpose:

Memberikan tekstur fotografi yang terinspirasi dari analog film.

Proposed controls:

- Grain amount.
- Grain size.
- Grain softness.

Grain harus dapat diterapkan secara konsisten pada preview dan export dengan mempertimbangkan resolusi output.

## 9.3 Depth Blur

ID: EFFECT-003  
Priority: P2

Purpose:

Memisahkan pemain dari background secara visual melalui selective blur.

Requirements:

- Subject segmentation.
- Background blur intensity.
- Mask feathering.
- Original image fallback.

Potential risks:

- Raket ikut ter-blur.
- Bola tidak teridentifikasi.
- Mask artifacts di sekitar pemain.
- Kesalahan pemilihan subjek ketika terdapat beberapa pemain.

Jika subject mask tidak cukup baik, sistem harus menyediakan fallback atau menonaktifkan efek.

## 9.4 Speed Blur

ID: EFFECT-004  
Priority: P2

Purpose:

Menyimulasikan kesan panning photography melalui directional background blur.

Proposed controls:

- Blur intensity.
- Blur direction.
- Subject protection.
- Feathering.

Efek ini merupakan simulated photography effect, bukan hasil pergerakan kamera yang sebenarnya.

## 9.5 Motion Trail

ID: EFFECT-005  
Priority: P2

Purpose:

Menciptakan visual impression dari gerakan pemain atau raket.

Experimental approaches:

A. Single-image simulation.

B. Multi-frame motion compositing.

Single-image simulation dapat dieksplorasi terlebih dahulu menggunakan benchmark photos.

Multi-frame compositing membutuhkan frame berurutan dari gerakan yang sama dan belum menjadi implementation requirement pada versi awal.

## 9.6 Motion Echo

ID: EFFECT-006  
Priority: P2 — Feasibility Research

Purpose:

Menggabungkan beberapa posisi pemain dari satu rangkaian gerakan asli menjadi satu creative photograph.

Dependency:

- Sequential image frames.
- Reliable timestamps.
- Frame alignment.
- Subject segmentation.
- Image compositing.

Motion Echo berbasis gerakan asli tidak dapat divalidasi hanya menggunakan enam foto benchmark apabila hubungan temporal antar-foto belum diketahui.

Tidak diperbolehkan menghasilkan pose baru dan menyatakannya sebagai gerakan asli pemain.

---

# 10. Composition System

## 10.1 Manual Composition

ID: LAB-CROP-001  
Priority: P0

Supported aspect ratios:

- Original.
- 1:1.
- 3:4.
- 4:5.
- 9:16.

Requirements:

- Manual cropping.
- Crop repositioning.
- Zoom within source image.
- Rotation.
- Reset composition.
- Preview final aspect ratio.

## 10.2 Smart Composition

ID: LAB-CROP-002  
Priority: P1

Purpose:

Membantu menemukan komposisi yang lebih menarik menggunakan informasi posisi pemain dan elemen penting fotografi tenis.

Composition considerations:

- Player position.
- Full-body visibility when appropriate.
- Racket visibility.
- Tennis ball visibility when reliably identified.
- Direction of action when available.
- Court geometry.
- Negative space.
- Available source resolution.

## 10.3 Composition Styles

| Style | Direction |
|---|---|
| Balanced | Komposisi natural dengan ruang yang proporsional. |
| Action | Framing yang lebih dekat pada aksi pemain. |
| Editorial | Mempertahankan negative space untuk visual storytelling. |

Smart Composition tidak harus selalu memperbesar pemain.

Jika posisi raket dan bola tidak dapat diketahui secara andal, sistem harus menggunakan conservative cropping atau manual adjustment.

---

# 11. Frames & Activity Overlays

## 11.1 Frame Library

| ID | Name | Priority |
|---|---|---|
| FRAME-001 | Gallery | P1 |
| FRAME-002 | Film Border | P1 |
| FRAME-003 | Date Stamp | P2 |
| FRAME-004 | Editorial | P2 |
| FRAME-005 | Court Diary | P2 |
| FRAME-006 | Contact Sheet | P2 |

Frames harus diterapkan secara non-destructive setelah penentuan komposisi foto.

Configurable properties:

- Border color.
- Border thickness.
- Typography.
- Text visibility.
- Date visibility.
- Branding visibility.
- Layout.

Contact Sheet harus menggunakan foto yang benar-benar tersedia. Jika berasal dari beberapa momen berbeda, hasilnya tidak boleh diklaim sebagai rangkaian satu pukulan.

## 11.2 Activity Overlays

ID: LAB-OVR-001  
Priority: P2

Purpose:

Menggabungkan fotografi dan informasi sesi tenis sebagai creative storytelling.

Initial styles:

- Editorial Stats.
- Glass Stats.
- Minimal Stats.

## 11.3 Prototype Data

Activity Overlays dapat menggunakan contoh data seperti:

- Session duration.
- Detected forehands.
- Detected backhands.
- Captured moments.
- Session date.
- Optional court name.

Seluruh data simulasi harus ditandai sebagai sample data dalam prototype dan hasil export eksperimen.

Pengguna nantinya harus memiliki kontrol atas informasi personal yang ditampilkan.

## 11.4 Future Apple Watch Integration

Integrasi Apple Watch dan HealthKit bukan bagian dari implementation scope Photography Lab.

Overlay architecture sebaiknya dapat menerima data dari sumber lain pada masa mendatang tanpa memerlukan perubahan besar pada layout rendering system.

---

# 12. Prototype Interface

## 12.1 Design Objective

Photography Lab harus memiliki interface yang sederhana, fungsional, dan memungkinkan eksperimen dilakukan dengan cepat.

Tidak diperlukan production-level visual polish.

## 12.2 Required Screens

| Screen | Purpose | Priority |
|---|---|---|
| Photo Library | Memilih benchmark atau imported photo. | P0 |
| Lab Workspace | Menguji image processing. | P0 |
| Preset Manager | Membuat dan menyimpan custom preset. | P1 |
| Batch Preview | Menguji konsistensi preset. | P1 |
| Export Preview | Memeriksa dan menyimpan hasil akhir. | P0 |

## 12.3 Lab Workspace

Required components:

- Photo selector.
- Original image preview.
- Processed image preview.
- Comparison mode.
- Auto Enhance toggle.
- Looks selector.
- Adjustment controls.
- Effects controls.
- Composition controls.
- Frames and overlays controls.
- Reset action.
- Export action.

Control yang belum diimplementasikan tidak boleh memberikan kesan seolah-olah sudah berfungsi.

Prototype UI harus memperlihatkan processing state, error state, dan unavailable features secara jelas.

## 12.4 Internal-Only Controls

- Numeric parameter inspector.
- Preset configuration inspector.
- Processing duration.
- Preview resolution.
- Export resolution.
- Subject mask preview when applicable.
- Debug information.
- Preset configuration export.

Internal tools tidak otomatis menjadi bagian dari production Racqee.

---

# 13. Technical Requirements

## 13.1 Proposed Technology Stack

| Technology | Purpose |
|---|---|
| Swift | Native application development. |
| SwiftUI | Prototype interface. |
| Core Image | Image processing pipeline. |
| Vision | Subject and pose analysis experiments. |
| CIColorCube / LUT | Custom color grading experiments. |
| Core Graphics | Frame and overlay rendering. |
| PhotosUI / PhotoKit | Photo import and saving. |
| Metal | Optional performance optimization. |
| Codable / JSON | Preset serialization. |
| XCTest | Automated testing. |

Pemilihan API spesifik dan minimum iOS deployment target ditetapkan setelah technical planning dan review compatibility dengan production Racqee.

## 13.2 Proposed Architecture

- App
- Models
- Resources
  - BenchmarkPhotos
  - LUTs
- PhotographyEngine
  - Core
  - Adjustments
  - Enhancement
  - ColorGrading
  - Presets
  - Composition
  - Segmentation
  - Effects
  - Rendering
- CreativeStudio
  - Frames
  - Overlays
- Features
  - PhotoLibrary
  - LabWorkspace
  - PresetManager
  - BatchPreview
  - ExportPreview
- Services
  - PhotoImport
  - PhotoExport
  - PresetStorage
- Tests

## 13.3 Architecture Principles

- Separate UI from image processing logic.
- Reusable processing modules.
- Independent processing stages.
- Versioned preset configurations.
- Testable image processing.
- Local-first processing.
- Minimal external dependencies.
- No production Racqee dependency during initial development.

## 13.4 Performance Requirements

- Responsive parameter adjustment.
- Downsampled interactive preview.
- Full-quality export based on available source image.
- Avoid unnecessary image conversion.
- Avoid redundant processing.
- Cache reusable rendering resources.
- Handle processing cancellation.
- Monitor processing duration and memory usage.

Specific latency and memory targets will be established after testing on representative iPhone hardware.

## 13.5 Privacy Requirements

- Photo processing dilakukan secara lokal sebagai pendekatan default.
- Tidak mengunggah benchmark photos ke external services.
- Menggunakan photo access yang diperlukan saja.
- Tidak mengumpulkan data kesehatan dalam prototype.
- Menggunakan benchmark photos sesuai izin pemilik foto.
- Menghindari penyertaan metadata lokasi yang tidak diperlukan pada hasil export.

---

# 14. Acceptance Criteria

## 14.1 Functional Acceptance

| Requirement | Expected Result |
|---|---|
| Photo Library | Seluruh benchmark photos dapat dipilih. |
| Photo Import | Imported photos dapat diproses. |
| Adjustments | Seluruh parameter yang tersedia berfungsi. |
| Auto Enhancement | Dapat diterapkan dan dinonaktifkan. |
| Signature Looks | Menghasilkan karakter visual yang berbeda. |
| Intensity | Look intensity 0–100% berfungsi. |
| Comparison | Original dan processed dapat dibandingkan. |
| Reset | Seluruh processing dapat dikembalikan ke kondisi awal. |
| Batch Preview | Satu preset dapat diuji pada beberapa foto. |
| Preset Management | Custom preset dapat disimpan dan digunakan kembali. |
| Composition | Supported aspect ratios menghasilkan crop yang benar. |
| Export | Hasil dapat disimpan dan dibagikan. |

## 14.2 Technical Acceptance

- Original image tidak mengalami perubahan.
- Processing configuration yang sama dapat menghasilkan output yang konsisten.
- Preview dan export memiliki karakter visual yang sesuai.
- Export tidak mengalami unintended stretching.
- Tidak terjadi crash selama benchmark testing.
- Tidak ada processing logic utama yang terikat langsung pada SwiftUI View.
- Masking failure memiliki fallback.
- Unsupported feature states ditangani dengan benar.
- Preset yang disimpan dapat dimuat kembali setelah aplikasi dibuka ulang.
- Seluruh mandatory automated tests berhasil.

## 14.3 Visual Acceptance

- Hasil processed memiliki nilai fotografi yang lebih baik berdasarkan evaluasi.
- Natural skin tones tetap terjaga.
- Tidak terdapat unintended color artifacts.
- Tidak terdapat masking artifacts yang mengganggu.
- Important action elements tidak terpotong tanpa alasan.
- Creative effects terlihat intentional.
- Frame dan overlay tidak mengganggu fokus utama foto.
- Keaslian momen tetap dipertahankan.

Visual acceptance membutuhkan review Product Management dan Photography Art Direction, bukan hanya automated testing.

---

# 15. Development Roadmap

## Phase 01 — Project Foundation

Priority: P0

Deliverables:

- Independent Xcode project.
- Benchmark photo library.
- Photo import.
- Image model.
- Core image processing pipeline.
- Original and processed preview.
- Non-destructive configuration.
- Basic image export.

Exit criteria:

Original photos dapat dipilih, diproses menggunakan pipeline dasar, dibandingkan, dan diekspor tanpa mengubah source file.

## Phase 02 — Photography Foundation

Priority: P0

Deliverables:

- Basic photo adjustments.
- Auto Enhancement.
- Before & After tools.
- Manual crop.
- Aspect ratio selection.
- Reset controls.
- Rendering diagnostics.

Exit criteria:

Photography Lab dapat digunakan untuk menemukan kombinasi basic photo adjustments yang memberikan hasil lebih baik.

## Phase 03 — Signature Looks

Priority: P1

Deliverables:

- Classic.
- Cinema.
- Vintage.
- Noir.
- Summer.
- Impact.
- Look intensity.
- Preset Manager.
- Batch Preview.
- Preset configuration export.

Exit criteria:

Setiap implemented Look dapat diuji pada seluruh benchmark photos, dimodifikasi, disimpan, dan direproduksi.

## Phase 04 — Creative Photography

Priority: P1–P2

Deliverables:

- Smart Composition.
- Spotlight.
- Film Grain.
- Depth Blur experiment.
- Speed Blur experiment.
- Simulated Motion Trail experiment.
- Motion Echo feasibility assessment.

Exit criteria:

Setiap effect menghasilkan output yang dapat dievaluasi atau memiliki documented feasibility limitation.

## Phase 05 — Frames & Overlays

Priority: P1–P2

Deliverables:

- Gallery Frame.
- Film Frame.
- Date Stamp.
- Editorial templates.
- Activity Overlay experiments.
- Final composition export.

Exit criteria:

Foto dapat dikombinasikan dengan supported frames dan sample overlays tanpa mengganggu image processing pipeline.

## Phase 06 — Product Validation

Deliverables:

- Before & After benchmark.
- Visual quality assessment.
- Performance assessment.
- User preference testing.
- Approved feature shortlist.
- Known limitations.
- Designer handoff brief.
- Production integration requirements.

Exit criteria:

Tim memiliki bukti visual dan teknis yang cukup untuk menentukan fitur yang layak dibawa ke production Racqee.

---

# 16. Validation Framework

## 16.1 Benchmark Method

Setiap Signature Look diuji terhadap seluruh benchmark photos menggunakan configuration yang terdokumentasi.

Initial evaluation variations:

- A — Original.
- B — Auto Enhancement only.
- C — Composition only.
- D — Auto Enhancement + Composition.
- E — Enhancement + Composition + Signature Look.
- F — Signature Look + Creative Effect.
- G — Complete creative style with frame.

Controlled comparisons diperlukan agar tim dapat mengetahui komponen mana yang memberikan peningkatan visual paling berarti.

## 16.2 Internal Photography Evaluation

Setiap hasil dinilai menggunakan skala 1–5.

| Criteria | Evaluation |
|---|---|
| Composition | Apakah framing mendukung momen permainan? |
| Color Quality | Apakah color grading terlihat konsisten? |
| Lighting | Apakah pencahayaan mendukung fokus foto? |
| Subject Clarity | Apakah aksi pemain terlihat jelas? |
| Authenticity | Apakah momen asli tetap terjaga? |
| Artistic Value | Apakah foto memiliki karakter visual? |
| Share-readiness | Apakah foto siap dibagikan? |

Scoring guideline:

1 — Unacceptable.

2 — Needs major improvement.

3 — Acceptable but needs refinement.

4 — Strong result.

5 — Excellent result.

## 16.3 User Preference Testing

Proposed primary question:

“Which of these photos would you actually share on your social media?”

Additional questions:

- Which version feels most authentic?
- Which photography style do you prefer?
- Would you share this without editing it again?
- Which creative effects improve the photo?
- Which elements feel unnecessary?
- Would you use this feature in Racqee?

Urutan penampilan foto sebaiknya diacak untuk mengurangi presentation bias.

User testing awal bersifat exploratory dan tidak digunakan untuk mengklaim representasi seluruh pengguna Racqee.

## 16.4 Proposed Feature Approval Gate

Sebuah fitur dapat dipertimbangkan untuk production apabila:

- Functional acceptance terpenuhi.
- Tidak memiliki critical technical issue.
- Tidak memiliki critical authenticity issue.
- Memberikan peningkatan visual pada lebih dari satu foto.
- Bekerja pada benchmark dataset yang representatif.
- Memperoleh positive user preference.
- Memiliki performance yang dapat diterima.
- Memiliki reusable implementation.
- Disetujui oleh Product Management.

Target kuantitatif user preference ditetapkan sebelum formal testing dan dapat diperbarui berdasarkan ukuran sampel.

---

# 17. Definition of Done

Photography Lab v1.0 dianggap selesai apabila:

- Seluruh P0 requirements telah terpenuhi.
- P1 requirements telah diimplementasikan atau memiliki keputusan penundaan yang terdokumentasi.
- Setiap P2 feature memiliki status eksperimen yang jelas.
- Original photos tetap terjaga.
- Photography processing engine dapat digunakan kembali.
- Signature Looks memiliki versioned configuration.
- Benchmark results tersedia.
- Technical limitations terdokumentasi.
- Performance results tersedia.
- Visual validation telah dilakukan.
- Terdapat approved feature shortlist.
- Designer handoff material tersedia.
- Tidak ada critical blocker yang belum ditangani.

Penyelesaian Photography Lab tidak secara otomatis berarti seluruh fitur prototype disetujui untuk production.

---

# 18. Future Considerations

Potential future initiatives:

- Production Racqee Studio.
- One-tap creative styles.
- Adaptive photo enhancement.
- Personalized photography preferences.
- Best Shot Selection.
- Multi-frame motion photography.
- Automatic session recap.
- Apple Watch companion application.
- Real activity overlays.
- Additional sports photography support.

## Production Integration Requirements

Sebelum integrasi dimulai:

1. Final photography styles dipilih.
2. Processing configuration disetujui.
3. Technical architecture production ditinjau.
4. Production feature scope ditetapkan.
5. Designer merancang user flow.
6. Production PRD disetujui.
7. Development dan QA planning diselesaikan.

---

# 19. Product Decisions & Open Questions

## Agreed Decisions

| Decision ID | Decision | Status |
|---|---|---|
| RAC-PD-001 | Develop an independent Photography Lab before production integration. | Agreed |
| — | Use original Racqee photos as the primary benchmark. | Agreed |
| — | Validate real processing results before production UI/UX design. | Agreed |
| — | Keep Racqee focused on photography and entertainment. | Agreed |
| — | Treat Apple Watch integration as a future initiative. | Agreed |

## Proposed Decisions

- Use native SwiftUI and Core Image.
- Use Cinematic Sports Editorial as the initial art direction.
- Develop six initial Signature Looks.
- Use a modular and non-destructive processing pipeline.
- Prioritize photography foundation before creative effects.
- Use versioned and exportable preset configurations.

## Open Questions

| Question | Resolution Stage |
|---|---|
| Minimum supported iOS version? | Technical Planning |
| Representative target iPhone devices? | Technical Planning |
| Original Racqee capture resolution and format? | Technical Planning |
| Existing production image processing architecture? | Technical Planning |
| Does Racqee retain sequential capture frames? | Motion Effect Research |
| Final color grading parameters? | Visual Exploration |
| Which Looks should enter production? | Product Validation |
| Which effects are sufficiently reliable? | Product Validation |
| Which activity information is already available? | Future Overlay Planning |
| What is the final production user flow? | Designer Collaboration |

---

# 20. Document Revision History

| Version | Date | Description |
|---|---|---|
| 1.0 | 27 November 2026 | Initial PRD draft defining Photography Lab objectives, scope, functional requirements, technical direction, development roadmap, and validation framework. |
| 1.0 | 27 November 2026 | Product Owner approval for prototype development; approval status updated for Markdown export. No scope change. |

**End of Document**

Racqee Product Management  
Your game. Your style. Your story.
