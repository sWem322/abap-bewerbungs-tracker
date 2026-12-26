# Bewerbungs-Tracker

Eine Anwendung zur Verwaltung von Bewerbungen: Geschäftsregeln in ABAP (Sprachversion Cloud), Oberfläche mit Fiori elements.

[English version](README.md)

> **Projektstand:** Die ABAP-Klassen und ein Fiori-Prototyp mit Beispieldaten laufen lokal.
> Datenbanktabellen, CDS-Views und das RAP-Business-Objekt sind geplant, aber noch nicht umgesetzt.
> Der Code wurde bisher in keinem SAP-System aktiviert.

![Liste der Bewerbungen](docs/screenshots/list.jpg)

## Funktionen

- Verwaltet Bewerbungen, Gespräche und Firmen an einem Ort
- Führt jede Bewerbung durch feste Status, vom Entwurf bis zum Angebot oder zur Absage
- Bietet nur die Aktionen an, die im aktuellen Status erlaubt sind
- Prüft die Eingaben und zeigt Fehler direkt am Feld an
- Speichert unfertige Eingaben als Entwurf

Alle Firmen, Kontakte und Bewerbungen in diesem Repository sind erfunden.

| Bewerbung | Einladung |
| --- | --- |
| ![Seite einer Bewerbung](docs/screenshots/application.jpg) | ![Dialog für eine Einladung](docs/screenshots/invite.jpg) |

| Fehler am Feld | Abgelehnte Aktion |
| --- | --- |
| ![Fehlende Stellenbezeichnung](docs/screenshots/validation.jpg) | ![Angebot ohne positives Gespräch](docs/screenshots/offer-too-early.jpg) |

## Statusmodell

```mermaid
stateDiagram-v2
    state "Entwurf (D)" as D
    state "Beworben (S)" as S
    state "Eingeladen (I)" as I
    state "Angebot (O)" as O
    state "Abgesagt (R)" as R
    state "Nicht weiterverfolgt (W)" as W
    [*] --> D
    D --> S: Bewerben
    D --> W: Nicht weiterverfolgen
    S --> I: Einladen
    S --> R: Absagen
    S --> W: Nicht weiterverfolgen
    I --> I: Einladen
    I --> O: Angebot
    I --> R: Absagen
    I --> W: Nicht weiterverfolgen
    O --> [*]
    R --> [*]
    W --> [*]
```

## Fachliche Regeln

- Firma und Stellenbezeichnung sind Pflichtangaben.
- Das Bewerbungsdatum kann nachgetragen werden, darf aber nicht in der Zukunft liegen.
- Ein Gespräch braucht Datum und Art. Es kann nicht vor der Bewerbung stattfinden.
- Liegt ein Gesprächsdatum in der Vergangenheit, erscheint nur eine Warnung.
- Ein Angebot ist erst nach einem positiven Gespräch möglich.
- Nur Entwürfe lassen sich löschen. Bewerbungen mit dem Status „Angebot“, „Abgesagt“ oder „Nicht weiterverfolgt“ sind nicht mehr änderbar.

## Architektur

```mermaid
flowchart TB
    UI["Fiori-elements-App"] -->|OData V4| MOCK["Lokaler Mock-Service (Node.js)"]
    MOCK --> STATUS["ZCL_YM_APPL_STATUS<br/>Statusmodell"]
    MOCK --> RULES["ZCL_YM_APPL_RULES<br/>Eingabeprüfungen"]
    MOCK --> MSG["ZYM_BEWERBUNG<br/>Meldungstexte"]
```

Der Mock-Service ersetzt das SAP-System. Er simuliert Entwürfe, Nummernvergabe und Datenhaltung.
Statusregeln und Eingabeprüfungen sind dort nicht ein zweites Mal programmiert: Der Service ruft die ABAP-Klassen auf,
die der [abaplint-Transpiler](https://github.com/abaplint/transpiler) in JavaScript übersetzt.
In einem SAP-System soll ein RAP-Business-Objekt den Mock-Service ablösen und dieselben Klassen verwenden.

| Ordner | Inhalt |
| --- | --- |
| `src` | ABAP-Klassen, Unit-Tests und Meldungen im abapGit-Format |
| `app/webapp` | Fiori-elements-App mit Metadaten, Annotationen und Beispieldaten |
| `app/server` | Verbindung zwischen Mock-Service und ABAP-Klassen |
| `app/test` | Tests des Service |
| `docs` | Screenshots und [Änderungen an der Spezifikation](docs/model-changes.md) (englisch) |

## Technische Schwerpunkte

| Was | Warum |
| --- | --- |
| Eine Klasse für das Statusmodell | Schaltflächen und Aktionen richten sich nach derselben Übergangstabelle |
| Regeln ohne Datenbankzugriff und Systemdatum | Jede Regel lässt sich mit festen Datumswerten und ohne Testdaten prüfen |
| Eigene Ausnahmeklasse für unerlaubte Übergänge | Der Aufrufer erfährt, welche Aktion in welchem Status gescheitert ist |
| Texte in einer Nachrichtenklasse | Meldungen stehen nicht im Code und sind übersetzbar |
| Aktionen mit Parametern | Datum und Gesprächsdetails werden in einem Dialog abgefragt |
| Prüfungen im Service, nicht nur in der Oberfläche | Eine direkte Anfrage kann eine gesperrte Schaltfläche nicht umgehen |

## Lokal starten

Benötigt werden [Node.js](https://nodejs.org) 24, Git und eine Internetverbindung. Ein SAP-System ist nicht erforderlich.

```
npm ci
npm start
```

Die App öffnet sich unter `http://localhost:8080/index.html`. Änderungen gehen verloren, sobald der Server beendet wird.

## Tests

```
npm test
```

Der Befehl führt drei Prüfungen aus. GitHub Actions startet denselben Befehl nach jedem Push auf `main`.

1. Statische Codeanalyse mit abaplint
2. 57 ABAP-Unit-Tests für Statusmodell und Eingabeprüfungen
3. 13 Tests des Service, darunter der Weg vom Entwurf bis zum Angebot

## Grenzen

- Der Transpiler ersetzt kein SAP-System. Aktivierung und Prüfung mit dem ABAP Test Cockpit (ATC) stehen noch aus.
- Metadaten und Annotationen sind von Hand geschrieben. Mit RAP werden sie aus CDS-Views erzeugt.
- Berechtigungen sind nicht Teil des Prototyps.
- Firmen lassen sich auswählen, eine Seite zur Pflege fehlt noch.

## Nächste Schritte

1. Tabellen, CDS-Views und das RAP-Business-Objekt mit Draft
2. Berechtigungen und eine Seite für Firmen
3. OData-V4-Service in einem SAP-System statt des Mock-Service

## Erkenntnisse

- Geschäftsregeln in eigenen Klassen lassen sich früh testen, auch ohne SAP-System.
- Ein Pflichtfeld ist in der Oberfläche nur eine Markierung. Auch der Service muss es prüfen.
- Eine gesperrte Schaltfläche schützt die Daten nicht. Auch der Service muss die Anfrage ablehnen.
- Tests mit festen Datumswerten sind zuverlässig, Tests mit dem Systemdatum nicht.

## Autor

Yehor Miller

## Lizenz

[MIT](LICENSE)
