# Bewerbungs-Tracker

A job application tracker: business rules in ABAP (language version Cloud), Fiori elements user interface.

[Deutsche Version](README.de.md)

> **Project status:** The ABAP classes and a Fiori prototype on mock data work locally.
> The database tables, CDS views and the RAP business object are planned but not built yet.
> The code has not been activated in an SAP system so far.

![List of applications](docs/screenshots/list.jpg)

## What it does

- Keeps applications, interviews and companies in one place
- Leads every application through fixed statuses, from draft to offer or rejection
- Shows only the actions that the current status allows
- Checks the input and explains errors directly at the field
- Stores unfinished input as a draft

All companies, contacts and applications in this repository are fictional.

| Application | Invitation |
| --- | --- |
| ![Application page](docs/screenshots/application.jpg) | ![Dialog for an invitation](docs/screenshots/invite.jpg) |

| Error at the field | Rejected action |
| --- | --- |
| ![Missing job title](docs/screenshots/validation.jpg) | ![Offer without a positive interview](docs/screenshots/offer-too-early.jpg) |

## Status model

```mermaid
stateDiagram-v2
    state "Entwurf (D)" as D
    state "Beworben (S)" as S
    state "Eingeladen (I)" as I
    state "Angebot (O)" as O
    state "Abgesagt (R)" as R
    state "Nicht weiterverfolgt (W)" as W
    [*] --> D
    D --> S: submit
    D --> W: withdraw
    S --> I: invite
    S --> R: reject
    S --> W: withdraw
    I --> I: invite
    I --> O: offer
    I --> R: reject
    I --> W: withdraw
    O --> [*]
    R --> [*]
    W --> [*]
```

## Business rules

- Company and job title are mandatory.
- The application date can be entered later, but must not be in the future.
- An interview needs a date and a type. It cannot take place before the application.
- An interview date in the past only causes a warning.
- An offer is possible only after a positive interview.
- Only drafts can be deleted. Offers, rejections and withdrawn applications can no longer be changed.

## Architecture

```mermaid
flowchart TB
    UI["Fiori elements app"] -->|OData V4| MOCK["Local mock service (Node.js)"]
    MOCK --> STATUS["ZCL_YM_APPL_STATUS<br/>status model"]
    MOCK --> RULES["ZCL_YM_APPL_RULES<br/>input checks"]
    MOCK --> MSG["ZYM_BEWERBUNG<br/>message texts"]
```

The mock service replaces the SAP system. It simulates drafts, numbering and storage.
It does not contain a second copy of the status rules and input checks: it calls the ABAP classes, which the
[abaplint transpiler](https://github.com/abaplint/transpiler) converts to JavaScript.
In an SAP system, a RAP business object will take the place of the mock service and call the same classes.

| Folder | Content |
| --- | --- |
| `src` | ABAP classes, unit tests and messages in abapGit format |
| `app/webapp` | Fiori elements app with metadata, annotations and demo data |
| `app/server` | Connection between the mock service and the ABAP classes |
| `app/test` | Tests of the service |
| `docs` | Screenshots and [changes to the specification](docs/model-changes.md) |

## Technical highlights

| What | Why |
| --- | --- |
| One class for the status model | Buttons and actions follow the same table of transitions |
| Rules without database access and system date | Every rule can be tested with fixed dates and without test data |
| Own exception class for forbidden transitions | The caller learns which action failed in which status |
| Texts in a message class | Messages are kept outside the code and can be translated |
| Actions with parameters | Date and interview details are entered in a dialog |
| Checks in the service, not only in the user interface | A direct request cannot bypass a disabled button |

## Run it locally

You need [Node.js](https://nodejs.org) 24, Git and an internet connection. An SAP system is not necessary.

```
npm ci
npm start
```

The app opens at `http://localhost:8080/index.html`. Changes are lost when the server stops.

## Tests

```
npm test
```

The command runs three checks. GitHub Actions runs the same command after every push to `main`.

1. Static code analysis with abaplint
2. 57 ABAP Unit tests for the status model and the input checks
3. 13 tests of the service, including the way from draft to offer

## Limits

- The transpiler does not replace an SAP system. Activation and the ABAP Test Cockpit (ATC) check are still open.
- The metadata and annotations are written by hand. In RAP they will come from CDS views.
- Authorizations are not part of the prototype.
- Companies can be selected, but there is no page to maintain them yet.

## Next steps

1. Tables, CDS views and the RAP business object with draft
2. Authorizations and a page for companies
3. OData V4 service in an SAP system instead of the mock service

## Lessons learned

- Business rules in separate classes can be tested early, even without an SAP system.
- A mandatory field in the user interface is only a mark. The service has to check it as well.
- A disabled button does not protect the data. The service has to reject the request too.
- Tests with fixed dates are reliable, tests with the system date are not.

## Author

Yehor Miller

## License

[MIT](LICENSE)
