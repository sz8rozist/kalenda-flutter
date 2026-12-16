# Kalenda – mobilalkalmazás vállalkozóknak és munkatársaknak

Flutter-alkalmazás a Kalenda időpontfoglalóhoz (iOS + Android), **a vállalkozók és a munkatársaik számára**. Az ügyfelek a webes
foglalási oldalt használják (az app nem ügyfél-oldali). Backend:
[kalenda-java-backend](https://github.com/sz8rozist/kalenda-java-backend) REST API (`/api/v1`).
Terv, funkciók, backend-teendők: [docs/PLAN.md](docs/PLAN.md); a webes funkciók lefedettsége: [docs/WEB-PARITY.md](docs/WEB-PARITY.md).

## Állapot
Riverpod + go_router + Dio, hu/en lokalizáció, e-mail + jelszavas belépés (`/auth/login`), a token Keychainben / Keystore-ban,
szerepkör szerinti kezdőlap: vállalkozói felület (áttekintés, naptár, ügyfelek, számlák, riportok + „Továbbiak" menü) vagy munkatársi
felület (ma, naptár, szabadság, időmérés).

## Fejlesztés
```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080   # Android emulátor -> a gép localhostja
flutter analyze && flutter test
```

Flutter nélkül, Dockerből:

```bash
docker run --rm -v "$PWD:/w" -w /w ghcr.io/cirruslabs/flutter:stable sh -c "flutter pub get && flutter analyze && flutter test"
```

Az iOS-build Windowson nem megy (Xcode): felhős CI (Codemagic / GitHub Actions macOS) kell hozzá.

## Push értesítések (Firebase)
Az app Firebase-konfiguráció nélkül is épül és fut (a push ilyenkor ki van kapcsolva). Bekapcsolás:
1. Firebase-projekt létrehozása, majd két alkalmazás felvétele – **a két platform csomagneve nem azonos**:
   Android: `hu.kalenda.kalenda_mobile`, iOS (bundle ID): `hu.kalenda.kalendaMobile`.
2. `dart pub global activate flutterfire_cli`, majd `flutterfire configure` – ez felveszi a `google-services.json` / `GoogleService-Info.plist` fájlokat és a Gradle/Xcode beállítást.
3. **iOS előfeltételek** (Apple Developer fiók – 99 USD/év): az App ID-n a *Push Notifications* képesség bekapcsolása, APNs-hitelesítési kulcs (`.p8`) létrehozása és feltöltése a Firebase-projekt Cloud Messaging beállításaiba (Key ID + Team ID).
   A projekt már tartalmazza az iOS-oldali beállítást: `Runner/Runner.entitlements` (Debug/Profile: `aps-environment = development`), `Runner/RunnerRelease.entitlements` (Release: `production`) és a `UIBackgroundModes → remote-notification` az `Info.plist`-ben. A `GoogleService-Info.plist`-et az Xcode-ban a Runner target erőforrásai közé kell venni (a `flutterfire configure` ezt megteszi). Az iOS-t csak Macen vagy felhős buildben (pl. Codemagic) lehet fordítani; push csak valódi eszközön megy.
4. A backenden `FCM_CREDENTIALS_FILE` a Firebase service account JSON útvonalával (ld. a backend `env.docker.example`); a kulcs titok, nem kerül git-be.

Az értesítés-engedélyt az app az első belépés után kéri; az eszköz-token a `/me/devices` végponton regisztrálódik, kijelentkezéskor a szerver törli.
Értesítések: új, módosított és lemondott foglalás a vállalkozónak, reggeli napi összefoglaló (Beállítások → Értesítések); koppintásra a foglalás megnyílik.

## Architektúra: Riverpod + MVVM
Állapotkezelés: **Riverpod**. Tervezési minta: **MVVM**, funkciónként (`lib/features/<funkció>/`):

| Réteg | Mappa | Mi van benne |
| --- | --- | --- |
| **Model** | `model/`, `data/` | adatmodellek (JSON ↔ osztály) és repository-k (a HTTP-hívás csak itt van, `ApiClient`-en át) |
| **ViewModel** | `viewmodel/` | Riverpod `Notifier` / `AsyncNotifier`: az adat betöltése (`AsyncNotifier`), a műveletek és a képernyő állapota (`ActionNotifier` → `ActionState`: busy + visszajelzés), a form választásai és a küldés |
| **View** | `view/` | widgetek: csak megjelenítés és eseménykiváltás; a szövegmezők controllerei, párbeszédek és a navigáció itt vannak, üzleti állapot és repository-hívás nincs |

Szabályok: a View nem hív repository-t / Dio-t, és üzleti állapotot nem tart `setState`-tel; a ViewModel nem ismeri a `BuildContext`-et (a visszajelzést `Flash`-ként adja, a szöveget a View állítja össze – `shared/flash.dart`);
közös segédek: `core/viewmodel/` (`ActionNotifier`, fül-/hét-/dátumválasztó ViewModel-ek), `shared/` (`AsyncView`, `WeekHeader`, formázók).
Új képernyő = `view` + `viewmodel` (+ `model`/`data`, ha új adat kell).

Mappák: `features/staff` (belépés, munkatársi felület, munkamenet), `features/owner` (a vállalkozói felület), `features/booking`
(csak a vállalkozás nyilvános adatlapja, amiből a vállalkozói „új foglalás" szolgáltatást és munkatársat választ), `features/app_lock`,
`features/app_gate` (kötelező frissítés), `features/settings` (nyelv, téma), `features/connectivity`, `features/splash`.

## Alkalmazászár (biometrikus azonosítás)
A „Zárolás biometrikus azonosítással" kapcsoló a **Beállítások** (fogaskerék) lapon van.
Bekapcsolva belépett fiók mellett az app indításkor és a háttérből való visszatéréskor (30 mp türelmi idő után) zárolt: ujjlenyomat / arcfelismerés,
ennek hiányában az eszköz képernyőzára oldja fel. Ha az azonosítás nem működik, a zárképernyőről kijelentkezéssel lehet továbblépni.
Bekapcsolás előtt egy próba-azonosítás fut. Android: `USE_BIOMETRIC` engedély, a `MainActivity` `FlutterFragmentActivity`; iOS: `NSFaceIDUsageDescription` az `Info.plist`-ben.
Architektúra: `features/app_lock` (`AppLockViewModel`, `AppLockGate` az egész app fölött a `MaterialApp.builder`-ben).

## Felület és design

- **Téma:** a webes design (`_kalenda-design`) palettája: kékeszöld márkaszín (#086288), hűvös világoskék háttér, lapos, keretes kártyák; világos/sötét mód.
  Betűk: Bricolage Grotesque (címek) és Figtree (törzsszöveg), bundle-ölve az `assets/fonts` alatt (SIL OFL). `lib/core/theme/app_theme.dart`.
- **Közös elemek** (`lib/shared/ui/`): `AppLogo`, `StatusChip`, `DateBadge`, `EmptyState`/`EmptyNote`, skeleton-betöltés, `StepSection`, `DayStrip`, `AppImage` (gyorsítótáras kép), `Haptics`.
- **Hibák és visszajelzés:** `describeError` → barátságos hibaablak „Újra" gombbal (`showErrorAlert`), `showToast`, `showConfirmAlert`.
- **Indulás:** natív splash + animált Flutter splash; a márka-állományok a `tool/generate_brand_assets_test.dart`-tal készülnek az `AppLogo`-ból.
- **Offline:** „nincs internet" sáv (`features/connectivity`); a vállalkozás nyilvános adatlapja gyorsítótárban.
- **Akadálymentesség:** betűméret-skálázás 0,9–1,4 között, `Semantics` a választókon.

## Funkciók
Vállalkozó: áttekintés, naptár, foglalások (felvitel, áthelyezés, fizetés, számla / nyugta, üzenet az ügyfélnek), ügyfelek (foglalás-előzmények lapozva), szolgáltatások és kiegészítők,
munkatársak, nyitvatartás, szabadságok, szünetek, csoportos alkalmak (módosítás), várólista, számlák és kintlévőségek (határidő, automatikus emlékeztető), automatikus bizonylatok (PDF, NAV-állapot, sztornó), ajánlatok, pénztár, költségek, kifizetések, riportok,
termékek és beszerzés (rendelési javaslat, rendelés szerkesztése), bérletek és utalványok, hűségprogram, kampányok, értékelések, munkaidő (bérek könyvelése kiadásként), tevékenység-napló, beállítások (foglalási oldal, Stripe, számlázás: kulcs-ellenőrzés, Billingo-tömbök,
naptár-szinkron, QR-plakát), előfizetés (csak olvasható; a csomag szerint zárolódnak a funkciók).
Munkatárs: ma és naptár, foglalás állapota és áthelyezése, szabadság, ki- és bejelentkezés, saját profil és naptár-feed.
Fiók: jelszócsere, visszajelzés, a fiók végleges törlése jelszóval (Fiók és visszajelzés oldal; `DELETE /me`).
Engedélyek: értesítések, fényképek (logó, szolgáltatás-képek, bizonylat), biometria (zár).

## Tesztek
```bash
flutter test      # 120 teszt: modellek, ViewModel-ek, az app indulása (widget-tesztek)
flutter analyze
```
- `test/model` – JSON-értelmezés, verzió-összehasonlítás, nyitvatartás / számla / foglalás modellek.
- `test/viewmodel` – `ActionNotifier`, hét/fül ViewModel-ek, alkalmazászár (türelmi idő, feloldás, bekapcsolás), munkatársi és vállalkozói ViewModel-ek.
- `test/app_smoke_test.dart` – az app elindul magyar felülettel: belépő képernyő, zárképernyő, kötelező frissítés.
- `test/support` – fake repository-k, token-tár, alkalmazászár és push (a hálózat, a Keychain, a biometria és a Firebase nélkül futnak).

## Android fejlesztői környezet (Windows)
- SDK: `D:\dev\android-sdk` (platform 36, build-tools 36.0.0, emulátor, `system-images;android-36;google_apis;x86_64`), JDK 21: `D:\dev\jdk-21`.
  Beállítás: `flutter config --android-sdk D:\dev\android-sdk --jdk-dir D:\dev\jdk-21`.
- Emulátor: az AVD a `D:\dev\avd\kalenda.avd` mappában van; indítás: `$env:ANDROID_AVD_HOME = 'D:\dev\avd'; & 'D:\dev\android-sdk\emulator\emulator.exe' -avd kalenda`
  (az `avdmanager create avd` a 36-os képpel `devices.xml`-hibát ad, ezért az AVD kézzel készült a `config.ini`-vel).
- Futtatás: `flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8080` (a 10.0.2.2 az emulátorból a gép localhostja).
- Az `android/gradle.properties`-ben a `kotlin.incremental=false` kell: a pub-gyorsítótár (C:) és a projekt (D:) külön meghajtón van.

## Csatlakozás a backendhez
A cím a build-idejű `API_BASE_URL`-ből jön (`--dart-define=API_BASE_URL=…`), alapértéke `http://10.0.2.2:8080`.

| Hol fut az app | `API_BASE_URL` | Megjegyzés |
| --- | --- | --- |
| Android emulátor | `http://10.0.2.2:8080` (alapérték) | a 10.0.2.2 az emulátorból a gép localhostja |
| Valódi telefon, ugyanazon a Wi-Fin | `http://<a gép LAN IP-je>:8080` | a gép tűzfalán engedélyezni kell a 8080-at |
| Valódi telefon, USB-vel | `http://localhost:8080` + `adb reverse tcp:8080 tcp:8080` | nem kell hálózat |
| iOS szimulátor | `http://localhost:8080` | a Mac helyi gépe |
| Éles / teszt-kiadás | `https://<a domain>` | **kötelezően HTTPS**; a sima HTTP csak a debug buildben engedélyezett |
