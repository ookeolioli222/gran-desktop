# Grań Desktop

**KDE Plasma 6  ·  Debian 13  ·  PL / EN  ·  Made by Oliwier**

[**Pobierz Grań 1.0 / Download ZIP · 1.13 GB**](https://github.com/ookeolioli222/gran-desktop/releases/download/v1.0.0/Gran-Desktop-1.0.zip)　·　[Instalacja](#polski)　·　[Installation](#english)　·　[SHA-256](https://github.com/ookeolioli222/gran-desktop/releases/download/v1.0.0/SHA256SUMS)

Grań łączy osiem widżetów KDE, sześć tapet i dwa schematy kolorów. Z centrum sterowania wyciszysz mikrofon, zmienisz profil zasilania i uruchomisz skupienie. Gdy zaczynasz sesję, minutnik przesuwa się na środek, a tło lekko ciemnieje.

Grań brings eight widgets, six wallpapers and two color schemes to your existing Plasma desktop. Adjust audio and power from one panel, follow regional headlines or start a focus session. The timer moves to the center while the wallpaper dims.

## Grań w ruchu / In motion

[**Explore the website**](https://ookeolioli222.github.io/gran-desktop/) · [**Strona po polsku**](https://ookeolioli222.github.io/gran-desktop/?lang=pl)

[![Ultrawide KDE desktop running Grań](docs/Desktop.jpg)](https://ookeolioli222.github.io/gran-desktop/Desktop.mp4)

[**▶ Ultrawide desktop tour · 11 s**](https://ookeolioli222.github.io/gran-desktop/Desktop.mp4) · Recorded on KDE Plasma at 3440 × 1440. Edited for length and privacy, with sample labels and no audio.

[![Animacja panelu, wiadomości i sesji skupienia na tle Tatr](docs/Widgets.gif)](https://github.com/ookeolioli222/gran-desktop/raw/refs/heads/main/docs/Widgets.mp4)

[**▶ Widżety i skupienie / Widgets & focus · 12 s**](https://github.com/ookeolioli222/gran-desktop/raw/refs/heads/main/docs/Widgets.mp4)　·　[Pełny kadr / Still image](docs/Tatry.jpg)

Nagranie pokazuje działające komponenty Grań na przykładowych danych. Projekty, nagłówki i odczyty sprzętu są demonstracyjne.  
This recording runs the Grań components with sample projects, headlines and device readings.

## F-TYPE / Drive

[![Grań Drive with clock, system and media widgets](Preview.png)](https://github.com/ookeolioli222/gran-desktop/raw/refs/heads/main/docs/Drive.mp4)

[**▶ Cztery ujęcia / Four scenes · 16 s**](https://github.com/ookeolioli222/gran-desktop/raw/refs/heads/main/docs/Drive.mp4)

[![Nocny przejazd, górski świt i mokra nawierzchnia](docs/Scenes.jpg)](https://github.com/ookeolioli222/gran-desktop/raw/refs/heads/main/docs/Drive.mp4)

Na baterii tapeta korzysta z lżejszego filmu. Odtwarzanie zatrzymuje się po zasłonięciu pulpitu.  
Drive switches to a lighter video on battery and pauses when the desktop is covered. [Car model by royjang · CC BY 4.0 · adaptations and credits](CREDITS.md)

## Polski

Pobierz **Gran-Desktop-1.0.zip** z zakładki Releases, rozpakuj i otwórz terminal w katalogu gran-desktop. To zestaw dla Plasma 6 na Debianie 13. Użyj zwykłego konta w sesji KDE.

```sh
./install.sh
```

W trybie edycji pulpitu wybierz **Dodaj widżety** i wyszukaj **Grań**. Na panelu umieść Start, Dock i Centrum sterowania. Na pulpicie dodaj Zegar, System, Teraz gra, Dzień oraz Świat. Wybierz tapetę w ustawieniach pulpitu. W ustawieniach systemowych znajdziesz kolory Grań i Grań Zmierzch oraz ekran powitalny Szczyt. Przełącznik PL / EN w centrum zmienia język widżetów.

Przy pierwszej instalacji możesz zamiast tego wybrać `./install.sh --layout`. Na pustym pulpicie od 1200 × 800 ustawi Tatry i pięć widżetów. Doda panele tylko przy wolnych krawędziach. Usuń dodane widżety i zmień tapetę przed uruchomieniem `./uninstall.sh`. Własne ustawienia i opcjonalny tłumacz pozostaną na dysku.

Świat pobiera nagłówki RSS, bez transmisji TV. Wybiera region z miasta pogody lub ustawień systemu. Pogoda jest domyślnie offline. Włączenie jej wysyła zapytanie o miasto i współrzędne do Open-Meteo. Widżet Dzień może pokazać ostatnio używane pliki. Szczegóły prywatności i zależności poniżej.

## English

Download **Gran-Desktop-1.0.zip** from Releases for all media. Extract it, open the gran-desktop directory and run `./install.sh` as your desktop user. The GitHub source archive omits the Drive videos and optional translation model. You can run the scripts with `sh` if your archive manager drops executable bits.

Search for **Grań** in Add Widgets. Place Start, Dock and Control Center on panels, then Clock, System, Now Playing, Day and World on your desktop. Choose a wallpaper in Desktop Settings. Choose Grań colors and the Szczyt splash in System Settings. Toggle PL / EN in Control Center. Some metadata and system messages remain in Polish.

* Optional first install with `./install.sh --layout` places five widgets and Tatry on a widget-free primary desktop at least 1200 × 800. It skips occupied panel edges. Move icons if needed. If discovery is delayed, sign out and back in.
* Day includes weather, local recent projects, battery and 25/5 focus cycles with a 15 minute break after four rounds. Control Center includes sound, power, brightness, screen lock and an on-demand local disk overview.
* Wallpapers include Tatry, F-TYPE, Szczyt (designed for the lock screen), Zmierzch, Aurora and Mint Noir. The Drive wallpaper uses pre-rendered video, lower resolution on battery and pauses under covering windows. Szczyt has its own clock.
* Switch away from Grań themes and remove its widgets and any added panels before running `./uninstall.sh` from the same package. It leaves local preferences, changed files and the optional translation environment in place. The installer refuses file conflicts. It does not configure SDDM, login policy or firmware.

### Dependencies

Target environment is a full Debian 13 KDE Plasma 6.3 session with systemd user services and standard home directories. Private Plasma QML modules can differ on other versions. On a minimal KDE installation, check the following Debian packages.

```sh
sudo apt install python3-dbus python3-gi python3-pil qdbus-qt6 plasma-pa wireplumber pulseaudio-utils libnotify-bin xdg-user-dirs qml6-module-qtmultimedia qml6-module-qt5compat-graphicaleffects qml6-module-org-kde-kirigamiaddons-components qml6-module-org-kde-ksysguard qml6-module-org-kde-pipewire
```

IBM Plex Sans is preferred. Power profiles, thermal readings, Bluetooth, brightness, KDE Connect and Yakuake depend on hardware and installed services. Game detection uses xprop on X11. Automatic power changes are off by default.

Optional offline English to Polish translation for supported cyber and bounty headlines requires python3-venv and the full release. Use `./install.sh --translate` on first install to fetch Python packages from PyPI into a dedicated environment. The model runs locally on one CPU thread. Original headlines remain available without this option.

### Data and sources

Weather starts offline. Selecting a city uses Open-Meteo geocoding and forecasts. World uses its country code or system locale, without GPS or IP lookup. Regional selections cover PL, GB, US, DE, FR, ES, IE, NL, IT, CH, AU, SG and CA. Other regions get BBC, Sky News and France 24. Feed availability and headline language vary.

World contacts publishers and image hosts directly, including Google News and YesWeHack for bounty coverage. Normal refresh is every 30 minutes. Servers receive normal web requests including your IP. Titles and thumbnails may be cached locally. Day reads local recent file lists and Control Center can display large files on request. Neither sends file lists to news providers. Avoid sharing screenshots showing private items.

See [credits](CREDITS.md) for the car model, scenery and licenses.
