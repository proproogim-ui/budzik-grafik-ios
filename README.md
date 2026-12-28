# Budzik Grafik

Natywna aplikacja iOS (SwiftUI, iOS 26+), która ustawia prawdziwe budziki
systemowe przez **AlarmKit** — dzwonią mimo trybu cichego i Focus, także przy
zamkniętej aplikacji. Potrafi przygotować budziki na cały miesiąc ze zdjęcia
grafiku pracy.

Twoja sytuacja: **iOS 27.3.1, bez komputera, bez płacenia**. Główna droga
instalacji poniżej jest dokładnie pod to: darmowe konto Apple + SideStore
zainstalowany przez oficjalne **siboot** (bez komputera, bo masz iOS 27)
+ plik `.ipa` zbudowany w chmurze przez GitHub Actions.

> **Budzik działa wyłącznie w tej aplikacji iOS.** Nie ma żadnych budzików
> ani powiadomień z Muse ani z czatu z Klarą. Zdjęcie grafiku wgrywasz
> **tylko w aplikacji** — nie wysyłaj go do Klary. Odczyt zdjęcia (OCR)
> i rozpoznawanie zmian (parser) działają w całości na Twoim iPhonie,
> a budziki planuje wyłącznie aplikacja przez AlarmKit.

## Co potrafi aplikacja

- **Budziki ręczne**: konkretna data i godzina, etykieta, drzemka,
  włącz/wyłącz, usuwanie, lista nadchodzących budzików.
- **Import grafiku ze zdjęcia** (biblioteka zdjęć albo aparat). Tekst jest
  odczytywany na telefonie przez Vision (OCR, polski i angielski) i nigdzie
  nie jest wysyłany.
- **Podgląd przed zaplanowaniem**: aplikacja pokazuje propozycję budzików na
  cały miesiąc. Każdą pozycję możesz poprawić (data, godzina budzika, początek
  zmiany, etykieta, drzemka), usunąć albo dodać ręcznie. **Nic nie jest
  planowane automatycznie** — dopiero przycisk „Zatwierdź i zaplanuj”.
- **Budzenie przed zmianą**: domyślnie 90 minut przed zmianą, edytowalne
  w Ustawieniach; opcjonalnie osobne czasy dla zmiany porannej,
  popołudniowej i nocnej.
- **Dni wolne bez budzika**: „wolne”, „urlop”, „L4”, kod `W`.
- **Kalendarz miesiąca** z zaznaczonymi budzikami i lista.
- Dane zapisują się tylko lokalnie na telefonie. Bez konta, bez serwera.

Parser grafiku rozpoznaje m.in.:

- `12.01.2027 6:00-14:00`, `12 stycznia – zmiana nocna`
- `12 pn 6-14`, `13 wt 14:00-22:00`, `14 śr wolne`
- kody zmian: `R` = ranna od 6:00, `P` = popołudnie od 14:00,
  `N` = noc od 22:00, `W` = wolne (godziny kodów to założenie —
  w podglądzie poprawisz je, jeśli u Ciebie zmiany zaczynają się inaczej)
- siatkę miesiąca: wiersz dni `1 2 3 … 31` i pod nim wiersz kodów `R R W P …`

---

## Instalacja — główna droga: bez komputera i bez płacenia (iOS 27)

Potrzebujesz: iPhone z iOS 27 (masz 27.3.1 — pasuje), darmowe konto Apple,
Wi-Fi oraz darmowe konto GitHub (do zbudowania pliku `.ipa` w chmurze).

### Krok 1. Zbuduj plik .ipa w GitHub Actions

1. Załóż konto na github.com (możesz z przeglądarki na iPhonie).
2. Utwórz nowe repozytorium, np. `budzik-grafik-ios`.
3. Wgraj do niego całą zawartość tego projektu, **łącznie z ukrytym folderem
   `.github`** (w nim jest workflow budujący). Po wgraniu sprawdź w repo,
   że istnieje plik `.github/workflows/build-unsigned-ipa.yml`.
4. Wejdź w zakładkę **Actions** i uruchom workflow
   **„Buduj niepodpisany IPA (SideStore)”** (przycisk **Run workflow**).
   Budowanie na macOS w chmurze trwa kilka minut.
5. Po zakończeniu otwórz ten przebieg i w sekcji **Artifacts** pobierz
   `budzik-grafik-unsigned-ipa`. To archiwum ZIP — rozpakuj je w aplikacji
   **Pliki**, w środku jest `budzik-grafik-unsigned.ipa`.

Plik jest celowo **niepodpisany**. Podpisze go SideStore na Twoim telefonie
Twoim darmowym kontem Apple.

### Krok 2. Zainstaluj SideStore przez siboot (bez komputera)

> **OSTRZEŻENIE O HAŚLE — przeczytaj koniecznie.**
> siboot prosi o adres e-mail i **hasło do konta Apple**. Wolno używać
> wyłącznie oficjalnego źródła: repozytorium **https://github.com/FrizzleM/siboot**
> i komendy instalacyjnej dokładnie z tego repozytorium (poniżej). Nigdy nie
> wklejaj komendy z filmu, Telegrama ani strony-podobizny i nigdy nie wpisuj
> hasła nigdzie indziej. **Nigdy też nie wysyłaj hasła Klarze ani nikomu innemu.**
> Według autora oficjalne siboot wysyła hasło tylko do Apple i go nie zapisuje,
> ale zmodyfikowana kopia mogłaby je ukraść — dlatego tylko oficjalne źródło.

1. Z App Store zainstaluj darmowe **a-Shell mini** oraz **WireGuard**.
2. Włącz tryb deweloperski: **Ustawienia → Prywatność i ochrona → Tryb
   dewelopera** i uruchom ponownie iPhone'a, gdy o to poprosi. (Jeśli pozycji
   jeszcze nie ma, pojawi się, gdy siboot będzie czekał na parowanie —
   włączysz ją wtedy.)
3. Włącz tunel Loopback w WireGuard: pobierz `Loopback.conf` ze strony
   podanej w oficjalnej instrukcji siboot (sideinstaller.net/loopback) albo
   zapisz go z samego siboot (**Save Loopback.conf**), potem w WireGuard
   stuknij **+ → Create from file or archive**, wybierz plik i włącz
   **Loopback**. Telefon musi być na Wi-Fi.
4. Otwórz **a-Shell mini**, wklej poniższą komendę **dokładnie tak, jak jest**
   (to oficjalna komenda z repozytorium FrizzleM/siboot) i naciśnij Return:

   ```sh
   curl -fsSL https://raw.githubusercontent.com/FrizzleM/siboot/main/ashell/install.sh | sh
   ```

5. Gdy a-Shell zapyta o sieć lokalną, stuknij **Zezwól / Allow**.
6. siboot otworzy się na cały ekran. W zakładce **Install** wybierz
   **SideStore** i stuknij **Install**.
7. Pierwsza instalacja paruje iPhone'a z siboot: stuknij **Start pairing**.
   Pojawi się małe okienko (Picture in Picture) z 6-cyfrowym kodem — zostaw je
   otwarte. Wejdź w **Ustawienia → Prywatność i ochrona → Tryb dewelopera**,
   zjedź na sam dół, stuknij **Pair with siboot**, wpisz kod odblokowania
   telefonu, a potem 6-cyfrowy kod. Gdy Ustawienia pokażą, że sparowano,
   wróć do a-Shell.
8. Zaloguj się swoim kontem Apple (e-mail, hasło, kod weryfikacyjny).
   Pamiętaj o ostrzeżeniu powyżej — tylko oficjalne siboot.
9. Po instalacji zaufaj kontu: **Ustawienia → Ogólne → VPN i zarządzanie
   urządzeniem → Twoje konto Apple → Zaufaj**.

Później siboot uruchamiasz, wpisując w a-Shell po prostu `siboot`.

### Krok 3. Zainstaluj Budzik Grafik w SideStore

1. Upewnij się, że tunel **Loopback** w WireGuard jest włączony i jesteś
   na Wi-Fi.
2. Otwórz **SideStore** i zaloguj się tym samym darmowym kontem Apple
   (jeśli o to poprosi).
3. Wejdź w **My Apps**, stuknij **+** i wybierz plik
   `budzik-grafik-unsigned.ipa` z aplikacji Pliki.
4. SideStore podpisze i zainstaluje aplikację. Jeśli zapyta o certyfikat,
   potwierdź.
5. Otwórz **Budzik Grafik** i zezwól na budziki, gdy aplikacja o to poprosi.
   Bez tej zgody budziki nie zadzwonią.

### Krok 4. Odświeżanie co 7 dni (ważne!)

Aplikacje podpisane **darmowym** kontem Apple działają tylko **7 dni**.
Potem przestają się otwierać, dopóki ich nie odświeżysz. Odświeżanie robi się
na telefonie, bez komputera:

1. Włącz Wi-Fi i tunel **Loopback** w WireGuard.
2. Otwórz **SideStore → My Apps** i odśwież aplikacje (przycisk odświeżania
   przy aplikacji albo licznik dni). Odświeżaj też sam SideStore.
3. Rób to co kilka dni, zanim licznik dojdzie do zera — ustaw sobie
   przypomnienie, np. co 5 dni.

Limity darmowego konta Apple:

- maksymalnie **3 aplikacje** zainstalowane w ten sposób jednocześnie,
  **łącznie z samym SideStore**,
- rozszerzenie widgetu tej aplikacji (Live Activity drzemki) zużywa dodatkowy
  identyfikator aplikacji i w praktyce może liczyć się do tego limitu —
  SideStore + Budzik Grafik + jego widget to w praktyce cały limit,
- do 10 identyfikatorów aplikacji na 7 dni.

Zaplanowane budziki trzyma system iOS, ale jeśli aplikacja wygaśnie
i jej nie odświeżysz, nie będziesz mógł nią zarządzać — dlatego odświeżanie
jest częścią tej drogi, nie dodatkiem.

---

## Droga zapasowa: komputer jeden raz (gdyby siboot nie zadziałało)

Na iOS 26 i starszym to jedyna darmowa droga; na Twoim iOS 27 to tylko plan B.
Komputer (Windows lub Mac) jest potrzebny **jeden raz** do konfiguracji
SideStore, potem instalacja i odświeżanie odbywają się na iPhonie.

1. Na komputerze zainstaluj **iloader** z oficjalnego źródła
   (github.com/nab138/iloader). Na Windows najpierw zainstaluj iTunes
   (sterowniki do iPhone'a).
2. Podłącz iPhone'a kablem, odblokuj go i stuknij **Zaufaj** na telefonie.
3. W iloader zaloguj się darmowym kontem Apple, wybierz iPhone'a i kliknij
   **Install SideStore** (wersja 0.7.0 lub nowsza). iloader wgra też plik
   parowania (pairing file), dzięki któremu SideStore działa potem bez komputera.
4. Na iPhonie: **Ustawienia → Ogólne → VPN i zarządzanie urządzeniem →
   Twoje konto → Zaufaj** oraz włącz **Tryb dewelopera**
   (Ustawienia → Prywatność i ochrona) i uruchom telefon ponownie.
5. Skonfiguruj lokalny VPN do odświeżania według aktualnej instrukcji
   SideStore (obecnie WireGuard: w SideStore **Settings → User Customizations
   → Export WireGuard Config**, import pliku w WireGuard, włączenie tunelu
   i opcji **EMProxy (WireGuard) Server**). Ekrany mogą się różnić między
   wersjami — trzymaj się oficjalnej dokumentacji SideStore
   (github.com/SideStore/SideStore).
6. Zaloguj się w SideStore tym samym kontem, odśwież SideStore na próbę,
   a potem zainstaluj `budzik-grafik-unsigned.ipa` przez **My Apps → +**,
   tak jak w kroku 3 powyżej. Odświeżanie co 7 dni obowiązuje tak samo.

Hasło do konta Apple wpisujesz wyłącznie w oficjalnych narzędziach
(iloader / SideStore / siboot z oficjalnego źródła). Nikomu go nie wysyłaj.

## Opcjonalnie: budowanie w Xcode na Macu

Jeśli kiedyś będziesz miał dostęp do Maca: otwórz `BudzikGrafik.xcodeproj`
w Xcode 26, w **Signing & Capabilities** wybierz swój zespół (darmowe konto
Apple też działa), podłącz iPhone'a i uruchom aplikację. Przy darmowym koncie
instalacja z Xcode też wygasa po 7 dniach. Jeśli identyfikator
`pl.oskar.budzikgrafik` byłby zajęty, zmień go na własny (i odpowiednio
`pl.oskar.budzikgrafik.widget` dla widgetu).

## Opcjonalna płatna alternatywa: TestFlight

Tylko gdybyś zmienił zdanie co do płacenia. Członkostwo **Apple Developer
Program kosztuje ok. 99 USD rocznie** (dokładna cena w aplikacji
Apple Developer). W zamian buildy w TestFlight działają **90 dni** bez
odświeżania i nie ma limitu 3 aplikacji.

W projekcie jest gotowy workflow `.github/workflows/testflight.yml`
(uruchamiany ręcznie), który buduje, podpisuje i wysyła aplikację do
TestFlight. Wymaga sekretów w repozytorium GitHub
(**Settings → Secrets and variables → Actions**):

- `APP_STORE_CONNECT_KEY_ID` — Key ID klucza API z App Store Connect,
- `APP_STORE_CONNECT_ISSUER_ID` — Issuer ID,
- `APP_STORE_CONNECT_API_KEY` — zawartość pliku `.p8` zakodowana w base64,
- `APPLE_TEAM_ID` — Team ID konta deweloperskiego.

Klucz API tworzysz w App Store Connect (Users and Access → Integrations →
App Store Connect API), najlepiej z rolą Admin, a aplikację zakładasz
w App Store Connect pod identyfikatorem `pl.oskar.budzikgrafik`.
Sekrety wpisujesz tylko w GitHubie — nigdy w czacie.

## Uwagi i ograniczenia

- Wymagany **iOS 26 lub nowszy** (AlarmKit). Twój iOS 27.3.1 spełnia warunek.
- OCR grafiku zależy od jakości zdjęcia: rób zdjęcie prosto, przy dobrym
  świetle, cały miesiąc w kadrze. Zawsze sprawdź podgląd przed zatwierdzeniem.
- Kody zmian `R/P/N` mają założone godziny startu 6:00 / 14:00 / 22:00.
  Jeśli Twoje zmiany zaczynają się inaczej, popraw godziny w podglądzie.
- Projekt nie był kompilowany na macOS ani testowany na iPhonie przed
  oddaniem — pierwszy przebieg workflow w GitHub Actions jest jednocześnie
  sprawdzeniem kompilacji. Jeśli budowanie się wysypie, log z Actions pokaże,
  w którym miejscu.
- Aplikacja nie używa płatnych uprawnień (capabilities), więc daje się
  podpisać darmowym kontem Apple w SideStore.

## Struktura projektu

```
BudzikGrafik.xcodeproj/        projekt Xcode (aplikacja + widget)
BudzikGrafik/
  BudzikGrafikApp.swift        punkt wejścia
  Models.swift                 modele budzików, zmian i ustawień
  Store.swift                  zapis lokalny (JSON, Application Support)
  AlarmService.swift           AlarmKit: zgoda, planowanie, anulowanie
  OCRService.swift             Vision OCR zdjęcia grafiku
  ScheduleParser.swift         parser grafiku (daty, godziny, kody zmian)
  Views/                       lista, kalendarz, import z podglądem, ustawienia
  Info.plist                   opisy zgód (AlarmKit, aparat, zdjęcia)
  Assets.xcassets/             ikona aplikacji i kolor akcentu
BudzikGrafikWidget/            Live Activity odliczania drzemki (AlarmKit)
Shared/BudzikMetadata.swift    wspólny typ metadanych alarmu
.github/workflows/
  build-unsigned-ipa.yml       główny: niepodpisany .ipa dla SideStore
  testflight.yml               opcjonalny, płatny: wysyłka do TestFlight
```
