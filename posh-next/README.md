# posh-next: neuer Theme-Manager und schneller Start (Prototyp)

> **Prototyp zum Ausprobieren.** Er läuft neben dem normalen Profil und ändert es nicht.
> Eigene Daten liegen nur in `~\.posh-next`. *English summary below.*

![Start einer neuen Sitzung](screenshots/github/foto-2-fertig.png)

## Was ist neu?

| | Bisheriges Profil | Prototyp |
|---|---|---|
| Eingabe möglich nach | ca. 5,5 s | ca. 2,5 s |
| Theme vollständig geladen nach | ca. 5,5 s | ca. 5,5 s |
| Themes hinzufügen | einzelner Link | einzelner Link **oder** Haupt-URL mit automatischer Suche |
| Vorschau | PNG | SVG, passend zu oh-my-posh 33 |
| Startkarte | Pfade und Cache-Status | Dashboard mit Systemwerten und Update-Hinweis |

Die Zeiten sind Mediane aus je drei echten Konsolenstarts auf einem PC, gemessen ab Programmstart.
In den ersten Sekunden lädt oh-my-posh im Hintergrund, die Eingabe kann dabei kurz verzögert erscheinen.

## Voraussetzungen

- Windows 11 und PowerShell 7 (getestet mit 7.7)
- oh-my-posh als Store-/MSIX-Installation (getestet mit 33.4)
- Schrift *FiraCode Nerd Font Mono* für die Vorschauen
- `winget` für die Update-Prüfung
- optional: angemeldete GitHub-CLI (`gh`). Ohne sie erlaubt GitHub nur 60 Abfragen pro Stunde.

## Ausprobieren

```powershell
git clone -b posh-next https://github.com/zackmuc/powershell-profile.git
```

Konsole mit schnellem Start öffnen:

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File .\powershell-profile\posh-next\Start-Konsole.ps1
```

Nur den Theme-Manager öffnen:

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -STA -File .\powershell-profile\posh-next\ThemeManager.ps1
```

## Befehle in der Konsole

| Befehl | Wirkung |
|---|---|
| `mythemes` | öffnet den Theme-Manager in einem eigenen Fenster |
| `poshupdate` | zeigt verfügbare Updates mit Befehl zum Kopieren |
| `poshupdate -Neu` | prüft sofort neu (etwa 20 Sekunden) |
| `poshinfo` | zeigt Theme, Pfade, erkanntes Terminal und Ladezeiten |

## Theme-Manager

![Übersicht](screenshots/github/1-uebersicht.png)

- Suche nach Name, Autor oder Segment, dazu Filter für Stil und Zeilenzahl
- Favoriten, große Vorschau, helles und dunkles Design
- **Im Terminal testen** öffnet ein eigenes Fenster, **Anwenden** stellt das Theme ein. Offene Prototyp-Konsolen übernehmen es beim nächsten Prompt.
- Beim ersten Start wird die vorhandene Sammlung `C:\_posh\.omp_custom_themes.json` übernommen, falls es sie gibt. Sie wird nur gelesen.

### Themes automatisch finden

Unter **Quelle hinzufügen** eine Adresse eingeben, suchen und auswählen:

- GitHub-Repo, Ordner oder ganzes Profil
- GitHub-Diskussionen, z. B. `https://github.com/JanDeDobbeleer/oh-my-posh/discussions/categories/themes`
- einzelner Gist oder alle Gists eines Benutzers
- andere Webseiten mit Links auf Theme-Dateien
- wie bisher der Link auf ein einzelnes Theme

![Themes hinzufügen](screenshots/github/4-quelle-hinzufuegen.png)

### Quellen prüfen und entfernen

**Quellen verwalten** zeigt alle Quellen:

- **Prüfen** oder **Alle prüfen** schaut nach, ob es die Quelle und ihre Themes noch gibt und ob dort weitere Themes liegen. Dabei wird nichts übernommen oder entfernt.
- Der **Papierkorb** entfernt eine Quelle nach einer Rückfrage. Favoriten, das aktive Theme und Themes, die auch aus einer anderen Quelle stammen, bleiben erhalten.
- Behaltene Themes ohne Quelle fallen beim nächsten Start weg, wenn sie weder Favorit noch aktiv sind.
- *Meine Sammlung* lässt sich prüfen, aber nicht entfernen.
- Heruntergeladene Dateien und Vorschauen bleiben als Zwischenspeicher in `~\.posh-next`.

![Quellen verwalten](screenshots/github/9-quellen.png)

**Sicherheit:** Themes können eigene Befehle enthalten. Bei Themes aus fremden Quellen entsteht eine Vorschau dann erst nach ausdrücklicher Freigabe.

## Dashboard und Updates

![Update-Hinweis](screenshots/github/7-updates.png)

- Geprüft werden PowerShell, oh-my-posh, das laufende Terminal und alle Programme, die `winget` kennt.
- Die Prüfung läuft unsichtbar im Hintergrund, höchstens alle 20 Stunden. Die Startkarte liest nur das gespeicherte Ergebnis.
- **Es wird nie etwas von selbst installiert.**
- Es wird nur das Terminal gemeldet, in dem die Konsole gerade läuft: Windows Terminal, Preview, Canary oder Intelligent Terminal. Lässt es sich nicht erkennen, gibt es keinen Terminal-Hinweis.

![poshupdate](screenshots/github/8-poshupdate.png)

Statt des Dashboards gibt es die Varianten `Karte` und `Zeile`. Umstellen in `profile-next.ps1`: `$PoshNext.Card = 'Dashboard'`. Den Update-Hinweis zeigt nur das Dashboard.

![Startkarten](screenshots/github/6-startkarte.png)

## Dateien

| Datei | Aufgabe |
|---|---|
| `profile-next.ps1` | schneller Start |
| `StartCard.ps1` | Startkarte, Terminal-Erkennung, `poshupdate`, `poshinfo` |
| `UpdateCheck.ps1` | Update-Prüfung im Hintergrund |
| `ThemeManager.ps1` | Oberfläche |
| `ThemeLib.ps1` | Themes suchen, laden und Vorschauen erzeugen |
| `Start-Konsole.ps1` | öffnet eine Konsole zum Ausprobieren |
| `Screenshots.ps1`, `tests\` | Tests, Zeitmessung und Bilder |

`tests\Render-Github.ps1` ersetzt Benutzer- und Rechnername in den gezeichneten Bildern durch Balken. Auf echten Fotos sind die Stellen fest eingetragen, neue Fotos also vor dem Veröffentlichen ansehen.

## Bekannte Grenzen

- Entfernen lassen sich nur ganze Quellen, keine einzelnen Themes.
- **Im Terminal testen** ist noch nicht geprüft.
- Die Terminal-Erkennung ist in Canary echt getestet, in den anderen Terminals nur simuliert.
- Die Suche in GitHub-Diskussionen ist nur mit angemeldeter GitHub-CLI getestet.

## Wieder entfernen

Den Ordner `posh-next` und den Datenordner `~\.posh-next` löschen. Die Tests nutzen zusätzlich einen Ordner im Temp-Verzeichnis.

---

## English summary

A prototype that runs next to the regular profile without changing it. All data lives in `~\.posh-next`.

- **Faster start:** ready for input after about 2.5 s instead of 5.5 s. oh-my-posh loads in the background, so the full theme still takes about 5.5 s.
- **Theme discovery:** enter a GitHub repo, folder, profile, discussions page, gist or website and pick from the themes found. Single theme links still work.
- **Manage sources:** check whether a source and its themes still exist, or remove it. Favourites and the active theme are kept.
- **New UI:** search, filters, favourites, large previews, light and dark mode (`mythemes`).
- **Dashboard and updates:** a background check lists available updates (`poshupdate`), only for the terminal you are actually using. Nothing is ever installed automatically.

Try it with the commands under *Ausprobieren*. The UI is in German.
