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
| `poshupdate` | zeigt verfügbare Updates mit Befehl zum Kopieren; ist der Stand älter als eine Stunde, prüft es vorher neu |
| `poshupdate -Neu` | prüft sofort neu (etwa 20 Sekunden) |
| `canaryupdate` | installiert die neueste Version von Terminal Canary sofort und öffnet es wieder; **schließt alle Canary-Fenster**, fragt vorher. Soll danach immer eine gespeicherte Fenstersammlung aufgehen, ihren Namen in `~\.posh-next\canary-workspace.txt` schreiben |
| `poshinfo` | zeigt Theme, Pfade, erkanntes Terminal und Ladezeiten |

## Theme-Manager

![Übersicht](screenshots/github/1-uebersicht.png)

- Suche nach Name, Autor oder Segment, dazu Filter für Stil und Zeilenzahl
- Favoriten, große Vorschau, helles und dunkles Design
- Fertige Vorschauen werden als Bild gespeichert und stehen beim nächsten Start gleich da. Die Karten füllen sich nach und nach.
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

Die Adresse einer Quelle lässt sich kopieren: links mit der Maus über die Zeile fahren und auf das Kopierzeichen klicken, oder in **Quellen verwalten** neben der Adresse.

Links und in **Quellen verwalten** stehen zuerst die eigenen Sammlungen, darunter die Quellen alphabetisch.

**Quellen verwalten** zeigt alle Quellen:

- **Prüfen** oder **Alle prüfen** schaut nach, ob es die Quelle und ihre Themes noch gibt und ob dort weitere Themes liegen. Dabei wird nichts übernommen oder entfernt.
- Der **Papierkorb** entfernt eine Quelle nach einer Rückfrage. Favoriten, das aktive Theme und Themes, die auch aus einer anderen Quelle stammen, bleiben erhalten.
- Behaltene Themes ohne Quelle fallen beim nächsten Start weg, wenn sie weder Favorit noch aktiv sind.
- *Meine Sammlung* lässt sich prüfen, aber nicht entfernen.
- Heruntergeladene Dateien und Vorschauen bleiben als Zwischenspeicher in `~\.posh-next`.

![Quellen verwalten](screenshots/github/9-quellen.png)

### Themen-Seite von GitHub als Quelle

Bei **Quelle hinzufügen** geht auch eine Themen-Seite wie `https://github.com/topics/oh-my-posh-theme`. posh-next durchsucht alle dort eingetragenen Projekte, nach Autor sortiert. Unveränderte Kopien der offiziellen Themes werden ausgeblendet.

- Nichts ist vorausgewählt. Hake an, was du möchtest.
- **Nach neuen Themes suchen** übernimmt von Themen-Seiten nichts von selbst, denn jeder kann sein Projekt dort eintragen. Für Neues gibst du die Adresse noch einmal ein.
- Ohne angemeldetes `gh` erlaubt GitHub dafür zu wenige Abfragen.

### Gleiche Namen und gleiche Inhalte

- Dieselbe Adresse wird nie doppelt übernommen, sie steht als »schon vorhanden« in der Liste.
- Hat ein neues Theme einen schon vergebenen Namen, steht der Autor in Klammern dahinter.
- Bei GitHub-Projekten und Themen-Seiten wird inhaltsgleiches als »gleich wie …« markiert und nicht angehakt. Bei Gists, Webseiten und Diskussionen wird das nicht geprüft.

### Themes mit eigenen Befehlen

Manche Themes können mehr als anzeigen: bei jedem Prompt Programme starten (`cmd` in einer Vorlage), Dateien lesen, Angaben vom Rechner an eine Adresse schicken oder eine andere Config nachladen. Sie sind in der Liste mit **Befehle** gekennzeichnet. Die alten Befehls-Segmente (`type: command`) werden ebenfalls gekennzeichnet, sofern sie etwas zum Ausführen nennen; oh-my-posh hat sie Ende 2025 entfernt, neuere Versionen führen sie nicht mehr aus.

- **Vorschau**, **Anwenden** und **Im Terminal testen** fragen erst nach und zeigen, was ausgeführt würde. Erst der zweite Klick führt es aus.
- Auch beim Testen laufen die Befehle wirklich, es gibt keine abgeschottete Probe.
- Ausnahme: Themes aus **Meine Sammlung** gelten als deine eigenen, ihre Vorschau entsteht ohne Rückfrage.
- Verschleierte Schreibweisen werden mit erkannt. Trotzdem gilt: Nimm nur Themes aus Quellen, denen du traust.
- Links sammelt **Befehle offen** alle Themes mit Befehlen, deren Vorschau du noch nicht erlaubt hast. Ist keines offen, fehlt der Eintrag.

### Themes aktualisieren

**Themes aktualisieren** links unten lädt alle Themes neu und zeichnet die Vorschauen neu, zum Beispiel nach einem oh-my-posh-Update. Das läuft im Hintergrund und kann bei 150 Themes gut eine Minute dauern.

- Ist ein Theme nicht mehr erreichbar, bleibt der bisherige Stand.
- Enthält eine geänderte Fassung eigene Befehle, wird sie nicht übernommen und in der Meldung genannt. So kommt kein neuer Befehl ungefragt in deinen Prompt.
- Themes mit Befehlen behalten ihre bisherige Vorschau. Entfernte Themes werden nicht aktualisiert.
- Code, der direkt in einem Diskussionsbeitrag steht, holt **Nach neuen Themes suchen**.

### Einmal am Tag automatisch

Läuft eine posh-next-Konsole, lädt sie die Themes einmal am Tag unsichtbar neu. Du musst nicht warten, die Konsole bleibt benutzbar.

- Geprüft wird beim Start und, wenn die Konsole tagelang offen bleibt, beim nächsten Prompt, sobald das letzte Mal 20 Stunden her ist.
- Es gelten dieselben Regeln wie beim Knopf. Nur wenn sich etwas geändert hat, steht beim nächsten Start eine Zeile unter der Startkarte.
- Neue Themes werden dabei nicht gesucht.
- Abschalten: in `profile-next.ps1` `AutoThemes = $false` setzen.

### Einzelne Themes entfernen

- Der **Papierkorb** neben dem Herz oder die Taste **Entf** entfernt das gewählte Theme. Das aktive Theme bleibt.
- Entfernte Themes stehen links unter **Entfernt** und lassen sich dort **wiederherstellen**. Die Suche nach neuen Themes bringt sie nicht von selbst zurück.
- Unter **Entfernt** löscht **Endgültig löschen** ein Theme ganz, nach einer Rückfrage. Die Suche bringt es auch dann nicht zurück, nur wenn du es unter *Quelle hinzufügen* selbst wieder anhakst. Mitgelieferte Themes lassen sich nur entfernen.
- Gibt es Themes an der Quelle nicht mehr, bietet **Quellen verwalten** nach dem Prüfen an, alle fehlenden auf einmal zu entfernen.
- Die bisherige Sammlung des alten Profils wird dabei nicht verändert.

### Deutsch oder Englisch

Oben rechts im Theme-Manager schaltest du mit **DE** und **EN** um. Die Wahl bleibt gespeichert. Ohne Wahl richtet sich die Sprache nach Windows. Startkarte und `poshupdate` sind noch nur auf Deutsch.

### Eigene Themes

Theme-Dateien (`.omp.json`, `.omp.yaml`, `.omp.toml`) im Ordner `themes` erkennt der Theme-Manager beim Start selbst. Sie stehen links unter **Eigene Themes**. Geänderte Dateien bekommen eine neue Vorschau.

## Bayern-Theme mit Spielstand

![Bayern-Theme](screenshots/github/10-fcb-live.png)

`fcb-live` zeigt rechts das nächste Spiel des FC Bayern in allen Wettbewerben und während des Spiels den Spielstand.

- Der Stand wird im Spiel alle 30 Sekunden geholt. Ein Tor erscheint ohne Tastendruck, solange die Eingabezeile leer ist und kein Befehl läuft.
- Das Ergebnis bleibt bis 14 Stunden nach dem Anpfiff stehen.
- Es startet keine zweite PowerShell, und die Eingabe wartet nicht auf das Netz.
- Ohne Verbindung steht bei einem laufenden Spiel die Uhrzeit des letzten Stands dabei.
- Die Daten kommen von einer öffentlichen, aber inoffiziellen ESPN-Schnittstelle. Sie kann sich jederzeit ändern.

**In posh-next:** `mythemes` öffnen, unter *Eigene Themes* `fcb-live` wählen und **Anwenden** drücken.

**Einzeln herunterladen, ohne posh-next** (PowerShell 7.5 oder neuer, Nerd Font). Es braucht zwei Dateien: das Theme und `Fcb.ps1`, das die Spieldaten holt. Ohne `Fcb.ps1` funktioniert das Theme auch, nur ohne Spielanzeige.

```powershell
New-Item -ItemType Directory -Force "$HOME\fcb-live" | Out-Null; foreach ($f in 'themes/fcb-live.omp.json', 'Fcb.ps1') { Invoke-WebRequest "https://raw.githubusercontent.com/zackmuc/powershell-profile/posh-next/posh-next/$f" -OutFile "$HOME\fcb-live\$(Split-Path $f -Leaf)" }
```

Dann im eigenen Profil diese zwei Zeilen statt der bisherigen oh-my-posh-Zeile eintragen:

```powershell
oh-my-posh init pwsh --config "$HOME\fcb-live\fcb-live.omp.json" | Invoke-Expression
. "$HOME\fcb-live\Fcb.ps1"
```

## Sicherheit

Themes können eigene Befehle enthalten. Bei Themes aus fremden Quellen entsteht eine Vorschau dann erst nach ausdrücklicher Freigabe.

## Dashboard und Updates

![Update-Hinweis](screenshots/github/7-updates.png)

- Geprüft werden PowerShell, oh-my-posh, das laufende Terminal und alle Programme, die `winget` kennt.
- Die Prüfung läuft unsichtbar im Hintergrund, höchstens alle 4 Stunden: beim Start und, wenn die Konsole offen bleibt, beim nächsten Prompt. Die Startkarte liest nur das gespeicherte Ergebnis.
- **Es wird nie etwas von selbst installiert.**
- Es wird nur das Terminal gemeldet, in dem die Konsole gerade läuft: Windows Terminal, Preview, Canary oder Intelligent Terminal. Lässt es sich nicht erkennen, gibt es keinen Terminal-Hinweis.

![poshupdate](screenshots/github/8-poshupdate.png)

Statt des Dashboards gibt es die Varianten `Karte` und `Zeile`. Umstellen in `profile-next.ps1`: `$PoshNext.Card = 'Dashboard'`. Den Update-Hinweis zeigt nur das Dashboard.

![Startkarten](screenshots/github/6-startkarte.png)

## Dateien

| Datei | Aufgabe |
|---|---|
| `profile-next.ps1` | schneller Start |
| `StartCard.ps1` | Startkarte, Terminal-Erkennung, `poshupdate`, `canaryupdate`, `poshinfo` |
| `CanaryUpdate.ps1` | unsichtbarer Helfer für `canaryupdate` |
| `CanaryAutostart.ps1` | öffnet die Fenstersammlung aus `canary-workspace.txt` nach jeder Anmeldung; `-Remove` schaltet das wieder ab |
| `UpdateCheck.ps1` | Update-Prüfung im Hintergrund |
| `ThemeManager.ps1` | Oberfläche |
| `ThemeLib.ps1` | Themes suchen, laden und Vorschauen erzeugen |
| `Fcb.ps1` | nächstes Bayern-Spiel und Spielstand |
| `themes\` | eigene Themes |
| `Start-Konsole.ps1` | öffnet eine Konsole zum Ausprobieren |
| `Screenshots.ps1`, `tests\` | Tests, Zeitmessung und Bilder |

`tests\Render-Github.ps1` ersetzt Benutzer- und Rechnername in den gezeichneten Bildern durch Balken. Auf echten Fotos sind die Stellen fest eingetragen, neue Fotos also vor dem Veröffentlichen ansehen.

## Bekannte Grenzen

- Der Live-Stand ist mit einem nachgestellten Spiel getestet, noch nicht mit einem echten.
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
- **Remove themes:** remove single themes, restore or permanently delete them under *Removed*, or remove all missing ones after a source check.
- **GitHub topic pages as a source:** e.g. `github.com/topics/oh-my-posh-theme`. Nothing is preselected. Same names get the author added, identical content is marked.
- **Themes with commands:** preview, Apply and Try ask first and show what would be run.
- **Daily update:** an open console reloads the themes once a day in the background (`AutoThemes = $false` turns it off).
- **Update themes:** downloads all themes again and redraws the previews. A changed version that runs its own commands is not taken over.
- **German or English:** switch the theme manager with DE / EN.
- **Bayern theme:** `fcb-live` shows the next FC Bayern match and the live score. Works standalone with `Fcb.ps1`.
- **New UI:** search, filters, favourites, large previews, light and dark mode (`mythemes`).
- **Dashboard and updates:** a background check lists available updates (`poshupdate`), only for the terminal you are actually using. Nothing is ever installed automatically.

Try it with the commands under *Ausprobieren*. The UI is in German.
