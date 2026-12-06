# Vexo aufs iPhone

Die App heißt auf dem Home-Bildschirm Vexo. Xtream, M3U und Portal tippst du nur auf vexo-player.de ein. Die App zeigt einen Schnellcode.

Der Bau läuft auf einem Mac von GitHub, nicht auf deinem Air. Danach holst du die Datei und spielst sie mit Sideloadly kostenlos aufs iPhone.

Das Projekt bleibt unter der AGPL-Lizenz von Lume. Der Quelltext muss mit der App offen bleiben. Dafür das GitHub-Projekt öffentlich lassen.

## 1. Hochladen

1. Auf github.com ein Konto machen.
2. Ein neues öffentliches Repository anlegen, Name zum Beispiel `vexo-iphone`. Keine README anlegen lassen.
3. Auf dem Mac im Terminal:

```
cd ~/Downloads
unzip vexo-iphone.zip
cd vexo-iphone
git init
git add .
git commit -m "Vexo"
git branch -M main
git remote add origin https://github.com/DEINNAME/vexo-iphone.git
git push -u origin main
```

Beim Push nach dem GitHub-Namen und einem Token fragen. Ein normales Passwort nimmt GitHub nicht.

## 2. Die Datei holen

1. Das Repository auf GitHub öffnen.
2. Oben auf Actions.
3. Der Lauf „Vexo iPhone“ dauert beim ersten Mal lange, oft über eine Stunde. Er muss grün werden.
4. Den Lauf öffnen, unten die Datei `Vexo-iphone` laden und auspacken. Darin liegt `Vexo.ipa`.

## 3. Aufs iPhone

1. [Sideloadly](https://sideloadly.io) auf dem Mac installieren.
2. iPhone mit dem Kabel anschließen und „Diesem Computer vertrauen“ tippen.
3. In Sideloadly die Apple-ID eintragen, die IPA wählen und Start.
4. Am iPhone unter Einstellungen, Allgemein, VPN und Geräteverwaltung dem Entwickler vertrauen.

Die App gilt sieben Tage. Danach dieselbe IPA in Sideloadly noch einmal starten.

Wenn Sideloadly wegen Erweiterungen meckert, in den Optionen Plug-ins entfernen und noch einmal starten.

## 4. Zugang

1. App öffnen. Oben steht der Code, zum Beispiel `AB3CD EF7GH`.
2. Auf vexo-player.de das Gerät mit diesem Code anlegen.
3. Dort Xtream, M3U oder Portal eintragen.
4. Die App holt den Zugang von allein und lädt die Liste.
