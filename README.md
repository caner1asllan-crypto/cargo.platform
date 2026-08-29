# CarGo Production V1

CarGo, profesyonel rent-a-car işletmelerinin filolarını müşterilerle buluşturan bağımsız araç kiralama marketplace platformudur. CarGo araç sahibi değildir; müşteri deneyimini, rezervasyonu, doğrulamayı, ödeme orkestrasyonunu ve operasyon kayıtlarını yönetir.

Bu repository üç ürün yüzeyini ve provision edilebilir backend sözleşmesini içerir:

- **CarGo Customer:** Flutter tabanlı iOS/Android müşteri uygulaması.
- **CarGo Business:** rent-a-car işletmeleri için responsive Next.js portalı.
- **CarGo Admin:** CarGo operasyon, destek ve finans rolleri için responsive Next.js portalı.
- **Backend blueprint:** Supabase Auth + PostgreSQL/RLS + Edge Function adaptörleri + private object storage migration'ları.

> **Production sınırı:** Customer uygulaması ve portallar staging/demo veriyle çalışır. PostgreSQL şeması ve Edge Function'lar provision edilmeye hazırdır ancak bu repository bir uzak Supabase projesine bağlı değildir. Gerçek ödeme, KYC, GPS ve keyless sağlayıcı hesapları/sözleşmeleri yoktur; bu entegrasyonlar bağlıymış gibi gösterilmez.

## Ürün kapsamı

- CarGo markalı splash ve yalnızca ilk kurulumda çalışan Türkiye → Doğu Anadolu → Van → Van şehir merkezi geçişi
- Mapbox tabanlı gerçek harita, Van hizmet alanı, GeoJSON kaynakları ve marker clustering
- Van'ın 15 farklı noktasına dağıtılmış demo araçlar
- Model hissi veren, cache'lenen araç marker'ları; marker seçimi ve premium araç önizleme sheet'i
- En az altı görseli destekleyen araç galerisi ve sağlayıcı bilgisi
- Şanzıman, segment, yakıt, fiyat ve araç özelliği filtreleri
- Sürücü doğrulama engeli ve CarGo Güven Merkezi
- Paket/fiyat özeti, rezervasyon ve mock ödeme akışı
- Mock araç bağlantısı, kilit açma, aktif kiralama ve teslim kontrol listesi
- Rezervasyonlar, cüzdan, favoriler, profil ve destek ekranları
- Loading, skeleton, empty, error ve retry durumları
- Sunum sırasında başarı/hata senaryolarını değiştiren gizli Demo Mode

## Teknoloji ve desteklenen platformlar

| Bileşen | Sürüm / tercih |
| --- | --- |
| Flutter | `3.44.8` stable |
| Dart | `3.12.2` (null-safe) |
| State management | `flutter_riverpod 2.6.1` |
| Navigation | `go_router 17.5.0` |
| Harita | `mapbox_maps_flutter 2.28.2` |
| Yerel durum | `shared_preferences 2.5.5` |
| Tipografi | Inter |
| iOS | minimum iOS 14.0 |
| Android | minimum API 24; Java/Kotlin hedefi JDK 17 |

Mapbox Maps SDK daha eski Android sürümlerini destekleyebilse de bu projenin Flutter `3.44.8` toolchain'i ve native build ayarı minimum API 24 kullanır. Dolayısıyla üretilen uygulama API 21–23 cihazlara kurulamaz. Alt sınırı düşürmek ayrı bir uyumluluk çalışması, plugin doğrulaması ve gerçek cihaz testi gerektirir.

## Mimari

Uygulama feature-first bir yapı ile repository/service sınırlarını birlikte kullanır:

```text
lib/
  main.dart                         # ProviderScope ve Mapbox token kurulumu
  app/
    app.dart                        # MaterialApp.router
    app_config.dart                 # dart-define yapılandırması
    demo_controller.dart            # sunum akışı durumları
  core/
    constants/                      # renk, ölçü, hareket ve asset sabitleri
    routing/                        # GoRouter ve beş sekmeli uygulama shell'i
    theme/                          # Material 3, Inter ve CarGo tasarım sistemi
    widgets/                        # ortak button/card/state/loading bileşenleri
  data/
    models/                         # immutable domain modelleri ve enum'lar
    repositories/                   # abstract interface sözleşmeleri
      mock/                         # çalışan in-memory implementasyonlar
    services/                       # GPS, bağlantı ve araç erişimi sınırları
      mock/                         # çalışan telematik simülasyonları
    mock/
      mock_data.dart                # merkezi demo katalogu
      mock_backend_state.dart       # repository'lerin ortak in-memory durumu
    providers.dart                  # Riverpod dependency wiring
  features/
    splash/ onboarding/ auth/ map/ vehicle/
    verification/ booking/ payment/ rental/
    reservations/ wallet/ profile/ support/

assets/
  branding/
  vehicles/
  icons/
  images/
  fonts/

test/
  data/                             # repository ve service testleri
  features/                         # feature/widget davranış testleri
```

Temel veri akışı şöyledir:

```text
Feature UI
  → Riverpod provider (`lib/data/providers.dart`)
  → repository/service interface
  → mock veya gelecekteki production implementation
  → model / stream / DataException
```

Ürün ekranları araç ve kullanıcı verisini repository provider'larından alır. Yalnızca gizli sunum kontrolü, bütün araçlara status override uygulayabilmek için merkezi `MockData.vehicles` listesini kullanır. Demo kayıtları `MockBackendState` altında paylaşılır; favori, doğrulama, rezervasyon, ödeme ve aktif kiralama değişiklikleri repository'ler üzerinden aynı oturuma yansır.

### Repository sözleşmeleri

| Sözleşme | Mevcut implementasyon | Sorumluluk |
| --- | --- | --- |
| `VehicleRepository` | `MockVehicleRepository` | Araç listesi, filtre, detay ve favoriler |
| `ProviderRepository` | `MockProviderRepository` | Rent a car sağlayıcıları |
| `AuthRepository` | `MockAuthRepository` | OTP challenge, demo oturum ve profil |
| `VerificationRepository` | `MockVerificationRepository` | KYC adımları ve sürücü uygunluğu |
| `PricingRepository` | `MockPricingRepository` | 1/3/6/24 saat paketleri ve fiyat teklifi |
| `BookingRepository` | `MockBookingRepository` | Rezervasyon oluşturma, onay ve iptal |
| `PaymentRepository` | `MockPaymentRepository` | Demo yöntemler ve ödeme sonucu |
| `RentalRepository` | `MockRentalRepository` | Kiralamayı hazırlama, başlatma ve tamamlama |
| `WalletRepository` | `MockWalletRepository` | Bakiye, promosyon ve cüzdan özeti |

Telematik tarafında UI şu değiştirilebilir sınırları kullanır:

- `VehicleLocationService`: `getLatestPositions()` ve `watchPositions()` ile konum sağlar.
- `VehicleConnectivityProvider`: sağlayıcı kimliği, capability set'i ve bağlantı yaşam döngüsünü yönetir.
- `VehicleTelemetryService`: yakıt, menzil ve kilometre snapshot'larını provider bağımsız sunar.
- `VehicleAccessService`: `unlockVehicle`, `lockVehicle` ve `VehicleAccessState` stream'ini sunar.
- `CargoApiClient` + `ApiTransport`: gerçek repository adaptörleri için HTTPS, bearer token, idempotency ve typed envelope sınırıdır.

## Kurulum

### Ön koşullar

- Flutter `3.44.8` stable ve beraberindeki Dart `3.12.2`
- Git ve internete erişim; ilk kurulumda pub, Gradle ve Swift Package Manager bağımlılıkları indirilir
- Android için Android Studio/SDK, platform-tools, API 24+ emulator veya cihaz ve JDK 17
- iOS için macOS, güncel Xcode, Xcode Command Line Tools ve iOS 14+ simulator veya cihaz
- Fiziksel iOS cihazı/release build için geçerli Apple Development Team ve code signing ayarı

Bu repository Mapbox iOS bağımlılıklarını Flutter'ın Swift Package Manager entegrasyonu ile çözer; projede `Podfile` bulunmaz. Ortamınız SPM entegrasyonunu devre dışı bırakıyorsa Flutter'ın native plugin kurulum yönergelerine göre ek yapılandırma gerekebilir.

Kurulumu doğrulayın ve paketleri alın:

```bash
flutter --version
flutter doctor -v
flutter pub get
```

Beklenen SDK çıktısı Flutter `3.44.8`, Dart `3.12.2` olmalıdır. Farklı bir Flutter sürümü ile lockfile veya native build dosyaları değişebilir.

## Mapbox erişim anahtarı

Uygulama public Mapbox access token'ını yalnızca build/run sırasında alır. Token source code'a yazılmaz:

- `AppConfig.mapboxAccessToken`, `String.fromEnvironment('MAPBOX_ACCESS_TOKEN')` kullanır.
- `main.dart`, değer boş değilse `MapboxOptions.setAccessToken(...)` çağırır.
- Token verilmezse uygulama çökmez; kontrollü harita fallback'i ve aşağıdaki araç listesi çalışmaya devam eder. Gerçek harita, Van detayları, hizmet alanı ve marker layer'ları için token zorunludur.

Mapbox hesabınızdan public (`pk...`) token oluşturduktan sonra shell oturumunda tutun:

```bash
export CARGO_MAPBOX_TOKEN='YOUR_PUBLIC_TOKEN'
flutter run --dart-define=MAPBOX_ACCESS_TOKEN="$CARGO_MAPBOX_TOKEN"
```

Token'ı `lib/`, native manifest/plist dosyaları veya version control altındaki başka bir dosyaya eklemeyin. IDE üzerinden çalıştırıyorsanız aynı argümanı run configuration'ın additional arguments alanına ekleyin:

```text
--dart-define=MAPBOX_ACCESS_TOKEN=YOUR_PUBLIC_TOKEN
```

Harita implementasyonu `lib/features/map/map_screen.dart` içindedir. Van hizmet alanı `cargo-service-area` GeoJSON source/fill layer'ı, araçlar ise cluster açık `cargo-vehicles` source'u üzerinden çizilir. Intro ekranı aynı token ile Mapbox dark style üzerinde Van polygon'u ve kademeli kamera animasyonunu çalıştırır.

## Uygulamayı çalıştırma

Bağlı hedefleri görün:

```bash
flutter devices
```

Android emulator veya cihaz:

```bash
flutter run -d <android-device-id> \
  --dart-define=MAPBOX_ACCESS_TOKEN="$CARGO_MAPBOX_TOKEN"
```

iOS simulator veya cihaz:

```bash
flutter run -d <ios-device-id> \
  --dart-define=MAPBOX_ACCESS_TOKEN="$CARGO_MAPBOX_TOKEN"
```

Android manifest'inde internet, konum, kamera ve seçili fotoğraf izinleri; iOS `Info.plist` içinde konum, kamera ve fotoğraf kullanım açıklamaları hazırdır. Android cleartext trafiği ve uygulama backup'ı kapalıdır. Simulator konumu test edilirken Van civarında bir custom location seçmek deneyimi kolaylaştırır.

İlk tamamlanan intro `SharedPreferences` içinde `cargo_intro_seen` anahtarıyla kaydedilir. Sonraki açılışlarda splash doğrudan haritaya gider. Intro'yu yeniden görmek için test uygulamasını cihazdan kaldırıp yeniden kurun veya uygulama verisini temizleyin; bu işlem cihazdaki tüm CarGo demo durumunu da siler.

## Demo kullanıcı ve giriş

Sunum akışında alanlar önceden doldurulur:

| Alan | Değer |
| --- | --- |
| Telefon ekranı | `+90 555 123 45 67` |
| Ekrandaki demo OTP | `246810` |
| Profil | `Caner Aslan` |
| Mock domain hesabı telefonu | `+90 555 555 65 65` |
| Başlangıç sürücü durumu | `Doğrulama Gerekli` — `%72` |
| Demo kart | `•••• •••• •••• 4242` |

Authentication ekranları doğrudan `AuthRepository` sözleşmesini kullanır: telefon ekranı `requestOtp()`, OTP ekranı `verifyOtp()`, profil ekranı ise `updateProfile()` çağırır. UI ve mock repository aynı `demoOtpCode` kaynağını kullanır; yeniden kod gönderme ve çıkış sonrası tekrar oturum açma senaryoları da çalışan akışın parçasıdır. Gerçek auth entegrasyonunda provider wiring'i production repository ile değiştirilir; ekranların yeniden yazılması gerekmez.

Karşılama ekranındaki **Demo haritayı keşfet** seçeneği authentication UI'ını atlayarak haritaya geçer. `MockBackendState` oturumu başlangıçta doğrulanmamış Caner Aslan profiliyle hazırlar; bu sayede profil ve doğrulama senaryosu backend olmadan gösterilebilir.

## Uçtan uca demo senaryosu

1. Uygulamayı Mapbox token ile başlatın.
2. İlk kurulumda splash ve Türkiye → Van animasyonunu izleyin.
3. **Devam Et** ile telefon ekranına girin, ekrandaki `246810` OTP'sini kullanın ve profili tamamlayın.
4. Van haritasında 15 aracı, hizmet alanını ve yakın araç sheet'ini gösterin.
5. `65 CG 001` plakalı beyaz **Renault Clio Touch** aracını seçin; preview sheet'ten **Aracı İncele** ile galeri ve detaylara geçin.
6. **Rezerve Et** seçeneğine basın. Doğrulanmamış sürücü için rezervasyon başlamaz ve doğrulama modalı açılır.
7. **Doğrulamayı Başlat** ile CarGo Güven Merkezi'nde kalan doğrulamayı tamamlayın.
8. Araca dönün; başlangıç zamanı ile 1/3/6/24 saat paketlerinden birini seçip fiyat özetine ilerleyin.
9. Demo Visa `4242` ile mock ödemeyi tamamlayın. Başarılı rezervasyon sonrası **Araca Git** akışına geçin.
10. **Aracı Aç** ile bağlantı ve kilit açma simülasyonunu çalıştırın, ardından kiralamayı başlatın.
11. Aktif kiralamada araç bulma, yol tarifi, destek ve hasar bildirme aksiyonlarını gösterin.
12. **Kiralamayı Bitir** ile kontrol listesini tamamlayın, ön/arka teslim fotoğrafı simülasyonunu ekleyin ve aracı kilitleyerek başarı ekranına ulaşın.

## Gizli Demo Mode

Demo Mode normal menülerde görünmez. Erişim:

1. Alt navigasyondan **Profil** sekmesine gidin.
2. Profil kartındaki avatara uzun basın.
3. Açılan **Demo Mode** ekranından senaryoyu değiştirin.

Kontroller:

- **Onaylı sürücü:** doğrulama engelini açar/kapatır.
- **Ödeme başarısız:** `MockPaymentRepository` sonucunu failed/succeeded yapar.
- **Araç erişimi başarısız:** bağlantı hatası ve retry durumunu tetikler.
- **Araçlar müsait:** 15 aracı haritada gösterir veya hepsini `offline` override ile gizleyip empty state'i açar.
- **Demo Ayarlarını Sıfırla:** başlangıç durumuna döner; kullanıcı doğrulanmamış, ödeme ve araç erişimi başarılı, araçlar müsait olur.

Bu ayarlar `DemoModeController` → `MockBackendState.applyDemoSettings()` üzerinden repository katmanına uygulanır ve yalnızca process belleğinde yaşar; uygulama yeniden başlatılınca sıfırlanır. `CARGO_DEMO_MODE` yalnız debug build'lerde varsayılan olarak açıktır. Release build'de varsayılan kapalıdır; ayrıca `--dart-define=CARGO_DEMO_MODE=false` verilmesi release komutlarında açıkça önerilir.

## Demo araç kataloğu

Merkezi katalog `lib/data/mock/mock_data.dart` içindedir. `MockVehicleRepository` varsayılan olarak yalnızca `available` durumundaki araçları döndürür.

| # | Araç | Renk | Demo konumu |
| ---: | --- | --- | --- |
| 1 | Renault Clio Touch | Beyaz | Ferit Melen Havalimanı |
| 2 | Renault Clio Icon | Gri | İpekyolu |
| 3 | Fiat Egea Urban | Beyaz | Beşyol |
| 4 | Fiat Egea Easy | Gri | Cumhuriyet Caddesi |
| 5 | Hyundai i20 Style | Beyaz | Maraş Caddesi |
| 6 | Hyundai i20 Elite | Siyah | Edremit |
| 7 | Opel Corsa Elegance | Beyaz | Edremit Sahili |
| 8 | Peugeot 208 Allure | Gri | Van AVM |
| 9 | Renault Megane Sedan Touch | Beyaz | YYÜ / Tuşba |
| 10 | Toyota Corolla Dream | Beyaz | İskele |
| 11 | Citroën C3 Feel Bold | Gri | Şabaniye |
| 12 | Volkswagen Polo Life | Beyaz | Van Şehir Merkezi |
| 13 | Dacia Sandero Stepway | Beyaz | Bostaniçi |
| 14 | Ford Focus Titanium | Gri | Hacıbekir |
| 15 | Renault Captur Icon | Siyah | Kalecik / Tuşba |

Her kayıt benzersiz koordinat, plaka, sağlayıcı, segment, yakıt, şanzıman, yıl, fiyatlar, yakıt seviyesi, menzil, kilometre, rating, durum, özellikler ve `VehicleImageGallery` taşır. Araçlar dört mock sağlayıcıya dağılmıştır: Van Premium Rent a Car, Artemis Rent, LakeVan Mobility ve Rota 65 Rent a Car.

Fiyatlar araç bazında 1/3/6/24 saat için değişir. `PricingPackage.isDemoPrice` ve `PriceBreakdown.isDemoPrice` alanları bunların ticari teklif olmadığını model seviyesinde de belirtir. Quote hesabı mevcut mock'ta paket fiyatına ₺39 hizmet bedeli ve ara toplam üzerinden `%20` vergi ekler; teklif 10 dakika geçerlidir.

## Marka ve asset değiştirme

### CarGo logosu

Logo dosyası:

```text
assets/branding/cargo_logo.png
```

En güvenli değişiklik, aynı path ve dosya adı korunarak PNG'nin yenisiyle değiştirilmesidir. Bu path uygulama widget'ları, `AppAssets`, launcher icon ve native splash yapılandırmasında kullanılır. Görsel değiştikten sonra native çıktıları yeniden üretin:

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

Dosya adını değiştirirseniz `lib/core/constants/app_assets.dart`, doğrudan asset referansları ve `pubspec.yaml` içindeki `flutter_launcher_icons` / `flutter_native_splash` ayarlarının tamamını güncelleyin.

### Araç galerileri

Mevcut altı demo görseli şuradadır:

```text
assets/vehicles/demo_clio/
  front.png
  rear.png
  right.png
  left.png
  front_interior.png
  rear_interior.png
```

`VehicleImageGallery` şu zorunlu alanları destekler: `front`, `rear`, `right`, `left`, `frontInterior`, `rearInterior`. `dashboard` ve `trunk` opsiyoneldir. Mevcut 15 mock araç demo boyunca aynı `MockData.demoGallery` setini kullanır.

Plaka/araç bazlı gerçek görsele geçmek için:

1. `assets/vehicles/<vehicle-id>/` altında aynı isim düzeniyle optimize edilmiş görseller oluşturun.
2. Yeni klasörü `pubspec.yaml` asset listesine ekleyin; Flutter klasör asset tanımları alt klasörleri otomatik olarak recursive paketlemeyebilir.
3. `lib/data/mock/mock_data.dart` veya gelecekteki API mapper'ında araca özel `VehicleImageGallery` atayın.
4. `flutter pub get` çalıştırıp galeri, preview, rezervasyon ve favori kartlarında görselleri test edin.

## Gerçek backend entegrasyonu

UI'ı yeniden yazmadan production servislere geçmek için ilgili interface'i implement edin ve `lib/data/providers.dart` içindeki dependency wiring'i değiştirin:

- Araç katalogu/arama için `VehicleRepository`
- Firma bilgileri için `ProviderRepository`
- SMS/OTP ve kullanıcı oturumu için `AuthRepository`
- KYC sağlayıcısı için `VerificationRepository`
- Dinamik fiyat motoru için `PricingRepository`
- Rezervasyon yönetimi için `BookingRepository`
- PCI uyumlu ödeme orkestrasyonu için `PaymentRepository`
- Aktif kiralama yaşam döngüsü için `RentalRepository`
- Cüzdan ve promosyonlar için `WalletRepository`

Production implementasyonları API DTO'larını mevcut domain modellerine map etmeli, backend kimliklerini korumalı ve beklenen hataları `DataException` ailesine dönüştürmelidir. Riverpod provider'ları interface tipinde olduğu için feature ekranları mock veya production kaynağını bilmez.

### GPS entegrasyonu

Arvento, generic GPS veya başka bir telematik kaynağı için `VehicleLocationService` implementasyonu ekleyin. Yeni servis son konumları ve canlı stream'i `VehiclePosition` olarak döndürmeli; `vehicleLocationServiceProvider` yeni implementasyona bağlanmalıdır. Konumu doğrudan map widget içine hardcode etmeyin.

### Keyless / OEM entegrasyonu

Bağlantı katmanında OEM/telematik adaptörü `VehicleConnectivityProvider` implement etmelidir. Kilit komutları ise UI'a yalnızca `VehicleAccessService` üzerinden sunulmalıdır. Böylece bağlantı kurma, capability kontrolü, timeout, retry, lock/unlock ve state stream'i tek bir güvenli sınırda kalır. Production geçişinde `vehicleConnectivityProvider` ve `vehicleAccessServiceProvider` wiring'i değiştirilir; ekranlar doğrudan OEM SDK'sına bağımlı olmaz.

## Ödeme güvenliği

`MockPaymentRepository` yalnızca in-memory `PaymentTransaction` üretir. Demo Visa `4242`, Apple Pay ve Google Pay seçenekleri görsel/senaryosal kayıtlardır:

- banka veya PSP isteği yapılmaz,
- kart bilgisi toplanmaz veya saklanmaz,
- provizyon/tahsilat/iade gerçekleşmez,
- Apple Pay ve Google Pay native sheet'i açılmaz.

Production ödeme entegrasyonunda secret key mobil uygulamaya konmamalı; ödeme oturumu ve doğrulama backend üzerinden yürütülmeli, webhook sonucu idempotent biçimde rezervasyona işlenmelidir.

## Kalite kontrolü ve testler

Tüm kontrolleri repository kökünden çalıştırın:

```bash
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

Test paketi şu davranışları kapsar:

- uygulamanın markalı splash ile açılması,
- repository'nin Van'a dağıtılmış 15 eksiksiz araç döndürmesi,
- filtre ve demo araç status override'ları,
- harita listesinden araç seçilince preview sheet açılması,
- doğrulanmamış sürücünün rezervasyon oluşturamaması,
- doğrulanmış sürücü için fiyat/rezervasyon hesabı,
- başarılı ve başarısız mock ödeme,
- 15 GPS pozisyonu,
- başarılı ve recoverable-failure araç kilidi açma,
- aktif kiralamanın checklist/fotoğraf path'leri ile tamamlanması,
- cüzdan ve promosyon davranışı.

Native debug build örnekleri:

```bash
flutter build apk --debug \
  --dart-define=MAPBOX_ACCESS_TOKEN="$CARGO_MAPBOX_TOKEN"

flutter build ios --simulator --debug \
  --dart-define=MAPBOX_ACCESS_TOKEN="$CARGO_MAPBOX_TOKEN"
```

Release çıktısı için:

```bash
flutter build appbundle --release \
  --dart-define=MAPBOX_ACCESS_TOKEN="$CARGO_MAPBOX_TOKEN"

flutter build ios --release --no-codesign \
  --dart-define=MAPBOX_ACCESS_TOKEN="$CARGO_MAPBOX_TOKEN"
```

Android release artık debug anahtarı kullanmaz. `android/key.properties` yoksa unsigned release doğrulaması üretilebilir; Play Console'a yüklenebilir AAB için aşağıdaki signing adımları zorunludur. `--no-codesign` ile oluşturulan iOS build yalnızca source/native derleme doğrulamasıdır; cihaz/App Store dağıtımı için geçerli signing ve provisioning gerekir.

## Repository yapısı

```text
apps/portal/                         Next.js Business/Admin/landing
backend/supabase/migrations/         şema, RLS, atomiklik, audit, rate limit
backend/supabase/functions/          API, payment webhook, vehicle access
backend/supabase/tests/              SQL güvenlik kontrat testleri
contracts/openapi.yaml               istemci/backend API sözleşmesi
docs/SECURITY_TEST_MATRIX.md         risk → otomatik test eşlemesi
lib/                                 Flutter Customer uygulaması
test/                                Flutter unit/widget regresyonları
```

## Backend seçimi ve gerekçesi

Production blueprint olarak **Supabase Auth + PostgreSQL + Row Level Security + Edge Functions + private Storage** seçildi.

- PostgreSQL transaction, row/advisory lock ve exclusion constraint ile aynı aracın çakışan zaman aralığında iki kez rezerve edilmesini engeller.
- RLS, `customer`, `businessOwner`, `businessManager`, `businessStaff`, `cargoAdmin`, `cargoSupport` ve `cargoFinance` rollerini server-side uygular.
- Supabase Auth kimlik bilgilerini `auth.users` içinde tutar; public profil tablosu parola/hash kopyalamaz.
- Edge Functions payment, KYC, GPS/keyless gibi server-only secret gerektiren sağlayıcı adaptörlerini mobil istemciden ayırır.
- Storage bucket'ları private'dır; doğrudan client policy açılmaz. Upload ve signed download URL'leri tenant doğrulayan backend tarafından verilmelidir.

Ana tablolar: `user_profiles`, `driver_verifications`, `businesses`, `business_members`, `vehicles`, `vehicle_images`, `vehicle_locations`, `vehicle_pricing`, `bookings`, `rentals`, `payments`, `invoices`, `favorites`, `support_tickets`, `audit_logs`, `notifications`.

### Veritabanını provision etme

Supabase CLI kurulu ve bir proje bağlıyken:

```bash
supabase login
supabase link --project-ref YOUR_PROJECT_REF
supabase db push
supabase functions deploy api
supabase functions deploy payment-webhook --no-verify-jwt
supabase functions deploy vehicle-access
```

Webhook JWT doğrulamasını provider imzası üstlendiği için yalnız `payment-webhook` fonksiyonunda platform JWT kontrolü kapatılır; fonksiyon HMAC imzasını doğrulamadan işlem yapmaz. Provider'ın gerçek event formatı bağlanmadan bu endpoint production'a açılmamalıdır.

SQL güvenlik kontrat testleri:

```bash
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 \
  -f backend/supabase/tests/001_security_contract.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 \
  -f backend/supabase/tests/002_state_machine_smoke.sql
```

Bu komutlar provision edilmiş yerel/uzak PostgreSQL ister; repository içindeki Flutter/Node testlerinden bağımsızdır.

## Güvenlik modeli

- TLS/HTTPS zorunlu; Flutter `CargoApiClient` localhost dışında HTTP URL kabul etmez.
- OTP ve auth rate limit'i Auth sağlayıcısında, iş operasyonu rate limit'i PostgreSQL sayacında uygulanır.
- Booking creation advisory lock + exclusion constraint + idempotency key kullanır.
- Payment attempt ve webhook event'leri ayrı unique idempotency alanları kullanır.
- Rental durumu yalnız kontrollü backend transition fonksiyonu ile ilerler.
- Business erişimi tenant üyeliğiyle; Admin erişimi server-side role ve RLS ile sınırlandırılır.
- Audit kayıtları ham kimlik, ehliyet, kart, OTP veya token kaydetmez ve update/delete trigger'ıyla append-only tutulur.
- Tax/VIN gibi alanlar plaintext yerine encrypted/tokenized provider alanları için tasarlanmıştır.
- Kart numarası/CVV tutulmaz; yalnız PCI uyumlu provider reference ve last-four metadata desteklenir.
- Upload MIME, boyut, checksum ve altı zorunlu araç fotoğrafı kuralıyla denetlenir.
- Portal session cookie'si HttpOnly, SameSite=Lax, production'da Secure ve HMAC imzalıdır.
- CSP/WAF/bot koruması ve dependency scanning deployment katmanında ayrıca etkinleştirilmelidir.

## CarGo Business ve Admin portalı

Portal Node.js 24, Next.js 16 ve React 19 kullanır.

```bash
cd apps/portal
cp .env.example .env.local
npm ci
npm test
npm run lint
npm run typecheck
npm run dev
```

Yerel adresler:

- Landing: `http://localhost:3000/`
- Business başvurusu: `http://localhost:3000/apply`
- Business: `http://localhost:3000/business`
- Admin: `http://localhost:3000/admin`

Demo portal girişi yalnız şu iki ayar ile açılır:

```text
CARGO_PORTAL_DEMO_MODE=true
PORTAL_SESSION_SECRET=<en-az-32-rastgele-karakter>
```

Demo butonları `businessOwner` ve `cargoAdmin` rolü üretir. Production'da `CARGO_PORTAL_DEMO_MODE=false` olmalı ve gerçek Supabase/Auth oturumu bağlanmalıdır. Demo parola/gerçek kullanıcı hesabı yoktur.

## Vercel deployment

Vercel projesinin **Root Directory** alanını `apps/portal` yapın. `apps/portal/vercel.json` production build ve Frankfurt region ayarını içerir.

Gerekli Vercel environment variables:

```text
API_BASE_URL=https://YOUR_SUPABASE_PROJECT.functions.supabase.co/api/
CARGO_PORTAL_DEMO_MODE=false
PORTAL_SESSION_SECRET=<en-az-32-rastgele-karakter>
```

Deploy:

```bash
cd apps/portal
npm ci
npm run build
npx vercel --prod
```

SPA rewrite gerekmez; portal Next.js App Router tarafından server-render edilir ve doğrudan route refresh'leri desteklenir. Bu repository bir Vercel hesabına bağlı olmadığı için gerçek production URL üretilmemiştir.

## Flutter web

Customer web build native Mapbox widget'ını çağırmaz; web guard kontrollü araç listesi/fallback sunar. Canlı web haritası için ayrı Mapbox GL JS adaptörü gerekir.

```bash
flutter build web --release \
  --dart-define=MAPBOX_ACCESS_TOKEN="$CARGO_MAPBOX_TOKEN" \
  --dart-define=API_BASE_URL="$CARGO_API_BASE_URL" \
  --dart-define=CARGO_DEMO_MODE=false
```

Vercel'de Flutter web ayrı proje olarak yayınlanacaksa build pipeline `MAPBOX_ACCESS_TOKEN` environment değerini yukarıdaki `--dart-define` argümanına aktarmalıdır. Public Mapbox token client bundle içinde görülebilir; URL/scope kısıtları Mapbox dashboard'da uygulanmalıdır.

## iOS release ve Mac bağlantısı olmadan kurulum

Source build doğrulaması:

```bash
flutter build ios --release --no-codesign \
  --dart-define=MAPBOX_ACCESS_TOKEN="$CARGO_MAPBOX_TOKEN" \
  --dart-define=API_BASE_URL="$CARGO_API_BASE_URL" \
  --dart-define=CARGO_DEMO_MODE=false
```

İmzalı archive:

1. `ios/Runner.xcworkspace` dosyasını Xcode ile açın.
2. Runner → Signing & Capabilities altında mevcut bundle ID ve Apple Team'i doğrulayın.
3. Generic iOS Device seçin; Product → Archive çalıştırın.
4. Organizer'dan **TestFlight/App Store Connect** veya kayıtlı cihazlar için **Ad Hoc** export seçin.
5. TestFlight/Ad Hoc ile kurulan release uygulaması `flutter run`, USB veya Mac bağlantısına ihtiyaç duymadan açılır. Canlı harita/API yine internet ister.

Repository mevcut `DEVELOPMENT_TEAM`, bundle identifier ve Runner scheme içindeki Flutter `prepare` pre-action değerini korur. Geçerli sertifika/provisioning profile bu makinede yoksa signed archive tamamlanamaz.

## Android APK/AAB ve signing

Önce upload key üretin; keystore'u repository dışında saklayın:

```bash
keytool -genkeypair -v \
  -keystore /SECURE/PATH/cargo-upload.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias cargo
cp android/key.properties.example android/key.properties
```

`android/key.properties` içindeki değerleri yerel keystore'a göre doldurun. Dosya ve `*.jks` gitignore kapsamındadır.

```bash
flutter build apk --release \
  --dart-define=MAPBOX_ACCESS_TOKEN="$CARGO_MAPBOX_TOKEN" \
  --dart-define=API_BASE_URL="$CARGO_API_BASE_URL" \
  --dart-define=CARGO_DEMO_MODE=false

flutter build appbundle --release \
  --dart-define=MAPBOX_ACCESS_TOKEN="$CARGO_MAPBOX_TOKEN" \
  --dart-define=API_BASE_URL="$CARGO_API_BASE_URL" \
  --dart-define=CARGO_DEMO_MODE=false
```

Play Console için AAB, release keystore ile imzalanmış olmalıdır. Keystore parolalarını CI secret store dışında tutmayın.

## Environment variables

| Değişken | Yüzey | Gizlilik |
|---|---|---|
| `MAPBOX_ACCESS_TOKEN` | Flutter build | Public token; source'a hardcode edilmez |
| `API_BASE_URL` | Flutter/Portal | Public HTTPS endpoint |
| `CARGO_DEMO_MODE` | Flutter build | Release'de false |
| `CARGO_PORTAL_DEMO_MODE` | Next server | Production'da false |
| `PORTAL_SESSION_SECRET` | Next server | Secret, 32+ karakter |
| `SUPABASE_URL` | Edge Function | Public project URL |
| `SUPABASE_ANON_KEY` | Edge Function/client | Public anon key, RLS zorunlu |
| `SUPABASE_SERVICE_ROLE_KEY` | Edge Function | Server-only secret |
| `PAYMENT_PROVIDER_KEY` / `PAYMENT_WEBHOOK_SECRET` | Edge Function | Requires provider, server-only |
| `KYC_PROVIDER_KEY` | Backend | Requires provider, server-only |
| `GPS_PROVIDER_KEY` | Backend | Requires provider, server-only |
| `KEYLESS_CONNECTOR_TOKEN` | Edge Function | Requires provider, server-only |
| `STORAGE_ENDPOINT` | Backend | Deployment-specific |

Tam örnek `.env.example` dosyasındadır. Gerçek `.env`, private key, sertifika veya keystore commit etmeyin.

## Entegrasyon durumu

| Alan | Durum | Not |
|---|---|---|
| Customer UI ve 15 araç | **Mock** | Çalışan Flutter akışı |
| Business/Admin UI | **Mock** | Çalışan responsive staging portal |
| PostgreSQL/RLS migration | **Ready to provision** | Uzak proje bağlı değil |
| API/OpenAPI/Edge adaptörleri | **Ready to provision** | Supabase deployment gerekir |
| Mapbox mobil | **Connected when token supplied** | Public token build sırasında |
| Payment | **Requires provider** | PCI provider hesabı/webhook mapping gerekir |
| KYC | **Requires provider** | Ham belgeyi CarGo'da tutmayan provider önerilir |
| GPS | **Requires provider** | Arvento/Mobiliz/Geotab/OEM hesabı gerekir |
| Keyless | **Requires provider** | Backend connector ve araç capability gerekir |
| Vercel | **Not deployed** | Hesap/proje bağlantısı gerekir |

## Final kalite ve release checklist

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test

cd apps/portal
npm test
npm run lint
npm run typecheck
npm run build
```

Ek release kontrolleri:

- Mapbox token source/log içinde yok.
- Demo Mode release'de kapalı.
- Android AAB release key ile imzalı.
- iOS archive geçerli distribution profile ile imzalı.
- Vercel ve Edge secrets yalnız deployment secret store'da.
- Supabase RLS ve SQL kontrat testleri provision edilen ortamda geçti.
- Payment/KYC/GPS/keyless satırları provider bağlanana kadar “Requires provider”.
- App Store/Google Play privacy formları gerçek veri akışına göre dolduruldu.
- Dependency, secret ve upload policy taramaları CI'da etkin.

## Inter font lisansı

Uygulamadaki Inter font dosyaları SIL Open Font License 1.1 ile dağıtılır. Copyright bildirimi ve lisans metni `assets/fonts/OFL.txt` içindedir. Font dosyaları yeniden dağıtılırken bu lisans dosyasını paket/repository içinde koruyun; fontu tek başına satmayın ve değiştirilmiş sürümler için OFL koşullarına uyun.
